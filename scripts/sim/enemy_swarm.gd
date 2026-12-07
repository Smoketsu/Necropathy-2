## EnemySwarm: every enemy as plain arrays (no nodes, no engine physics). Holds each
## slot's kind and its numbers at spawn (HP, speed, contact damage, radius), walks
## them straight at the necromancer over the terrain (feet on Ground.height),
## separates overlaps through SpatialHash and recycles the ones left far behind. A
## slot's `gen` rises every time it is reused, so a stored (index, gen) pair can tell
## a dead or reused target (GDD §13). Spawning is Spawner's job (through spawn());
## damage and kills go through Sim.damage_enemy(), never through here.
## shortcut: straight-line seek instead of the GDD §13 flow field; the grey-box map
## has no obstacles, so add the flow field when walls or props arrive.
class_name EnemySwarm
extends RefCounted

const C := preload("res://scripts/data/combat_data.gd")

## Ground-plane x of each slot, m.
var xs: PackedFloat32Array = PackedFloat32Array()
## Ground-plane z of each slot, m.
var zs: PackedFloat32Array = PackedFloat32Array()
## Feet height of each slot (the ground height under it, plus its lift), m.
var ys: PackedFloat32Array = PackedFloat32Array()
## Height of each slot's feet above the ground, m (0 for every walker; a flier's kit sets it each tick:
## EnemyData "fly"). step() keeps ys = ground + lift, so every 3D hit test reads a flier where it is.
var lift: PackedFloat32Array = PackedFloat32Array()
## Health of each slot, HP.
var hp: PackedFloat32Array = PackedFloat32Array()
## Health of each slot at spawn, HP (for health bars and "strongest" targeting).
var hp_max: PackedFloat32Array = PackedFloat32Array()
## Kind of each slot (index into EnemyData.KINDS).
var kind: PackedInt32Array = PackedInt32Array()
## Walking speed of each slot, m/s (a behaviour may change it).
var speed: PackedFloat32Array = PackedFloat32Array()
## Contact damage of each slot to the necromancer, HP/s.
var dps: PackedFloat32Array = PackedFloat32Array()
## Body radius of each slot on the ground plane, m.
var radius: PackedFloat32Array = PackedFloat32Array()
## Height of each slot's body centre above its feet, m.
var ctr: PackedFloat32Array = PackedFloat32Array()
## 1 while the slot holds a living enemy, else 0.
var alive: PackedByteArray = PackedByteArray()
## Reuse counter of each slot (rises on every spawn into it).
var gen: PackedInt32Array = PackedInt32Array()
## Path length each slot walked since the last stuck check, m (autotest stuck
## detection; INF = spawned or recycled since, not judged until the next check).
var travel: PackedFloat32Array = PackedFloat32Array()
## Slot each enemy walks at instead of the necromancer (-1 = the necromancer, as always; GDD §1). Only a Bound
## Succubus's charm sets it, briefly and on a bounded few (GDD §15.0 "The last five summon classes"); spawn()
## clears it. The despawn distance is still measured from the necromancer.
var lure: PackedInt32Array = PackedInt32Array()
## Free slot indices (a stack).
var free: PackedInt32Array = PackedInt32Array()
## Living enemies right now.
var count: int = 0
## Largest body radius ever spawned, m (bounds the separation query).
var max_radius: float = C.ENEMY_RADIUS
## The grid over the ground plane, rebuilt every tick.
var grid: SpatialHash
## Scratch list for grid queries.
var near: PackedInt32Array = PackedInt32Array()
## Knockback velocity of each slot on the ground plane, m/s (knock(): the one knockback path; Undertow's
## wave, Maelstrom's pull). While its knock_left > 0 a slot is carried by it instead of walking.
var knock_v: PackedVector2Array = PackedVector2Array()
## Seconds of knockback left for each slot (0 = walking as usual).
var knock_left: PackedFloat32Array = PackedFloat32Array()
## Slots with knock_left > 0 right now (so a tick with no knockback costs nothing).
var knocked: int = 0


func _init() -> void:
	xs.resize(C.ALIVE_CAP)
	zs.resize(C.ALIVE_CAP)
	ys.resize(C.ALIVE_CAP)
	lift.resize(C.ALIVE_CAP)
	hp.resize(C.ALIVE_CAP)
	hp_max.resize(C.ALIVE_CAP)
	kind.resize(C.ALIVE_CAP)
	speed.resize(C.ALIVE_CAP)
	dps.resize(C.ALIVE_CAP)
	radius.resize(C.ALIVE_CAP)
	ctr.resize(C.ALIVE_CAP)
	travel.resize(C.ALIVE_CAP)
	alive.resize(C.ALIVE_CAP)
	gen.resize(C.ALIVE_CAP)
	lure.resize(C.ALIVE_CAP)
	lure.fill(-1)
	knock_v.resize(C.ALIVE_CAP)
	knock_left.resize(C.ALIVE_CAP)
	for i in C.ALIVE_CAP:
		free.append(C.ALIVE_CAP - 1 - i)
	grid = SpatialHash.new(C.ALIVE_CAP)


## A random point on the spawn ring around (px, pz), kept on the floor inside the rim.
static func ring_point(px: float, pz: float, rng: RandomNumberGenerator, ground: Ground) -> Vector2:
	var a: float = rng.randf() * TAU
	var r: float = rng.randf_range(C.SPAWN_RADIUS_MIN, C.SPAWN_RADIUS_MAX)
	return ground.clamp_floor(Vector2(px + cos(a) * r, pz + sin(a) * r), WorldData.SPAWN_FLOOR_MARGIN)


