## HoldGuard: the one rule for "may this enemy be held fast again yet?" shared by every hold (GDD §1 "enemies
## always advance", §15.0 "The last five summon classes"): the Frost Wraith's freeze and the Spawn of the Deep's
## grab. A hold marks the slot until the hold's end plus a grace; no hold may start on it before then, so two
## holding classes in one build cannot chain-lock an enemy past the stuck check (each hold is capped below
## CombatData.STUCK_CHECK_INTERVAL by its weapon row, and the grace lets it walk in between). One per Sim.
class_name HoldGuard
extends RefCounted

const C := preload("res://scripts/data/combat_data.gd")

## Sim time until which each enemy slot may not be held again, s (index = slot).
var until: PackedFloat32Array = PackedFloat32Array()
## Each slot's EnemySwarm.gen when `until` was set (a changed gen = a new enemy, free to hold).
var gen: PackedInt32Array = PackedInt32Array()


## True if no hold covers slot i right now.
func can_hold(sim: Sim, i: int) -> bool:
	_size()
	return gen[i] != sim.swarm.gen[i] or sim.t >= until[i]


## Records a hold of slot i lasting `time` s plus `grace` s before it may be held again.
func mark(sim: Sim, i: int, time: float, grace: float) -> void:
	_size()
	until[i] = sim.t + time + grace
	gen[i] = sim.swarm.gen[i]


func _size() -> void:
	if until.size() != C.ALIVE_CAP:
		until.resize(C.ALIVE_CAP)
		gen.resize(C.ALIVE_CAP)
		gen.fill(-1)
