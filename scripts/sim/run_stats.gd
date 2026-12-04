## RunStats: the one stat path of a run (GDD §6). Every modifier, from any source
## (tomes now; Soul Font boosts, relics and level-up stat cards later), goes in
## through add(), and every reader (weapons, the motor's run speed, pickups, the
## spawner, the card rarity roll) reads value(). A stat's value is
##     (BASE + sum of flat gains) × (1 + sum of pct gains) × product of mult factors,
## so flat bonuses stack first, percentage bonuses add with each other, and mult
## factors (for relics that should compound) multiply on top, and the result never passes the
## stat's ceiling (StatData.CAP; the sums keep counting, so a temporary gain taken back still
## comes off the uncapped total). `version` rises on
## every change so Sim can push the stats that live elsewhere (max HP, run speed).
class_name RunStats
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")

## Sum of flat gains per stat, in the stat's unit.
var flat: PackedFloat64Array = PackedFloat64Array()
## Sum of additive percentage gains per stat (0.1 = +10%).
var pct: PackedFloat64Array = PackedFloat64Array()
## Product of multiplicative factors per stat, × (1 = none).
var mult: PackedFloat64Array = PackedFloat64Array()
## Current value of each stat (kept up to date by add()).
var cache: PackedFloat64Array = PackedFloat64Array()
## Count of add() calls so far (a change marker for Sim).
var version: int = 0


func _init() -> void:
	flat.resize(S.COUNT)
	pct.resize(S.COUNT)
	mult.resize(S.COUNT)
	cache.resize(S.COUNT)
	for s in S.COUNT:
		mult[s] = 1.0
		cache[s] = S.BASE[s]


## The one way to modify a stat: adds a flat gain, an additive percentage and / or a
## multiplicative factor (mult_factor 1.0 = none) to stat `stat` (a StatData.Stat).
func add(stat: int, flat_gain: float, pct_gain: float = 0.0, mult_factor: float = 1.0) -> void:
	flat[stat] += flat_gain
	pct[stat] += pct_gain
	mult[stat] *= mult_factor
	cache[stat] = minf(S.CAP[stat], (S.BASE[stat] + flat[stat]) * (1.0 + pct[stat]) * mult[stat])
	version += 1


## Current value of stat `stat` (a StatData.Stat).
func value(stat: int) -> float:
	return cache[stat]