## Puts a new enemy of kind k at (x, z) with the given numbers; returns its slot, or -1 if the pool is full.
func spawn(k: int, x: float, z: float, health: float, contact_dps: float, walk_speed: float,
		body_radius: float, centre_height: float, ground: Ground) -> int:
	if free.is_empty():
		return -1
	var i: int = free[free.size() - 1]
	free.resize(free.size() - 1)
	xs[i] = x
	zs[i] = z
	ys[i] = ground.height(x, z)
	lift[i] = 0.0
	travel[i] = INF
	hp[i] = health
	hp_max[i] = health
	kind[i] = k
	dps[i] = contact_dps
	speed[i] = walk_speed
	radius[i] = body_radius
	ctr[i] = centre_height
	max_radius = maxf(max_radius, body_radius)
	alive[i] = 1
	lure[i] = -1
	gen[i] += 1
	knock_left[i] = 0.0
	count += 1
	return i


## The one knockback path (GDD §5 Undertow "shoves every enemy it passes back"): slot i is carried at
## velocity v (m/s, ground plane) for `time` s instead of walking, kept on the floor inside the rim
## (Ground.clamp_floor()); a new knock replaces the old one. A boss or the miniboss resists (nothing
## happens): returns false then, true if the slot was knocked.
func knock(i: int, v: Vector2, time: float) -> bool:
	if alive[i] == 0 or GhostAim.big(self, i):
		return false
	if knock_left[i] <= 0.0:
		knocked += 1
	knock_v[i] = v
	knock_left[i] = time
	return true


## Moves, separates and recycles every enemy for one tick around the necromancer at p.
func step(p: Vector3, dt: float, ground: Ground, rng: RandomNumberGenerator) -> void:
	var before_x: PackedFloat32Array = xs.duplicate()
	var before_z: PackedFloat32Array = zs.duplicate()
	for i in C.ALIVE_CAP:
		if alive[i] == 0:
			continue
		var dx: float = p.x - xs[i]
		var dz: float = p.z - zs[i]
		var d: float = sqrt(dx * dx + dz * dz)
		var stop: float = (C.CONTACT_RANGE + radius[i] - C.ENEMY_RADIUS) * 0.7
		if d > C.DESPAWN_DISTANCE:
			var q := ring_point(p.x, p.z, rng, ground)
			xs[i] = q.x
			zs[i] = q.y
			travel[i] = INF
			if knock_left[i] > 0.0:
				knock_left[i] = 0.0
				knocked -= 1
		elif knocked > 0 and knock_left[i] > 0.0:  # knocked back: carried, not walking, kept on the floor
			knock_left[i] -= dt
			if knock_left[i] <= 0.0:
				knocked -= 1
			var q2: Vector2 = ground.clamp_floor(Vector2(xs[i], zs[i]) + knock_v[i] * dt, WorldData.SPAWN_FLOOR_MARGIN)
			xs[i] = q2.x
			zs[i] = q2.y
		else:
			var j: int = lure[i]
			if j >= 0 and alive[j] == 1:  # charmed: walk at the lured-to enemy instead
				dx = xs[j] - xs[i]
				dz = zs[j] - zs[i]
				d = sqrt(dx * dx + dz * dz)
				stop = radius[i] + radius[j]
			if d > stop:
				var s: float = minf(speed[i] * dt, d - stop) / d
				xs[i] += dx * s
				zs[i] += dz * s

	grid.build(xs, zs, alive)
	for i in C.ALIVE_CAP:
		if alive[i] == 0:
			continue
		grid.query(xs[i], zs[i], radius[i] + max_radius, near)
		for j: int in near:
			if j <= i:
				continue
			var min_d: float = radius[i] + radius[j]
			var dx: float = xs[j] - xs[i]
			var dz: float = zs[j] - zs[i]
			var d2: float = dx * dx + dz * dz
			if d2 >= min_d * min_d:
				continue
			var d: float = sqrt(d2)
			if d < 0.0001:
				dx = 0.01 * float((i + j) % 3 - 1) + 0.005  # deterministic nudge for exact overlaps
				dz = 0.01
				d = sqrt(dx * dx + dz * dz)
			var push: float = (min_d - d) * 0.5 * C.SEPARATION / d
			xs[i] -= dx * push
			zs[i] -= dz * push
			xs[j] += dx * push
			zs[j] += dz * push
	for i in C.ALIVE_CAP:
		if alive[i] == 1:
			ys[i] = ground.height(xs[i], zs[i]) + lift[i]
			travel[i] += Vector2(xs[i] - before_x[i], zs[i] - before_z[i]).length()


## Frees slot i (the enemy died).
func kill(i: int) -> void:
	alive[i] = 0
	if knock_left[i] > 0.0:
		knock_left[i] = 0.0
		knocked -= 1
	count -= 1
	free.append(i)


## Index of the nearest living enemy body centre within r of point c (3D distance), or -1.
## `skip` holds slots to pass over (already claimed by another ghost).
func nearest(c: Vector3, r: float, skip: PackedInt32Array = PackedInt32Array()) -> int:
	grid.query(c.x, c.z, r, near)
	var best: int = -1
	var best_d2: float = r * r
	for i: int in near:
		if alive[i] == 0 or skip.has(i):
			continue
		var dy: float = ys[i] + ctr[i] - c.y
		var dx: float = xs[i] - c.x
		var dz: float = zs[i] - c.z
		var d2: float = dx * dx + dy * dy + dz * dz
		if d2 < best_d2 or (d2 == best_d2 and i < best):
			best_d2 = d2
			best = i
	return best


## Body centre of slot i, m.
func centre(i: int) -> Vector3:
	return Vector3(xs[i], ys[i] + ctr[i], zs[i])
