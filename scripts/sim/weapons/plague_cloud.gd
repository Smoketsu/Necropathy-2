## PlagueCloudSpell: the lingering cloud (GDD §5 "Settles on packed enemies and rots them"). Each
## cast a cloud of `radius` m (× Area) settles on the densest pack within `range` (PackFinder) and
## stays `cloud_time` s (× Duration); every CLOUD_TICK s it hits every enemy whose body centre is
## inside (in_cloud(), self-checked) for `damage`. At most `clouds` are alive (never past CLOUD_CAP);
## a new one replaces the oldest. Evolved (Pestilence) an enemy the cloud touches starts to rot: every
## ROT_TICK s it takes `rot` × damage, and the rot passes to the nearest enemy within `spread` m that
## is not rotting yet, so it runs through a pack enemy to enemy (at most ROT_CAP rotting; a rot lasts
## `rot_time` s, refreshed while it stands in a cloud). A cast waits while no enemy is in range.
class_name PlagueCloudSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Clouds made this run and enemy-ticks of cloud damage dealt (the autotest's spells line).
var made: int = 0
## See made.
var ticks_hit: int = 0
## Enemies that caught the rot this run, and rot passed on from enemy to enemy.
var rotted: int = 0
## See rotted.
var spread_n: int = 0
## Clouds: centre on the ground, m.
var at: PackedVector3Array = PackedVector3Array()
## Each cloud's radius, m.
var rad: PackedFloat32Array = PackedFloat32Array()
## Each cloud's seconds left and whole life, s.
var left: PackedFloat32Array = PackedFloat32Array()
## See left.
var life: PackedFloat32Array = PackedFloat32Array()
## Seconds until the clouds' next tick.
var clock: float = 0.0
## Rotting enemies (Pestilence): slot, gen, seconds of rot left.
var rot_slot: PackedInt32Array = PackedInt32Array()
## See rot_slot.
var rot_gen: PackedInt32Array = PackedInt32Array()
## See rot_slot.
var rot_left: PackedFloat32Array = PackedFloat32Array()
## Seconds until the next rot tick.
var rot_clock: float = 0.0
## Scratch lists.
var scratch: PackedInt32Array = PackedInt32Array()
## See scratch.
var scratch2: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	_clouds(sim, dt)
	_rot(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	var r: float = float(stats["radius"]) * sim.stats.value(S.Stat.AREA)
	var e: int = PackFinder.densest(sim.swarm, sim.motor.pos, float(stats["range"]), r, PackedVector3Array(), 0.0, scratch, scratch2)
	if e < 0:
		return false
	var p := Vector3(sim.swarm.xs[e], 0.0, sim.swarm.zs[e])
	p.y = sim.ground.height(p.x, p.z)
	while at.size() >= mini(int(stats["clouds"]), SP.CLOUD_CAP):
		_drop(0)
	var t: float = float(stats["cloud_time"]) * sim.stats.value(S.Stat.DURATION)
	at.append(p)
	rad.append(r)
	left.append(t)
	life.append(t)
	made += 1
	return true


## Forgets cloud n.
func _drop(n: int) -> void:
	at.remove_at(n)
	rad.remove_at(n)
	left.remove_at(n)
	life.remove_at(n)


## Ages the clouds; on each CLOUD_TICK every cloud hits the enemies inside it (and, evolved, starts their rot).
func _clouds(sim: Sim, dt: float) -> void:
	if at.is_empty():
		clock = 0.0
		return
	clock -= dt
	var tick: bool = clock <= 0.0
	if tick:
		clock += SP.CLOUD_TICK
	var dmg: float = hit_damage(sim)
	var rots: bool = float(stats.get("rot", 0.0)) > 0.0
	var sw: EnemySwarm = sim.swarm
	var n: int = at.size() - 1
	while n >= 0:
		left[n] -= dt
		if left[n] <= 0.0:
			_drop(n)
		elif tick:
			var c: Vector3 = at[n]
			sw.grid.query(c.x, c.z, rad[n] + sw.max_radius, scratch)
			for i: int in scratch.duplicate():  # damage_enemy() may reuse the grid's scratch list
				if sw.alive[i] == 0 or not in_cloud(c, rad[n], sw.centre(i)):
					continue
				sim.damage_enemy(i, dmg, id)  # no origin: a cloud tick has no direction
				ticks_hit += 1
				if rots and sw.alive[i] == 1:
					_infect(sim, i)
		n -= 1


## Starts (or refreshes) the rot on slot i (Pestilence; nothing past ROT_CAP).
func _infect(sim: Sim, i: int) -> bool:
	var n: int = rot_slot.find(i)
	var t: float = float(stats["rot_time"]) * sim.stats.value(S.Stat.DURATION)
	if n >= 0 and rot_gen[n] == sim.swarm.gen[i]:
		rot_left[n] = t
		return false
	if n >= 0:  # a stale entry (the slot died and was reused): take it over in place, so no index shifts mid-loop
		rot_gen[n] = sim.swarm.gen[i]
		rot_left[n] = t
		rotted += 1
		return true
	if rot_slot.size() >= SP.ROT_CAP:
		return false
	rot_slot.append(i)
	rot_gen.append(sim.swarm.gen[i])
	rot_left.append(t)
	rotted += 1
	return true


## Ages the rot; on each ROT_TICK every rotting enemy takes its rot and passes it to one neighbour.
func _rot(sim: Sim, dt: float) -> void:
	if rot_slot.is_empty():
		rot_clock = 0.0
		return
	rot_clock -= dt
	var tick: bool = rot_clock <= 0.0
	if tick:
		rot_clock += SP.ROT_TICK
	var sw: EnemySwarm = sim.swarm
	var dmg: float = hit_damage(sim) * float(stats.get("rot", 0.0))
	var reach: float = float(stats.get("spread", 0.0))
	var n: int = rot_slot.size() - 1
	while n >= 0:
		var i: int = rot_slot[n]
		rot_left[n] -= dt
		if sw.alive[i] == 0 or sw.gen[i] != rot_gen[n] or rot_left[n] <= 0.0:
			rot_slot.remove_at(n)
			rot_gen.remove_at(n)
			rot_left.remove_at(n)
		elif tick:
			var from: Vector3 = sw.centre(i)
			var next: int = sw.nearest(from, reach, _rotting(sim))
			sim.damage_enemy(i, dmg, id)  # no origin: rot is damage over time
			if next >= 0 and _infect(sim, next):
				spread_n += 1
		n -= 1


## The living rotting slots (to skip when passing the rot on).
func _rotting(sim: Sim) -> PackedInt32Array:
	var out := PackedInt32Array()
	for n in rot_slot.size():
		if sim.swarm.gen[rot_slot[n]] == rot_gen[n]:
			out.append(rot_slot[n])
	return out


## True if body centre p is inside a cloud of radius r on ground point c: within r horizontally and
## no more than SpellData.REACH_Y above the ground there.
static func in_cloud(c: Vector3, r: float, p: Vector3) -> bool:
	return MeteorCallSpell.in_strike(c, r, p)


func marks(sim: Sim, out: Array) -> void:
	for n in at.size():
		var u: float = 1.0 - left[n] / maxf(0.01, life[n])
		var k: float = minf(1.0, u * 6.0) * minf(1.0, left[n] / 0.6)  # swells in, fades out
		var r: float = rad[n]
		out.append({"type": "disc", "at": at[n], "r": r * 1.05, "k": 0.8 * k})
		out.append({"type": "ring", "at": at[n], "r": r, "w": 0.1, "k": 0.5 * k})
		for j in 4:  # slow puffs drifting round the cloud: it reads as a cloud, not a decal
			var a: float = TAU * float(j) / 4.0 + float(sim.ticks) * MovementData.TICK * 0.6 + float(n)
			var p: Vector3 = at[n] + Vector3(cos(a) * r * 0.55, 0.7 + 0.2 * sin(a * 2.0), sin(a) * r * 0.55)
			out.append({"type": "glow", "at": p, "r": r * 0.45, "k": 0.45 * k})
	var sw: EnemySwarm = sim.swarm
	for n in rot_slot.size():  # Pestilence: a sick glow on each rotting enemy
		var i: int = rot_slot[n]
		if sw.alive[i] == 1 and sw.gen[i] == rot_gen[n]:
			out.append({"type": "glow", "at": sw.centre(i) + Vector3(0.0, 0.6, 0.0), "r": 0.5, "k": 0.7})


## The autotest's entry.
func report() -> String:
	return "clouds=%d enemy_ticks=%d rotted=%d spread=%d" % [made, ticks_hit, rotted, spread_n]
