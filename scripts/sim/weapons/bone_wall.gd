## BoneWallSpell: the wall (GDD §5 "Spells: 17 shapes kept", Bone Wall; §15.0 "The last six spells"). On a
## steady rhythm (`interval`) a short line of bone spikes, `length` m long (× Area), rises across the path of the
## densest pack within `range` m (PackFinder): SpellData.WALL_LEAD m in front of it toward the necromancer, square to
## the way it walks. It stands `wall_time` s (× Duration). An enemy body that reaches it (touches(), self-checked) is
## held: slowed by WALL_HOLD of its walk speed (SlowList) for `hold_time` s (× Duration, never past WALL_HOLD_CAP), a
## boss or the miniboss only slowed by WALL_BOSS_SLOW; then it cannot be held again for WALL_GRACE s and walks on
## through (enemies always advance). Every WALL_TICK s each enemy touching a wall is torn for `damage`. At most `walls`
## stand (never past WALL_CAP; a new one replaces the oldest). Evolved (Charnel Bastion) the wall is longer, holds a
## moment longer and tears harder, and when it falls it bursts: every enemy within `burst_radius` m of the line takes
## `burst` × damage. A held enemy stands on purpose, so the stuck check does not judge it while held. A cast waits
## while no enemy is in range.
class_name BoneWallSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")
const C := preload("res://scripts/data/combat_data.gd")

