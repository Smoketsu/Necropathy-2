## ViewData: camera, sprite and look numbers for the 3D view (GDD §3 camera, §11
## art direction). Nothing here touches the simulation. Data only, no logic.
class_name ViewData
extends RefCounted

## Browser budgets for the 3D pass only, in pixels. Canvas controls keep their original resolution.
const WEB_PIXELS: float = 1280.0 * 720.0  # TUNING (not in GDD)
## Optional ?lite budget for software-rendered or memory-limited browsers.
const WEB_LITE_PIXELS: float = 640.0 * 360.0  # TUNING (not in GDD)
## Minimum fraction of each viewport dimension to retain on high-density screens.
const WEB_MIN_SCALE: float = 0.25  # TUNING (not in GDD)

## World size of one sprite pixel, m (a 50 px N1 figure stands ~1.8 m tall).
const PIXEL_SIZE: float = 0.036  # TUNING (not in GDD)
## Camera distance behind the necromancer's head, m.
const CAM_DISTANCE: float = 8.5  # TUNING (not in GDD)
## Height of the camera's look-at point above the necromancer's feet, m.
const CAM_PIVOT_HEIGHT: float = 1.6  # TUNING (not in GDD)
## Starting camera pitch, rad (negative looks down).
const CAM_PITCH_START: float = -0.45  # TUNING (not in GDD)
## Lowest and highest camera pitch, rad.
const CAM_PITCH_MIN: float = -1.2  # TUNING (not in GDD)
## See CAM_PITCH_MIN.
const CAM_PITCH_MAX: float = 0.35  # TUNING (not in GDD)
## The camera stays at least this high above the ground under it, m.
const CAM_GROUND_CLEARANCE: float = 0.6  # TUNING (not in GDD)
## Mouse look sensitivity, rad per pixel of mouse motion.
const MOUSE_SENSITIVITY: float = 0.0022  # TUNING (not in GDD) owner request Dec 1, 2026: look was too fast (was 0.0035)
## Right-stick look speed at full tilt, rad/s.
const STICK_LOOK_SPEED: float = 3.0  # TUNING (not in GDD)
## Camera field of view, degrees (vertical).
const CAM_FOV: float = 70.0  # TUNING (not in GDD)

## Ghost colour: soul-teal, additive; alpha is the ghost's strength (GDD §11).
const GHOST_TINT: Color = Color(0.35, 1.0, 0.85, 0.5)  # GDD §11 (soul-teal), value TUNING
## Side of one checker square on the ground, m (lets the eye read speed).
const CHECKER_SIZE: float = 4.0  # TUNING (not in GDD)

# --- Sense of speed (all view only; nothing here reaches the simulation) ------------

