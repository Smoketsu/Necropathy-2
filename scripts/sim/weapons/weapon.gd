## Weapon: the base of every weapon a run holds (GDD §5), a spell or a summon class.
## It carries its WeaponData row, its level (1..WEAPON_MAX_LEVEL) and its current
## numbers (`stats`: the row's base plus every level's gains, float gains × the
## card's rarity; levels 2-8 from the row's "levels", later ones from its "beyond" cycle, held to
## its "beyond_limit": gains_for()). Arsenal steps every held weapon once a tick through step(); hits
## go through Sim.damage_enemy() with `id` as the source. Subclasses: Spell, SummonClass.
class_name Weapon
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")
const R := preload("res://scripts/data/run_data.gd")

## Weapon id (the row's "id"; also the damage source id).
var id: String = ""
## The WeaponData row.
var row: Dictionary = {}
## Current level, 1..RunData.WEAPON_MAX_LEVEL (50).
var level: int = 1
## Current numbers by key (see WeaponData for the keys and units).
var stats: Dictionary = {}
## Index of this weapon in Arsenal.weapons (its slot, 0..WEAPON_SLOTS-1).
var slot: int = 0
## True once the weapon has evolved (its row then carries the evolution's name, icon and sprites).
var evolved: bool = false


## Fills the weapon from its row; called once by Arsenal right after new().
func setup(row_: Dictionary, slot_: int) -> void:
	row = row_
	id = row["id"]
	slot = slot_
	stats = (row["base"] as Dictionary).duplicate()


## The gains for reaching level `to` (2..WEAPON_MAX_LEVEL) from the current numbers, before rarity:
## the row's "levels" entry up to WEAPON_TABLE_LEVEL, then its "beyond" cycle; a beyond step whose stat
## already sits at its "beyond_limit" gives the cycle's first step (a damage step) instead. Evolved
## weapons keep their base row's cycle (Weapon.evolve() keeps the keys).
func gains_for(to: int) -> Dictionary:
	if to <= R.WEAPON_TABLE_LEVEL:
		return (row["levels"] as Array)[to - 2]
	var cycle: Array = row["beyond"]
	var step: Dictionary = cycle[(to - R.WEAPON_TABLE_LEVEL - 1) % cycle.size()]
	var lim: Dictionary = row["beyond_limit"]
	for k: String in step:
		if lim.has(k) and _past(float(stats.get(k, 0.0)), float(step[k]), float(lim[k])):
			return cycle[0]
	return step


## True if a gain of sign `g` cannot move value `v` any further toward limit `lim`.
static func _past(v: float, g: float, lim: float) -> bool:
	return v >= lim - 1e-6 if g > 0.0 else v <= lim + 1e-6


## What the next level would add to each number, given the card's rarity: gains_for() the next level,
## float gains × rarity_mult, int gains as they are, and past WEAPON_TABLE_LEVEL no gain carries a stat
## past the row's "beyond_limit" (the card text shows exactly this). Empty at WEAPON_MAX_LEVEL.
func next_gains(rarity_mult: float) -> Dictionary:
	if level >= R.WEAPON_MAX_LEVEL:
		return {}
	var beyond: bool = level >= R.WEAPON_TABLE_LEVEL
	var gains: Dictionary = gains_for(level + 1)
	var lim: Dictionary = row.get("beyond_limit", {})
	var out: Dictionary = {}
	for k: String in gains:
		var g: Variant = gains[k]
		if typeof(g) == TYPE_INT:
			var n: int = int(g)
			if beyond and lim.has(k):
				var cur: int = int(stats.get(k, 0))
				n = mini(cur + n, int(lim[k])) - cur if n > 0 else maxi(cur + n, int(lim[k])) - cur
			out[k] = n
		else:
			var f: float = float(g) * rarity_mult
			if beyond and lim.has(k):
				var cur2: float = float(stats.get(k, 0.0))
				f = minf(cur2 + f, float(lim[k])) - cur2 if f > 0.0 else maxf(cur2 + f, float(lim[k])) - cur2
			out[k] = f
	return out


