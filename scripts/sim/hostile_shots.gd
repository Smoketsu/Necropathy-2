## HostileShots: every projectile of the enemies' side in one fixed pool (GDD §7:
## ranged kinds fire "slow, visible shots the player can jump or slide under"). A
## bolt flies straight at a fixed velocity (aimed where the necromancer was, no lead,
## so speed dodges it), dies on the ground or at the end of its life, and hits the
## necromancer's body (a vertical capsule, lower while sliding) through
## Sim.damage_player(). Grave Step's i-frames let a bolt pass through. Ghosts cannot
## be hurt and block nothing, so bolts ignore them. Kept apart from Shots, which is
## the necromancer's side. Plain data, deterministic.
class_name HostileShots
extends RefCounted

const HD := preload("res://scripts/data/hostile_data.gd")

## Position of each bolt, m.
var pos: PackedVector3Array = PackedVector3Array()
## Velocity of each bolt, m/s.
var vel: PackedVector3Array = PackedVector3Array()
## Seconds of life left of each bolt (<= 0 = free slot).
var life: PackedFloat32Array = PackedFloat32Array()
## Damage of each bolt's hit, HP.
var damage: PackedFloat32Array = PackedFloat32Array()
## Hit radius of each bolt, m (added to the body's radius).
var radius: PackedFloat32Array = PackedFloat32Array()
## Enemy slot that fired each bolt (-1 = none known), and its EnemySwarm.gen then: Sim.damage_player() reads them
## (a Banshee-weakened shooter's bolts hit for less).
var shooter: PackedInt32Array = PackedInt32Array()
## See shooter.
var shooter_gen: PackedInt32Array = PackedInt32Array()
## Bolts fired this run.
var fired: int = 0
## Bolts that hit the necromancer this run.
var hits: int = 0
## Damage the bolts dealt to the necromancer this run, HP.
var dealt: float = 0.0
## Bolts not fired because the pool was full.
var dropped: int = 0


func _init() -> void:
	pos.resize(HD.SHOT_POOL)
	vel.resize(HD.SHOT_POOL)
	life.resize(HD.SHOT_POOL)
	damage.resize(HD.SHOT_POOL)
	radius.resize(HD.SHOT_POOL)
	shooter.resize(HD.SHOT_POOL)
	shooter_gen.resize(HD.SHOT_POOL)


## True if a sphere of radius r at point c touches the necromancer's body: a vertical
## segment from BODY_BOTTOM to STAND_TOP (SLIDE_TOP while sliding) above its feet,
## BODY_RADIUS thick. The one body test for hostile hits (bolts, charges).
static func touches_body(sim: Sim, c: Vector3, r: float) -> bool:
	var m: NecroMotor = sim.motor
	var top: float = HD.SLIDE_TOP if m.sliding else HD.STAND_TOP
	var y: float = clampf(c.y, m.pos.y + HD.BODY_BOTTOM, m.pos.y + top)
	var reach: float = r + HD.BODY_RADIUS
	return c.distance_squared_to(Vector3(m.pos.x, y, m.pos.z)) <= reach * reach


## Fires one bolt from `from` with velocity `v`; returns its slot, or -1 if the pool is full. `by` / `by_gen`: the
## enemy slot firing it and its gen (-1 = none known).
func fire(from: Vector3, v: Vector3, lifetime: float, hit_damage: float, hit_radius: float, by: int = -1, by_gen: int = -1) -> int:
	var b: int = life.find(0.0)  # free slots hold exactly 0 (step clamps at 0)
	if b < 0:
		dropped += 1
		return -1
	pos[b] = from
	vel[b] = v
	life[b] = lifetime
	damage[b] = hit_damage
	radius[b] = hit_radius
	shooter[b] = by
	shooter_gen[b] = by_gen
	fired += 1
	return b


## Moves every bolt one tick; a hit goes through sim.damage_player().
func step(sim: Sim, dt: float) -> void:
	for b in HD.SHOT_POOL:
		if life[b] <= 0.0:
			continue
		life[b] = maxf(0.0, life[b] - dt)
		pos[b] += vel[b] * dt
		var p: Vector3 = pos[b]
		if p.y < sim.ground.height(p.x, p.z):
			life[b] = 0.0  # into the hillside
		elif not sim.motor.invulnerable() and touches_body(sim, p, radius[b]):
			sim.damage_player(damage[b], shooter[b], shooter_gen[b])
			hits += 1
			dealt += damage[b]
			life[b] = 0.0


## Bolts in flight right now.
func count() -> int:
	var n: int = 0
	for b in HD.SHOT_POOL:
		if life[b] > 0.0:
			n += 1
	return n
