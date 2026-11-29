## HostData: tunable numbers of the ghost host (GDD §4) and the Warrior class used
## in M0, read by GhostHost and the view. Data only, no logic.
class_name HostData
extends RefCounted

## Warrior ghosts in the M0 host (GDD §14, M0 row).
const WARRIOR_COUNT: int = 10  # GDD §14
## Most permanent ghosts at once; sets where the ring radius sits between MIN and MAX.
const ARMY_CAP: int = 40  # GDD §4
## Ring radius for the smallest host, m.
const RING_RADIUS_MIN: float = 1.5  # GDD §4
## Ring radius for a host at ARMY_CAP, m.
const RING_RADIUS_MAX: float = 4.0  # GDD §4
## How far behind the necromancer's motion a ghost is drawn, s (view smoothing only).
const GHOST_FOLLOW_LAG: float = 0.15  # GDD §4
## Distance from the necromancer within which a Warrior picks a target, m.
const STRIKE_RANGE: float = 8.0  # GDD §4
## Time a striking ghost takes to reach its target; the hit lands at the end, s.
const STRIKE_TRAVEL_TIME: float = 0.12  # GDD §4
## Seconds between one Warrior ghost's strikes (each ghost on its own timer).
const WARRIOR_INTERVAL: float = 1.1  # TUNING (not in GDD)
## Damage of one Warrior strike, HP.
const WARRIOR_DAMAGE: float = 14.0  # TUNING (not in GDD)
## Height of a ghost's post above the necromancer's feet, m (melee classes sit on the ring).
const POST_HEIGHT: float = 0.3  # TUNING (not in GDD)
