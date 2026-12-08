## MarrecData: Admiral Marrec's own numbers beyond her EnemyData row (GDD §7, §15.0 "Act II bosses"): the
## Wrecked Fleet's boss, a gun commander (N1's Admiral Isabeau Marrec, the Sea Wolf: the Fleet's broadsides,
## the Boarding, Gold Fever). Her Rapier Lunge ("charge") is in her row, run by CovenantKit. HP is her row's
## "hp" × the stage's hp_mult; every damage number here is before the stage's damage_mult. Read by MarrecKit.
## Data only, no logic.
class_name MarrecData
extends RefCounted

## Distance from the necromancer at which she arrives, m.
const SPAWN_DISTANCE: float = 26.0  # TUNING (not in GDD), Marshal Vael's
## Her cutlass: damage while the necromancer stands within her reach, HP/s.
const MELEE_DPS: float = 18.0  # TUNING (not in GDD), Marshal Vael's
## Her cutlass reach beyond her body radius, m.
const MELEE_REACH: float = 1.4  # TUNING (not in GDD)
## Within this distance of the necromancer she holds her ground (a commander, not a chaser), m.
const HOLD_RANGE: float = 14.0  # TUNING (not in GDD)
## Seconds every other move waits after one starts, s.
const MOVE_GAP: float = 2.2  # TUNING (not in GDD)

## Broadside: seconds between broadsides (× the phase's cooldown multiplier).
const BROADSIDE_EVERY: float = 10.0  # TUNING (not in GDD), N1 fired on a 30 s rhythm (a fight of minutes, not of this length)
## Seconds after she arrives before the first broadside.
const BROADSIDE_FIRST: float = 3.0  # TUNING (not in GDD)
## Cannon lanes in one broadside (along her line to the necromancer, side by side across it), count.
const BROADSIDE_LANES: int = 7  # TUNING (not in GDD)
## Width of one cannon lane, m.
const BROADSIDE_WIDTH: float = 4.0  # TUNING (not in GDD)
## Distance between neighbouring lanes' centre lines, m (a 4 m gap between them: 3.2 m to stand in, the body's
## 0.4 m radius counted on both sides).
const BROADSIDE_SPACING: float = 8.0  # TUNING (not in GDD)
## Length of one lane, centred on the necromancer along her line, m.
const BROADSIDE_LENGTH: float = 70.0  # TUNING (not in GDD)
## Seconds a broadside's lanes show before every gun fires at once (step sideways into a gap).
const BROADSIDE_WARN: float = 1.6  # TUNING (not in GDD)
## Damage of one cannon lane, HP (a hop does not help).
const BROADSIDE_DAMAGE: float = 22.0  # TUNING (not in GDD)
## Phase 2: the second volley, offset half a spacing (over the first's gaps), shows as the first lands and lands
## this many seconds later (step back into a lane that already fired), s.
const BROADSIDE_SECOND: float = 1.1  # TUNING (not in GDD)

## Mortar Barrage: seconds between barrages (× the phase's cooldown multiplier).
const MORTAR_EVERY: float = 12.0  # TUNING (not in GDD)
## Seconds after she arrives before the first barrage.
const MORTAR_FIRST: float = 7.0  # TUNING (not in GDD)
## Shells in one barrage in phases 1 and 2, count (the first at the necromancer's feet).
const MORTAR_SHELLS: Array = [5, 8]  # TUNING (not in GDD)
## Blast radius of one shell, m.
const MORTAR_RADIUS: float = 3.2  # TUNING (not in GDD)
## Distance range of the other shells from the necromancer, m (min, max).
const MORTAR_SPREAD: Vector2 = Vector2(5.0, 14.0)  # TUNING (not in GDD)
## Seconds the first shell's circle shows before it lands.
const MORTAR_WARN: float = 1.4  # TUNING (not in GDD)
## Seconds between one shell landing and the next.
const MORTAR_STEP: float = 0.3  # TUNING (not in GDD)
## Damage of one shell, HP.
const MORTAR_DAMAGE: float = 18.0  # TUNING (not in GDD)

## Chain Shot: seconds between chain shots (× the phase's cooldown multiplier).
const CHAIN_EVERY: float = 8.0  # TUNING (not in GDD)
## Seconds after she arrives before the first chain shot.
const CHAIN_FIRST: float = 5.0  # TUNING (not in GDD)
## How far past the necromancer the chain's lane runs from her, m.
const CHAIN_PAST: float = 25.0  # TUNING (not in GDD)
## Width of the chain's lane, m (two balls on a chain, spinning low).
const CHAIN_WIDTH: float = 2.4  # TUNING (not in GDD)
## Seconds the chain's lane shows before it flies.
const CHAIN_WARN: float = 1.0  # TUNING (not in GDD)
## Damage of the chain, HP.
const CHAIN_DAMAGE: float = 16.0  # TUNING (not in GDD)
## The chain flies at the shins: feet at least this high above the ground pass over it (hop it), m.
const CHAIN_CLEAR: float = 0.6  # TUNING (not in GDD)

## Share of her HP below which Gold Fever begins (phase 2), 0..1.
const PHASE2_AT: float = 0.5  # TUNING (not in GDD), N1's fever_hp
## Multiplier on every cooldown in phase 2, ×.
const PHASE2_COOLDOWN: float = 0.7  # TUNING (not in GDD)
## Multiplier on her walking speed in phase 2, ×.
const PHASE2_SPEED: float = 1.3  # TUNING (not in GDD)
## Boarding Party (phase 2 only, one at once when it begins): seconds between calls (× the cooldown multiplier).
const MARINES_EVERY: float = 24.0  # TUNING (not in GDD)
## Her marines: [kind id, count] pairs. PLACEHOLDER ids (Act II's placeholder Covenant kinds, as in
## spawn_tide_data.gd): the lead swaps them for the pirate kinds (N1's marines and musketeers) at merge.
const MARINES: Array = [["footman", 5], ["crossbowman", 2]]  # TUNING (not in GDD) PLACEHOLDER
## Distance from her at which her marines appear, m.
const MARINES_RADIUS: float = 5.0  # TUNING (not in GDD)
