## HerosFistSpell: the launch (GDD §5 "Spells: 17 shapes kept", Hero's Fist; §15.0 "The last six spells"). On a
## steady rhythm (`interval`) the necromancer's spectral fist punches the strongest enemy (most HP left) within
## `range` m, and it flies `throw` m straight away from him along the ground plane (the landing kept on
## the floor) in SpellData.FIST_FLIGHT s: for that moment the thrown body is a fixed-path projectile (its position
## set each tick along the line, lifted on a FIST_ARC m hump, so it walks and touches no one). Every other enemy body
## within `hit_radius` m of the line it covers (on_line(), self-checked) takes `damage` once; on landing the thrown
## one takes `land` × damage (the punch's whole blow lands then, so even a weak enemy is thrown, not killed on the spot). A boss or the miniboss cannot be thrown: it takes FIST_BOSS_HIT × damage instead.
## `count` punches a cast go to the strongest distinct enemies. Evolved (Doomsday) the throw is longer and the
## landing bursts: every enemy within `burst_radius` m (× Area) takes `burst` × damage. A cast waits while no enemy
## is in reach.
class_name HerosFistSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Punches, throws, enemies struck by thrown bodies, heavy hits on bosses and landing bursts this run (the autotest's spells line).
var punches: int = 0
## See punches.
var throws: int = 0
## See punches.
var struck: int = 0
## See punches.
var heavy: int = 0
## See punches.
var bursts: int = 0
## Thrown enemies: slot (in the swarm) and gen.
var thrown: PackedInt32Array = PackedInt32Array()
## See thrown.
var gen: PackedInt32Array = PackedInt32Array()
## Each throw's start and landing point on the ground plane, m.
var from: PackedVector2Array = PackedVector2Array()
## See from.
var to: PackedVector2Array = PackedVector2Array()
## Each throw's seconds in flight.
var age: PackedFloat32Array = PackedFloat32Array()
## Each throw's damage, HP (fixed at the punch).
var dmg: PackedFloat32Array = PackedFloat32Array()
## Each throw's struck enemies, as thrown * 65536 + (gen % 65536) keys.
var struck_keys: Array[PackedInt32Array] = []
## Recent landings and punches for the view: point (feet), m, and sim tick.
var trail_at: PackedVector3Array = PackedVector3Array()
## See trail_at: the start of each shown line (feet), m.
var trail_from: PackedVector3Array = PackedVector3Array()
## See trail_at.
var trail_tick: PackedInt32Array = PackedInt32Array()
## Scratch lists.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	_fly(sim, dt)
	var n: int = trail_tick.size() - 1
	while n >= 0:
		if float(sim.ticks - trail_tick[n]) * MovementData.TICK > SP.FIST_TRAIL:
			trail_at.remove_at(n)
			trail_from.remove_at(n)
			trail_tick.remove_at(n)
		n -= 1
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	var sw: EnemySwarm = sim.swarm
	var c: Vector3 = origin(sim)
	var skip: PackedInt32Array = thrown.duplicate()
	var any: bool = false
	for m in int(stats["count"]):
		var e: int = strongest(sw, c, float(stats["range"]), skip, hits)
		if e < 0:
			break
		skip.append(e)
		any = true
		punches += 1
		var d: float = hit_damage(sim)
		var feet := Vector3(sw.xs[e], sw.ys[e], sw.zs[e])
		if GhostAim.big(sw, e):  # a boss or the miniboss: a heavy hit, never thrown
			sim.damage_enemy(e, d * SP.FIST_BOSS_HIT, id, c)  # origin: the fist's centre
			heavy += 1
			if sim.fx != null:
				sim.fx.add(FxEvents.Kind.BLAST, feet + Vector3(0.0, 1.0, 0.0), 1.2, id)
			continue
		if thrown.size() >= SP.FIST_CAP:  # too many in the air: the blow lands where it stands
			sim.damage_enemy(e, d * float(stats["land"]), id, c)  # origin: the fist's centre
			continue
		var a := Vector2(feet.x, feet.z)
		var away := Vector2(feet.x - sim.motor.pos.x, feet.z - sim.motor.pos.z)
		away = away.normalized() if away.length_squared() > 0.0001 else sim.motor.facing.normalized()
		var b: Vector2 = sim.ground.clamp_floor(a + away * float(stats["throw"]), WorldData.SPAWN_FLOOR_MARGIN)
		thrown.append(e)
		gen.append(sw.gen[e])
		from.append(a)
		to.append(b)
		age.append(0.0)
		dmg.append(d)
		struck_keys.append(PackedInt32Array())
		throws += 1
	return any


## The living enemy with the most HP left whose body centre is within `reach` of body centre c (horizontally, and
## SpellData.REACH_Y in height), not in `skip`, or -1. Ties: the nearer, then the lower thrown. `near` is scratch.
static func strongest(sw: EnemySwarm, c: Vector3, reach: float, skip: PackedInt32Array, near: PackedInt32Array) -> int:
	sw.grid.query(c.x, c.z, reach, near)
	var best: int = -1
	var best_hp: float = -1.0
	var best_d: float = INF
	for i: int in near:
		if sw.alive[i] == 0 or skip.has(i):
			continue
		var p: Vector3 = sw.centre(i)
		var d: float = Vector2(p.x - c.x, p.z - c.z).length_squared()
		if d > reach * reach or absf(p.y - c.y) > SP.REACH_Y:
			continue
		if sw.hp[i] > best_hp or (sw.hp[i] == best_hp and (d < best_d or (d == best_d and i < best))):
			best = i
			best_hp = sw.hp[i]
			best_d = d
	return best


## True if an enemy body at ground point p (radius br) is within r of the segment a-b on the ground plane.
static func on_line(a: Vector2, b: Vector2, r: float, p: Vector2, br: float) -> bool:
	var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
	return q.distance_squared_to(p) <= (r + br) * (r + br)


## Where a thrown body is u (0..1) through its flight on the ground plane: the straight line from a to b.
static func flight_pos(a: Vector2, b: Vector2, u: float) -> Vector2:
	return a.lerp(b, clampf(u, 0.0, 1.0))


## Carries every thrown enemy along its line; the bodies it passes are struck once; at the end it lands.
func _fly(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = float(stats["hit_radius"])
	var n: int = thrown.size() - 1
	while n >= 0:
		var i: int = thrown[n]
		if sw.alive[i] == 0 or sw.gen[i] != gen[n]:  # killed in flight
			_end(n)
			n -= 1
			continue
		var u0: float = age[n] / SP.FIST_FLIGHT
		age[n] += dt
		var u: float = minf(1.0, age[n] / SP.FIST_FLIGHT)
		var p0: Vector2 = flight_pos(from[n], to[n], u0)
		var p: Vector2 = flight_pos(from[n], to[n], u)
		sw.xs[i] = p.x
		sw.zs[i] = p.y
		sw.ys[i] = sim.ground.height(p.x, p.y) + SP.FIST_ARC * 4.0 * u * (1.0 - u)
		sw.travel[i] += p0.distance_to(p)  # the stuck check counts the flight (it moves outside EnemySwarm.step())
		var mid: Vector2 = (p0 + p) * 0.5
		sw.grid.query(mid.x, mid.y, p0.distance_to(p) * 0.5 + r + sw.max_radius, hits)
		for j: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
			if j == i or sw.alive[j] == 0 or not on_line(p0, p, r, Vector2(sw.xs[j], sw.zs[j]), sw.radius[j]):
				continue
			var key: int = j * 65536 + (sw.gen[j] % 65536)
			if struck_keys[n].has(key):
				continue
			if struck_keys[n].size() < SP.FIST_MEMORY:
				struck_keys[n].append(key)
			sim.damage_enemy(j, dmg[n], id, Vector3(p0.x, sw.ys[i], p0.y))  # origin: the thrown body
			struck += 1
		if u >= 1.0:
			_land(sim, n)
			_end(n)
		n -= 1


## Throw n lands: the thrown enemy takes its landing hit, and (Doomsday) the landing bursts.
func _land(sim: Sim, n: int) -> void:
	var sw: EnemySwarm = sim.swarm
	var i: int = thrown[n]
	var feet := Vector3(to[n].x, sim.ground.height(to[n].x, to[n].y), to[n].y)
	sw.ys[i] = feet.y
	trail_at.append(feet)
	trail_from.append(Vector3(from[n].x, sim.ground.height(from[n].x, from[n].y), from[n].y))
	trail_tick.append(sim.ticks)
	sim.damage_enemy(i, dmg[n] * float(stats["land"]), id, trail_from[trail_from.size() - 1])  # origin: where it was thrown from
	var b: float = float(stats.get("burst", 0.0))
	var r: float = float(stats.get("burst_radius", 0.0)) * sim.stats.value(S.Stat.AREA)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, feet + Vector3(0.0, 0.5, 0.0), maxf(r, 1.0), id)
	if b <= 0.0:
		return
	bursts += 1
	sw.grid.query(feet.x, feet.z, r + sw.max_radius, hits)
	for j: int in hits.duplicate():
		if sw.alive[j] == 1 and MeteorCallSpell.in_strike(feet, r, sw.centre(j)):
			sim.damage_enemy(j, dmg[n] * b, id, feet)  # origin: the burst


## Forgets throw n.
func _end(n: int) -> void:
	thrown.remove_at(n)
	gen.remove_at(n)
	from.remove_at(n)
	to.remove_at(n)
	age.remove_at(n)
	dmg.remove_at(n)
	struck_keys.remove_at(n)


func props(sim: Sim, out: PackedVector3Array) -> void:
	for n in thrown.size():  # the fist rides behind the thrown body for the first part of the flight
		var u: float = age[n] / SP.FIST_FLIGHT
		if u < 0.5:
			var p: Vector2 = flight_pos(from[n], to[n], u * 0.8)
			out.append(Vector3(p.x, sim.ground.height(p.x, p.y) + 0.4, p.y))


func marks(sim: Sim, out: Array) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = float(stats.get("burst_radius", 0.0)) * sim.stats.value(S.Stat.AREA)
	for n in thrown.size():
		var y0: float = sim.ground.height(from[n].x, from[n].y) + 0.6
		var y1: float = sim.ground.height(to[n].x, to[n].y) + 0.6
		var i: int = thrown[n]
		out.append({"type": "beam", "at": Vector3(from[n].x, y0, from[n].y), "to": sw.centre(i), "w": float(stats["hit_radius"]) * 0.6, "k": 0.6})
		out.append({"type": "glow", "at": sw.centre(i), "r": 0.8, "k": 0.8})
		out.append({"type": "ring", "at": Vector3(to[n].x, y1, to[n].y), "r": maxf(r, 1.0), "w": 0.15, "k": 0.6})
	for n in trail_at.size():
		var k: float = 1.0 - float(sim.ticks - trail_tick[n]) * MovementData.TICK / SP.FIST_TRAIL
		out.append({"type": "beam", "at": trail_from[n] + Vector3(0.0, 0.6, 0.0), "to": trail_at[n] + Vector3(0.0, 0.6, 0.0), "w": float(stats["hit_radius"]) * 0.5, "k": 0.4 * k})


## The autotest's entry.
func report() -> String:
	return "punches=%d throws=%d struck=%d heavy=%d bursts=%d" % [punches, throws, struck, heavy, bursts]
