## AtmosphereData: the look of each stage's world (GDD §11 art direction; §15.0 "Atmosphere and a
## finished world", owner Dec 4, 2026: "I want the map to look more finished?", "Some fog and effects
## would be nice as well"): its fog, sky, light, ground tones, hollow mist and ambient motes, one row
## per StageData id. Read only by the view (Atmosphere, the terrain mesh and shader in Main); the
## simulation, the autotest and the self-check never load it. Data only, no logic.
##
## A row (every colour is linear-ish sRGB as Godot's Color takes it; alpha unused unless noted):
##   fog_color      Color  the fog and the sky's horizon (the far rim fades into exactly this);
##   fog_begin      float  camera distance where the fog starts, m (nothing nearer is fogged at all);
##   fog_end        float  camera distance where the fog is full, m (the far rim sits beyond it);
##   fog_curve      float  shape of the fog between begin and end (Environment.fog_depth_curve; >1 = clear longer);
##   fog_max        float  the fog's strength at fog_end, 0..1 (Environment.fog_density in depth mode);
##   sky_zenith     Color  the sky straight up;
##   sky_mid        Color  the sky about 20° up (the gradient runs horizon -> mid -> zenith);
##   body_color     Color  the moon or sun disc (alpha = its strength, 0..1);
##   body_glow      Color  the halo around it, additive (alpha = strength, 0..1);
##   body_size      float  the disc's angular radius, rad;
##   body_dir       Vector2 where the disc stands: (yaw from -z toward +x, elevation), degrees;
##   stars          float  star field strength, 0..1 (0 = none);
##   cloud_color    Color  the slow cloud / smoke bands (alpha = their strength, 0..1);
##   cloud_height   float  elevation band the clouds fill, sine of the angle (0..1; they fade above it);
##   shafts         float  strength of light shafts radiating from the disc, 0..1 (0 = none);
##   light_color    Color  the directional light (the moon or sun);
##   light_energy   float  its energy, ×;
##   light_dir      Vector2 its direction: (yaw, elevation), degrees (low elevations make the terrain read);
##   ambient_color  Color  the ambient light;
##   ambient_energy float  its energy, ×;
##   wall_color     Color  ground steeper than a wall (MovementData.WALL_GRADE_LO) blends to this;
##   face_tint      Color  the rideable faces (grade ~0.3-0.75) are multiplied by this (a lighter, worn tone);
##   rim_color      Color  the outer rim above its foot blends to this;
##   tint_color     Color  a second ground tone the large-scale noise blends toward (patches of another earth / stone);
##   tint_amount    float  how far the patches go toward tint_color, 0..1;
##   noise_amount   float  brightness swing of the large-scale noise, ± share (0..0.5);
##   checker_dark   float  brightness of the darker coarse checker squares, × (replaces ViewData.CHECKER_DARK; nearer 1 = fainter);
##   checker_patch  float  share of the ground where the checker fades out under the noise, 0..1;
##   hollow_dark    float  how much a hollow (half-pipe floor, bowl) darkens at full depth, share 0..1;
##   mist_color     Color  the mist pooled in hollows (alpha = its peak strength on the ground, 0..1);
##   mist_sheet     float  strength of the drifting mist sheets above the hollows (Full only), 0..1;
##   mote_color_a   Color  ambient motes, first colour (additive; alpha = strength);
##   mote_color_b   Color  ambient motes, second colour (each mote picks a or b);
##   mote_count     int    motes in the box around the camera (Full only), count;
##   mote_size      float  a mote's radius, m;
##   mote_wind      Vector3 their drift, m/s (y > 0 rises: embers, wisps; < 0 falls: ash);
##   mote_wobble    float  sideways wander amplitude, m.
## Optional keys (absent = off; GDD §15.0 "Acts: Act II, the Black Tide"):
##   mote_rain      float  the motes streak along their own drift too, × of it (rain: 0 = streak with the camera only);
##   lightning      float  lightning flashes in the sky and on the ground (Atmosphere.update(): a double flash on a
##                         fixed rhythm of view time), strength 0..1;
##   vortex         float  the sky turns into a slow spiral of cloud round the zenith (cloud_color), strength 0..1;
##   glitter        float  gold specks glint on the ground near the camera (spilled treasure; terrain shader), 0..1;
##   water_wall     Color  a wall of standing water stands on the rim (WaterWall; alpha = opacity at its foot).
class_name AtmosphereData
extends RefCounted

