## MovementData: every tunable number of the necromancer's momentum simulation
## (GDD §3, "Movement variables"), read by NecroMotor. Data only, no logic.
## GDD values are tagged `# GDD §3`; numbers the GDD does not give are
## `# TUNING (not in GDD)`.
class_name MovementData
extends RefCounted

## Simulation tick in seconds (fixed 60 Hz, GDD §13).
const TICK: float = 1.0 / 60.0  # GDD §13

## Top ground speed from running alone, m/s (0+).
const RUN_SPEED: float = 7.0  # GDD §3
## Acceleration toward RUN_SPEED on the ground, m/s² (also the stopping rate with no input).
const RUN_ACCEL: float = 60.0  # GDD §3
## Rate at which ground speed above RUN_SPEED is lost while running, 1/s (fraction of the excess per second).
const GROUND_FRICTION: float = 10.0  # GDD §3
## Upward speed at the start of a jump, m/s.
const JUMP_SPEED: float = 8.5  # GDD §3
## Downward acceleration in the air, m/s².
const GRAVITY: float = 20.0  # GDD §3
## Steering strength in the air, m/s². Air steering can turn the velocity but never
## raises its magnitude above max(current speed, RUN_SPEED); speed gain is AIR_STRAFE_GAIN's job.
const AIR_ACCEL: float = 18.0  # GDD §3
## Most horizontal speed one well-strafed hop can add, m/s per hop (0 disables air strafing).
const AIR_STRAFE_GAIN: float = 1.0  # GDD §3
## Speed one radian of camera turn adds while strafing into the turn in the air, m/s per rad
## (capped per hop by AIR_STRAFE_GAIN; ~40° of turn earns the full gain).
const AIR_STRAFE_PER_RAD: float = 1.5  # TUNING (not in GDD)
## Grace period after leaving the ground in which a jump still works, s.
const COYOTE_TIME: float = 0.10  # GDD §3
## A jump pressed this long before landing (or held) re-jumps on landing with no friction, s.
const HOP_WINDOW: float = 0.12  # GDD §3

## Speed loss while sliding, m/s² (a constant deceleration, not a share of speed).
## Changed from the GDD's 0.6 1/s: a proportional drag caps a 17° slide near 9 m/s
## (barely above RUN_SPEED); a constant 1.5 m/s² lets slopes build speed (a long 17° slope tends to
## ~52 m/s against SPEED_DRAG) and still ends a flat slide from 10 m/s in about 4 s.
const SLIDE_FRICTION: float = 1.5  # TUNING (GDD §3 said 0.6 1/s)
## Share of gravity's downhill pull a slide turns into speed, × (0 = none, 1 = all).
const SLIDE_SLOPE_GAIN: float = 1.0  # GDD §3
## Below this horizontal speed a slide cannot start and a running slide ends, m/s.
const SLIDE_MIN_SPEED: float = 4.0  # GDD §3
## Ground steeper than this grade (rise per metre of run, unitless; 1.3 = about 52°) is a sheer wall:
## no move goes up it (run, slide, flight into it, Grave Step) and there is no jumping from it;
## down and along it are free. Ramp backs (MapData.RAMP_BACK / LINE_BACK, at least 1.75) and ramp
## sides are steeper than this.
const WALL_GRADE: float = 1.3  # TUNING (not in GDD) owner request Nov 30, 2026: climbing ramp backs launched across the map
## Grade at which uphill speed starts to be capped (unitless; 0.95 = about 44°); the cap tightens
## smoothly from here to zero at WALL_GRADE. Above every slide slope (the steepest, with the hills
## under it, is about 0.93), so climbing a slide is never slowed.
const WALL_GRADE_SOFT: float = 0.95  # TUNING (not in GDD)
## Uphill speed allowed halfway (by the smoothstep) between WALL_GRADE_SOFT and WALL_GRADE, m/s;
## sets how gently a run eases to a stop on steepening ground.
const WALL_CLIMB_SPEED: float = 7.0  # TUNING (not in GDD), RUN_SPEED
## Steering strength while sliding, m/s² (turns the slide without adding speed).
const SLIDE_STEER: float = 6.0  # TUNING (not in GDD)

## Air resistance: in the air and while sliding, horizontal speed v loses SPEED_DRAG * v²
## per second, 1/m (0 = none). There is no speed cap (owner decision Nov 30, 2026): the
## drag grows with the square of speed, so it is negligible at running speed, mild near
## 16-20 m/s (a fully strafed hop there still nets +0.7 to +0.5 m/s), and a hop chain settles
## where one hop's loss equals AIR_STRAFE_GAIN: v = sqrt(AIR_STRAFE_GAIN / (SPEED_DRAG * hop air time)),
## ~28 m/s. Fast speeds bleed away over seconds (1/v grows by SPEED_DRAG per second: 60 -> 40 m/s in ~5.6 s).
## Upward speed above which the vertical soft cap acts, m/s (a jump is JUMP_SPEED, well below it).
## Only rising speed is capped: falling and all horizontal speed are untouched.
const RISE_SOFT_CAP: float = 12.0  # TUNING (not in GDD) owner request Nov 30, 2026: crest launches were too high
## Rate at which rising speed above RISE_SOFT_CAP bleeds off, 1/s (fraction of the excess per second).
## 8 means the excess halves about every 0.09 s: a 40 m/s launch tops out near 9.5 m instead of 40 m.
const RISE_OVERSPEED_DECAY: float = 8.0  # TUNING (not in GDD)
const SPEED_DRAG: float = 0.0015  # GDD §3 (replaces SOFT_SPEED_CAP / OVERSPEED_DECAY, owner decision Nov 30, 2026)

## Length of the Grave Step dash, m.
const GRAVE_STEP_DISTANCE: float = 6.0  # GDD §3
## Duration of the dash, s (speed during it = distance / time = 40 m/s).
const GRAVE_STEP_TIME: float = 0.15  # TUNING (not in GDD), N1's DASH_DURATION
## Invulnerable time from the start of the dash, s.
const GRAVE_STEP_IFRAMES: float = 0.2  # GDD §3
## Time between dashes, s.
const GRAVE_STEP_COOLDOWN: float = 5.0  # GDD §3
## Share of the dash's speed (40 m/s) a slide keeps when the Grave Step ends into it, × (0..1;
## 0 = the dash ends as if there were no slide, 1 = full conservation). Owner decision Nov 30, 2026.
const GRAVE_STEP_SLIDE_CARRY: float = 1.0  # GDD §3
## Slide pressed this long after a Grave Step ends still takes the dash's speed, s
## (held through the dash's end always does; 0.1 s = 6 ticks).
const GRAVE_STEP_SLIDE_GRACE: float = 0.1  # GDD §3

## Starting health of the necromancer, HP.
const PLAYER_MAX_HP: float = 100.0  # GDD §3
## Height of the necromancer's body centre above its feet, m (bolts and contact use it).
const BODY_CENTRE: float = 0.9  # TUNING (not in GDD)
