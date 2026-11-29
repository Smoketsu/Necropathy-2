## ShadowBolt: the necromancer's one auto-firing spell in M0 (GDD §5). Every
## BOLT_INTERVAL it casts a homing bolt at the nearest enemy within BOLT_RANGE; a
## bolt turns toward its target (or the nearest enemy, if its target died), and the
## first enemy within BOLT_HIT_RADIUS takes the hit. Bolts are a fixed pool.
class_name ShadowBolt
extends RefCounted

const C := preload("res://scripts/data/combat_data.gd")

## Position of each bolt, m.
var pos: PackedVector3Array = PackedVector3Array()
## Unit heading of each bolt.
var dir: PackedVector3Array = PackedVector3Array()
## Seconds of life left of each bolt (<= 0 = free slot).
var life: PackedFloat32Array = PackedFloat32Array()
## Enemy slot each bolt homes on (-1 = none).
var target: PackedInt32Array = PackedInt32Array()
## The target's EnemySwarm.gen when it was picked.
var target_gen: PackedInt32Array = PackedInt32Array()
## Seconds until the next cast.
var cooldown: float = 0.0


func _init() -> void:
	pos.resize(C.BOLT_POOL)
	dir.resize(C.BOLT_POOL)
	life.resize(C.BOLT_POOL)
	target.resize(C.BOLT_POOL)
	target_gen.resize(C.BOLT_POOL)


## Casts when ready and moves every bolt one tick; hits go through sim.damage_enemy().
func step(sim: Sim, dt: float) -> void:
	var swarm: EnemySwarm = sim.swarm
	cooldown -= dt
	if cooldown <= 0.0:
		var from: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
		var e: int = swarm.nearest(from, C.BOLT_RANGE)
		var slot: int = _free_slot()
		if e >= 0 and slot >= 0:
			pos[slot] = from
			dir[slot] = (swarm.centre(e) - from).normalized()
			life[slot] = C.BOLT_LIFE
			target[slot] = e
			target_gen[slot] = swarm.gen[e]
			cooldown += C.BOLT_INTERVAL
			sim.bolts_cast += 1
		else:
			cooldown = 0.0
	for b in C.BOLT_POOL:
		if life[b] <= 0.0:
			continue
		life[b] -= dt
		var t: int = target[b]
		if t < 0 or swarm.alive[t] == 0 or swarm.gen[t] != target_gen[b]:
			t = swarm.nearest(pos[b], C.BOLT_RANGE)
			target[b] = t
			if t >= 0:
				target_gen[b] = swarm.gen[t]
		if t >= 0:
			var want: Vector3 = (swarm.centre(t) - pos[b]).normalized()
			var ang: float = dir[b].angle_to(want)
			if ang > 0.0001:
				dir[b] = dir[b].slerp(want, minf(1.0, C.BOLT_TURN * dt / ang)).normalized()
		pos[b] += dir[b] * C.BOLT_SPEED * dt
		var hit: int = swarm.nearest(pos[b], C.BOLT_HIT_RADIUS)
		if hit >= 0:
			sim.damage_enemy(hit, C.BOLT_DAMAGE, Sim.SRC_BOLT)
			life[b] = 0.0


func _free_slot() -> int:
	for b in C.BOLT_POOL:
		if life[b] <= 0.0:
			return b
	return -1


## Frees every bolt (run reset).
func clear() -> void:
	life.fill(0.0)
	cooldown = 0.0
