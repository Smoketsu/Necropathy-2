## FlamingSwordSpell: the slash (GDD §5 "A wide arc in front of you cuts every enemy in it"). On a
## steady rhythm (`interval`) the necromancer himself swings a great flaming blade: every enemy whose
## body centre is within `range` (× Area) and within `arc` rad either side of his facing (the way he
## last moved; if no enemy is in that arc, the arc turns to the densest group within reach, PackFinder: at speed the
## crowd is behind him) takes `damage` (in_arc(), the Skeleton Warrior's cone test, self-checked). Swings
## alternate forehand and backhand (the view sweeps the crescent the other way). From the level that
## gives `burn` the flame stays in the swept arc for `burn_time` s (× Duration) and burns every enemy
## inside for `burn` × damage per second, in SWORD_BURN_TICK pulses (at most SWORD_BURN_CAP arcs at
## once). Evolved (Sword at the Gate) it reaches farther, burns hotter and with `back` also cuts the
## same arc behind him (a gate shut both ways). A swing waits while no enemy is within reach.
## Unlike the warriors' ghost slash (small, teal, from their posts) it is HIS swing: one big fiery
## crescent from his body, on a slower beat.
class_name FlamingSwordSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Swings this run (the autotest's spells line).
var swings: int = 0
## Enemies cut by swings this run (burns not counted).
var cuts: int = 0
## Burn pulses that hit something this run.
var burns: int = 0
## Sim tick of the latest swing (-1 = none yet; the view's sweep).
var swing_tick: int = -1
## Facing yaw of the latest swing, rad (0 = +x).
var swing_yaw: float = 0.0
## Reach of the latest swing, m (the view draws its crescent this big).
var swing_reach: float = 0.0
## Burning arcs on the ground: centre (feet height), m.
var burn_at: PackedVector3Array = PackedVector3Array()
## Each burning arc's facing yaw, rad.
var burn_yaw: PackedFloat32Array = PackedFloat32Array()
## Each burning arc's reach, m.
var burn_r: PackedFloat32Array = PackedFloat32Array()
## Each burning arc's seconds left.
var burn_left: PackedFloat32Array = PackedFloat32Array()
## Each burning arc's whole life, s (the view fades it out).
var burn_life: PackedFloat32Array = PackedFloat32Array()
## Each burning arc's damage per pulse, HP (fixed when it was cut).
var burn_dmg: PackedFloat32Array = PackedFloat32Array()
## Seconds until the next burn pulse.
var burn_clock: float = 0.0
## Scratch list of enemy slots near a swing.
var hits: PackedInt32Array = PackedInt32Array()
## Scratch lists for the pack search.
var scratch: PackedInt32Array = PackedInt32Array()
## See scratch.
var scratch2: PackedInt32Array = PackedInt32Array()
## Swings turned from his facing to the densest group in reach this run (nothing was in the forward arc).
var turned: int = 0


func step(sim: Sim, dt: float) -> void:
	_burn(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	var c: Vector3 = origin(sim)
	var f: Vector2 = sim.motor.facing
	var reach: float = float(stats["range"]) * sim.stats.value(S.Stat.AREA)
	var half: float = float(stats["arc"])
	var back: bool = int(stats.get("back", 0)) > 0
	if not _any_in_arc(sim, c, f, reach, half, back):  # at speed the crowd is behind him: swing at the densest group in reach
		var e: int = PackFinder.densest(sim.swarm, sim.motor.pos, reach, reach * 0.5, PackedVector3Array(), 0.0, scratch, scratch2)
		if e < 0:
			return false
		var to := Vector2(sim.swarm.xs[e] - c.x, sim.swarm.zs[e] - c.z)
		if to.length_squared() < 0.0001:
			return false
		f = to.normalized()
	var n: int = _cut(sim, c, f, reach, half, back, hit_damage(sim), false)
	if n == 0:
		return false
	if not f.is_equal_approx(sim.motor.facing):
		turned += 1
	swings += 1
	cuts += n
	swing_tick = sim.ticks
	swing_yaw = atan2(f.y, f.x)
	swing_reach = reach
	if float(stats.get("burn", 0.0)) > 0.0:
		var life: float = float(stats["burn_time"]) * sim.stats.value(S.Stat.DURATION)
		var pulse: float = hit_damage(sim) * float(stats["burn"]) * SP.SWORD_BURN_TICK
		_add_burn(sim.motor.pos, swing_yaw, reach, life, pulse)
		if back:
			_add_burn(sim.motor.pos, swing_yaw + PI, reach, life, pulse)
	return true


## True if any enemy body centre is in the arc ahead (and behind with `back`) of point c.
func _any_in_arc(sim: Sim, c: Vector3, f: Vector2, reach: float, half: float, back: bool) -> bool:
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(c.x, c.z, reach + sw.max_radius, hits)
	for i: int in hits:
		if sw.alive[i] == 1 and (in_arc(c, f, reach, half, sw.centre(i)) or (back and in_arc(c, -f, reach, half, sw.centre(i)))):
			return true
	return false


## Hits every enemy in the arc ahead (and behind with `back`) of point c; returns how many it hit.
func _cut(sim: Sim, c: Vector3, f: Vector2, reach: float, half: float, back: bool, dmg: float, burning: bool) -> int:
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(c.x, c.z, reach + sw.max_radius, hits)
	var n: int = 0
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 0:
			continue
		var p: Vector3 = sw.centre(i)
		if in_arc(c, f, reach, half, p) or (back and in_arc(c, -f, reach, half, p)):
			sim.damage_enemy(i, dmg, id, c)  # origin: the swing's centre (a shield's front blocks it)
			n += 1
	if n > 0 and burning:
		burns += 1
	return n


## True if body centre p is in the arc: within `reach` of o horizontally (and SpellData.REACH_Y
## vertically) and within `half` rad of facing f (the Skeleton Warrior's cone test on the ground plane).
static func in_arc(o: Vector3, f: Vector2, reach: float, half: float, p: Vector3) -> bool:
	if absf(p.y - o.y) > SP.REACH_Y:
		return false
	return SkeletonWarrior.in_cone(Vector3(o.x, 0.0, o.z), f, reach, half, Vector3(p.x, 0.0, p.z))


## Leaves a burning arc (the oldest goes when SWORD_BURN_CAP are burning).
func _add_burn(at: Vector3, yaw: float, r: float, life: float, pulse: float) -> void:
	if burn_at.size() >= SP.SWORD_BURN_CAP:
		_drop(0)
	burn_at.append(at)
	burn_yaw.append(yaw)
	burn_r.append(r)
	burn_left.append(life)
	burn_life.append(life)
	burn_dmg.append(pulse)


## Forgets burning arc n.
func _drop(n: int) -> void:
	burn_at.remove_at(n)
	burn_yaw.remove_at(n)
	burn_r.remove_at(n)
	burn_left.remove_at(n)
	burn_life.remove_at(n)
	burn_dmg.remove_at(n)


## Ages the burning arcs; every SWORD_BURN_TICK each one burns the enemies inside it.
func _burn(sim: Sim, dt: float) -> void:
	if burn_at.is_empty():
		burn_clock = 0.0
		return
	burn_clock -= dt
	var pulse: bool = burn_clock <= 0.0
	if pulse:
		burn_clock += SP.SWORD_BURN_TICK
	var n: int = burn_at.size() - 1
	while n >= 0:
		burn_left[n] -= dt
		if burn_left[n] <= 0.0:
			_drop(n)
		elif pulse:
			var c: Vector3 = burn_at[n] + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
			_cut(sim, c, Vector2(cos(burn_yaw[n]), sin(burn_yaw[n])), burn_r[n], float(stats["arc"]), false, burn_dmg[n], true)
		n -= 1


func marks(sim: Sim, out: Array) -> void:
	var half: float = float(stats["arc"])
	for n in burn_at.size():  # the flame left in the arc: a dim crescent and a few glows, fading out
		var k: float = burn_left[n] / maxf(0.01, burn_life[n])
		var at: Vector3 = burn_at[n] + Vector3(0.0, 0.25, 0.0)
		out.append({"type": "arc", "at": at, "yaw": burn_yaw[n], "r": burn_r[n], "half": half, "u": 1.0, "k": 0.45 * k})
		for j in 3:
			var a: float = burn_yaw[n] + half * (float(j) - 1.0) * 0.7
			var d: float = burn_r[n] * 0.7
			out.append({"type": "glow", "at": at + Vector3(cos(a) * d, 0.3, sin(a) * d), "r": 0.55, "k": 0.6 * k})
	if swing_tick < 0:
		return
	var age: float = float(sim.ticks - swing_tick) * MovementData.TICK
	if age >= SP.SWORD_SWING_TIME:
		return
	var u: float = age / SP.SWORD_SWING_TIME
	var flip: bool = swings % 2 == 0  # forehand, backhand: the sweep alternates
	var k2: float = 1.0 - u * u
	var c := Vector3(0.0, MovementData.BODY_CENTRE + 0.45, 0.0) + sim.motor.pos  # shoulder high: the blade reads over the crowd it cuts
	out.append({"type": "arc", "at": c, "yaw": swing_yaw, "r": swing_reach, "half": half, "u": u, "flip": flip, "k": k2, "anchor": true})
	out.append({"type": "arc", "at": c + Vector3(0.0, 0.25, 0.0), "yaw": swing_yaw, "r": swing_reach * 0.92, "half": half, "u": u, "flip": flip, "k": 0.6 * k2, "anchor": true})
	if int(stats.get("back", 0)) > 0:
		out.append({"type": "arc", "at": c, "yaw": swing_yaw + PI, "r": swing_reach, "half": half, "u": u, "flip": flip, "k": k2, "anchor": true})


## The autotest's entry.
func report() -> String:
	return "swings=%d cuts=%d burns=%d turned=%d" % [swings, cuts, burns, turned]
