## WheelOfEyesSpell: the bouncer (GDD §5 "Spells: 17 shapes kept", Wheel of Eyes; §15.0 "The last six spells").
## On a steady rhythm (`interval`) a burning wheel rolls out from the necromancer's feet toward the nearest enemy
## within `range` m and runs along the ground at `speed` m/s for `life` s (× Duration), following the terrain
## (Ground.height()). Every enemy body within `hit_radius` m (× Area) of its hub takes `damage`, at most once every
## WHEEL_HIT_GAP s per wheel. Where the ground ahead turns into a wall (its grade along the wheel's heading past
## MovementData.WALL_GRADE_LO, the same line the necromancer's own wall rule draws) or the wheel reaches the rim, it
## rebounds: its heading reflects off the slope's (or the rim's) normal (bounce(), self-checked). It rebounds
## `bounces` times; the next wall burns it out. `count` wheels a cast roll out evenly round him (the first at the
## nearest enemy). Evolved (Ophanim) more wheels roll, wider and harder, and they rebound more. A cast waits while
## no enemy is in range.
class_name WheelOfEyesSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Wheels rolled, enemy hits and rebounds this run (the autotest's spells line).
var rolled: int = 0
## See rolled.
var hit_n: int = 0
## See rolled.
var rebounds: int = 0
## Wheels: feet position, m.
var at: PackedVector3Array = PackedVector3Array()
## Each wheel's heading on the ground plane (unit).
var dir: PackedVector2Array = PackedVector2Array()
## Each wheel's seconds left.
var left: PackedFloat32Array = PackedFloat32Array()
## Each wheel's rebounds left (a wall past them burns it out).
var bounces_left: PackedInt32Array = PackedInt32Array()
## Each wheel's damage, HP (fixed at the cast).
var dmg: PackedFloat32Array = PackedFloat32Array()
## Each wheel's recent hits, as slot * 65536 + (gen % 65536) keys, and the sim time of each.
var hit_key: Array[PackedInt32Array] = []
## See hit_key.
var hit_t: Array[PackedFloat32Array] = []
## Scratch list of enemy slots.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	_roll(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	if at.size() >= SP.WHEEL_CAP:
		return false
	var o: Vector3 = sim.motor.pos
	var e: int = sim.swarm.nearest(origin(sim), float(stats["range"]))
	if e < 0:
		return false
	var to := Vector2(sim.swarm.xs[e] - o.x, sim.swarm.zs[e] - o.z)
	var f: Vector2 = to.normalized() if to.length_squared() > 0.0001 else Vector2(1.0, 0.0)
	var n: int = int(stats["count"])
	var life: float = float(stats["life"]) * sim.stats.value(S.Stat.DURATION)
	for k in n:
		if at.size() >= SP.WHEEL_CAP:
			break
		at.append(Vector3(o.x, sim.ground.height(o.x, o.z), o.z))
		dir.append(f.rotated(TAU * float(k) / float(n)))
		left.append(life)
		bounces_left.append(int(stats["bounces"]))
		dmg.append(hit_damage(sim))
		hit_key.append(PackedInt32Array())
		hit_t.append(PackedFloat32Array())
		rolled += 1
	return true


## The heading a wheel at ground point q rolling along unit d takes on the ground there: reflected off the slope's
## normal if the ground's grade along d (gradient `grad` · d) is past MovementData.WALL_GRADE_LO (a wall), or off the
## rim's normal if q is beyond `rim` m from the centre and heading out (rim <= 0: no rim); else d unchanged.
static func bounce(d: Vector2, grad: Vector2, q: Vector2, rim: float) -> Vector2:
	if d.dot(grad) > MovementData.WALL_GRADE_LO:
		var n: Vector2 = grad.normalized()
		return (d - 2.0 * d.dot(n) * n).normalized()
	if rim > 0.0 and q.length() > rim and d.dot(q) > 0.0:
		var m: Vector2 = q.normalized()
		return (d - 2.0 * d.dot(m) * m).normalized()
	return d


## Rolls every wheel on: rebounds off walls and the rim, follows the ground, hits what it rolls through.
func _roll(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = float(stats["hit_radius"]) * sim.stats.value(S.Stat.AREA)
	var rim: float = sim.ground.rim_start - WorldData.SPAWN_FLOOR_MARGIN
	var n: int = at.size() - 1
	while n >= 0:
		left[n] -= dt
		var q := Vector2(at[n].x, at[n].z)
		var probe: Vector2 = q + dir[n] * SP.WHEEL_PROBE
		var nd: Vector2 = bounce(dir[n], sim.ground.gradient(probe.x, probe.y), probe, rim)
		var burnt: bool = left[n] <= 0.0
		if nd != dir[n]:
			bounces_left[n] -= 1
			if bounces_left[n] < 0:
				burnt = true
			else:
				rebounds += 1
				dir[n] = nd
		if burnt:
			if sim.fx != null:
				sim.fx.add(FxEvents.Kind.BLAST, at[n] + Vector3(0.0, SP.WHEEL_HEIGHT, 0.0), r, id)
			_remove(n)
			n -= 1
			continue
		q += dir[n] * float(stats["speed"]) * dt
		at[n] = Vector3(q.x, sim.ground.height(q.x, q.y), q.y)
		var hub: Vector3 = at[n] + Vector3(0.0, SP.WHEEL_HEIGHT, 0.0)
		BoneHounds.bite_targets(sw, hub, r, hits)
		for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
			if sw.alive[i] == 0:
				continue
			var key: int = i * 65536 + (sw.gen[i] % 65536)
			var m: int = hit_key[n].find(key)
			if m >= 0 and sim.t - hit_t[n][m] < SP.WHEEL_HIT_GAP:
				continue
			if m >= 0:
				hit_t[n][m] = sim.t
			elif hit_key[n].size() < SP.WHEEL_MEMORY:
				hit_key[n].append(key)
				hit_t[n].append(sim.t)
			else:
				hit_key[n][0] = key  # memory full: forget the oldest
				hit_t[n][0] = sim.t
			sim.damage_enemy(i, dmg[n], id, hub)  # origin: the wheel
			hit_n += 1
		n -= 1


## Forgets wheel n.
func _remove(n: int) -> void:
	at.remove_at(n)
	dir.remove_at(n)
	left.remove_at(n)
	bounces_left.remove_at(n)
	dmg.remove_at(n)
	hit_key.remove_at(n)
	hit_t.remove_at(n)


func props(_sim: Sim, out: PackedVector3Array) -> void:
	for c: Vector3 in at:
		out.append(c)


func marks(sim: Sim, out: Array) -> void:
	var r: float = float(stats["hit_radius"]) * sim.stats.value(S.Stat.AREA)
	for n in at.size():
		var hub: Vector3 = at[n] + Vector3(0.0, SP.WHEEL_HEIGHT, 0.0)
		out.append({"type": "glow", "at": hub, "r": r * 0.9, "k": 0.55})
		var back := Vector3(-dir[n].x, 0.0, -dir[n].y)
		for j in 3:  # a fading track of fire behind it
			out.append({"type": "glow", "at": at[n] + back * (0.7 * float(j + 1)) + Vector3(0.0, 0.3, 0.0), "r": 0.45 - 0.1 * float(j), "k": 0.5 - 0.13 * float(j)})


## The autotest's entry.
func report() -> String:
	return "wheels=%d hits=%d rebounds=%d" % [rolled, hit_n, rebounds]