## Goes up one level, adding next_gains(rarity_mult); refused at WEAPON_MAX_LEVEL (returns false).
func level_up(rarity_mult: float) -> bool:
	if level >= R.WEAPON_MAX_LEVEL:
		return false
	var gains: Dictionary = next_gains(rarity_mult)
	level += 1
	for k: String in gains:  # sums only, so the key order does not matter
		var g: Variant = gains[k]
		stats[k] = (int(stats.get(k, 0)) + int(g)) if typeof(g) == TYPE_INT else (float(stats.get(k, 0.0)) + float(g))
	return true


## Turns the weapon into its evolved form (an EvolutionData row): the row's view fields
## are replaced, `gains` are added once (never × rarity) and `mult` multiplies after them.
## Arsenal.evolve() checks the recipe; this only applies it.
func evolve(evo: Dictionary) -> void:
	row = row.duplicate()
	for k: String in ["name", "desc", "icon", "sprite", "shot_sprite"]:
		if evo.has(k):
			row[k] = evo[k]
	var gains: Dictionary = evo["gains"]
	for k: String in gains:  # sums only, so the key order does not matter
		var g: Variant = gains[k]
		stats[k] = (int(stats.get(k, 0)) + int(g)) if typeof(g) == TYPE_INT else (float(stats.get(k, 0.0)) + float(g))
	var mult: Dictionary = evo["mult"]
	for k: String in mult:
		stats[k] = float(stats[k]) * float(mult[k])
	evolved = true


## Appends where this weapon's visible bodies are, as offsets from the necromancer's feet, m
## (override; the view draws the row's sprite at each, around the necromancer's drawn position,
## so an orbit keeps up with him between ticks). Default: none (shots and ghosts are drawn elsewhere).
func bodies(_sim: Sim, _out: PackedVector3Array) -> void:
	pass


## Appends where this weapon's world-fixed props stand, as feet positions in sim space, m (override; the view
## draws the row's sprite upright at each, at ViewData.PROP_SCALES × its pixel size: Bone Mines' mines, Wheel of
## Eyes' wheels, Bone Wall's spikes). Unlike bodies() they do not follow the necromancer. Default: none.
func props(_sim: Sim, _out: PackedVector3Array) -> void:
	pass


## Appends this weapon's effect shapes for the view this frame (override; WorldFx draws them in the
## weapon's colour). Each is a Dictionary with "type" and its keys (positions in sim space, m):
##   "arc"    at (centre), yaw (rad, 0 = +x), r, half (half-angle, rad), u (sweep 0..1), flip (bool): a crescent;
##   "ring"   at (x, z used; laid on the highest ground under it), r, w (band share 0..1): a ground ring;
##   "disc"   at, r: a soft glow laid flat on the ground (a cloud, burning ground);
##   "glow"   at, r: a soft glow facing the camera;
##   "beam"   at, to, w (half-width, m): a straight beam;
##   "tether" at, to, w, seed (float): a jagged soul line;
## plus optional "k" (strength 0..1, default 1) and "anchor" (true: the shape follows the necromancer's
## drawn position, so it keeps up with him between ticks). View only: nothing here changes the sim.
func marks(_sim: Sim, _out: Array) -> void:
	pass


## Advances the weapon one tick (override).
func step(_sim: Sim, _dt: float) -> void:
	pass


## Damage of one hit right now: the weapon's damage × the Damage stat, HP; a weapon with
## `speed_scale` (Bone Spear, Bone Hounds) also gains that share per m/s of the necromancer's speed; an active
## army synergy multiplies it (Synergies.mult()).
func hit_damage(sim: Sim) -> float:
	var fast: float = 1.0 + float(stats.get("speed_scale", 0.0)) * sim.motor.speed()
	return float(stats["damage"]) * sim.stats.value(S.Stat.DAMAGE) * fast * Synergies.mult(sim.arsenal, id, "damage")  # GDD §6 army synergies


## Time between attacks right now: the weapon's interval ÷ the Attack Speed stat × any active synergy's, s.
func attack_interval(sim: Sim) -> float:
	return maxf(W.MIN_INTERVAL, float(stats["interval"]) / sim.stats.value(S.Stat.ATTACK_SPEED) * Synergies.mult(sim.arsenal, id, "interval"))