## Walls raised, holds, tears (enemy-ticks) and falls that burst this run (the autotest's spells line).
var raised: int = 0
## See raised.
var held_n: int = 0
## See raised.
var tears: int = 0
## See raised.
var falls: int = 0
## Walls: centre (feet), m.
var at: PackedVector3Array = PackedVector3Array()
## Each wall's direction along its length on the ground plane (unit).
var along: PackedVector2Array = PackedVector2Array()
## Each wall's half-length, m.
var half: PackedFloat32Array = PackedFloat32Array()
## Each wall's seconds left and whole life, s.
var left: PackedFloat32Array = PackedFloat32Array()
## See left.
var life: PackedFloat32Array = PackedFloat32Array()
## The holds (a near-stop through the slow list, given back when it ends).
var holds: SlowList = SlowList.new()
## Sim time until which each enemy slot cannot be held again (its hold plus WALL_GRACE), s (index = slot).
var immune_until: PackedFloat32Array = PackedFloat32Array()
## The slot's EnemySwarm.gen when immune_until was set (a changed gen = a new enemy, not immune).
var immune_gen: PackedInt32Array = PackedInt32Array()
## Seconds until the walls' next tear.
var clock: float = 0.0
## Scratch lists.
var hits: PackedInt32Array = PackedInt32Array()
## See hits.
var scratch: PackedInt32Array = PackedInt32Array()
## See hits.
var scratch2: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	if immune_until.size() != C.ALIVE_CAP:
		immune_until.resize(C.ALIVE_CAP)
		immune_gen.resize(C.ALIVE_CAP)
		immune_gen.fill(-1)
	holds.step(sim, dt)
	_walls(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	var o: Vector3 = sim.motor.pos
	var len_half: float = float(stats["length"]) * sim.stats.value(S.Stat.AREA) * 0.5
	var e: int = PackFinder.densest(sim.swarm, o, float(stats["range"]), len_half, PackedVector3Array(), 0.0, scratch, scratch2)
	if e < 0:
		return false
	var p := Vector2(sim.swarm.xs[e], sim.swarm.zs[e])
	var to: Vector2 = Vector2(o.x, o.z) - p
	var d: float = to.length()
	var f: Vector2 = to / d if d > 0.0001 else Vector2(1.0, 0.0)
	p += f * minf(SP.WALL_LEAD, d * 0.5)
	p = sim.ground.clamp_floor(p, WorldData.SPAWN_FLOOR_MARGIN)
	while at.size() >= mini(int(stats["walls"]), SP.WALL_CAP):
		_fall(sim, 0)
	var t: float = float(stats["wall_time"]) * sim.stats.value(S.Stat.DURATION)
	at.append(Vector3(p.x, sim.ground.height(p.x, p.y), p.y))
	along.append(f.orthogonal())
	half.append(len_half)
	left.append(t)
	life.append(t)
	raised += 1
	return true


## True if an enemy body (centre p, radius br) touches a wall centred on feet point c along unit a, `h` m either
## side of c: within SpellData.WALL_THICK + br of the spike line horizontally, and not high above the ground there.
static func touches(c: Vector3, a: Vector2, h: float, p: Vector3, br: float, thick: float = SP.WALL_THICK) -> bool:
	if p.y - c.y > SP.REACH_Y + MovementData.BODY_CENTRE:
		return false
	var v := Vector2(p.x - c.x, p.z - c.z)
	var s: float = clampf(v.dot(a), -h, h)
	return v.distance_squared_to(a * s) <= (thick + br) * (thick + br)


## Ages the walls; every enemy touching one is held (once per grace) and, on each WALL_TICK, torn.
func _walls(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	for n in holds.slot.size():  # held on purpose (as Vael's stands): the stuck check does not judge this window
		var i: int = holds.slot[n]
		if sw.alive[i] == 1 and sw.gen[i] == holds.gen[n] and not GhostAim.big(sw, i):
			sw.travel[i] = INF
	if at.is_empty():
		clock = 0.0
		return
	clock -= dt
	var tick: bool = clock <= 0.0
	if tick:
		clock += SP.WALL_TICK
	var dmg: float = hit_damage(sim)
	var hold: float = minf(float(stats["hold_time"]) * sim.stats.value(S.Stat.DURATION), SP.WALL_HOLD_CAP)
	var n: int = at.size() - 1
	while n >= 0:
		left[n] -= dt
		if left[n] <= 0.0:
			_fall(sim, n)
			n -= 1
			continue
		var c: Vector3 = at[n]
		sw.grid.query(c.x, c.z, half[n] + SP.WALL_THICK + sw.max_radius, hits)
		for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
			if sw.alive[i] == 0 or not touches(c, along[n], half[n], sw.centre(i), sw.radius[i]):
				continue
			if immune_gen[i] != sw.gen[i] or sim.t >= immune_until[i]:
				immune_until[i] = sim.t + hold + SP.WALL_GRACE
				immune_gen[i] = sw.gen[i]
				holds.slow(sim, i, GhostAim.slow_share(sw, i, SP.WALL_HOLD, SP.WALL_BOSS_SLOW), hold)
				held_n += 1
			if tick:
				sim.damage_enemy(i, dmg, id, c)  # origin: the wall
				tears += 1
		n -= 1


## Wall n falls (its time is up, or a new one replaced it); evolved, it bursts along its line.
func _fall(sim: Sim, n: int) -> void:
	var b: float = float(stats.get("burst", 0.0))
	if b > 0.0:
		falls += 1
		var c: Vector3 = at[n]
		var br: float = float(stats["burst_radius"]) * sim.stats.value(S.Stat.AREA)
		if sim.fx != null:
			for s in [-1.0, 0.0, 1.0]:
				var q: Vector2 = Vector2(c.x, c.z) + along[n] * half[n] * float(s)
				sim.fx.add(FxEvents.Kind.BLAST, Vector3(q.x, sim.ground.height(q.x, q.y) + 0.5, q.y), br, id)
		var sw: EnemySwarm = sim.swarm
		sw.grid.query(c.x, c.z, half[n] + br + sw.max_radius, hits)
		var dmg: float = hit_damage(sim) * b
		for i: int in hits.duplicate():
			if sw.alive[i] == 1 and touches(c, along[n], half[n], sw.centre(i), sw.radius[i], br):
				sim.damage_enemy(i, dmg, id, c)  # origin: the falling wall
	at.remove_at(n)
	along.remove_at(n)
	half.remove_at(n)
	left.remove_at(n)
	life.remove_at(n)


func props(sim: Sim, out: PackedVector3Array) -> void:
	for n in at.size():
		var u: float = clampf((life[n] - left[n]) / SP.WALL_RISE, 0.0, 1.0)  # the spikes rise out of the ground
		var sink: float = (1.0 - u) * 1.0
		var steps: int = maxi(1, int(half[n] * 2.0 / SP.WALL_SPIKE_GAP))
		for j in steps + 1:
			var q: Vector2 = Vector2(at[n].x, at[n].z) + along[n] * (-half[n] + 2.0 * half[n] * float(j) / float(steps))
			out.append(Vector3(q.x, sim.ground.height(q.x, q.y) - sink, q.y))


func marks(sim: Sim, out: Array) -> void:
	for n in at.size():
		var k: float = minf(1.0, left[n] / 0.4)
		var a: Vector2 = along[n] * half[n]
		var c: Vector3 = at[n]
		var y: float = c.y + 0.2
		out.append({"type": "beam", "at": Vector3(c.x - a.x, y, c.z - a.y), "to": Vector3(c.x + a.x, y, c.z + a.y), "w": SP.WALL_THICK, "k": 0.4 * k})
	var sw: EnemySwarm = sim.swarm
	for n in holds.slot.size():  # a pale grip on every held enemy
		var i: int = holds.slot[n]
		if sw.alive[i] == 1 and sw.gen[i] == holds.gen[n]:
			out.append({"type": "glow", "at": sw.centre(i), "r": 0.45, "k": 0.5})


## The autotest's entry.
func report() -> String:
	return "walls=%d holds=%d tears=%d bursts=%d holding_now=%d" % [raised, held_n, tears, falls, holds.slot.size()]
