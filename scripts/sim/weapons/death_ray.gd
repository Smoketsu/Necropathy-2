## DeathRaySpell: the sweeping beam (GDD §5 "A laser sweeps a full circle around you"). Each cast
## a beam from the staff turns a full circle around the necromancer in `sweep_time` s, starting at his
## facing; it is `range` m long and `width` m wide (× Area), and every enemy it passes over takes
## `damage` once per sweep (swept(), self-checked; a list of the sweep's struck slots, checked by gen,
## makes sure of "once"). The next cast waits for the sweep to end and for an enemy within reach.
## Evolved (Event Horizon) the beam goes round `sweeps` times a cast, each turn a fresh pass.
class_name DeathRaySpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Sweeps finished or begun this run (the autotest's spells line).
var sweeps_done: int = 0
## Enemies struck this run, every pass counted.
var struck_total: int = 0
## Beam angle right now, rad (0 = +x), and where the current sweep began.
var angle: float = 0.0
## See angle.
var start_angle: float = 0.0
## Turns left in the current cast, rad of turning (0 = the beam is off).
var left: float = 0.0
## Slots struck in the current turn (cleared each full circle) and their gens.
var struck: PackedInt32Array = PackedInt32Array()
## See struck.
var struck_gen: PackedInt32Array = PackedInt32Array()
## Scratch list of enemy slots near the beam.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	if left > 0.0:
		_turn(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	if left > 0.0:
		return false  # still sweeping: try again when it ends
	if sim.swarm.nearest(origin(sim), _reach()) < 0:
		return false
	var f: Vector2 = sim.motor.facing
	angle = atan2(f.y, f.x)
	start_angle = angle
	left = TAU * float(maxi(1, int(stats.get("sweeps", 1))))
	struck.clear()
	struck_gen.clear()
	sweeps_done += 1
	return true


## Beam length right now, m (not × Area: Area widens it).
func _reach() -> float:
	return float(stats["range"])


## Turns the beam one tick and strikes what it passed over.
func _turn(sim: Sim, dt: float) -> void:
	var step_a: float = minf(left, TAU / float(stats["sweep_time"]) * dt)
	var a0: float = angle
	angle += step_a
	left -= step_a
	var done_turns: int = int(floor((angle - start_angle) / TAU - 1e-6))
	var c: Vector3 = origin(sim)
	var reach: float = _reach()
	var w: float = float(stats["width"]) * sim.stats.value(S.Stat.AREA)
	var dmg: float = hit_damage(sim)
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(c.x, c.z, reach + sw.max_radius, hits)
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 0 or not swept(c, a0, angle, reach, w, sw.centre(i)):
			continue
		var n: int = struck.find(i)
		if n >= 0 and struck_gen[n] == sw.gen[i]:
			continue
		if struck.size() < SP.RAY_HIT_CAP:
			struck.append(i)
			struck_gen.append(sw.gen[i])
		struck_total += 1
		sim.damage_enemy(i, dmg, id, c)  # origin: the beam's root
	# A full circle done (more to come with Event Horizon): the next turn may strike everyone again.
	if left > 0.0 and int(floor((angle - start_angle) / TAU - 1e-6)) > done_turns:
		struck.clear()
		struck_gen.clear()
		sweeps_done += 1


## True if body centre p lies in the strip the beam swept turning from angle a0 to a1 (a1 >= a0, rad):
## within `reach` of c horizontally (and SpellData.REACH_Y vertically), and its bearing between a0 and
## a1, widened by the beam's half-width `w` (m) at its distance.
static func swept(c: Vector3, a0: float, a1: float, reach: float, w: float, p: Vector3) -> bool:
	if absf(p.y - c.y) > SP.REACH_Y:
		return false
	var d := Vector2(p.x - c.x, p.z - c.z)
	var dist: float = d.length()
	if dist > reach:
		return false
	if dist < w:
		return true
	var pad: float = asin(minf(1.0, w / dist))
	var rel: float = fposmod(atan2(d.y, d.x) - (a0 - pad), TAU)
	return rel <= (a1 - a0) + 2.0 * pad


func marks(sim: Sim, out: Array) -> void:
	if left <= 0.0:
		return
	var c: Vector3 = origin(sim) + Vector3(0.0, 0.5, 0.0)
	var reach: float = _reach()
	var w: float = float(stats["width"]) * sim.stats.value(S.Stat.AREA)
	for j in 4:  # the beam and three fading after-images behind it: the sweep reads at a glance
		var a: float = angle - float(j) * 0.12
		var tip: Vector3 = c + Vector3(cos(a) * reach, -0.4, sin(a) * reach)
		out.append({"type": "beam", "at": c, "to": tip, "w": w * (1.0 if j == 0 else 0.7), "k": 1.0 / float(1 + j * 2), "anchor": true})
	var a2: float = angle
	out.append({"type": "glow", "at": c + Vector3(cos(a2) * reach, -0.4, sin(a2) * reach), "r": 0.9, "anchor": true})
	out.append({"type": "glow", "at": c, "r": 0.6, "anchor": true})


## The autotest's entry.
func report() -> String:
	return "sweeps=%d struck=%d" % [sweeps_done, struck_total]
