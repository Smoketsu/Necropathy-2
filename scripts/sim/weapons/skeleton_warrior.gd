## SkeletonWarrior: the melee slash class (GDD §5, §15.0 "Skeleton Warrior rework"): a
## small squad of ghosts that never leave their posts on the Bone Ring. When a warrior's
## timer is up and an enemy's body is within `range` (× Strike Range) of its post, it
## turns to the nearest one and slashes an arc in front of itself: every enemy whose body
## is within `range` and inside the cone of half-angle `arc` around that facing is hit once
## through Sim.damage_enemy(). With no enemy in range it waits (tries again next tick).
## Each slash is recorded on the ghost (GhostHost.slash_tick / slash_yaw) for the view to
## draw; the sim never reads those back. Evolved (Death Knight) the slashes reach farther,
## sweep wider and hit harder. Deterministic: the nearest enemy breaks ties by slot index,
## and every enemy in the cone is hit, so the hit order never changes who is hit.
class_name SkeletonWarrior
extends SummonClass

## Scratch list of enemy slots near a slashing warrior.
var hits: PackedInt32Array = PackedInt32Array()


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var post: Vector3 = h.post_pos(k, sim.motor.pos, sim.motor.facing)
	var r: float = reach(sim)
	var e: int = sw.nearest(post, r + sw.max_radius)
	if e < 0 or not in_cone(post, Vector2.ZERO, r + sw.radius[e], PI, sw.centre(e)):
		return false
	var to: Vector3 = sw.centre(e) - post
	var face := Vector2(to.x, to.z)
	if face.length_squared() < 0.0001:
		face = sim.motor.facing  # an enemy right on the post: slash the necromancer's way
	face = face.normalized()
	var half: float = float(stats["arc"])
	var dmg: float = hit_damage(sim)
	sw.grid.query(post.x, post.z, r + sw.max_radius, hits)
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 1 and in_cone(post, face, r + sw.radius[i], half, sw.centre(i)):
			sim.damage_enemy(i, dmg, id, post)  # origin: the warrior's post
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(face.y, face.x)
	return true


## True if point p is within `reach` of origin o (3D distance) and, on the ground plane,
## within `half` rad of the unit facing f (half >= PI, or f zero, = any direction). A point
## right on the origin counts as in front.
static func in_cone(o: Vector3, f: Vector2, reach: float, half: float, p: Vector3) -> bool:
	var d: Vector3 = p - o
	if d.length_squared() > reach * reach:
		return false
	var flat := Vector2(d.x, d.z)
	if half >= PI or f == Vector2.ZERO or flat.length_squared() < 0.0001:
		return true
	return absf(f.angle_to(flat)) <= half
