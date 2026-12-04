## PoiData: the numbers of the later points of interest (GDD §8 "Points of interest", §15.0
## "Curse Skulls" and "Coin Jars"): how many PoiGen places, from its own seeded stream, and
## each one's behaviour. Kept apart from MapData so the map generator can be rewritten without
## touching these. Read by PoiGen, CurseSkull, CoinJars, Spawner (the curse steps), Sim.collect()
## (the reward step), the view and the autotest. Data only, no logic.
class_name PoiData
extends RefCounted

# --- Placement (PoiGen) --------------------------------------------------------------------

## Salt mixed into the run seed for PoiGen's own RandomNumberGenerator, so placing these objects
## never moves the older points of interest nor shifts the sim's RNG stream, any integer.
const PLACE_STREAM: int = 7919  # TUNING (not in GDD)

# --- Curse Skulls (owner: "Little skulls you can activate to increase difficulty/curse") ----

## Curse Skulls generated on a depth, count (about as many as the coffins; a fixed count until the
## map generator has an area-based density helper).
const SKULLS_PER_DEPTH: int = int(10 * preload("res://scripts/data/map_data.gd").POI_DENSITY_SCALE)  # TUNING (not in GDD): 15, scaled with the larger disc (Dec 4, 2026)
## Interact range of a Curse Skull, m.
const SKULL_RADIUS: float = 2.0  # TUNING (not in GDD)
## Billboard of an unused Curse Skull (a skull on a short plinth, dark eyes; also its prop key).
const SKULL_SPRITE: String = "res://assets/sprites/objects/curse_skull.png"  # TUNING (not in GDD)
## Billboard of a used Curse Skull (the same, its eyes lit crimson; also its prop key).
const SKULL_LIT_SPRITE: String = "res://assets/sprites/objects/curse_skull_lit.png"  # TUNING (not in GDD)
## Enemy HP gained per curse stack, share (0.12 = +12%; stacks add: 3 stacks = +36%). New spawns only.
const CURSE_HP_STEP: float = 0.12  # TUNING (not in GDD)
## Enemy contact damage gained per curse stack, share (stacks add). New spawns only.
const CURSE_DAMAGE_STEP: float = 0.08  # TUNING (not in GDD)
## Spawn-timeline rate gained per curse stack, share (added to 1 + the Curse stat).
const CURSE_SPAWN_STEP: float = 0.10  # TUNING (not in GDD)
## XP and gold collected gained per curse stack, share (stacks add; gold keeps its fraction).
const CURSE_REWARD_STEP: float = 0.15  # TUNING (not in GDD)
## Radius of the crimson pulse a skull gives off when it is activated, m (view only, FxEvents BLAST).
const CURSE_PULSE_RADIUS: float = 6.0  # TUNING (not in GDD)
## Autotest `--curses=N`: the first skull is activated at this run time, s.
const AUTOTEST_CURSE_FIRST: float = 60.0  # TUNING (not in GDD), autotest only
## Autotest `--curses=N`: seconds between two activations.
const AUTOTEST_CURSE_GAP: float = 45.0  # TUNING (not in GDD), autotest only

# --- Coin Jars (owner: "jars with coins in them") -------------------------------------------

## Clusters of jars generated on a depth, count.
const JAR_CLUSTERS: int = int(20 * preload("res://scripts/data/map_data.gd").POI_DENSITY_SCALE)  # TUNING (not in GDD): 30, scaled with the larger disc (Dec 4, 2026)
## Jars in one cluster, count (min, max; inclusive).
const JARS_PER_CLUSTER: Vector2i = Vector2i(2, 4)  # TUNING (not in GDD)
## Jars stand within this distance of their cluster's centre, m.
const JAR_CLUSTER_RADIUS: float = 2.5  # TUNING (not in GDD)
## A jar breaks when the necromancer's feet come within this ground-plane distance of it, m
## (his body radius plus the jar's).
const JAR_BREAK_RADIUS: float = 0.9  # TUNING (not in GDD)
## ... and his feet are no higher than this above the jar's base (a hop clean over it misses), m.
const JAR_BREAK_HEIGHT: float = 0.7  # TUNING (not in GDD)
## Chance that a plain jar holds 1, 2 or 3 gold, shares summing to 1.
const JAR_GOLD_WEIGHTS: Array[float] = [0.7, 0.2, 0.1]  # TUNING (not in GDD), mean 1.4 gold
## Chance that a jar is a rich one instead, 0..1.
const JAR_RICH_CHANCE: float = 0.02  # TUNING (not in GDD)
## Gold in a rich jar.
const JAR_RICH_GOLD: int = 8  # TUNING (not in GDD)
## Each spilled coin lands up to this far from the jar, m (seeded by the sim's RNG).
const JAR_SCATTER: float = 0.9  # TUNING (not in GDD)
## Radius of a jar's shard burst, m (view only, FxEvents BLAST).
const JAR_BURST_RADIUS: float = 1.4  # TUNING (not in GDD)
## Billboard of a jar (drawn when the view has no prop models).
const JAR_SPRITE: String = "res://assets/sprites/objects/coin_jar.png"  # TUNING (not in GDD)
## Prop model of a jar (a few dozen triangles, one MultiMesh for all of them).
const JAR_MODEL: String = "res://assets/models/props/coin_jar.glb"  # TUNING (not in GDD)
## Most jars on a depth (the view's MultiMesh size), count (JAR_CLUSTERS × the most per cluster).
const JAR_CAP: int = JAR_CLUSTERS * JARS_PER_CLUSTER.y  # TUNING (not in GDD)