## Horizontal speed at which the speed effects begin, m/s (just above RUN_SPEED, so running stays calm).
const SPEED_FX_START: float = 7.5  # TUNING (not in GDD)
## Horizontal speed at which the speed effects are full, m/s (the best ramp lines; was 24 under the
## old 16 m/s soft cap, stretched Nov 30, 2026 so 25, 40 and 60 m/s still look different).
const SPEED_FX_FULL: float = 60.0  # TUNING (not in GDD)
## Shape of the speed effects between SPEED_FX_START and SPEED_FX_FULL, exponent (1 = linear, <1 =
## more effect early; 0.5 gives about 0.55 / 0.8 / 1.0 of the full effect at 25 / 40 / 60 m/s).
const SPEED_FX_CURVE: float = 0.5  # TUNING (not in GDD)
## Smoothing time of the speed effects (FOV, pull-back, streaks), s.
const SPEED_FX_SMOOTH: float = 0.15  # TUNING (not in GDD)
## Camera field of view at full speed effect, degrees (vertical; CAM_FOV at rest).
const CAM_FOV_FAST: float = 86.0  # TUNING (not in GDD)
## Extra field of view during a Grave Step, degrees (on top of the speed widening).
const CAM_FOV_STEP_KICK: float = 8.0  # TUNING (not in GDD)
## Extra camera distance at full speed effect, m (the camera falls back a little).
const CAM_PULLBACK: float = 1.2  # TUNING (not in GDD)
## A jump of the necromancer or the camera target farther than this in one step is a teleport
## (a new run): the view snaps there instead of gliding or interpolating, m.
const CAM_TELEPORT_DISTANCE: float = 30.0  # TUNING (not in GDD)
## Time constant of the camera's follow lag, s (at 20 m/s it trails ~1 m; 0 = rigid).
const CAM_FOLLOW_LAG: float = 0.05  # TUNING (not in GDD)
## Most camera roll from moving sideways across the view, rad (~3°).
const CAM_ROLL_MAX: float = 0.055  # TUNING (not in GDD)
## Sideways speed (across the camera) that gives the full roll, m/s.
const CAM_ROLL_REF: float = 12.0  # TUNING (not in GDD)
## Smoothing time of the roll, s.
const CAM_ROLL_SMOOTH: float = 0.2  # TUNING (not in GDD)
## Landing dip: only falls faster than this dip the camera, m/s (a flat hop lands at ~8.5, so hop chains do not bob).
const LAND_DIP_MIN_FALL: float = 10.0  # TUNING (not in GDD)
## Landing dip per m/s of fall speed above LAND_DIP_MIN_FALL, m.
const LAND_DIP_PER_MPS: float = 0.05  # TUNING (not in GDD)
## Deepest landing dip, m.
const LAND_DIP_MAX: float = 0.45  # TUNING (not in GDD)
## Time constant of the dip's recovery, s.
const LAND_DIP_RECOVER: float = 0.12  # TUNING (not in GDD)

## Speed streaks (additive lines at the screen edges, no screen-reading shader).
## Number of streak lines.
const STREAK_COUNT: int = 56  # TUNING (not in GDD)
## Horizontal speed at which streaks start to show, m/s (above the run).
const STREAK_START: float = 11.0  # TUNING (not in GDD)
## Where streaks start, share of the half screen diagonal from the vanishing point (0..1; keeps the centre clear).
const STREAK_INNER: float = 0.5  # TUNING (not in GDD)
## Where streaks leave the screen, share of the half diagonal (past 1 = off screen).
const STREAK_OUTER: float = 1.15  # TUNING (not in GDD)
## Longest streak at full strength, share of the half diagonal.
const STREAK_LENGTH: float = 0.3  # TUNING (not in GDD)
## Streak passes per second at full strength (each streak's own rate varies ±40%).
const STREAK_RATE: float = 2.2  # TUNING (not in GDD)
## Streak line width, px.
const STREAK_WIDTH: float = 3.0  # TUNING (not in GDD)
## Streak colour (pale soul-teal); alpha is the brightest at full strength.
const STREAK_COLOR: Color = Color(0.75, 1.0, 0.95, 0.45)  # TUNING (not in GDD)
## How far ahead along the motion the streaks' vanishing point is taken, m.
const STREAK_AIM_DISTANCE: float = 60.0  # TUNING (not in GDD)

## Fine ground detail near the camera (a hashed 0.5 m pattern that whips past at speed).
## Side of one fine ground cell, m.
const FINE_SIZE: float = 0.5  # TUNING (not in GDD)
## Darkest a fine cell gets, share of the ground colour (0 = no detail).
const FINE_CONTRAST: float = 0.16  # TUNING (not in GDD)
## Distance from the camera at which the fine detail starts to fade, m.
const FINE_FADE_NEAR: float = 14.0  # TUNING (not in GDD)
## Distance from the camera past which the fine detail is gone (stops shimmer), m.
const FINE_FADE_FAR: float = 34.0  # TUNING (not in GDD)

