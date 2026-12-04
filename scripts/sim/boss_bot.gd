## BossBot: how the autotest Bot fights a stage boss (GDD §7; any BossKit). While a boss lives,
## goal() hands the Bot a point to hop toward instead of its ramps and pickups: a
## point ahead on a circle around the boss (circling keeps the weapons in range and
## crosses his charge lanes sideways), or, while a charge lane is showing or he is
## charging, a point straight out of the lane on the side the necromancer is on, or, while
## the necromancer stands in a boss strike's mark (BossKit.strikes: a lane, a disc, a
## Judgment, the closing ring), the nearest way out of it. The Bot already holds jump while
## hopping, which carries it over most shockwave rings and low beams. It only reads the Sim.
class_name BossBot
extends RefCounted

## Radius of the circle the bot runs around the boss, m (inside the Skeleton Warrior's 8 m reach of his centre).
const ORBIT_RADIUS: float = 7.0  # TUNING (not in GDD), bot behaviour only
## How far ahead on the circle the bot aims, rad.
const ORBIT_LEAD: float = 0.7  # TUNING (not in GDD), bot behaviour only
## How far out of a charge lane the bot aims, m.
const LANE_ESCAPE: float = 12.0  # TUNING (not in GDD), bot behaviour only
## The bot keeps its goal this far inside the rim's foot, m.
const EDGE_KEEP: float = 20.0  # TUNING (not in GDD), bot behaviour only
## How far beyond a strike's edge the bot aims to stand, m.
const STRIKE_MARGIN: float = 2.0  # TUNING (not in GDD), bot behaviour only
## Distances of the candidate escape points from the bot, m.
const ESCAPE_RINGS: Array[float] = [3.0, 6.0, 9.0, 13.0, 18.0, 24.0]  # TUNING (not in GDD), bot behaviour only
## Directions sampled on each ring, count.
const ESCAPE_DIRS: int = 16  # TUNING (not in GDD), bot behaviour only
## The value goal() returns when no boss is alive.
const NONE: Vector2 = Vector2(INF, INF)


## The ground point the bot should head for while a boss lives (p = its own position), else NONE.
static func goal(sim: Sim, p: Vector2) -> Vector2:
	var a: BossKit = sim.stage_boss()  # only the current stage's boss (the other bosses' kits exist too, empty)
	if a == null:
		return NONE
	var i: int = a.boss_slot(sim)
	if i < 0:
		return NONE
	var c := Vector2(sim.swarm.xs[i], sim.swarm.zs[i])
	var off: Vector2 = p - c
	var dir: Vector2 = off.normalized() if off.length() > 0.01 else Vector2.RIGHT
	if a.mode[i] == CovenantKit.CHARGE_WARN or a.mode[i] == CovenantKit.CHARGE:
		var lane := Vector2(a.dir_x[i], a.dir_z[i])
		var side: float = signf(lane.cross(off))
		return _inside(sim, p + lane.orthogonal() * (side if side != 0.0 else 1.0) * -LANE_ESCAPE)
	var out: Vector2 = _escape(sim, a, p)
	if out != NONE:
		return _inside(sim, out)
	return _inside(sim, c + dir.rotated(ORBIT_LEAD) * ORBIT_RADIUS)


## If the bot stands in a harmful strike's area (its mark showing or burning), the nearest of a set of
## candidate points (rings round it, and any Judgment's safe centres) that no such strike covers, else NONE.
static func _escape(sim: Sim, a: BossKit, p: Vector2) -> Vector2:
	var live: Array[Dictionary] = []
	for s: Dictionary in a.strikes:
		if (float(s["damage"]) > 0.0 or float(s["dps"]) > 0.0) and not (s["landed"] and float(s["burn"]) <= 0.0):
			live.append(s)
	if live.is_empty() or not _covered(sim, live, p):
		return NONE
	var cands: Array[Vector2] = []
	for s: Dictionary in live:
		if s["shape"] == "judge":
			for q: Vector2 in s["safe"]:
				cands.append(q)
	for r: float in ESCAPE_RINGS:
		for k in ESCAPE_DIRS:
			var ang: float = TAU * float(k) / float(ESCAPE_DIRS)
			cands.append(p + Vector2(cos(ang), sin(ang)) * r)
	var best: Vector2 = NONE
	for q: Vector2 in cands:
		if (best == NONE or p.distance_squared_to(q) < p.distance_squared_to(best)) and not _covered(sim, live, q):
			best = q
	return best


## True if any strike in `live` covers feet standing on the ground at q (with a margin of STRIKE_MARGIN).
static func _covered(sim: Sim, live: Array[Dictionary], q: Vector2) -> bool:
	var gy: float = sim.ground.height(q.x, q.y)
	for s: Dictionary in live:
		var c := Vector2(s["x"], s["z"])
		var hit: bool = BossKit.covers(s, Vector3(q.x, gy, q.y), gy)
		if not hit and s["shape"] == "disc":
			hit = q.distance_to(c) < float(s["r"]) + STRIKE_MARGIN
		elif not hit and s["shape"] == "lane":
			var d := Vector2(s["dx"], s["dz"])
			var along: float = (q - c).dot(d)
			hit = along >= 0.0 and along <= float(s["length"]) and absf((q - c).cross(d)) < float(s["width"]) * 0.5 + STRIKE_MARGIN
		elif not hit and s["shape"] == "wall":
			hit = q.distance_to(c) > float(s["r"]) - STRIKE_MARGIN
		if hit:
			return true
	return false


## Point q kept EDGE_KEEP inside the rim's foot (so the bot is never pinned against the rim).
static func _inside(sim: Sim, q: Vector2) -> Vector2:
	return sim.ground.clamp_floor(q, EDGE_KEEP)
