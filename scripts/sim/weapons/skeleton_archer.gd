## SkeletonArcher: the ranged shot class (GDD §5, §15.0 "Skeleton Archer and Bone Hounds
## rework"): a small squad of ghost archers on the inner ring. When an archer's timer is up
## and an enemy is within `range` (× Strike Range) of the necromancer, it turns to the
## nearest one (pick()) and looses one heavy arrow from its post: a real shot through Shots
## (speed, life, hit_radius, turn and, from Lv 4 and the Gravebow, `pierce`). With no enemy
## in reach it waits (tries again next tick). Each shot is recorded on the ghost
## (GhostHost.slash_tick / slash_yaw, as the warrior's slash) for the view's draw-and-release
## kick; the sim never reads those back. Evolved (Gravebow) a fourth archer joins and the
## arrows pierce whole lines and hit harder. Deterministic: the nearest enemy breaks ties by slot.
class_name SkeletonArcher
extends SummonClass


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var e: int = pick(sw, sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0), reach(sim))
	if e < 0:
		return false
	var from: Vector3 = h.post_pos(k, sim.motor.pos, sim.motor.facing)
	var to: Vector3 = sw.centre(e) - from
	sim.shots.fire(id, sim.shots.sprite_id(row["shot_sprite"]), from, to, float(stats["speed"]),
			float(stats["life"]), hit_damage(sim), float(stats["hit_radius"]), e, sw.gen[e],
			float(stats.get("turn", 0.0)), int(stats.get("pierce", 0)))
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(to.z, to.x)
	return true


## The archers' target: the nearest living enemy body within r of the necromancer's body
## centre c, or -1 (range is measured from the necromancer, GDD §4).
static func pick(sw: EnemySwarm, c: Vector3, r: float) -> int:
	return sw.nearest(c, r)