## Ground clutter: upright billboards placed by a pure hash of their grid cell
## (decoration only: no collision, no simulation state).
## Side of one clutter cell, m (at most one item per cell).
const CLUTTER_CELL: float = 2.0  # TUNING (not in GDD)
## Clutter kinds: [sprite path, chance per cell 0..1, scale ×]. Chances add up to the
## share of filled cells (~0.39); scale is on top of PIXEL_SIZE.
const CLUTTER_KINDS: Array = [
	["res://assets/sprites/clutter/grass_1.png", 0.11, 1.6],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/grass_2.png", 0.08, 1.6],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/grass_3.png", 0.08, 1.6],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/skull.png", 0.025, 1.2],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/bones.png", 0.03, 1.2],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/gravestone_s.png", 0.025, 1.0],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/grave_cross_s.png", 0.012, 1.0],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/standing_stone_s.png", 0.01, 1.0],  # TUNING (not in GDD)
	["res://assets/sprites/clutter/dead_tree.png", 0.006, 1.3],  # TUNING (not in GDD)
]
## No clutter stands where the ground is steeper than this grade (rise per m): pipe walls, the rim
## and ramp sides stay clean, and nothing hangs off a face.
const CLUTTER_MAX_GRADE: float = 0.55  # TUNING (not in GDD)
## Clutter with a 3D prop (gravestones, stones, trees) stays off ground a feature raises or digs by
## more than this, m (no gravestone in a pipe's floor or on a ramp's run).
const CLUTTER_PROP_MAX_FEATURE: float = 0.3  # TUNING (not in GDD)
## Clutter stays this far from the necromancer's start, m (keeps the first screen readable).
const CLUTTER_CLEAR_START: float = 4.0  # TUNING (not in GDD)

# --- Billboards of the run (M1) -------------------------------------------------

## Sprite path of a soul crystal.
const CRYSTAL_SPRITE: String = "res://assets/sprites/pickups/xp_crystal_s.png"  # TUNING (not in GDD)
## Sprite path of a gold drop.
const GOLD_SPRITE: String = "res://assets/sprites/pickups/gold.png"  # TUNING (not in GDD)
## Size of a pickup's billboard against the pixel scale, ×.
const PICKUP_SCALE: float = 1.6  # TUNING (not in GDD)
## Most map objects of one sprite drawn at once.
const OBJECT_CAP: int = 256  # TUNING (not in GDD)

## Most weapon bodies (Orb Shield's orbs, Weapon.bodies()) drawn per sprite, count.
const BODY_CAP: int = 16  # TUNING (not in GDD), 7 orbs at most today
## Most props of one sprite drawn at once (Weapon.props(): mines, wheels, wall spikes), count.
const PROP_CAP: int = 64  # TUNING (not in GDD): 16 mines, 6 wheels or 3 walls of ~11 spikes at most today
## Drawn size of a weapon prop by its sprite, × the sprite's pixel size (missing: 1). N1's mine is a 10 px
## pickup-sized sprite and its corpse a 12 px decal (both enlarged), its Ophan a 52 px enemy (the wheel here is
## waist high).
const PROP_SCALES: Dictionary = {  # TUNING (not in GDD)
	"res://assets/sprites/spells/bone_mine.png": 2.2,
	"res://assets/sprites/spells/corpse_charge.png": 1.8,
	"res://assets/sprites/spells/ophan.png": 0.7,
	"res://assets/sprites/spells/undertow_crest.png": 2.0,
	"res://assets/sprites/spells/guardian_fist.png": 1.8,
}
## Height a weapon body's sprite is lowered by so its middle sits on the body, m (half an 18 px orb).
const BODY_SPRITE_DROP: float = 0.32  # TUNING (not in GDD)
## Drawn size of a ghost billboard by weapon id, × its sprite's pixel size (a class missing here: 1). N1's 88-100 px
## Abomination and Colossus would stand 3.2-3.6 m tall right over the necromancer on the small ring; scaled they
## still tower over the 1.6 m warriors.
const GHOST_SCALES: Dictionary = {"corpse_abomination": 0.62, "crypt_gargoyle": 0.85, "spawn_of_the_deep": 0.75}  # TUNING (not in GDD); the Spawn of the Deep (64 px wide) like the Abomination
