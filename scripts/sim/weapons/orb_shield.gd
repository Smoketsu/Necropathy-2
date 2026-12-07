## OrbShieldSpell: the orbit (GDD §5 "Orbs circle you, hit on contact and catch shots").
## `orbs` orbs ride one ring of `radius` m (× Area), `height` m above the necromancer's feet,
## evenly spaced and turning at `spin` rad/s; it never casts and never waits. Every tick
## each orb hits every enemy whose body it touches (OrbShieldSpell.touches(): ground-plane
## distance within `hit_radius` (× Area) + the body's radius, and the body centre within `reach_y` m
## of the orb's height) through Sim.damage_enemy(); one enemy is hit again only after
## `interval` s (÷ Attack Speed), however many orbs pass it. An orb that touches an enemy
## bolt (HostileShots) catches it: the bolt is gone and does no harm. Evolved (Eclipse Ward)
## a caught bolt also bursts for `catch_burst` × the orb's damage within `catch_radius` m.
## The orbs are sim state (one phase angle), so they are deterministic; the view draws them
## through bodies() around the necromancer's drawn position.
class_name OrbShieldSpell
extends Spell

const C := preload("res://scripts/data/combat_data.gd")
const HD := preload("res://scripts/data/hostile_data.gd")

## Angle of the first orb on the ring, rad (0..TAU; the others follow at TAU / orbs).
var phase: float = 0.0
## Sim time at which each enemy slot may be hit by the orbs again, s (index = swarm slot).
var next_hit: PackedFloat32Array = PackedFloat32Array()
## Each slot's EnemySwarm.gen when next_hit was set (a changed gen = a new enemy, hit at once).
var hit_gen: PackedInt32Array = PackedInt32Array()
## Enemy bolts the orbs caught this run (the autotest's orb line).
var caught: int = 0
## Scratch list of enemy slots near an orb.
var near: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	next_hit.resize(C.ALIVE_CAP)
	hit_gen.resize(C.ALIVE_CAP)


func step(sim: Sim, dt: float) -> void:
	phase = fmod(phase + float(stats["spin"]) * dt, TAU)
	var n: int = int(stats["orbs"])
	var r: float = _radius(sim)
	var hr: float = float(stats["hit_radius"]) * sim.stats.value(S.Stat.AREA)
	var ry: float = float(stats["reach_y"])
	var c: Vector3 = sim.motor.pos + Vector3(0.0, float(stats["height"]), 0.0)
	var dmg: float = hit_damage(sim)
	var gap: float = attack_interval(sim)
	var sw: EnemySwarm = sim.swarm
	for j in n:
		var o: Vector3 = orb_pos(c, r, phase, j, n)
		sw.grid.query(o.x, o.z, hr + sw.max_radius, near)
		for i: int in near.duplicate():  # damage_enemy() may reuse the grid's scratch list
			if sw.alive[i] == 0 or not touches(o, sw.centre(i), sw.radius[i], hr, ry):
				continue
			if hit_gen[i] == sw.gen[i] and sim.t < next_hit[i]:
				continue
			hit_gen[i] = sw.gen[i]
			next_hit[i] = sim.t + gap
			sim.damage_enemy(i, dmg, id, o)  # origin: the orb
		_catch(sim, o, hr, dmg)


## Catches every enemy bolt touching the orb at o (and, evolved, bursts it).
func _catch(sim: Sim, o: Vector3, hr: float, dmg: float) -> void:
	var hs: HostileShots = sim.hostile_shots
	for b in HD.SHOT_POOL:
		if hs.life[b] <= 0.0:
			continue
		var reach: float = hr + hs.radius[b]
		if hs.pos[b].distance_squared_to(o) > reach * reach:
			continue
		hs.life[b] = 0.0
		caught += 1
		if sim.fx != null:
			sim.fx.add(FxEvents.Kind.HIT, hs.pos[b], 0.0, id)
		var burst: float = float(stats.get("catch_burst", 0.0))
		if burst > 0.0:
			var br: float = float(stats["catch_radius"]) * sim.stats.value(S.Stat.AREA)
			if sim.fx != null:
				sim.fx.add(FxEvents.Kind.BLAST, hs.pos[b], br, id)
			sim.damage_area(hs.pos[b], br, dmg * burst, id, hs.pos[b])  # origin: the caught shot


func bodies(sim: Sim, out: PackedVector3Array) -> void:
	var n: int = int(stats["orbs"])
	var lift := Vector3(0.0, float(stats["height"]), 0.0)
	for j in n:
		out.append(orb_pos(lift, _radius(sim), phase, j, n))


## Orbit radius right now: `radius` × the Area stat, m.
func _radius(sim: Sim) -> float:
	return float(stats["radius"]) * sim.stats.value(S.Stat.AREA)


## Where orb j of n is on a flat ring of radius r around c with the first orb at angle `ph`, m.
static func orb_pos(c: Vector3, r: float, ph: float, j: int, n: int) -> Vector3:
	var a: float = ph + TAU * float(j) / float(maxi(1, n))
	return c + Vector3(cos(a) * r, 0.0, sin(a) * r)


## True if an orb at o touches a body centred at p of radius body_r: on the ground plane
## within hit_r + body_r, and the body centre within reach_y of the orb's height.
static func touches(o: Vector3, p: Vector3, body_r: float, hit_r: float, reach_y: float) -> bool:
	if absf(p.y - o.y) > reach_y:
		return false
	var reach: float = hit_r + body_r
	return Vector2(p.x - o.x, p.z - o.z).length_squared() <= reach * reach