## Side of the box around the camera the motes live in (each wraps inside it), m.
const MOTE_BOX: float = 36.0  # TUNING (not in GDD)
## Motes nearer the camera than this fade out (so none pops in the face), m.
const MOTE_NEAR_FADE: float = 2.0  # TUNING (not in GDD)
## A mote's streak: seconds of the camera's velocity it is stretched along (speed reads as streaks), s.
const MOTE_STREAK_TIME: float = 0.035  # TUNING (not in GDD)
## Longest streak, m (a Grave Step at 40 m/s caps here).
const MOTE_STREAK_MAX: float = 2.2  # TUNING (not in GDD)
## Grid step of the hollow test on the terrain mesh: a vertex is compared with the average height
## this many mesh quads away in four directions, quads.
const HOLLOW_REACH: int = 5  # TUNING (not in GDD)
## Height below that average at which a hollow counts as full depth, m.
const HOLLOW_FULL: float = 3.0  # TUNING (not in GDD)
## Share of the ground mist's colour that glows on its own (mist in a shaded hollow still reads), 0..1.
const MIST_GLOW: float = 0.35  # TUNING (not in GDD)
## Grade where the ground starts to take the wall tone (fully a wall's at MovementData.WALL_GRADE_HI);
## a little under WALL_GRADE_LO so the 2 m mesh's steep triangles blend instead of showing teeth.
const WALL_TONE_GRADE: float = 0.65  # TUNING (not in GDD)
## Spacing of the candidate spots for mist sheets, m.
const MIST_SPACING: float = 10.0  # TUNING (not in GDD)
## Hollow depth (0..1) a spot needs to get mist sheets.
const MIST_MIN_HOLLOW: float = 0.45  # TUNING (not in GDD)
## Most mist sheets on a map (a sheet is one quad; three layers per spot), count.
const MIST_CAP: int = 360  # TUNING (not in GDD)
## Radius of one mist sheet, m.
const MIST_RADIUS: float = 7.0  # TUNING (not in GDD)
## Heights of the stacked sheets above the ground at their spot, m.
const MIST_LAYERS: PackedFloat32Array = [0.35, 1.0, 1.8]  # TUNING (not in GDD)
## Scale of the large ground noise: the coarse octave's cell, m.
const NOISE_SCALE: float = 46.0  # TUNING (not in GDD)
## Steps the ground noise is cut into (a chunky, pixel-art-adjacent look rather than a smooth one).
const NOISE_STEPS: float = 5.0  # TUNING (not in GDD)
## How long the fade through the fog colour lasts when a stage starts, s.
const ARRIVAL_FADE: float = 1.6  # TUNING (not in GDD)
## How long the arrival title card shows (it fades out over its last third), s.
const ARRIVAL_TITLE: float = 3.2  # TUNING (not in GDD)

## Seconds the arrival title takes to fade in, s.
const ARRIVAL_TITLE_IN: float = 0.4  # TUNING (not in GDD)
## Outline of the arrival title, px.
const ARRIVAL_OUTLINE: int = 8  # TUNING (not in GDD)
## Camera speed above which a frame's move counts as a teleport (no streak), m/s.
const MOTE_TELEPORT_SPEED: float = 150.0  # TUNING (not in GDD)
## Smoothing time of the camera velocity the motes streak along, s.
const MOTE_VEL_SMOOTH: float = 0.08  # TUNING (not in GDD)
## The moon / sun casts a real shadow map on Full (desktop). Measured under xvfb + llvmpipe it costs
## ~30 ms a frame (+25-35%) even at 2048 px; on a real GPU it is a small depth pass.
const SHADOWS: bool = true  # TUNING (not in GDD)
## The same on the Web build: off (no GPU to measure it on here, and phone-class GPUs pay most for it).
const SHADOWS_WEB: bool = false  # TUNING (not in GDD)
## Side of the directional shadow map, px (4096, the engine's default, cost llvmpipe ~25 ms more and
## looked the same over SHADOW_DISTANCE).
const SHADOW_MAP_SIZE: int = 2048  # TUNING (not in GDD)
## Distance from the camera the directional shadow map covers, m (short: only the fight around the necromancer).
const SHADOW_DISTANCE: float = 45.0  # TUNING (not in GDD)

