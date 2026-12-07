## UndertowSpell: the pushing wave (GDD §5 "Spells: 17 shapes kept", Undertow; §15.0 "The last six spells").
## On a steady rhythm (`interval`) a wave rolls out from the necromancer's feet along the ground, ahead of him
## (the way he last moved; if no enemy is in that lane, toward the densest pack within `range`). Its front, `width`
## m either side (× Area), runs out `range` m at `speed` m/s; every enemy whose body the front passes (in_lane(),
## self-checked) takes `damage` once and is shoved back `push` m along the wave over SpellData.WAVE_SHOVE_TIME s
## through EnemySwarm.knock(), the one knockback path (kept on the floor; a boss or the miniboss resists and is only
## hit). `count` waves a cast fan out WAVE_FAN apart. Evolved (Maelstrom) each wave ends in a vortex of
## `vortex_radius` m (× Area) for `vortex_time` s (× Duration): every enemy inside is pulled toward its eye at
## `pull` m/s and held there (bosses resist), taking `vortex_damage` × damage every VORTEX_TICK s. A cast waits
## while no enemy is in reach.
class_name UndertowSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Waves rolled, enemies shoved and shoves a boss resisted this run (the autotest's spells line).
var rolled: int = 0
## See rolled.
var shoved: int = 0
## See rolled.
var resisted: int = 0
## Vortices opened and enemy-ticks of vortex damage this run (Maelstrom).
var vortices: int = 0
## See vortices.
var swirled: int = 0
## Waves: start (feet), m.
var w_from: PackedVector3Array = PackedVector3Array()
## Each wave's direction on the ground plane (unit).
var w_dir: PackedVector2Array = PackedVector2Array()
## Each wave's front, m from its start.
var w_front: PackedFloat32Array = PackedFloat32Array()
## Each wave's half-width, m (fixed at the cast).
var w_half: PackedFloat32Array = PackedFloat32Array()
## Each wave's damage, HP (fixed at the cast).
var w_dmg: PackedFloat32Array = PackedFloat32Array()
## Each wave's struck enemies, as slot * 65536 + (gen % 65536) keys (a wave never hits one twice).
var w_hit: Array[PackedInt32Array] = []
## Vortices: eye on the ground, m.
var v_at: PackedVector3Array = PackedVector3Array()
## Each vortex's seconds left and whole life, s.
var v_left: PackedFloat32Array = PackedFloat32Array()
## See v_left.
var v_life: PackedFloat32Array = PackedFloat32Array()
## Seconds until the vortices' next damage tick.
var v_clock: float = 0.0
## Scratch lists.
var hits: PackedInt32Array = PackedInt32Array()
## See hits.
var scratch: PackedInt32Array = PackedInt32Array()
## See hits.
var scratch2: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	_roll(sim, dt)
	_swirl(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	if w_from.size() >= SP.WAVE_CAP:
		return false
	var o: Vector3 = sim.motor.pos
	var reach: float = float(stats["range"])
	var half: float = float(stats["wave_width"]) * sim.stats.value(S.Stat.AREA)
	var f: Vector2 = sim.motor.facing
	if f.length_squared() < 0.0001:
		f = Vector2(1.0, 0.0)
	f = f.normalized()
	if not _any_in_lane(sim, o, f, reach, half):
		var e: int = PackFinder.densest(sim.swarm, o, reach, half * 1.5, PackedVector3Array(), 0.0, scratch, scratch2)
		if e < 0:
			return false
		var to := Vector2(sim.swarm.xs[e] - o.x, sim.swarm.zs[e] - o.z)
		if to.length_squared() < 0.0001:
			return false
		f = to.normalized()
	var n: int = int(stats["count"])
	for k in n:
		if w_from.size() >= SP.WAVE_CAP:
			break
		var a: float = (float(k) - float(n - 1) * 0.5) * SP.WAVE_FAN
		w_from.append(o)
		w_dir.append(f.rotated(a))
		w_front.append(0.0)
		w_half.append(half)
		w_dmg.append(hit_damage(sim))
		w_hit.append(PackedInt32Array())
		rolled += 1
	return true


## True if any enemy body is in the lane ahead of feet point o along d, out to `reach` m, `half` m either side.
func _any_in_lane(sim: Sim, o: Vector3, d: Vector2, reach: float, half: float) -> bool:
	var sw: EnemySwarm = sim.swarm
	var mid: Vector2 = Vector2(o.x, o.z) + d * reach * 0.5
	sw.grid.query(mid.x, mid.y, reach * 0.5 + half + sw.max_radius, hits)
	for i: int in hits:
		if sw.alive[i] == 1 and in_lane(Vector2(o.x, o.z), d, 0.0, reach, half, Vector2(sw.xs[i], sw.zs[i]), sw.radius[i]):
			return true
	return false


## True if an enemy body at ground point p (radius br) is in the strip from start o along unit direction d,
## between `from` and `to` m along it (its body reaching in), `half` m either side.
static func in_lane(o: Vector2, d: Vector2, from: float, to: float, half: float, p: Vector2, br: float) -> bool:
	var v: Vector2 = p - o
	var along: float = v.dot(d)
	return along >= from - br and along <= to + br and absf(v.dot(d.orthogonal())) <= half + br


## Moves every wave's front on; the bodies it passes this tick are hit once and shoved along it.
func _roll(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var reach: float = float(stats["range"])
	var push: float = float(stats["push"])
	var n: int = w_from.size() - 1
	while n >= 0:
		var o := Vector2(w_from[n].x, w_from[n].z)
		var d: Vector2 = w_dir[n]
		var a: float = w_front[n]
		var b: float = minf(reach, a + float(stats["speed"]) * dt)
		var mid: Vector2 = o + d * (a + b) * 0.5
		sw.grid.query(mid.x, mid.y, (b - a) * 0.5 + w_half[n] + sw.max_radius, hits)
		for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
			if sw.alive[i] == 0 or not in_lane(o, d, a, b, w_half[n], Vector2(sw.xs[i], sw.zs[i]), sw.radius[i]):
				continue
			var key: int = i * 65536 + (sw.gen[i] % 65536)
			if w_hit[n].has(key):
				continue
			if w_hit[n].size() < SP.WAVE_MEMORY:
				w_hit[n].append(key)
			sim.damage_enemy(i, w_dmg[n], id, w_from[n])  # origin: the wave's source
			if sw.alive[i] == 1:
				if sw.knock(i, d * (push / SP.WAVE_SHOVE_TIME), SP.WAVE_SHOVE_TIME):
					shoved += 1
				else:
					resisted += 1
		w_front[n] = b
		if b >= reach:
			if float(stats.get("vortex_time", 0.0)) > 0.0:
				_open_vortex(sim, o + d * reach)
			w_from.remove_at(n)
			w_dir.remove_at(n)
			w_front.remove_at(n)
			w_half.remove_at(n)
			w_dmg.remove_at(n)
			w_hit.remove_at(n)
		n -= 1


## Maelstrom: opens a vortex at ground point q (clamped onto the floor; the oldest goes past VORTEX_CAP).
func _open_vortex(sim: Sim, q: Vector2) -> void:
	q = sim.ground.clamp_floor(q, WorldData.SPAWN_FLOOR_MARGIN)
	if v_at.size() >= SP.VORTEX_CAP:
		v_at.remove_at(0)
		v_left.remove_at(0)
		v_life.remove_at(0)
	var t: float = float(stats["vortex_time"]) * sim.stats.value(S.Stat.DURATION)
	v_at.append(Vector3(q.x, sim.ground.height(q.x, q.y), q.y))
	v_left.append(t)
	v_life.append(t)
	vortices += 1


## Ages the vortices: each pulls every enemy inside toward its eye (held still in the core) and, every VORTEX_TICK,
## hurts them. A held enemy stands on purpose, so the stuck check does not judge it this window.
func _swirl(sim: Sim, dt: float) -> void:
	if v_at.is_empty():
		v_clock = 0.0
		return
	v_clock -= dt
	var tick: bool = v_clock <= 0.0
	if tick:
		v_clock += SP.VORTEX_TICK
	var sw: EnemySwarm = sim.swarm
	var r: float = float(stats["vortex_radius"]) * sim.stats.value(S.Stat.AREA)
	var pull: float = float(stats["pull"])
	var dmg: float = hit_damage(sim) * float(stats["vortex_damage"])
	var n: int = v_at.size() - 1
	while n >= 0:
		v_left[n] -= dt
		if v_left[n] <= 0.0:
			v_at.remove_at(n)
			v_left.remove_at(n)
			v_life.remove_at(n)
			n -= 1
			continue
		var c: Vector3 = v_at[n]
		sw.grid.query(c.x, c.z, r + sw.max_radius, hits)
		for i: int in hits.duplicate():
			if sw.alive[i] == 0:
				continue
			var to := Vector2(c.x - sw.xs[i], c.z - sw.zs[i])
			if to.length() > r + sw.radius[i]:
				continue
			var v: Vector2 = Vector2.ZERO if to.length() <= SP.VORTEX_CORE else to.normalized() * minf(pull, to.length() / MovementData.TICK)
			if sw.knock(i, v, 2.0 * MovementData.TICK):
				sw.travel[i] = INF  # held on purpose (as Vael's and Seraphine's stands): not judged by the stuck check
			if tick:
				sim.damage_enemy(i, dmg, id, c)  # origin: the whirlpool
				swirled += 1
		n -= 1


func props(sim: Sim, out: PackedVector3Array) -> void:
	for n in w_from.size():  # the crest along each front
		var d: Vector2 = w_dir[n]
		var side: Vector2 = d.orthogonal()
		var steps: int = maxi(1, int(w_half[n] * 2.0 / SP.WAVE_CREST_GAP))
		for j in steps + 1:
			var q: Vector2 = Vector2(w_from[n].x, w_from[n].z) + d * w_front[n] + side * (-w_half[n] + 2.0 * w_half[n] * float(j) / float(steps))
			out.append(Vector3(q.x, sim.ground.height(q.x, q.y), q.y))


func marks(sim: Sim, out: Array) -> void:
	for n in w_from.size():
		var d: Vector2 = w_dir[n]
		var side: Vector2 = d.orthogonal() * w_half[n]
		var c: Vector2 = Vector2(w_from[n].x, w_from[n].z) + d * w_front[n]
		var y: float = sim.ground.height(c.x, c.y) + 0.35
		out.append({"type": "beam", "at": Vector3(c.x - side.x, y, c.y - side.y), "to": Vector3(c.x + side.x, y, c.y + side.y), "w": 0.35, "k": 0.9})
		var back: Vector2 = c - d * minf(w_front[n], 1.5)  # the trough behind the crest
		out.append({"type": "beam", "at": Vector3(back.x - side.x, y - 0.2, back.y - side.y), "to": Vector3(back.x + side.x, y - 0.2, back.y + side.y), "w": 0.25, "k": 0.35})
	var r: float = float(stats.get("vortex_radius", 0.0)) * sim.stats.value(S.Stat.AREA)
	for n in v_at.size():
		var k: float = minf(1.0, v_left[n] / 0.5) * minf(1.0, (v_life[n] - v_left[n]) * 4.0)
		var spin: float = float(sim.ticks) * MovementData.TICK * 4.0
		out.append({"type": "disc", "at": v_at[n], "r": r, "k": 0.35 * k})
		for j in 3:  # three rings turning inward
			var u: float = fmod(spin * 0.25 + float(j) / 3.0, 1.0)
			out.append({"type": "ring", "at": v_at[n], "r": r * (1.0 - u), "w": 0.12, "k": 0.6 * k * u})
		for j in 4:
			var a: float = spin + TAU * float(j) / 4.0
			out.append({"type": "glow", "at": v_at[n] + Vector3(cos(a) * r * 0.5, 0.6, sin(a) * r * 0.5), "r": 0.5, "k": 0.5 * k})


## The autotest's entry.
func report() -> String:
	return "waves=%d shoved=%d resisted=%d vortices=%d swirl_ticks=%d" % [rolled, shoved, resisted, vortices, swirled]
