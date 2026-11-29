## EnemySwarm: the fodder enemies as plain arrays (no nodes, no engine physics).
## Spawns them around the necromancer on a ramping timer, walks them straight at it
## over the terrain (feet on Ground.height), separates overlaps through SpatialHash
## and recycles the ones left far behind. A slot's `gen` rises every time it is
## reused, so a stored (index, gen) pair can tell a dead or reused target (GDD §13).
## Damage and kills go through Sim.damage_enemy(), never through here.
## shortcut: straight-line seek instead of the GDD §13 flow field; M0 has no
## obstacles, so add the flow field when walls or props arrive.
class_name EnemySwarm
extends RefCounted

const C := preload("res://scripts/data/combat_data.gd")

## Ground-plane x of each slot, m.
var xs: PackedFloat32Array = PackedFloat32Array()
## Ground-plane z of each slot, m.
var zs: PackedFloat32Array = PackedFloat32Array()
## Feet height of each slot (the ground height under it), m.
var ys: PackedFloat32Array = PackedFloat32Array()
## Health of each slot, HP.
var hp: PackedFloat32Array = PackedFloat32Array()
## 1 while the slot holds a living enemy, else 0.
var alive: PackedByteArray = PackedByteArray()
## Reuse counter of each slot (rises on every spawn into it).
var gen: PackedInt32Array = PackedInt32Array()
## Path length each slot walked since the last stuck check, m (autotest stuck
## detection; INF = spawned or recycled since, not judged until the next check).
var travel: PackedFloat32Array = PackedFloat32Array()
## Free slot indices (a stack).
var free: PackedInt32Array = PackedInt32Array()
## Living enemies right now.
var count: int = 0
## Fractional enemies owed by the spawn timer.
var spawn_acc: float = 0.0
## The grid over the ground plane, rebuilt every tick.
var grid: SpatialHash
## Scratch list for grid queries.
var near: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	xs.resize(C.ALIVE_CAP)
	zs.resize(C.ALIVE_CAP)
	ys.resize(C.ALIVE_CAP)
	hp.resize(C.ALIVE_CAP)
	travel.resize(C.ALIVE_CAP)
	alive.resize(C.ALIVE_CAP)
	gen.resize(C.ALIVE_CAP)
	for i in C.ALIVE_CAP:
		free.append(C.ALIVE_CAP - 1 - i)
	grid = SpatialHash.new(C.ALIVE_CAP)


## Spawn rate at run time t, enemies per second.
static func spawn_rate(t: float) -> float:
	return lerpf(C.SPAWN_RATE_START, C.SPAWN_RATE_END, clampf(t / C.SPAWN_RAMP_TIME, 0.0, 1.0))


## A random point on the spawn ring around (px, pz), kept inside the world.
static func ring_point(px: float, pz: float, rng: RandomNumberGenerator) -> Vector2:
	var a: float = rng.randf() * TAU
	var r: float = rng.randf_range(C.SPAWN_RADIUS_MIN, C.SPAWN_RADIUS_MAX)
	var lim: float = WorldData.HALF_SIZE - WorldData.EDGE_MARGIN
	return Vector2(clampf(px + cos(a) * r, -lim, lim), clampf(pz + sin(a) * r, -lim, lim))


## Spawns, moves, separates and recycles for one tick around the necromancer at p.
func step(p: Vector3, t: float, dt: float, ground: Ground, rng: RandomNumberGenerator) -> void:
	spawn_acc += spawn_rate(t) * dt
	while spawn_acc >= 1.0:
		spawn_acc -= 1.0
		if free.is_empty():
			spawn_acc = 0.0
			break
		var i: int = free[free.size() - 1]
		free.resize(free.size() - 1)
		var q := ring_point(p.x, p.z, rng)
		xs[i] = q.x
		zs[i] = q.y
		travel[i] = INF
		hp[i] = C.ENEMY_HP
		alive[i] = 1
		gen[i] += 1
		count += 1

	var before_x: PackedFloat32Array = xs.duplicate()
	var before_z: PackedFloat32Array = zs.duplicate()
	var stride: float = C.ENEMY_SPEED * dt
	var stop: float = C.CONTACT_RANGE * 0.7
	for i in C.ALIVE_CAP:
		if alive[i] == 0:
			continue
		var dx: float = p.x - xs[i]
		var dz: float = p.z - zs[i]
		var d: float = sqrt(dx * dx + dz * dz)
		if d > C.DESPAWN_DISTANCE:
			var q := ring_point(p.x, p.z, rng)
			xs[i] = q.x
			zs[i] = q.y
			travel[i] = INF
		elif d > stop:
			var s: float = minf(stride, d - stop) / d
			xs[i] += dx * s
			zs[i] += dz * s

	grid.build(xs, zs, alive)
	var min_d: float = C.ENEMY_RADIUS * 2.0
	for i in C.ALIVE_CAP:
		if alive[i] == 0:
			continue
		grid.query(xs[i], zs[i], min_d, near)
		for j: int in near:
			if j <= i:
				continue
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
			ys[i] = ground.height(xs[i], zs[i])
			travel[i] += Vector2(xs[i] - before_x[i], zs[i] - before_z[i]).length()


## Frees slot i (the enemy died).
func kill(i: int) -> void:
	alive[i] = 0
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
		var dy: float = ys[i] + C.ENEMY_CENTRE - c.y
		var dx: float = xs[i] - c.x
		var dz: float = zs[i] - c.z
		var d2: float = dx * dx + dy * dy + dz * dz
		if d2 < best_d2 or (d2 == best_d2 and i < best):
			best_d2 = d2
			best = i
	return best


## Body centre of slot i, m.
func centre(i: int) -> Vector3:
	return Vector3(xs[i], ys[i] + C.ENEMY_CENTRE, zs[i])
