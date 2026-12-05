## SpellData: the fixed rules of the six M2 spells (GDD §5 "Spells: 17 shapes kept"): Flaming Sword,
## Death Ray, Meteor Call, Plague Cloud, Wither and Soul Siphon. Their levelled numbers live in their
## WeaponData rows; here are the numbers no level changes (tick times, caps, heights, the pack search).
## Read by the six spell scripts under scripts/sim/weapons/. Data only, no logic.
class_name SpellData
extends RefCounted

# --- Shared ------------------------------------------------------------------------------

## Most height between the necromancer's body centre and an enemy's for a slash, a beam, an aura,
## a tether or a cloud to reach it, m (the park has ramps: a hop over a pack does not cut it).
const REACH_Y: float = 2.6  # TUNING (not in GDD)
## Enemies looked at as possible pack centres by one search (Meteor Call, Plague Cloud), count; the
## grid's own order picks them (deterministic), every step-th one past this many.
const PACK_CANDIDATES: int = 48  # TUNING (not in GDD), cost bound

# --- Flaming Sword ----------------------------------------------------------------------

## Seconds between two burns of the flame left in a swing's arc (each burn hits every enemy inside
## for `burn` × damage × this; the effect is one flash per burn, not one per tick).
const SWORD_BURN_TICK: float = 0.25  # TUNING (not in GDD)
## Most burning arcs on the ground at once (the oldest goes first), count.
const SWORD_BURN_CAP: int = 4  # TUNING (not in GDD)
## Seconds the swing's arc is shown sweeping (view; the hit lands on the cast tick).
const SWORD_SWING_TIME: float = 0.28  # TUNING (not in GDD), a beat longer than the warriors' 0.2 s slash: it is his big swing

# --- Death Ray ---------------------------------------------------------------------------

## Most enemies one sweep remembers as already struck, count (a sweep never hits one twice).
const RAY_HIT_CAP: int = 256  # TUNING (not in GDD), = more than the alive cap within any reach

# --- Meteor Call -------------------------------------------------------------------------

## Height above the target the meteor is seen falling from, m (cosmetic: the shot never hits).
const METEOR_FALL_HEIGHT: float = 16.0  # TUNING (not in GDD)
## Seconds of the warning the meteor takes to fall (it appears this long before the impact).
const METEOR_FALL_TIME: float = 0.4  # TUNING (not in GDD)
## Most meteors waiting to land at once, count (a cast beyond it is refused until one lands).
const METEOR_CAP: int = 16  # TUNING (not in GDD)
## Share of the pack centre's walk speed × warning time the strike is led toward the necromancer,
## 0..1 (enemies always advance on him, so the pack walks into the circle).
const METEOR_LEAD: float = 0.8  # TUNING (not in GDD)
## Seconds between two meteors of one Extinction Event cluster landing.
const METEOR_CLUSTER_STAGGER: float = 0.12  # TUNING (not in GDD)

# --- Plague Cloud ------------------------------------------------------------------------

## Seconds between two damage ticks of a cloud (each tick hits every enemy inside for `damage`).
const CLOUD_TICK: float = 0.5  # TUNING (not in GDD)
## Most clouds the `clouds` key may ask for, count (a hard ceiling under every level and evolution).
const CLOUD_CAP: int = 6  # TUNING (not in GDD)
## Pestilence: most enemies rotting at once, count.
const ROT_CAP: int = 24  # TUNING (not in GDD)
## Pestilence: seconds between two rot ticks (each deals `rot` × damage and may pass the rot on).
const ROT_TICK: float = 0.5  # TUNING (not in GDD)

# --- Wither ------------------------------------------------------------------------------

## Highest extra damage share the aura can give, 0..1 (a ceiling under every level and evolution:
## +80% at most, read once per hit in Sim.damage_enemy()).
const VULN_CEILING: float = 0.8  # TUNING (not in GDD)

# --- Soul Siphon -------------------------------------------------------------------------

## Most tethers the `tethers` key may ask for, count (a hard ceiling under every level and evolution).
const TETHER_CAP: int = 8  # TUNING (not in GDD)
## Seconds of healing the budget can hold (the budget refills at `heal_cap` HP/s up to this many
## seconds' worth, so a burst of drain never heals more than this at once).
const HEAL_BUCKET_S: float = 1.0  # TUNING (not in GDD)
