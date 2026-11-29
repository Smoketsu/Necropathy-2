## CombatData: tunable numbers for Shadow Bolt, the fodder enemies and their
## spawning in M0, read by ShadowBolt, EnemySwarm and Sim. Data only, no logic.
## None of these are in the GDD yet; all are first guesses.
class_name CombatData
extends RefCounted

# --- Shadow Bolt ---------------------------------------------------------------------

## Seconds between Shadow Bolt casts (one bolt per cast).
const BOLT_INTERVAL: float = 0.8  # TUNING (not in GDD)
## Damage of one bolt, HP.
const BOLT_DAMAGE: float = 25.0  # TUNING (not in GDD)
## Flight speed of a bolt, m/s.
const BOLT_SPEED: float = 22.0  # TUNING (not in GDD)
## Most a bolt's heading turns toward its target, rad/s.
const BOLT_TURN: float = 8.0  # TUNING (not in GDD)
## Distance from the necromancer within which a cast picks its target, m.
const BOLT_RANGE: float = 20.0  # TUNING (not in GDD)
## Seconds a bolt lives before it fizzles.
const BOLT_LIFE: float = 1.6  # TUNING (not in GDD)
## Distance from an enemy's body centre at which a bolt hits it, m.
const BOLT_HIT_RADIUS: float = 0.7  # TUNING (not in GDD)
## Bolt pool size (most bolts alive at once).
const BOLT_POOL: int = 16  # TUNING (not in GDD)

# --- Fodder (the Covenant recruit) ---------------------------------------------------

## Enemy pool size, the most alive at once (GDD §13 Web desktop alive cap).
const ALIVE_CAP: int = 400  # GDD §13
## Health of one fodder enemy, HP.
const ENEMY_HP: float = 30.0  # TUNING (not in GDD)
## Walking speed of fodder, m/s (below RUN_SPEED: moving is the defence).
const ENEMY_SPEED: float = 4.5  # TUNING (not in GDD)
## Body radius of fodder on the ground plane, m (separation and contact use it).
const ENEMY_RADIUS: float = 0.45  # TUNING (not in GDD)
## Height of an enemy's body centre above its feet, m.
const ENEMY_CENTRE: float = 0.9  # TUNING (not in GDD)
## Contact damage to the necromancer while touching, HP per second per enemy.
const CONTACT_DPS: float = 12.0  # TUNING (not in GDD)
## Horizontal distance (centre to centre) at which an enemy touches the necromancer, m.
const CONTACT_RANGE: float = 0.9  # TUNING (not in GDD)
## The necromancer is out of reach while its feet are this far above an enemy's feet, m.
const CONTACT_HEIGHT: float = 1.4  # TUNING (not in GDD)
## Strength of the push that separates overlapping enemies, share of overlap per tick (0..1).
const SEPARATION: float = 0.5  # TUNING (not in GDD)

# --- Spawning --------------------------------------------------------------------

## Enemies spawned per second at the start of a run.
const SPAWN_RATE_START: float = 3.0  # TUNING (not in GDD)
## Enemies spawned per second at SPAWN_RAMP_TIME and after.
const SPAWN_RATE_END: float = 14.0  # TUNING (not in GDD)
## Seconds over which the spawn rate ramps linearly from START to END.
const SPAWN_RAMP_TIME: float = 150.0  # TUNING (not in GDD)
## Nearest spawn distance from the necromancer, m.
const SPAWN_RADIUS_MIN: float = 24.0  # TUNING (not in GDD)
## Farthest spawn distance from the necromancer, m.
const SPAWN_RADIUS_MAX: float = 34.0  # TUNING (not in GDD)
## Enemies farther than this from the necromancer are recycled (respawned near), m.
const DESPAWN_DISTANCE: float = 60.0  # TUNING (not in GDD)

# --- Stuck check (autotest) --------------------------------------------------------

## Seconds between stuck checks.
const STUCK_CHECK_INTERVAL: float = 3.0  # TUNING (not in GDD)
## An enemy farther than this from the necromancer that walked a path shorter than
## STUCK_MIN_MOVE since the last check counts as stuck, m.
const STUCK_FAR: float = 3.0  # TUNING (not in GDD)
## Least path length a far enemy must walk between stuck checks, m.
const STUCK_MIN_MOVE: float = 1.0  # TUNING (not in GDD)
