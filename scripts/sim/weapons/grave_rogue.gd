## GraveRogue: the dash-through class (GDD §5, §15.0 "Five more summon classes"): a small squad of ghost
## rogues on the Bone Ring. When a rogue's timer is up and an enemy body is within `range` (× Strike Range)
## of its post, it turns to the nearest one (unclaimed if it can) and dashes a fixed lane: from its post straight through that
## enemy to `range` m out (lane_from[] holds the start, GhostHost.pounce_at the end), out in `travel` s and
## back along the same line in another `travel` s (BoneHounds.step() / pounce_pos() flat; a post offset and
## a timer, never a body). At the far end of the dash every enemy body within `lane_width` of the lane is cut
## once through Sim.damage_enemy() (lane_targets(), in_lane()) and bleeds `bleed` × the cut's damage over
## `bleed_time` × Duration s (its BleedList, pulses through Sim.damage_enemy()). Evolved (Shadow Reaper) the
## lane is longer and wider and the cuts bleed far more. Deterministic: the nearest enemy breaks ties by
## slot, and every enemy on the lane is cut.
class_name GraveRogue
extends BoneHounds

## Where each rogue's latest dash started (index = ghost - first), m.
var lane_from: PackedVector3Array = PackedVector3Array()
## The bleeds this class has put on enemies.
var bleeds: BleedList = BleedList.new()
## Dashes this run (the autotest's line).
var dashes: int = 0
## Enemies cut by those dashes this run.
var cuts: int = 0


func step(sim: Sim, dt: float) -> void:
	if lane_from.size() != count:
		lane_from.resize(count)
	bleeds.step(sim, dt, id)
	super.step(sim, dt)


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var post: Vector3 = ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	var r: float = reach(sim)
	var e: int = sw.nearest(post, r + sw.max_radius, h.claimed)
	if e < 0 or sw.centre(e).distance_to(post) > r + sw.radius[e]:
		e = sw.nearest(post, r + sw.max_radius)  # only claimed enemies in reach: a lane cuts all it crosses anyway
	if e < 0 or sw.centre(e).distance_to(post) > r + sw.radius[e]:
		return false
	var c: Vector3 = sw.centre(e)
	var d := Vector3(c.x - post.x, 0.0, c.z - post.z)
	if d.length_squared() < 0.0001:
		d = Vector3(sim.motor.facing.x, 0.0, sim.motor.facing.y)  # an enemy right on the post: dash the necromancer's way
	var start := Vector3(post.x, c.y, post.z)  # the lane runs at the target's body height
	h.claimed.append(e)
	h.target[k] = e
	h.target_gen[k] = sw.gen[e]
	h.pounce_tick[k] = sim.ticks
	h.pounce_at[k] = start + d.normalized() * r
	lane_from[k - first] = start
	return true


## The far end of the dash: every enemy on the lane is cut and starts to bleed (overrides the hound's bite).
func _bite(sim: Sim, k: int) -> void:
	var dmg: float = hit_damage(sim)
	lane_targets(sim.swarm, lane_from[k - first], sim.host.pounce_at[k], float(stats["lane_width"]), hits)
	var bleed: float = float(stats["bleed"]) * dmg
	var time: float = float(stats["bleed_time"]) * sim.stats.value(S.Stat.DURATION)
	dashes += 1
	cuts += hits.size()
	for i: int in hits:
		sim.damage_enemy(i, dmg, id, lane_from[k - first])  # origin: where the dash began
		if bleed > 0.0 and sim.swarm.alive[i] == 1:
			bleeds.add(sim, i, bleed, time)


## Fills `out` with every living enemy whose body comes within `width` of the lane from `a` to `b`, in slot order.
static func lane_targets(sw: EnemySwarm, a: Vector3, b: Vector3, width: float, out: PackedInt32Array) -> void:
	out.clear()
	var mid: Vector3 = (a + b) * 0.5
	var near := PackedInt32Array()
	sw.grid.query(mid.x, mid.z, a.distance_to(b) * 0.5 + width + sw.max_radius, near)
	for i: int in near:
		if sw.alive[i] == 1 and in_lane(a, b, width + sw.radius[i], sw.centre(i)):
			out.append(i)
	out.sort()


## True if point p is within `width` of the segment from `a` to `b` (3D distance).
static func in_lane(a: Vector3, b: Vector3, width: float, p: Vector3) -> bool:
	var ab: Vector3 = b - a
	var l2: float = ab.length_squared()
	var t: float = 0.0 if l2 < 0.000001 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_squared_to(a + ab * t) <= width * width


## The autotest's part of the classes line.
func report() -> String:
	return "dashes=%d cuts=%d avg=%.2f bleed_dmg=%.0f" % [dashes, cuts, float(cuts) / float(maxi(1, dashes)), bleeds.dealt]
