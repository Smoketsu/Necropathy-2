## Arsenal: what the run holds (GDD §5, §6): up to WEAPON_SLOTS weapons and TOME_SLOTS
## tomes, and the one dispatch that steps every held weapon each tick (spells and
## summon classes alike; the ghost host is kept in step with the summon classes
## first). A weapon is made from its WeaponData row by loading the row's script,
## so adding a weapon never touches this file. Evolutions (EvolutionData) are checked
## and applied here too: eligible_evolutions() (Ready: weapon Lv 8 + its paired tome Lv 5; an altar
## or a coffin evolves these), mastered_evolutions() (Mastered: Lv 15 + tome Lv 10; the gold Evolve card)
## and evolve(), the one function that performs an evolution (GDD §15.0 "Evolutions: Ready and
## Mastered"). A tome is a level plus RunStats modifiers: taking or levelling one adds its gain
## (tome_gain()) through RunStats.add().
class_name Arsenal
extends RefCounted

const W := preload("res://scripts/data/weapon_data.gd")
const T := preload("res://scripts/data/tome_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const EV := preload("res://scripts/data/evolution_data.gd")

## Held weapons in slot order (index = slot).
var weapons: Array[Weapon] = []
## Held tome ids in slot order.
var tomes: PackedStringArray = PackedStringArray()
## Level of each held tome, 1..tome_max() (parallel to `tomes`).
var tome_levels: PackedInt32Array = PackedInt32Array()
## Weapon id -> sim time it evolved, s (read by key only: the HUD and the autotest).
var evolved_at: Dictionary = {}
## Weapon id -> what evolved it ("card", "altar", "coffin", "free_coffin", "autotest", "debug"; read by key only).
var evolved_by: Dictionary = {}
## Id of the latest weapon evolved ("" = none yet; the HUD's reward line).
var last_evolved: String = ""


## The WeaponData row with this id, or an empty Dictionary.
static func weapon_row(weapon_id: String) -> Dictionary:
	for r: Dictionary in W.ROWS:
		if r["id"] == weapon_id:
			return r
	return {}


## The TomeData row with this id, or an empty Dictionary.
static func tome_row(tome_id: String) -> Dictionary:
	for r: Dictionary in T.ROWS:
		if r["id"] == tome_id:
			return r
	return {}


## The held weapon with this id, or null.
func weapon(weapon_id: String) -> Weapon:
	for w: Weapon in weapons:
		if w.id == weapon_id:
			return w
	return null


## Level of the held tome with this id (0 = not held).
func tome_level(tome_id: String) -> int:
	var i: int = tomes.find(tome_id)
	return tome_levels[i] if i >= 0 else 0


## The EvolutionData row that evolves this weapon, or an empty Dictionary.
static func evolution_row(weapon_id: String) -> Dictionary:
	for r: Dictionary in EV.ROWS:
		if r["weapon"] == weapon_id:
			return r
	return {}


## Ids of the held weapons that are Ready, in slot order (GDD §15.0 "Evolutions: Ready and Mastered"):
## not evolved yet, with an evolution row, at EVO_READY_WEAPON or higher and their paired tome at
## EVO_READY_TOME or higher. An altar's challenge or a coffin evolves one of these; evolve() applies it.
func eligible_evolutions() -> Array[String]:
	return _evolvable(R.EVO_READY_WEAPON, R.EVO_READY_TOME)


## Ids of the held weapons that are Mastered (Ready, and at EVO_MASTERED_WEAPON with the paired tome at
## EVO_MASTERED_TOME), in slot order: each is owed a gold Evolve card on the next level-up offer.
## A tome that stops sooner (the Tome of the Shade, Lv 5) counts as Mastered at its own top level.
func mastered_evolutions() -> Array[String]:
	return _evolvable(R.EVO_MASTERED_WEAPON, R.EVO_MASTERED_TOME)


## Paired-tome level that counts for a threshold of `tome_lv`: tome_lv, or the tome's own top level if lower.
static func tome_needed(tome_id: String, tome_lv: int) -> int:
	return mini(tome_lv, tome_max(tome_id))


func _evolvable(weapon_lv: int, tome_lv: int) -> Array[String]:
	var out: Array[String] = []
	for w: Weapon in weapons:
		var t: String = String(w.row.get("tome", ""))
		if not w.evolved and w.level >= weapon_lv and t != "" \
				and tome_level(t) >= tome_needed(t, tome_lv) \
				and not evolution_row(w.id).is_empty():
			out.append(w.id)
	return out


## Evolves the held weapon with this id if it is eligible; returns true if it evolved.
## `at` (sim time, s) and `by` (the source's name) are recorded for the HUD and the autotest.
## `force` (the debug menu only) skips the recipe: any held, unevolved weapon with an evolution row.
func evolve(weapon_id: String, at: float = 0.0, by: String = "", force: bool = false) -> bool:
	var w: Weapon = weapon(weapon_id)
	if force:
		if w == null or w.evolved or evolution_row(weapon_id).is_empty():
			return false
	elif not eligible_evolutions().has(weapon_id):
		return false
	w.evolve(evolution_row(weapon_id))
	evolved_at[weapon_id] = at
	evolved_by[weapon_id] = by
	last_evolved = weapon_id
	return true


## Adds a new weapon from its row (the caller checks the slot is free); returns it.
func add_weapon(weapon_id: String) -> Weapon:
	var r: Dictionary = weapon_row(weapon_id)
	var w: Weapon = (load(r["script"]) as GDScript).new()
	w.setup(r, weapons.size())
	weapons.append(w)
	return w


## Top level of tome `tome_id`: its row's "max_level", else TOME_MAX_LEVEL.
static func tome_max(tome_id: String) -> int:
	return int(tome_row(tome_id).get("max_level", R.TOME_MAX_LEVEL))


## The gain [flat, pct] tome `tome_id` gives for reaching level `lv`, before rarity: the row's full step
## up to TOME_TABLE_LEVEL, its "beyond" share of it after (GDD §15.0 "Levels to 50 and 99").
static func tome_gain(tome_id: String, lv: int) -> Array[float]:
	var r: Dictionary = tome_row(tome_id)
	var k: float = 1.0 if lv <= R.TOME_TABLE_LEVEL else float(r["beyond"])
	return [float(r["flat"]) * k, float(r["pct"]) * k]


## Takes a tome or raises its level by one (refused at tome_max(): returns false); its gain × rarity_mult
## goes into the run stats.
func add_tome(tome_id: String, rarity_mult: float, stats: RunStats) -> bool:
	var r: Dictionary = tome_row(tome_id)
	var i: int = tomes.find(tome_id)
	if i >= 0 and tome_levels[i] >= tome_max(tome_id):
		return false
	if i < 0:
		tomes.append(tome_id)
		tome_levels.append(1)
		i = tomes.size() - 1
	else:
		tome_levels[i] += 1
	var g: Array[float] = tome_gain(tome_id, tome_levels[i])
	stats.add(int(r["stat"]), g[0] * rarity_mult, g[1] * rarity_mult)
	return true


## The one dispatch: keeps the ghost ring laid out, then steps every held weapon.
func step(sim: Sim, dt: float) -> void:
	sim.host.sync(sim)
	sim.host.begin_tick()
	for w: Weapon in weapons:
		w.step(sim, dt)
