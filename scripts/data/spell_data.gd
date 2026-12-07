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

# --- The last six spells (Dec 7, 2026, GDD §15.0 "The last six spells") ---------------------------

## Kills the Sim's kill feed remembers (Sim.kill_at / kill_src, a ring), count; Corpse Explosion reads the
## kills since its last look, so more than this many kills in one tick lose the oldest (never a crash).
const KILL_FEED_CAP: int = 64  # TUNING (not in GDD), cost bound

# --- Corpse Explosion --------------------------------------------------------------------

## Seconds a fresh corpse can still be raised into a charge after the kill (older ones are passed over).
const CORPSE_FRESH: float = 1.0  # TUNING (not in GDD)
## Most fresh corpses waiting to be charged, count (the newest are kept).
const CORPSE_FRESH_CAP: int = 16  # TUNING (not in GDD)
## Most charges swelling at once (laid or chained), count; a new charge past it is refused.
const CORPSE_CAP: int = 16  # TUNING (not in GDD)
## Most charges that burst in one tick, count (the rest wait for the next tick): a chain is bounded per tick.
const CORPSE_PER_TICK: int = 3  # TUNING (not in GDD)
## Most charges that burst in any one second (a rolling window), count: a chain is bounded per second.
const CORPSE_PER_SECOND: int = 10  # TUNING (not in GDD)

# --- Undertow ----------------------------------------------------------------------------

## Seconds a shove carries an enemy (the knockback's distance is `push` m over this long).
const WAVE_SHOVE_TIME: float = 0.3  # TUNING (not in GDD)
## Most waves rolling at once, count.
const WAVE_CAP: int = 6  # TUNING (not in GDD)
## Angle between two waves of one cast, rad (they fan out either side of the aim).
const WAVE_FAN: float = 0.5  # TUNING (not in GDD)
## Most enemies one wave remembers as already shoved, count (a wave never hits one twice).
const WAVE_MEMORY: int = 64  # TUNING (not in GDD), cost bound
## Distance between two crest sprites drawn along a wave's front, m (view).
const WAVE_CREST_GAP: float = 1.1  # TUNING (not in GDD)
## Maelstrom: seconds between two damage ticks of a vortex.
const VORTEX_TICK: float = 0.5  # TUNING (not in GDD)
## Maelstrom: distance from the vortex's centre inside which a pulled enemy is held still, m.
const VORTEX_CORE: float = 0.8  # TUNING (not in GDD)
## Maelstrom: most vortices turning at once, count.
const VORTEX_CAP: int = 3  # TUNING (not in GDD)

# --- Bone Mines --------------------------------------------------------------------------

## Seconds a mine takes to arm after it is dropped (an enemy touching it sooner does not set it off).
const MINE_ARM_TIME: float = 0.6  # TUNING (not in GDD)
## Distance from a mine's centre within which an enemy body sets it off, m (+ the enemy's body radius).
const MINE_TRIGGER: float = 0.6  # TUNING (not in GDD)
## Most mines the `mines` key may ask for, count (a hard ceiling under every level and evolution).
const MINE_CAP: int = 16  # TUNING (not in GDD)
## Killing Ground: seconds between a mine bursting and its linked neighbour bursting (the chain ripples down the trail).
const MINE_LINK_DELAY: float = 0.08  # TUNING (not in GDD)

# --- Wheel of Eyes -----------------------------------------------------------------------

## Height of a wheel's centre above the ground it rolls on, m (its hit test is from here).
const WHEEL_HEIGHT: float = 0.8  # TUNING (not in GDD)
## Seconds before one wheel can hit the same enemy again.
const WHEEL_HIT_GAP: float = 0.5  # TUNING (not in GDD)
## Most wheels rolling at once, count (a cast beyond it is refused until one burns out).
const WHEEL_CAP: int = 6  # TUNING (not in GDD)
## Most enemies one wheel remembers as recently hit, count.
const WHEEL_MEMORY: int = 24  # TUNING (not in GDD), cost bound
## Distance ahead of a wheel at which the ground's grade is read for a wall, m (one tick at its top speed).
const WHEEL_PROBE: float = 0.6  # TUNING (not in GDD)

# --- Bone Wall ---------------------------------------------------------------------------

## Half the thickness of a wall's spike line, m (an enemy body within this + its radius touches it).
const WALL_THICK: float = 0.5  # TUNING (not in GDD)
## How far in front of the densest pack (toward the necromancer) the wall rises, m (they walk into it).
const WALL_LEAD: float = 2.0  # TUNING (not in GDD)
## Share of walk speed a held enemy loses, 0..1 (below 1 so it can be given back: SlowList).
const WALL_HOLD: float = 0.95  # TUNING (not in GDD)
## Share of walk speed a held boss or miniboss loses at most, 0..1 (slowed, never held).
const WALL_BOSS_SLOW: float = 0.4  # TUNING (not in GDD)
## Most seconds one hold lasts, after the Duration stat (under the stuck check's 3 s window, as the Frost
## Wraith's freeze cap).
const WALL_HOLD_CAP: float = 1.5  # TUNING (not in GDD)
## Seconds after a hold ends before the same enemy can be held again (it walks on through: enemies always advance).
const WALL_GRACE: float = 1.5  # TUNING (not in GDD)
## Seconds between two tears of a wall (each hits every enemy touching it for `damage`).
const WALL_TICK: float = 0.25  # TUNING (not in GDD)
## Seconds the spikes take to rise out of the ground (view).
const WALL_RISE: float = 0.2  # TUNING (not in GDD)
## Distance between two spikes drawn along a wall, m (view).
const WALL_SPIKE_GAP: float = 0.7  # TUNING (not in GDD)
## Most walls the `walls` key may ask for, count.
const WALL_CAP: int = 4  # TUNING (not in GDD)

# --- Hero's Fist -------------------------------------------------------------------------

## Seconds a thrown enemy flies.
const FIST_FLIGHT: float = 0.45  # TUNING (not in GDD)
## Height of the thrown enemy's arc at its middle, m (view and sim: its feet are lifted, so it hits no one by contact).
const FIST_ARC: float = 1.6  # TUNING (not in GDD)
## Damage share of a punch on a boss or the miniboss (they cannot be thrown: a heavy hit instead), × damage.
const FIST_BOSS_HIT: float = 3.0  # TUNING (not in GDD)
## Most enemies in flight at once, count.
const FIST_CAP: int = 4  # TUNING (not in GDD)
## Most enemies one throw remembers as struck, count.
const FIST_MEMORY: int = 32  # TUNING (not in GDD), cost bound
## Seconds the throw's line and landing ring stay shown after it lands (view).
const FIST_TRAIL: float = 0.35  # TUNING (not in GDD)
