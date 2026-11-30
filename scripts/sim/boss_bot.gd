## BossBot: how the autotest Bot fights a depth boss (GDD §7). While a boss lives,
## goal() hands the Bot a point to hop toward instead of its ramps and pickups: a
## point ahead on a circle around the boss (circling keeps the weapons in range and
## crosses his charge lanes sideways), or, while a charge lane is showing or he is
## charging, a point straight out of the lane on the side the necromancer is on. The
## Bot already holds jump while hopping, which carries it over most shockwave rings.
## It only reads the Sim.
class_name BossBot
extends RefCounted

## Radius of the circle the bot runs around the boss, m (inside the Skeleton Warrior's 8 m reach of his centre).
const ORBIT_RADIUS: float = 7.0  # TUNING (not in GDD), bot behaviour only
## How far ahead on the circle the bot aims, rad.
const ORBIT_LEAD: float = 0.7  # TUNING (not in GDD), bot behaviour only
## How far out of a charge lane the bot aims, m.
const LANE_ESCAPE: float = 12.0  # TUNING (not in GDD), bot behaviour only
## The bot keeps its goal this far inside the world's edge, m.
const EDGE_KEEP: float = 20.0  # TUNING (not in GDD), bot behaviour only
## The value goal() returns when no boss is alive.
const NONE: Vector2 = Vector2(INF, INF)


## The ground point the bot should head for while a boss lives (p = its own position), else NONE.
static func goal(sim: Sim, p: Vector2) -> Vector2:
	for b: EnemyBehavior in sim.spawner.behaviours:
		var a := b as AlaricKit
		if a == null:
			continue
		var i: int = a.boss_slot(sim)
		if i < 0:
			return NONE
		var c := Vector2(sim.swarm.xs[i], sim.swarm.zs[i])
		var off: Vector2 = p - c
		var dir: Vector2 = off.normalized() if off.length() > 0.01 else Vector2.RIGHT
		if a.mode[i] == CovenantKit.CHARGE_WARN or a.mode[i] == CovenantKit.CHARGE:
			var lane := Vector2(a.dir_x[i], a.dir_z[i])
			var side: float = signf(lane.cross(off))
			return _inside(p + lane.orthogonal() * (side if side != 0.0 else 1.0) * -LANE_ESCAPE)
		return _inside(c + dir.rotated(ORBIT_LEAD) * ORBIT_RADIUS)
	return NONE


## Point q kept EDGE_KEEP inside the world's edge (so the bot is never pinned against it).
static func _inside(q: Vector2) -> Vector2:
	var lim: float = WorldData.HALF_SIZE - EDGE_KEEP
	return q.clamp(Vector2(-lim, -lim), Vector2(lim, lim))
