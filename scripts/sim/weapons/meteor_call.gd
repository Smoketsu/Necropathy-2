## MeteorCallSpell: the sky strike (GDD §5 "A telegraphed meteor falls on the densest pack"). Each
## cast picks the densest pack within `range` (PackFinder), leads it a little toward the necromancer
## (enemies always advance on him: SpellData.METEOR_LEAD × the pack's walk speed × the warning) and
## marks a circle of `radius` m (× Area) on the ground there. `warn` s later a meteor lands: every
## enemy whose body centre is within the circle (in_strike(), self-checked) takes `damage` once. The
## meteor is seen falling for the last METEOR_FALL_TIME s (a cosmetic shot that never hits) and
## lands as a blast. `count` meteors a cast go to different packs. Evolved (Extinction Event) each
## meteor brings a ring of `cluster` smaller strikes around it (`cluster_spread` m out, landing one
## after another). A cast waits while no enemy is in range.
class_name MeteorCallSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Meteors called this run and meteors that hit something (the autotest's spells line).
var called: int = 0
## See called.
var landed_hits: int = 0
## Enemies struck by meteors this run.
var struck: int = 0
## Waiting strikes: centre on the ground, m.
var at: PackedVector3Array = PackedVector3Array()
## Each waiting strike's seconds left to impact.
var left: PackedFloat32Array = PackedFloat32Array()
## Each waiting strike's whole warning, s (the view fills the circle as it nears).
var warn_of: PackedFloat32Array = PackedFloat32Array()
## Each waiting strike's radius, m.
var rad: PackedFloat32Array = PackedFloat32Array()
## Each waiting strike's damage, HP (fixed when called).
var dmg: PackedFloat32Array = PackedFloat32Array()
## Each waiting strike has shown its falling meteor (1) or not yet (0).
var fell: PackedByteArray = PackedByteArray()
## Scratch lists for the pack search.
var scratch: PackedInt32Array = PackedInt32Array()
## See scratch.
var scratch2: PackedInt32Array = PackedInt32Array()
## Scratch list of the impact's enemy slots.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	var n: int = 0
	while n < at.size():
		left[n] -= dt
		if fell[n] == 0 and left[n] <= SP.METEOR_FALL_TIME:
			fell[n] = 1
			var spr: int = sim.shots.sprite_id(row["sprite"])
			var top: Vector3 = at[n] + Vector3(0.0, SP.METEOR_FALL_HEIGHT, 0.0)
			sim.shots.fire(id, spr, top, Vector3.DOWN, SP.METEOR_FALL_HEIGHT / SP.METEOR_FALL_TIME, maxf(0.01, left[n]), 0.0, 0.0)
		if left[n] <= 0.0:
			_impact(sim, n)
			at.remove_at(n)
			left.remove_at(n)
			warn_of.remove_at(n)
			rad.remove_at(n)
			dmg.remove_at(n)
			fell.remove_at(n)
			continue
		n += 1
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	if at.size() >= SP.METEOR_CAP:
		return false
	var from: Vector3 = sim.motor.pos
	var r: float = float(stats["radius"]) * sim.stats.value(S.Stat.AREA)
	var warn: float = float(stats["warn"])
	var taken := PackedVector3Array()
	var cluster: int = int(stats.get("cluster", 0))
	for m in int(stats["count"]):
		var e: int = PackFinder.densest(sim.swarm, from, float(stats["range"]), r, taken, r * 1.5, scratch, scratch2)
		if e < 0:
			break
		var p := Vector3(sim.swarm.xs[e], 0.0, sim.swarm.zs[e])
		var to := Vector2(from.x - p.x, from.z - p.z)
		var lead: float = minf(to.length() * 0.5, sim.swarm.speed[e] * warn * SP.METEOR_LEAD)
		if to.length_squared() > 0.0001:
			to = to.normalized() * lead
			p += Vector3(to.x, 0.0, to.y)
		p.y = sim.ground.height(p.x, p.z)
		taken.append(p)
		_add(p, warn, r, hit_damage(sim))
		for j in mini(cluster, SP.METEOR_CAP):  # Extinction Event: a ring of smaller strikes, landing in turn
			var a: float = TAU * float(j) / float(maxi(1, cluster)) + float(called) * 0.7
			var q: Vector3 = p + Vector3(cos(a), 0.0, sin(a)) * float(stats["cluster_spread"])
			q.y = sim.ground.height(q.x, q.z)
			_add(q, warn + SP.METEOR_CLUSTER_STAGGER * float(j + 1), r * float(stats["cluster_radius"]), hit_damage(sim) * float(stats["cluster_damage"]))
	return not taken.is_empty()


## Queues one strike (dropped past METEOR_CAP).
func _add(p: Vector3, warn: float, r: float, d: float) -> void:
	if at.size() >= SP.METEOR_CAP:
		return
	called += 1
	at.append(p)
	left.append(warn)
	warn_of.append(warn)
	rad.append(r)
	dmg.append(d)
	fell.append(0)


## Strike n lands: a blast, and every enemy inside its circle takes its damage.
func _impact(sim: Sim, n: int) -> void:
	var c: Vector3 = at[n]
	var r: float = rad[n]
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, c + Vector3(0.0, 0.6, 0.0), r, id)
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(c.x, c.z, r + sw.max_radius, hits)
	var any: bool = false
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 1 and in_strike(c, r, sw.centre(i)):
			sim.damage_enemy(i, dmg[n], id)  # no origin: it falls from above
			struck += 1
			any = true
	if any:
		landed_hits += 1


## True if body centre p is inside a strike of radius r centred on ground point c: within r
## horizontally and no more than SpellData.REACH_Y above the ground there (a high hop clears it).
static func in_strike(c: Vector3, r: float, p: Vector3) -> bool:
	if p.y - c.y > SP.REACH_Y + MovementData.BODY_CENTRE:
		return false
	return Vector2(p.x - c.x, p.z - c.z).length_squared() <= r * r


func marks(_sim: Sim, out: Array) -> void:
	for n in at.size():
		var u: float = clampf(1.0 - left[n] / maxf(0.01, warn_of[n]), 0.0, 1.0)
		out.append({"type": "ring", "at": at[n], "r": rad[n], "w": 0.12, "k": 0.5 + 0.5 * u})  # the circle: brighter as it nears
		out.append({"type": "ring", "at": at[n], "r": rad[n] * u, "w": 0.3, "k": 0.35})  # the inner ring grows to fill it at impact
		out.append({"type": "disc", "at": at[n], "r": rad[n] * 0.9, "k": 0.15 + 0.25 * u})


## The autotest's entry.
func report() -> String:
	return "meteors=%d landed_on_enemies=%d struck=%d" % [called, landed_hits, struck]
