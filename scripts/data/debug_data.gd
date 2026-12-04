## DebugData: numbers of the debug menu (GDD §15.0 "Debug menu"): the keys that toggle it,
## the spawn counts and distance, the cheat amounts and the panel's size. Read by
## DebugMenu and DebugCheats. Data only, no logic.
class_name DebugData
extends RefCounted

## Keys that open and close the menu (physical keycodes; neither is bound by InputSetup).
const TOGGLE_KEYS: Array[int] = [KEY_F1, KEY_QUOTELEFT]  # TUNING (not in GDD), owner brief: F1 and backquote
## Enemies per spawn button, one button each.
const SPAWN_COUNTS: Array[int] = [1, 10, 50]  # TUNING (not in GDD), owner brief
## Distance from the necromancer at which debug enemies appear, m.
const SPAWN_DISTANCE: float = 7.0  # TUNING (not in GDD)
## Angle between two successive debug spawns around the necromancer, rad (golden angle: an even spread, no RNG).
const SPAWN_ANGLE_STEP: float = 2.39996  # TUNING (not in GDD)
## Extra distance per ring of debug spawns, m (every SPAWN_RING spawns step outward, so 50 do not stack).
const SPAWN_RING_STEP: float = 1.2  # TUNING (not in GDD)
## Debug spawns per ring before the next ring steps outward, count.
const SPAWN_RING: int = 12  # TUNING (not in GDD)
## Sweeps "kill all" makes, at most (a splitting enemy's children die in the next sweep), count.
const KILL_PASSES: int = 4  # TUNING (not in GDD)
## Gold one "+gold" press gives.
const GOLD: int = 100  # TUNING (not in GDD), owner brief
## Levels the "+10" button of a weapon or tome row adds at once (each through the normal level-up, so caps hold).
const LEVEL_JUMP: int = 10  # TUNING (not in GDD), added Dec 4, 2026 with the 50 / 99 caps
## Seconds one "skip clock" press moves the run forward, s.
const SKIP_SECONDS: float = 60.0  # TUNING (not in GDD), owner brief
## Levels the two "+level" buttons give.
const LEVEL_STEPS: Array[int] = [1, 10]  # TUNING (not in GDD), owner brief

## Panel size, px (in a 1280 × 720 window it ends above the weapon slots and left of the clock).
const PANEL_SIZE: Vector2 = Vector2(620, 455)  # TUNING (not in GDD)
## Panel distance from the window's top-left corner, px (below the HP bar and the boss bar).
const PANEL_POS: Vector2 = Vector2(16, 128)  # TUNING (not in GDD)
## Font size of the menu's text, px.
const FONT_SIZE: int = 19  # TUNING (not in GDD)
## Panel background colour.
const PANEL_COLOR: Color = Color(0.06, 0.07, 0.1, 0.92)  # TUNING (not in GDD)
## Button background, and on hover (the default theme's buttons vanish on the dark panel).
const BUTTON_COLOR: Color = Color(0.2, 0.22, 0.3)  # TUNING (not in GDD)
## See BUTTON_COLOR.
const BUTTON_HOVER: Color = Color(0.3, 0.34, 0.46)  # TUNING (not in GDD)
## Colour of the HUD's DEBUG tag once a cheat was used.
const TAG_COLOR: Color = Color(1.0, 0.55, 0.2)  # TUNING (not in GDD)
