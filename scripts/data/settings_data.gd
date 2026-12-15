## SettingsData: the player's settings (GDD §15.0 "Settings screen"): their defaults, ranges and
## steps, and the version of the save's settings section (a section with another version, a
## missing or corrupt file, a wrong type all give the defaults; a value out of range is clamped).
## Kept by SaveGame, applied by Main, edited on SettingsMenu; the simulation and the autotest never
## read any of it. Data only, no logic.
class_name SettingsData
extends RefCounted

## Version of the save's [settings] section (another version falls back to DEFAULTS).
const VERSION: int = 1  # TUNING (not in GDD)

## Every setting and its default:
##   master, music, sfx  float  bus volume, linear 0..1 (0 mutes the bus);
##   sensitivity         float  mouse look, × ViewData.MOUSE_SENSITIVITY, RANGES["sensitivity"];
##   invert_y            bool   up on the mouse / stick looks down;
##   fov                 float  the camera's resting field of view, degrees (the speed widening and
##                              the Grave Step kick go on top); default = ViewData.CAM_FOV;
##   fullscreen          bool   desktop: restored at launch; the Web follows the browser's real state
##                              and never restores it (a page cannot go fullscreen without a click);
##   effects             bool   the combat effects (WorldFx) are drawn;
##   models              bool   rigged 3D models and props (off = billboards for every figure);
##   warder              bool   Crypt Warder skin for the unevolved Grave Mender.
##   atmosphere          bool   Atmosphere Full (true: motes, hollow mist, the shadow map) or Low
##                              (false: the fog, sky and light only; AtmosphereData).
const DEFAULTS: Dictionary = {  # TUNING (not in GDD)
	"master": 1.0,
	"music": 0.7,
	"sfx": 0.8,
	"sensitivity": 1.0,
	"invert_y": false,
	"fov": 70.0,
	"fullscreen": false,
	"effects": true,
	"models": true,
	"warder": false,
	"atmosphere": true,
}

## Range of each float setting: [min, max, slider step].
const RANGES: Dictionary = {  # TUNING (not in GDD)
	"master": [0.0, 1.0, 0.05],
	"music": [0.0, 1.0, 0.05],
	"sfx": [0.0, 1.0, 0.05],
	"sensitivity": [0.25, 3.0, 0.05],
	"fov": [60.0, 85.0, 1.0],
}

## Label of each setting on the screen, in screen order.
const LABELS: Dictionary = {  # TUNING (not in GDD)
	"master": "Master volume",
	"music": "Music",
	"sfx": "Sound effects",
	"sensitivity": "Mouse sensitivity",
	"invert_y": "Invert look up / down",
	"fov": "Field of view",
	"fullscreen": "Fullscreen",
	"effects": "Combat effects",
	"models": "3D models (off = billboards)",
	"warder": "Grave Mender uses Crypt Warder skin",
	"atmosphere": "Atmosphere: full (off = low: fog and sky only)",
}

## Size of the settings panel, px (inside 1280 × 720).
const PANEL_SIZE: Vector2 = Vector2(760, 0)  # TUNING (not in GDD)
## Width of a slider, px.
const SLIDER_WIDTH: float = 320.0  # TUNING (not in GDD)
## Opacity of the backdrop when the settings open over a run (the title's is opaque), 0..1.
const RUN_BACKDROP_ALPHA: float = 0.85  # TUNING (not in GDD)