## Lightning (row "lightning"): the rhythms of strikes, s between two (each its own; they overlap at times).
const FLASH_PERIODS: Array[float] = [7.3, 11.9]  # TUNING (not in GDD)
## How fast a flash dies, 1/s (e-folding).
const FLASH_DECAY: float = 9.0  # TUNING (not in GDD)
## The second flash of a strike comes this long after the first, s.
const FLASH_SECOND: float = 0.18  # TUNING (not in GDD)
## Ambient light energy a full flash adds, ×.
const FLASH_AMBIENT: float = 1.4  # TUNING (not in GDD)
## Sun light energy a full flash adds, ×.
const FLASH_LIGHT: float = 1.2  # TUNING (not in GDD)
## The wall of standing water (row "water_wall") stands this far outside the rim's foot, m (on the rim's curve).
const WATER_WALL_INSET: float = 14.0  # TUNING (not in GDD)
## Its top is this far above the rim's top, m.
const WATER_WALL_TOP: float = 30.0  # TUNING (not in GDD)
## Segments round the wall, count.
const WATER_WALL_SEGMENTS: int = 160  # TUNING (not in GDD)

## The rows, keyed by StageData id.
const ROWS: Dictionary = {
	# Cold night, a pale moon, teal-grey fog, soul wisps.
	"graveyard": {
		"fog_color": Color(0.20, 0.26, 0.29),  # TUNING (not in GDD)
		"fog_begin": 55.0,  # TUNING (not in GDD)
		"fog_end": 290.0,  # TUNING (not in GDD)
		"fog_curve": 0.6,  # TUNING (not in GDD)
		"fog_max": 1.0,  # TUNING (not in GDD)
		"sky_zenith": Color(0.015, 0.02, 0.05),  # TUNING (not in GDD)
		"sky_mid": Color(0.07, 0.10, 0.15),  # TUNING (not in GDD)
		"body_color": Color(0.92, 0.95, 1.0, 1.0),  # TUNING (not in GDD)
		"body_glow": Color(0.45, 0.6, 0.7, 0.55),  # TUNING (not in GDD)
		"body_size": 0.035,  # TUNING (not in GDD)
		"body_dir": Vector2(-35.0, 24.0),  # TUNING (not in GDD)
		"stars": 1.0,  # TUNING (not in GDD)
		"cloud_color": Color(0.10, 0.13, 0.17, 0.75),  # TUNING (not in GDD)
		"cloud_height": 0.45,  # TUNING (not in GDD)
		"shafts": 0.0,  # TUNING (not in GDD)
		"light_color": Color(0.66, 0.76, 0.95),  # TUNING (not in GDD)
		"light_energy": 1.15,  # TUNING (not in GDD)
		"light_dir": Vector2(-35.0, 26.0),  # TUNING (not in GDD), from the moon
		"ambient_color": Color(0.38, 0.46, 0.58),  # TUNING (not in GDD)
		"ambient_energy": 0.7,  # TUNING (not in GDD)
		"wall_color": Color(0.27, 0.29, 0.33),  # TUNING (not in GDD): dark slate
		"face_tint": Color(1.08, 1.06, 1.02),  # TUNING (not in GDD)
		"rim_color": Color(0.24, 0.27, 0.30),  # TUNING (not in GDD)
		"tint_color": Color(0.30, 0.38, 0.30),  # TUNING (not in GDD): mossy patches
		"tint_amount": 0.45,  # TUNING (not in GDD)
		"noise_amount": 0.16,  # TUNING (not in GDD)
		"checker_dark": 0.88,  # TUNING (not in GDD)
		"checker_patch": 0.55,  # TUNING (not in GDD)
		"hollow_dark": 0.35,  # TUNING (not in GDD)
		"mist_color": Color(0.55, 0.72, 0.75, 0.7),  # TUNING (not in GDD)
		"mist_sheet": 0.4,  # TUNING (not in GDD)
		"mote_color_a": Color(0.35, 1.0, 0.85, 0.85),  # GDD §11 soul-teal wisps, value TUNING
		"mote_color_b": Color(0.6, 0.75, 1.0, 0.5),  # TUNING (not in GDD): pale motes
		"mote_count": 220,  # TUNING (not in GDD)
		"mote_size": 0.07,  # TUNING (not in GDD)
		"mote_wind": Vector3(0.3, 0.35, 0.1),  # TUNING (not in GDD): wisps drift up
		"mote_wobble": 0.8,  # TUNING (not in GDD)
	},
	# Smoky dusk, a red-orange horizon and a low swollen sun, embers and ash.
	"crimson_march": {
		"fog_color": Color(0.50, 0.27, 0.20),  # TUNING (not in GDD)
		"fog_begin": 55.0,  # TUNING (not in GDD)
		"fog_end": 270.0,  # TUNING (not in GDD)
		"fog_curve": 0.6,  # TUNING (not in GDD)
		"fog_max": 1.0,  # TUNING (not in GDD)
		"sky_zenith": Color(0.08, 0.05, 0.08),  # TUNING (not in GDD)
		"sky_mid": Color(0.30, 0.13, 0.11),  # TUNING (not in GDD)
		"body_color": Color(1.0, 0.62, 0.32, 0.95),  # TUNING (not in GDD)
		"body_glow": Color(1.0, 0.45, 0.2, 0.8),  # TUNING (not in GDD)
		"body_size": 0.06,  # TUNING (not in GDD)
		"body_dir": Vector2(150.0, 7.0),  # TUNING (not in GDD): low over the horizon
		"stars": 0.0,  # TUNING (not in GDD)
		"cloud_color": Color(0.16, 0.08, 0.08, 0.85),  # TUNING (not in GDD): smoke
		"cloud_height": 0.6,  # TUNING (not in GDD)
		"shafts": 0.0,  # TUNING (not in GDD)
		"light_color": Color(1.0, 0.66, 0.44),  # TUNING (not in GDD)
		"light_energy": 1.25,  # TUNING (not in GDD)
		"light_dir": Vector2(150.0, 26.0),  # TUNING (not in GDD), from the sun (higher than the disc so the floor still lights)
		"ambient_color": Color(0.55, 0.38, 0.40),  # TUNING (not in GDD)
		"ambient_energy": 0.7,  # TUNING (not in GDD)
		"wall_color": Color(0.40, 0.27, 0.23),  # TUNING (not in GDD): dark clay
		"face_tint": Color(1.08, 1.0, 0.95),  # TUNING (not in GDD)
		"rim_color": Color(0.30, 0.20, 0.18),  # TUNING (not in GDD)
		"tint_color": Color(0.36, 0.30, 0.24),  # TUNING (not in GDD): scorched patches
		"tint_amount": 0.5,  # TUNING (not in GDD)
		"noise_amount": 0.18,  # TUNING (not in GDD)
		"checker_dark": 0.88,  # TUNING (not in GDD)
		"checker_patch": 0.6,  # TUNING (not in GDD)
		"hollow_dark": 0.2,  # TUNING (not in GDD)
		"mist_color": Color(0.45, 0.32, 0.30, 0.45),  # TUNING (not in GDD): smoke lying in the trenches
		"mist_sheet": 0.32,  # TUNING (not in GDD)
		"mote_color_a": Color(1.0, 0.5, 0.15, 0.95),  # TUNING (not in GDD): embers
		"mote_color_b": Color(0.45, 0.4, 0.4, 0.45),  # TUNING (not in GDD): ash
		"mote_count": 260,  # TUNING (not in GDD)
		"mote_size": 0.06,  # TUNING (not in GDD)
		"mote_wind": Vector3(1.2, 0.6, 0.4),  # TUNING (not in GDD): blown and rising from the fires
		"mote_wobble": 0.6,  # TUNING (not in GDD)
	},
	# A pale gold dawn haze, shafts of light, dust and light motes.
	"sanctum": {
		"fog_color": Color(0.80, 0.70, 0.52),  # TUNING (not in GDD)
		"fog_begin": 55.0,  # TUNING (not in GDD)
		"fog_end": 300.0,  # TUNING (not in GDD)
		"fog_curve": 0.6,  # TUNING (not in GDD)
		"fog_max": 1.0,  # TUNING (not in GDD)
		"sky_zenith": Color(0.36, 0.45, 0.60),  # TUNING (not in GDD)
		"sky_mid": Color(0.78, 0.72, 0.62),  # TUNING (not in GDD)
		"body_color": Color(1.0, 0.95, 0.8, 1.0),  # TUNING (not in GDD)
		"body_glow": Color(1.0, 0.85, 0.55, 0.7),  # TUNING (not in GDD)
		"body_size": 0.045,  # TUNING (not in GDD)
		"body_dir": Vector2(-120.0, 12.0),  # TUNING (not in GDD)
		"stars": 0.0,  # TUNING (not in GDD)
		"cloud_color": Color(1.0, 0.93, 0.80, 0.35),  # TUNING (not in GDD): thin bright haze bands
		"cloud_height": 0.4,  # TUNING (not in GDD)
		"shafts": 0.25,  # TUNING (not in GDD)
		"light_color": Color(1.0, 0.88, 0.68),  # TUNING (not in GDD)
		"light_energy": 1.0,  # TUNING (not in GDD)
		"light_dir": Vector2(-120.0, 24.0),  # TUNING (not in GDD), from the sun
		"ambient_color": Color(0.62, 0.60, 0.62),  # TUNING (not in GDD)
		"ambient_energy": 0.6,  # TUNING (not in GDD)
		"wall_color": Color(0.55, 0.50, 0.44),  # TUNING (not in GDD): shadowed masonry
		"face_tint": Color(1.06, 1.02, 0.92),  # TUNING (not in GDD)
		"rim_color": Color(0.62, 0.57, 0.48),  # TUNING (not in GDD)
		"tint_color": Color(0.76, 0.66, 0.50),  # TUNING (not in GDD): warmer flagstones
		"tint_amount": 0.4,  # TUNING (not in GDD)
		"noise_amount": 0.10,  # TUNING (not in GDD)
		"checker_dark": 0.93,  # TUNING (not in GDD): faint joints between flagstones
		"checker_patch": 0.45,  # TUNING (not in GDD): paved, the checker holds more
		"hollow_dark": 0.3,  # TUNING (not in GDD)
		"mist_color": Color(1.0, 0.92, 0.75, 0.40),  # TUNING (not in GDD): bright haze in the bowl
		"mist_sheet": 0.3,  # TUNING (not in GDD)
		"mote_color_a": Color(1.0, 0.9, 0.6, 0.7),  # TUNING (not in GDD): light motes
		"mote_color_b": Color(0.85, 0.78, 0.65, 0.4),  # TUNING (not in GDD): dust
		"mote_count": 200,  # TUNING (not in GDD)
		"mote_size": 0.05,  # TUNING (not in GDD)
		"mote_wind": Vector3(0.25, 0.08, -0.15),  # TUNING (not in GDD): hanging in the air
		"mote_wobble": 0.5,  # TUNING (not in GDD)
	},
	# The Smugglers' Cove: dusk on the beach, a violet-to-amber sky and a low sun behind the cliffs, sea fog lying
	# in the hollows and the channels, lantern light, gull feathers and sea spray drifting in off the water.
	"cove": {
		"fog_color": Color(0.42, 0.34, 0.40),  # TUNING (not in GDD): dusk haze over the sea
		"fog_begin": 45.0,  # TUNING (not in GDD)
		"fog_end": 260.0,  # TUNING (not in GDD)
		"fog_curve": 0.6,  # TUNING (not in GDD)
		"fog_max": 1.0,  # TUNING (not in GDD)
		"sky_zenith": Color(0.08, 0.07, 0.17),  # TUNING (not in GDD)
		"sky_mid": Color(0.40, 0.24, 0.30),  # TUNING (not in GDD)
		"body_color": Color(1.0, 0.68, 0.40, 0.95),  # TUNING (not in GDD): the sun going down
		"body_glow": Color(1.0, 0.50, 0.32, 0.75),  # TUNING (not in GDD)
		"body_size": 0.07,  # TUNING (not in GDD)
		"body_dir": Vector2(70.0, 5.0),  # TUNING (not in GDD): low over the cliffs
		"stars": 0.35,  # TUNING (not in GDD): the first stars
		"cloud_color": Color(0.30, 0.18, 0.26, 0.6),  # TUNING (not in GDD)
		"cloud_height": 0.4,  # TUNING (not in GDD)
		"shafts": 0.15,  # TUNING (not in GDD)
		"light_color": Color(1.0, 0.80, 0.66),  # TUNING (not in GDD)
		"light_energy": 1.1,  # TUNING (not in GDD)
		"light_dir": Vector2(70.0, 22.0),  # TUNING (not in GDD), from the sun
		"ambient_color": Color(0.50, 0.48, 0.62),  # TUNING (not in GDD)
		"ambient_energy": 0.75,  # TUNING (not in GDD)
		"wall_color": Color(0.30, 0.27, 0.30),  # TUNING (not in GDD): dark cliff rock
		"face_tint": Color(1.08, 1.04, 0.98),  # TUNING (not in GDD)
		"rim_color": Color(0.27, 0.24, 0.28),  # TUNING (not in GDD): the sea cliffs
		"tint_color": Color(0.70, 0.66, 0.56),  # TUNING (not in GDD): dry sand patches
		"tint_amount": 0.5,  # TUNING (not in GDD)
		"noise_amount": 0.12,  # TUNING (not in GDD)
		"checker_dark": 0.93,  # TUNING (not in GDD)
		"checker_patch": 0.65,  # TUNING (not in GDD)
		"hollow_dark": 0.25,  # TUNING (not in GDD)
		"mist_color": Color(0.80, 0.78, 0.86, 0.75),  # TUNING (not in GDD): sea fog lying low
		"mist_sheet": 0.55,  # TUNING (not in GDD)
		"mote_color_a": Color(1.0, 0.85, 0.55, 0.8),  # TUNING (not in GDD): lantern-lit spray
		"mote_color_b": Color(0.92, 0.92, 1.0, 0.55),  # TUNING (not in GDD): gull feathers, foam
		"mote_count": 240,  # TUNING (not in GDD)
		"mote_size": 0.07,  # TUNING (not in GDD)
		"mote_wind": Vector3(2.2, -0.15, 0.8),  # TUNING (not in GDD): blown in off the sea
		"mote_wobble": 1.0,  # TUNING (not in GDD)
	},
	# The Wrecked Fleet: storm-lit noon-dark, slate clouds, heavy rain, lightning; the wreckage glints with spilled gold.
	"fleet": {
		"fog_color": Color(0.24, 0.27, 0.30),  # TUNING (not in GDD): rain haze
		"fog_begin": 35.0,  # TUNING (not in GDD)
		"fog_end": 230.0,  # TUNING (not in GDD)
		"fog_curve": 0.7,  # TUNING (not in GDD)
		"fog_max": 1.0,  # TUNING (not in GDD)
		"sky_zenith": Color(0.07, 0.08, 0.10),  # TUNING (not in GDD)
		"sky_mid": Color(0.17, 0.19, 0.22),  # TUNING (not in GDD)
		"body_color": Color(0.85, 0.88, 0.92, 0.25),  # TUNING (not in GDD): the sun barely through the storm
		"body_glow": Color(0.6, 0.65, 0.7, 0.3),  # TUNING (not in GDD)
		"body_size": 0.05,  # TUNING (not in GDD)
		"body_dir": Vector2(-20.0, 55.0),  # TUNING (not in GDD): high noon behind the clouds
		"stars": 0.0,  # TUNING (not in GDD)
		"cloud_color": Color(0.12, 0.13, 0.16, 0.95),  # TUNING (not in GDD): storm clouds
		"cloud_height": 0.8,  # TUNING (not in GDD)
		"shafts": 0.0,  # TUNING (not in GDD)
		"light_color": Color(0.82, 0.82, 0.84),  # TUNING (not in GDD)
		"light_energy": 0.95,  # TUNING (not in GDD)
		"light_dir": Vector2(-20.0, 40.0),  # TUNING (not in GDD)
		"ambient_color": Color(0.42, 0.47, 0.54),  # TUNING (not in GDD)
		"ambient_energy": 0.75,  # TUNING (not in GDD)
		"wall_color": Color(0.26, 0.19, 0.14),  # TUNING (not in GDD): dark hull timber
		"face_tint": Color(1.12, 1.04, 0.94),  # TUNING (not in GDD): worn deck planks
		"rim_color": Color(0.22, 0.24, 0.26),  # TUNING (not in GDD)
		"tint_color": Color(0.33, 0.31, 0.27),  # TUNING (not in GDD): tar and wet patches
		"tint_amount": 0.5,  # TUNING (not in GDD)
		"noise_amount": 0.14,  # TUNING (not in GDD)
		"checker_dark": 0.92,  # TUNING (not in GDD): faint plank seams
		"checker_patch": 0.5,  # TUNING (not in GDD)
		"hollow_dark": 0.35,  # TUNING (not in GDD)
		"mist_color": Color(0.52, 0.58, 0.62, 0.5),  # TUNING (not in GDD): spray in the craters
		"mist_sheet": 0.3,  # TUNING (not in GDD)
		"mote_color_a": Color(0.70, 0.78, 0.90, 0.55),  # TUNING (not in GDD): rain
		"mote_color_b": Color(0.80, 0.85, 0.95, 0.4),  # TUNING (not in GDD): rain
		"mote_count": 700,  # TUNING (not in GDD): heavy rain
		"mote_size": 0.035,  # TUNING (not in GDD)
		"mote_wind": Vector3(3.0, -17.0, 1.5),  # TUNING (not in GDD): falling hard, blown
		"mote_wobble": 0.1,  # TUNING (not in GDD)
		"mote_rain": 2.2,  # TUNING (not in GDD): streaks along the fall
		"lightning": 1.0,  # TUNING (not in GDD)
		"glitter": 1.0,  # TUNING (not in GDD): spilled treasure on the sand
	},
	# The Maelstrom: the sea floor laid bare under a dark vortex; green-blue light through the wall of standing water;
	# swirling mist; drifting silt and pale sea-sparks.
	"maelstrom": {
		"fog_color": Color(0.10, 0.24, 0.26),  # TUNING (not in GDD): green-blue water light
		"fog_begin": 50.0,  # TUNING (not in GDD)
		"fog_end": 330.0,  # TUNING (not in GDD): the far wall of water stays in sight
		"fog_curve": 0.6,  # TUNING (not in GDD)
		"fog_max": 0.95,  # TUNING (not in GDD)
		"sky_zenith": Color(0.01, 0.02, 0.04),  # TUNING (not in GDD): the eye of the vortex
		"sky_mid": Color(0.06, 0.14, 0.17),  # TUNING (not in GDD)
		"body_color": Color(0.7, 0.95, 0.9, 0.0),  # TUNING (not in GDD): no sun
		"body_glow": Color(0.3, 0.8, 0.75, 0.0),  # TUNING (not in GDD)
		"body_size": 0.04,  # TUNING (not in GDD)
		"body_dir": Vector2(0.0, 80.0),  # TUNING (not in GDD)
		"stars": 0.0,  # TUNING (not in GDD)
		"cloud_color": Color(0.16, 0.30, 0.33, 0.9),  # TUNING (not in GDD): the vortex's cloud arms
		"cloud_height": 0.7,  # TUNING (not in GDD)
		"shafts": 0.0,  # TUNING (not in GDD)
		"light_color": Color(0.55, 0.90, 0.85),  # TUNING (not in GDD): light through the water
		"light_energy": 1.0,  # TUNING (not in GDD)
		"light_dir": Vector2(150.0, 34.0),  # TUNING (not in GDD)
		"ambient_color": Color(0.30, 0.50, 0.55),  # TUNING (not in GDD)
		"ambient_energy": 0.85,  # TUNING (not in GDD)
		"wall_color": Color(0.16, 0.24, 0.26),  # TUNING (not in GDD): scoured rock
		"face_tint": Color(1.06, 1.10, 1.08),  # TUNING (not in GDD)
		"rim_color": Color(0.14, 0.30, 0.33),  # TUNING (not in GDD): under the water wall
		"tint_color": Color(0.24, 0.32, 0.24),  # TUNING (not in GDD): weed patches
		"tint_amount": 0.5,  # TUNING (not in GDD)
		"noise_amount": 0.16,  # TUNING (not in GDD)
		"checker_dark": 0.9,  # TUNING (not in GDD)
		"checker_patch": 0.6,  # TUNING (not in GDD)
		"hollow_dark": 0.3,  # TUNING (not in GDD)
		"mist_color": Color(0.45, 0.80, 0.78, 0.6),  # TUNING (not in GDD): swirling sea mist
		"mist_sheet": 0.5,  # TUNING (not in GDD)
		"mote_color_a": Color(0.45, 1.0, 0.85, 0.8),  # TUNING (not in GDD): sea-sparks
		"mote_color_b": Color(0.6, 0.7, 0.65, 0.45),  # TUNING (not in GDD): silt
		"mote_count": 300,  # TUNING (not in GDD)
		"mote_size": 0.06,  # TUNING (not in GDD)
		"mote_wind": Vector3(-2.5, 0.3, 2.5),  # TUNING (not in GDD): carried round by the whirl
		"mote_wobble": 1.2,  # TUNING (not in GDD)
		"vortex": 1.0,  # TUNING (not in GDD)
		"water_wall": Color(0.12, 0.45, 0.48, 0.8),  # TUNING (not in GDD)
	},
}
