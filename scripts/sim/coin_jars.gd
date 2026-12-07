## CoinJars: the clay jars of coins scattered in small clusters (GDD §8 points of interest,
## §15.0 "Coin Jars"; owner: "jars with coins in them"), as plain parallel arrays (no objects,
## no physics). PoiGen fills them once. A jar breaks when the necromancer passes through it:
## each tick the path his feet took (last tick's position to this one's, so a 40 m/s Grave Step
## cannot skip one) is tested against every standing jar on the ground plane, with his feet no
## higher than JAR_BREAK_HEIGHT above its base (walking, sliding, Grave-Stepping or landing on it
## break it; a hop clean over it does not). A broken jar spills its gold as ordinary gold
## pickups (one coin each, a small outward scatter from the sim's RNG), so the magnet, the
## pickup sound and the curse's reward step all work as usual. His attacks do not break jars
## (jars are not enemies; Sim.damage_enemy() works on swarm slots only). Jars block nothing.
class_name CoinJars
extends RefCounted

const PD := preload("res://scripts/data/poi_data.gd")

## Feet position of each jar on the ground, m.
var pos: PackedVector3Array = PackedVector3Array()
## Gold inside each jar, coins (1..3, or JAR_RICH_GOLD for a rich one).
var gold: PackedInt32Array = PackedInt32Array()
## 1 while the jar stands, 0 once broken.
var alive: PackedByteArray = PackedByteArray()
## The necromancer's feet at the end of the last step, m (the start of this tick's path; INF = none yet).
var last: Vector3 = Vector3.INF
## Jars broken this run.
var broken: int = 0
## Gold spilled from broken jars this run, coins (before the curse's reward step).
var gold_spilled: int = 0


## Adds a standing jar at feet position p holding `coins` gold.
func add(p: Vector3, coins: int) -> void:
	pos.append(p)
	gold.append(coins)
	alive.append(1)


## Jars placed this run.
func placed() -> int:
	return pos.size()


## Breaks every standing jar the necromancer's feet passed through since the last tick.
func step(sim: Sim) -> void:
	var now: Vector3 = sim.motor.pos
	var from: Vector3 = now if last == Vector3.INF else last
	last = now
	for i in pos.size():
		if alive[i] == 1 and touches(from, now, pos[i]):
			smash(sim, i)


## True if feet moving from `a` to `b` this tick pass through a jar standing at `jar`.
static func touches(a: Vector3, b: Vector3, jar: Vector3) -> bool:
	var c: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(jar.x, jar.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	var ab: float = Vector2(b.x - a.x, b.z - a.z).length()
	var u: float = 0.0 if ab < 0.0001 else Vector2(c.x - a.x, c.y - a.z).length() / ab
	var feet_y: float = lerpf(a.y, b.y, u)
	return c.distance_to(Vector2(jar.x, jar.z)) <= PD.JAR_BREAK_RADIUS and feet_y - jar.y <= PD.JAR_BREAK_HEIGHT


## Breaks jar i: its coins spill around it as gold pickups, scattered by the sim's RNG.
func smash(sim: Sim, i: int) -> void:
	alive[i] = 0
	broken += 1
	var coins: int = gold[i] + sim.relics.jar_extra()  # Potter's Glove: +1 coin per copy
	gold_spilled += coins
	for c in coins:
		var ang: float = sim.rng.randf() * TAU
		var r: float = sim.rng.randf() * PD.JAR_SCATTER
		var x: float = pos[i].x + cos(ang) * r
		var z: float = pos[i].z + sin(ang) * r
		sim.pickups.drop(Pickups.GOLD, Vector3(x, sim.ground.height(x, z), z), 1.0)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, pos[i] + Vector3(0.0, 0.25, 0.0), PD.JAR_BURST_RADIUS, "coin_jar")


## Gold for a new jar, drawn from `rng` (PoiGen's own stream): mostly 1-3, rarely a rich jar.
static func roll_gold(rng: RandomNumberGenerator) -> int:
	if rng.randf() < PD.JAR_RICH_CHANCE:
		return PD.JAR_RICH_GOLD
	var r: float = rng.randf()
	for n in PD.JAR_GOLD_WEIGHTS.size():
		r -= PD.JAR_GOLD_WEIGHTS[n]
		if r < 0.0:
			return n + 1
	return PD.JAR_GOLD_WEIGHTS.size()
