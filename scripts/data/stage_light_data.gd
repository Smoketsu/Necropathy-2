## Lighting for terrain, decorative lights and character contact. Visual tuning only.
extends RefCounted

## Shadow radius is based on collision size in metres, with extra room for boots.
const BOOT_MARGIN: float = 0.18  # TUNING (not in GDD)
## Radius of the rider's contact in metres.
const RIDER_RADIUS: float = 0.86  # TUNING (not in GDD)
## One in this many grave crosses supports a soul flame.
const SOUL_SPACING: int = 5  # TUNING (not in GDD)
## Width from the central terrain sample to a contact patch edge, in quads.
const CONTACT_CELLS: int = 2  # TUNING (not in GDD)
## Width from the central terrain sample to a light pool edge, in quads.
const POOL_CELLS: int = 4  # TUNING (not in GDD)
## Keep shadows local to the camera. Distant enemies blend into the depth fog.
const SHADOW_RANGE: float = 34.0  # TUNING (not in GDD)
## Fade glow cards and their ground light together, before scenery disappears.
const LAMP_RANGE: float = 68.0  # TUNING (not in GDD)
## Each stage has a characteristic light temperature, a second colour in shade,
## the tint for the local lamps, and the depth of its moving cloud shadow.
## [lit ground, shaded ground, source glow, shade strength]. TUNING (not in GDD).
const LOOK: Dictionary = {
	"graveyard": [Color("7fd7ff"), Color("34335c"), Color("47ffcf"), 0.39],
	"crimson_march": [Color("ffad48"), Color("562b4a"), Color("ff8124"), 0.37],
	"sanctum": [Color("ffdf89"), Color("7569a5"), Color("ffc650"), 0.31],
	"cove": [Color("ff9960"), Color("4e5685"), Color("ffae43"), 0.33],
	"fleet": [Color("a0ceff"), Color("253652"), Color("ffba4d"), 0.42],
	"maelstrom": [Color("54ffde"), Color("183464"), Color("63ffde"), 0.41],
}
## Mesh or sprite stem to emitter height, pool radius (m) and halo radius (m).
## Heights measured at reference scale. See ClutterModels.add. TUNING (not in GDD).
const SOURCES: Dictionary = {
	"grave_cross_s": [1.55, 3.8, 0.88],
	"march_brazier": [1.77, 5.5, 1.3],
	"sanctum_candles": [1.59, 3.8, 0.89],
	"tide_stone_lantern_lit": [1.58, 5.8, 1.18],
	"tide_smuggler_cache": [1.1, 3.3, 0.72],
	"tide_coral_pillar_s": [1.72, 4.7, 1.16],
	"Campfire": [1.77, 5.5, 1.3],
	"Votives": [1.38, 3.8, 0.89],
	"Coral": [1.72, 4.7, 1.16],
}

## Static shadows per metre in the terrain atlas, before filtering.
const TEXELS_PER_M: int = 2  # TUNING (not in GDD)
## Brush radii for small, medium and large props, in metres.
const PRINT_RADII: Array[float] = [0.95, 1.45, 2.25]  # TUNING (not in GDD)
## Prop stems drawn through the older cemetery mesh pass, radius in metres.
const GRAVES: Dictionary = {  # TUNING (not in GDD)
	"grave_cross_s": 0.55, "gravestone_s": 0.66, "standing_stone_s": 0.72, "dead_tree": 1.3,
}
