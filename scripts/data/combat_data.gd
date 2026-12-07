## CombatData: shared combat numbers that belong to no one weapon or enemy kind: the
## enemy pool and contact, separation, the spawn ring, the shot pool and the
## autotest's stuck check. Read by EnemySwarm, Spawner, Shots and Sim. Data only,
## no logic. Per-weapon numbers live in weapon_data.gd, per-kind ones in enemy_data.gd.
class_name CombatData
extends RefCounted

# --- Enemies ----------------------------------------------------------------------

## Enemy pool size, the most alive at once (GDD §13 Web desktop alive cap).
const ALIVE_CAP: int = 400  # GDD §13
## Reference body radius on the ground plane, m (a kind with this radius touches at CONTACT_RANGE).
const ENEMY_RADIUS: float = 0.45  # TUNING (not in GDD)
## Horizontal distance (centre to centre) at which an ENEMY_RADIUS enemy touches the
## necromancer, m (a bigger kind touches from further by its extra radius).
const CONTACT_RANGE: float = 0.9  # TUNING (not in GDD)
## The necromancer is out of reach while its feet are this far above an enemy's feet, m.
const CONTACT_HEIGHT: float = 1.4  # TUNING (not in GDD)
## Strength of the push that separates overlapping enemies, share of overlap per tick (0..1).
const SEPARATION: float = 0.5  # TUNING (not in GDD)

# --- Spawning --------------------------------------------------------------------

## Nearest spawn distance from the necromancer, m.
const SPAWN_RADIUS_MIN: float = 24.0  # TUNING (not in GDD)
## Farthest spawn distance from the necromancer, m.
const SPAWN_RADIUS_MAX: float = 34.0  # TUNING (not in GDD)
## Enemies farther than this from the necromancer are recycled (respawned near), m.
const DESPAWN_DISTANCE: float = 60.0  # TUNING (not in GDD)

# --- Shots ------------------------------------------------------------------------

## Shot pool size, the most shots in flight at once (GDD §13: 300 shots).
const SHOT_POOL: int = 300  # GDD §13
## A homing shot whose target died looks for a new one within this distance of itself, m.
const SHOT_RETARGET_RANGE: float = 20.0  # TUNING (not in GDD), the M0 bolt range

# --- Stuck check (autotest) --------------------------------------------------------

## Seconds between stuck checks.
const STUCK_CHECK_INTERVAL: float = 3.0  # TUNING (not in GDD)
## An enemy farther than this from the necromancer that walked a path shorter than
## STUCK_MIN_MOVE since the last check counts as stuck, m.
const STUCK_FAR: float = 3.0  # TUNING (not in GDD)
## Least path length a far enemy must walk between stuck checks, m.
const STUCK_MIN_MOVE: float = 1.0  # TUNING (not in GDD)

# --- Weapon healing (GDD §15.0 "The last five summon classes") ------------------------

## The most HP per second all weapon healing together may give the necromancer (Soul Siphon and the Grave Mender
## share it, Sim.weapon_heal(); bucket of SpellData.HEAL_BUCKET_S s): about one footman's contact damage (8 HP/s),
## so healing weapons soften a fight but never outheal a crowd (30+ HP/s). Above Soul Rapture's own 6 HP/s, so the
## Siphon alone is never cut.
const WEAPON_HEAL_CAP: float = 8.0  # TUNING (not in GDD)
