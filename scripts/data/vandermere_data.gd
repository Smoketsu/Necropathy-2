## VandermereData: Captain Vandermere's own numbers beyond his EnemyData row (GDD §7, §15.0 "Act II bosses"):
## the Maelstrom's boss, the act's last (N1's Captain Cornelius Vandermere: the Crew, Dead Men's Oath, the
## Heave, the Maelstrom). His Lantern Volley ("shot") is in his row, run by CovenantKit. The whirlpool never
## pulls the necromancer (movement is owner-accepted and has no outside push): its Heave is a hazard. HP is
## his row's "hp" × the stage's hp_mult; every damage number here is before the stage's damage_mult. Read by
## VandermereKit. Data only, no logic.
class_name VandermereData
extends RefCounted

## Distance from the necromancer at which he arrives, m.
const SPAWN_DISTANCE: float = 24.0  # TUNING (not in GDD), Seraphine's
## His wheel's spokes: damage while the necromancer stands within his reach, HP/s.
const MELEE_DPS: float = 16.0  # TUNING (not in GDD), Seraphine's
## His reach beyond his body radius, m.
const MELEE_REACH: float = 1.3  # TUNING (not in GDD)
## Within this distance of the necromancer he stops drifting closer, m.
const HOLD_RANGE: float = 9.0  # TUNING (not in GDD)
## Seconds every other move waits after one starts, s.
const MOVE_GAP: float = 2.0  # TUNING (not in GDD)
## The whirlpool's heart is the stage's "gate_at" while the necromancer is within this distance of it; farther
## (a boss called elsewhere), his moves turn round where he stands instead, m.
const VORTEX_REACH: float = 70.0  # TUNING (not in GDD)
## Share of his HP below which phase 2 and phase 3 (the Maelstrom) begin, 0..1.
const PHASES: Array = [0.66, 0.33]  # TUNING (not in GDD), N1's phase2_hp is one threshold; the finale gets a third
## Multiplier on every cooldown in phases 1, 2, 3, ×.
const COOLDOWN: Array = [1.0, 0.85, 0.7]  # TUNING (not in GDD)

## The Crew: seconds between calls (× the phase's cooldown multiplier).
const CREW_EVERY: float = 20.0  # TUNING (not in GDD)
## Seconds after he arrives before the first call.
const CREW_FIRST: float = 2.0  # TUNING (not in GDD)
## One call's drowned crew: [kind id, count] pairs. PLACEHOLDER ids (Act II's placeholder Covenant kinds, as in
## spawn_tide_data.gd): the lead swaps them for the pirate kinds (N1's drowned crewmen) at merge.
const CREW: Array = [["footman", 4], ["zealot", 6], ["acolyte", 2]]  # TUNING (not in GDD) PLACEHOLDER
## Distance from the necromancer at which the crew rises, all round him, m.
const CREW_RADIUS: float = 14.0  # TUNING (not in GDD)
## Dead Men's Oath: share of every hit he takes while any of his latest crew still stands, 0..1 (cut the crew down).
const OATH_TAKEN: float = 0.5  # TUNING (not in GDD), N1's oath_taken idea; kept simple: the crew is the oath

## The Heave: seconds between heaves (× the phase's cooldown multiplier).
const HEAVE_EVERY: float = 11.0  # TUNING (not in GDD)
## Seconds after he arrives before the first heave.
const HEAVE_FIRST: float = 6.0  # TUNING (not in GDD)
## Waves in one heave in phases 1, 2, 3, count (spokes from the whirlpool's heart, evenly turned, the first
## through the necromancer).
const HEAVE_WAVES: Array = [2, 3, 4]  # TUNING (not in GDD)
## Length of one wave from the heart, m.
const HEAVE_LENGTH: float = 90.0  # TUNING (not in GDD)
## Width of one wave, m.
const HEAVE_WIDTH: float = 3.2  # TUNING (not in GDD)
## Seconds a wave's line shows before it rolls.
const HEAVE_WARN: float = 1.6  # TUNING (not in GDD)
## Seconds a wave rolls, turning round the heart.
const HEAVE_BURN: float = 5.0  # TUNING (not in GDD)
## Turning speed of a rolling wave round the heart, rad/s (6 m/s at 33 m: hop it as it comes).
const HEAVE_SPIN: float = 0.18  # TUNING (not in GDD)
## Damage of one wave, HP (once per wave).
const HEAVE_DAMAGE: float = 20.0  # TUNING (not in GDD)
## The wave runs low: feet at least this high above the ground pass over it, m.
const HEAVE_CLEAR: float = 0.6  # TUNING (not in GDD)

## Anchor Drop: seconds between drops (× the phase's cooldown multiplier).
const ANCHOR_EVERY: float = 13.0  # TUNING (not in GDD)
## Seconds after he arrives before the first drop.
const ANCHOR_FIRST: float = 10.0  # TUNING (not in GDD)
## Anchors in one drop, count (each marked where the necromancer stands when it is cast: keep moving).
const ANCHOR_COUNT: int = 3  # TUNING (not in GDD)
## Seconds between one anchor's mark and the next's.
const ANCHOR_GAP: float = 0.8  # TUNING (not in GDD)
## Radius of one anchor's mark, m.
const ANCHOR_RADIUS: float = 3.5  # TUNING (not in GDD)
## Seconds an anchor's mark shows before it falls.
const ANCHOR_WARN: float = 1.2  # TUNING (not in GDD)
## Damage of one anchor, HP (a hop does not help).
const ANCHOR_DAMAGE: float = 26.0  # TUNING (not in GDD)

## The Maelstrom (phase 3): radius of the closing wall of water when it rises, m (round the whirlpool's heart).
const WALL_START: float = 60.0  # TUNING (not in GDD)
## The smallest radius it closes to, m.
const WALL_MIN: float = 22.0  # TUNING (not in GDD)
## How fast it closes, m/s (60 -> 22 m in about 38 s).
const WALL_SPEED: float = 1.0  # TUNING (not in GDD)
## Damage outside it to feet on the ground, HP/s (hop over its edge to come back in).
const WALL_DPS: float = 28.0  # TUNING (not in GDD)
## Feet at least this high above the ground are not hit by it, m.
const WALL_CLEAR: float = 0.5  # TUNING (not in GDD)
