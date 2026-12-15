## TrailData: view-only surface styles and track dimensions for the six seeded stages.
extends RefCounted

## Stage ID to terrain shader style, stone/timber, painted trim, light and road inlay.
## All colours are sRGB. Styles 0 to 5 match terrain.gdshader. # TUNING (not in GDD)
const STYLES: Dictionary = {
	"graveyard": [0, Color("393849"), Color("829099"), Color("9dffed"), Color("9bb9ab")],
	"crimson_march": [1, Color("44252a"), Color("bc2230"), Color("ffcb6b"), Color("e1ad6c")],
	"sanctum": [2, Color("ae977c"), Color("e9b352"), Color("fffae2"), Color("92501e")],
	"cove": [3, Color("583339"), Color("a8653b"), Color("ffda88"), Color("ffdfb0")],
	"fleet": [4, Color("352832"), Color("953942"), Color("ecbd77"), Color("d7a765")],
	"maelstrom": [5, Color("1d3848"), Color("468597"), Color("7fffe5"), Color("65cbbe")],
}
## Half-width of a clear path out of the central basin, metres. # TUNING (not in GDD)
const EXIT_WIDTH: float = 4.5
## Ramp route half-width limits, metres. # TUNING (not in GDD)
const WIDTH_LIMIT: Vector2 = Vector2(2.1, 6.0)
## Width of the feather around each terrain route, metres. # TUNING (not in GDD)
const BLEND: float = 2.5
## Vertical separation of map contour lines, metres. # TUNING (not in GDD)
const CONTOUR: float = 5.0
## Thickness scale of markers on a major descent, ordinary ramp or jump. # TUNING (not in GDD)
const SCALE: Dictionary = {"line": 1.35, "whirlpool": 1.25, "ramp": 0.82, "gap": 0.72, "halfpipe": 0.88}
## Paint leading into the crest so it reads before the player arrives, metres. # TUNING (not in GDD)
const APPROACH: float = 10.0
