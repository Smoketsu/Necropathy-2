## CrowData: Captain Crow's own numbers beyond his EnemyData row (GDD §7, §15.0 "Act II bosses"): the
## Smugglers' Cove's boss, a fast duelist (N1's Captain Ezekiel Crow, the Gull King: the Duel and the Fire
## Ship). His Cutlass Lunge ("charge"), his leap's landing shockwave ("slam", range -1: never on its own) and
## his pistol ("shot") are in his row, run by CovenantKit. HP is his row's "hp" × the stage's hp_mult; every
## damage number here is before the stage's damage_mult (Sim.damage_player() applies it). Read by CrowKit.
## Data only, no logic.
class_name CrowData
extends RefCounted

## Distance from the necromancer at which he arrives, m.
const SPAWN_DISTANCE: float = 22.0  # TUNING (not in GDD), Sir Alaric's
## His cutlass: damage while the necromancer stands within his reach, HP/s.
const MELEE_DPS: float = 20.0  # TUNING (not in GDD), Sir Alaric's
## His cutlass reach beyond his body radius, m.
const MELEE_REACH: float = 1.3  # TUNING (not in GDD)
## Seconds every other move waits after one starts (no two of his moves start on top of each other), s.
const MOVE_GAP: float = 2.0  # TUNING (not in GDD)

## The Leap (N1's swing aboard): seconds between leaps (× the phase's cooldown multiplier).
const LEAP_EVERY: float = 9.0  # TUNING (not in GDD)
## Seconds after he arrives before the first leap.
const LEAP_FIRST: float = 4.0  # TUNING (not in GDD)
## Radius of the landing circle marked where the necromancer stands, m (leave it; then hop the shockwave).
const LEAP_RADIUS: float = 3.5  # TUNING (not in GDD)
## Seconds the landing circle shows before he lands in it.
const LEAP_WARN: float = 1.2  # TUNING (not in GDD)
## Damage of his landing to feet in the circle, HP (a hop does not help: he lands on you).
const LEAP_DAMAGE: float = 22.0  # TUNING (not in GDD), Sir Alaric's charge 20

## Powder Barrels: seconds between strings of barrels (× the phase's cooldown multiplier).
const BARREL_EVERY: float = 11.0  # TUNING (not in GDD)
## Seconds after he arrives before the first string.
const BARREL_FIRST: float = 8.0  # TUNING (not in GDD)
## Barrels in one string in phases 1 and 2, count (laid along his line through the necromancer).
const BARREL_COUNT: Array = [4, 6]  # TUNING (not in GDD)
## Distance between neighbouring barrels along the string, m (their blasts overlap: one line to step off).
const BARREL_SPACING: float = 4.5  # TUNING (not in GDD)
## Blast radius of one barrel, m.
const BARREL_RADIUS: float = 2.6  # TUNING (not in GDD)
## Seconds the first barrel shows before it goes off.
const BARREL_WARN: float = 1.3  # TUNING (not in GDD)
## Seconds between neighbouring barrels going off (the fuse runs from his end outward).
const BARREL_STEP: float = 0.25  # TUNING (not in GDD)
## Damage of one barrel's blast, HP.
const BARREL_DAMAGE: float = 16.0  # TUNING (not in GDD)

## Share of his HP below which the Fire Ship burns (phase 2), 0..1.
const PHASE2_AT: float = 0.5  # TUNING (not in GDD), N1's fire_hp
## Multiplier on every cooldown in phase 2, ×.
const PHASE2_COOLDOWN: float = 0.7  # TUNING (not in GDD)
## Multiplier on his walking speed in phase 2, ×.
const PHASE2_SPEED: float = 1.25  # TUNING (not in GDD)
## The Fire Ship (phase 2 only): seconds between fire lines (× the phase's cooldown multiplier).
const FIRE_EVERY: float = 14.0  # TUNING (not in GDD)
## Burning lines in one Fire Ship, count (crossing at the necromancer's spot, evenly turned).
const FIRE_LINES: int = 2  # TUNING (not in GDD)
## Length of one burning line, centred on the necromancer, m (it crosses the arena).
const FIRE_LENGTH: float = 90.0  # TUNING (not in GDD)
## Width of one burning line, m.
const FIRE_WIDTH: float = 3.0  # TUNING (not in GDD)
## Seconds a line shows before it ignites.
const FIRE_WARN: float = 1.6  # TUNING (not in GDD)
## Seconds a line burns once lit.
const FIRE_BURN: float = 7.0  # TUNING (not in GDD)
## Damage the first time grounded feet touch a lit line, HP.
const FIRE_DAMAGE: float = 10.0  # TUNING (not in GDD)
## Damage while grounded feet stand on a lit line, HP/s.
const FIRE_DPS: float = 22.0  # TUNING (not in GDD)
## The fire burns low: feet at least this high above the ground pass over it, m (a hop peaks at 1.8 m).
const FIRE_CLEAR: float = 0.6  # TUNING (not in GDD), Seraphine's beam's
