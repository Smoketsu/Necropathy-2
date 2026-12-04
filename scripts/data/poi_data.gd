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
const SKULLS_PER_DEPTH: int = 10  # TUNING (not in GDD)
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
