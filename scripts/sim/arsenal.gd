## Arsenal: what the run holds (GDD §5, §6): up to WEAPON_SLOTS weapons and TOME_SLOTS
## tomes, and the one dispatch that steps every held weapon each tick (spells and
## summon classes alike; the ghost host is kept in step with the summon classes
## first). A weapon is made from its WeaponData row by loading the row's script,
## so adding a weapon never touches this file. Evolutions (EvolutionData) are checked
## and applied here too: eligible_evolutions(), evolve(). A tome is a level plus RunStats
## modifiers: taking or levelling one adds its gain through RunStats.add().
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
## Level of each held tome, 1..TOME_MAX_LEVEL (parallel to `tomes`).
var tome_levels: PackedInt32Array = PackedInt32Array()
## Weapon id -> sim time it evolved, s (read by key only: the HUD and the autotest).
var evolved_at: Dictionary = {}
## Weapon id -> what evolved it ("coffin", "miniboss", "autotest"; read by key only).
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


## Ids of the held weapons ready to evolve, in slot order (GDD §5, §6): not evolved yet,
## at WEAPON_MAX_LEVEL, with an evolution row, and their paired tome at TOME_MAX_LEVEL.
## A coffin offers these; evolve() applies one.
func eligible_evolutions() -> Array[String]:
	var out: Array[String] = []
	for w: Weapon in weapons:
		if not w.evolved and w.level >= R.WEAPON_MAX_LEVEL \
				and tome_level(String(w.row.get("tome", ""))) >= R.TOME_MAX_LEVEL \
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


## Takes a tome or raises its level by one; its gain × rarity_mult goes into the run stats.
func add_tome(tome_id: String, rarity_mult: float, stats: RunStats) -> void:
	var r: Dictionary = tome_row(tome_id)
	var i: int = tomes.find(tome_id)
	if i < 0:
		tomes.append(tome_id)
		tome_levels.append(1)
	else:
		tome_levels[i] += 1
	stats.add(int(r["stat"]), float(r["flat"]) * rarity_mult, float(r["pct"]) * rarity_mult)


## The one dispatch: keeps the ghost ring laid out, then steps every held weapon.
func step(sim: Sim, dt: float) -> void:
	sim.host.sync(sim)
	sim.host.begin_tick()
	for w: Weapon in weapons:
		w.step(sim, dt)
