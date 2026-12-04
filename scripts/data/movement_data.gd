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
## Grade (rise per metre of run, unitless; 0.8 = about 39°) past which the ground brakes uphill
## speed. Slide slopes peak at 0.45-0.65 (0.93 at the very worst, over a steep hill, where the
## brake is still slight); ramp backs peak at 0.84-1.9 and ramp sides above 3.
const STEEP_GRADE: float = 0.8  # TUNING (not in GDD) owner request Nov 30, 2026: climbing sheer ramp backs launched across the map
## Braking rate of uphill speed per squared unit of grade past STEEP_GRADE, 1/s (the square makes
## the brake come on gently), before the speed fade below. A run uphill settles near RUN_ACCEL /
## (rate x 0.78): unbraked up to grade ~1.05 (46°), ~2 m/s at 1.3 (52°), ~1 m/s at 1.5 (56°).
## Down and along a slope are never braked.
const STEEP_FRICTION: float = 150.0  # TUNING (not in GDD) owner Dec 1, 2026: "pretty permissive" (was 400)
## Horizontal speed at which the steep-ground brake has faded to nothing, m/s; below it the brake
## is scaled by (1 - speed / this). Near top speed (a dash-slide, ~37-40 m/s) a sheer back is
## climbed and launched from as before; a walk (7 m/s) gets 78% of the brake.
const STEEP_FREE_SPEED: float = 32.0  # TUNING (not in GDD) owner Dec 1, 2026: "avoid some of those launches unless you're at max speed"
## Walls (owner Dec 4, 2026: "I'd like to keep the boosting but not the ability to stand on the wall
## or jump up it repeatedly"): ground steeper than WALL_GRADE_LO starts to be a wall, fully one from
## WALL_GRADE_HI (a smooth blend between, so nothing flips tick to tick). On a wall the necromancer
## moves as a slide whatever is held (slide friction and gravity's pull along the slope; no running,
## no standing, no stopping brake), cannot jump or re-jump (and no coyote jump after leaving one),
## and rising speed above RISE_SOFT_CAP bleeds off as in the air: carried speed takes him up as far
## as that allows and he slides back down. Every face MapGen means to be ridden up stays under
## MapData.RIDE_GRADE (0.55, plus the hills' ~0.28 at the very worst); the upper parts of pipe walls,
## quarter-pipes and bowls, ramp sides and the rim are walls.
## Grade (rise per m, unitless) where ground starts to be a wall: STEEP_GRADE (0.8 = 39°), where the
## steep-ground brake already began (that brake fades out as the wall blend comes in).
const WALL_GRADE_LO: float = 0.8  # TUNING (not in GDD)
## Grade from which ground is fully a wall (0.95 = 43.5°). Standing (or running in place) holds only up
## to a grade of ~0.88, where the run's share of the blend still matches gravity's pull.
const WALL_GRADE_HI: float = 0.95  # TUNING (not in GDD)
## A jump (or a landing re-jump) works only where the wall blend is below this, 0..1 (0.5 = grade ~0.875).
const WALL_JUMP_MAX: float = 0.5  # TUNING (not in GDD)
## Steering strength while sliding, m/s² (turns the slide without adding speed).
const SLIDE_STEER: float = 6.0  # TUNING (not in GDD)

## Air resistance: in the air and while sliding, horizontal speed v loses SPEED_DRAG * v²
## per second, 1/m (0 = none). There is no speed cap (owner decision Nov 30, 2026): the
## drag grows with the square of speed, so it is negligible at running speed, mild near
## 16-20 m/s (a fully strafed hop there still nets +0.7 to +0.5 m/s), and a hop chain settles
## where one hop's loss equals AIR_STRAFE_GAIN: v = sqrt(AIR_STRAFE_GAIN / (SPEED_DRAG * hop air time)),
## ~28 m/s. Fast speeds bleed away over seconds (1/v grows by SPEED_DRAG per second: 60 -> 40 m/s in ~5.6 s).
## Upward speed above which the vertical soft cap acts, m/s (a jump is JUMP_SPEED, well below it).
## Only rising speed is capped: falling and all horizontal speed are untouched. In the air, and on a
## wall (owner Dec 4, 2026; there only the uphill part of the speed is cut, so the climb stays on the face).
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
