## Shots: every projectile of the necromancer's side in one fixed pool (GDD §13: 300
## shots), shared by spells (Shadow Bolt) and ranged ghosts. A shot flies straight or
## homes on a target (turning at `turn` rad/s, re-targeting the nearest enemy if its
## target dies), hits the first enemy within its hit radius, deals its damage there
## (or to everything within `blast` of the hit) through Sim.damage_enemy() with its
## source id, and passes through `pierce` more enemies before it is spent. The view
## uses the registered sprite as a fallback when Combat effects is disabled.
class_name Shots
extends RefCounted

const C := preload("res://scripts/data/combat_data.gd")

## Position of each shot, m.
var pos: PackedVector3Array = PackedVector3Array()
## Unit heading of each shot.
var dir: PackedVector3Array = PackedVector3Array()
## Flight speed of each shot, m/s.
var speed: PackedFloat32Array = PackedFloat32Array()
## Seconds of life left of each shot (<= 0 = free slot).
var life: PackedFloat32Array = PackedFloat32Array()
## Homing turn rate of each shot, rad/s (0 = flies straight).
var turn: PackedFloat32Array = PackedFloat32Array()
## Enemy slot each shot homes on (-1 = none).
var target: PackedInt32Array = PackedInt32Array()
## The target's EnemySwarm.gen when it was picked (a changed gen = it died).
var target_gen: PackedInt32Array = PackedInt32Array()
## Damage of each shot's hit, HP (already × the Damage stat).
var damage: PackedFloat32Array = PackedFloat32Array()
## Distance from an enemy's body centre at which each shot hits, m.
var hit_radius: PackedFloat32Array = PackedFloat32Array()
## Radius of each shot's burst on a hit, m (0 = single target).
var blast: PackedFloat32Array = PackedFloat32Array()
## Further enemies each shot passes through after its first hit (0 = spent on the first).
var pierce: PackedInt32Array = PackedInt32Array()
## Enemy slot each shot hit last (so a piercing shot does not hit it again; -1 = none).
var last_hit: PackedInt32Array = PackedInt32Array()
## Damage source id of each shot (the firing weapon's id).
var src: PackedStringArray = PackedStringArray()
## Sprite index of each shot (into `sprites`).
var sprite: PackedInt32Array = PackedInt32Array()
## Registered shot sprite paths; a shot's sprite index points here (the view makes one layer each).
var sprites: PackedStringArray = PackedStringArray()
## Shots fired this run.
var fired: int = 0


func _init() -> void:
	pos.resize(C.SHOT_POOL)
	dir.resize(C.SHOT_POOL)
	speed.resize(C.SHOT_POOL)
	life.resize(C.SHOT_POOL)
	turn.resize(C.SHOT_POOL)
	target.resize(C.SHOT_POOL)
	target_gen.resize(C.SHOT_POOL)
	damage.resize(C.SHOT_POOL)
	hit_radius.resize(C.SHOT_POOL)
	blast.resize(C.SHOT_POOL)
	pierce.resize(C.SHOT_POOL)
	last_hit.resize(C.SHOT_POOL)
	src.resize(C.SHOT_POOL)
	sprite.resize(C.SHOT_POOL)


## Index of a sprite path, registered on first use.
func sprite_id(path: String) -> int:
	var i: int = sprites.find(path)
	if i < 0:
		sprites.append(path)
		i = sprites.size() - 1
	return i


## Fires one shot; returns its slot, or -1 if the pool is full. `heading` need not be unit length.
## `tgt` / `tgt_gen` name an enemy to home on (with turn_rate > 0).
func fire(source: String, sprite_index: int, from: Vector3, heading: Vector3, flight_speed: float,
		lifetime: float, hit_damage: float, radius: float, tgt: int = -1, tgt_gen: int = 0,
		turn_rate: float = 0.0, pierce_count: int = 0, blast_radius: float = 0.0) -> int:
	var b: int = life.find(0.0)  # free slots hold exactly 0 (step clamps at 0)
	if b < 0:
		return -1
	pos[b] = from
	dir[b] = heading.normalized() if heading.length_squared() > 0.0 else Vector3.FORWARD
	speed[b] = flight_speed
	life[b] = lifetime
	turn[b] = turn_rate
	target[b] = tgt
	target_gen[b] = tgt_gen
	damage[b] = hit_damage
	hit_radius[b] = radius
	blast[b] = blast_radius
	pierce[b] = pierce_count
	last_hit[b] = -1
	src[b] = source
	sprite[b] = sprite_index
	fired += 1
	return b


## Moves every shot one tick; hits go through sim.damage_enemy().
func step(sim: Sim, dt: float) -> void:
	var swarm: EnemySwarm = sim.swarm
	for b in C.SHOT_POOL:
		if life[b] <= 0.0:
			continue
		life[b] = maxf(0.0, life[b] - dt)
		if turn[b] > 0.0:
			var t: int = target[b]
			if t < 0 or swarm.alive[t] == 0 or swarm.gen[t] != target_gen[b]:
				t = swarm.nearest(pos[b], C.SHOT_RETARGET_RANGE)
				target[b] = t
				if t >= 0:
					target_gen[b] = swarm.gen[t]
			if t >= 0:
				var want: Vector3 = (swarm.centre(t) - pos[b]).normalized()
				var ang: float = dir[b].angle_to(want)
				if ang > 0.0001:
					dir[b] = dir[b].slerp(want, minf(1.0, turn[b] * dt / ang)).normalized()
		pos[b] += dir[b] * speed[b] * dt
		var hit: int = swarm.nearest(pos[b], hit_radius[b])
		if hit < 0 or hit == last_hit[b]:
			continue
		if blast[b] > 0.0:
			sim.damage_area(swarm.centre(hit), blast[b], damage[b], src[b], pos[b] - dir[b] * 2.0)  # origin: back along its flight
		else:
			sim.damage_enemy(hit, damage[b], src[b], pos[b] - dir[b] * 2.0)  # origin: back along its flight (a shield's front blocks it)
		last_hit[b] = hit
		if pierce[b] > 0:
			pierce[b] -= 1
		else:
			life[b] = 0.0


## Frees every shot.
func clear() -> void:
	life.fill(0.0)
