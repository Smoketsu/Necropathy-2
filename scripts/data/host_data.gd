## HostData: tunable numbers of the ghost host (GDD §4): the cap, the Bone Ring's
## shape for melee and inner (ranged / support) posts, and the drawing lag. Read by
## GhostHost and the view. Per-class numbers live in weapon_data.gd. Data only, no logic.
class_name HostData
extends RefCounted

## Most permanent ghosts at once across all classes; also sets where the ring radius sits between MIN and MAX.
const ARMY_CAP: int = 40  # GDD §4
## Ring radius for the smallest host, m.
const RING_RADIUS_MIN: float = 1.5  # GDD §4
## Ring radius for a host at ARMY_CAP, m.
const RING_RADIUS_MAX: float = 4.0  # GDD §4
## How far behind the necromancer's motion a ghost is drawn, s (view smoothing only).
const GHOST_FOLLOW_LAG: float = 0.15  # GDD §4
## Height of a melee ghost's post above the necromancer's feet, m (melee classes sit on the ring).
const POST_HEIGHT: float = 0.3  # TUNING (not in GDD)
## Radius of the inner posts (ranged and support classes), share of the ring radius (0..1).
const INNER_RADIUS_SHARE: float = 0.55  # TUNING (not in GDD), GDD §4 "inside"
## Height of an inner post above the necromancer's feet, m (GDD §4 "slightly above").
const INNER_POST_HEIGHT: float = 1.2  # TUNING (not in GDD)
## Seconds between two pulses of a Grave Rogue's bleed (BleedList): the bleed is paid in pulses, not every tick.
const BLEED_TICK: float = 0.5  # TUNING (not in GDD)
