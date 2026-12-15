## ReliefData: dimensions of the broad landforms underneath each stage's exact ride profiles.
extends RefCounted

## Sample spacing in m, twice the terrain mesh pitch. Detail such as kickers stays analytical.
const STEP: float = 4.0  # TUNING (not in GDD)
## Padding inside a shoulder where interpolation must stay level across the run, m.
const PAD: float = 4.0  # TUNING (not in GDD)
## Return to the unchanged rim and arena floor over this many metres.
const BUFFER: float = 30.0  # TUNING (not in GDD)
## How far an unrelated slope yields to a nearby protected feature, m.
const CLEAR: float = 26.0  # TUNING (not in GDD)
## Per stage [share of channel rise carried by its surroundings, shoulder width in
## metres per metre of rise, landscape amplitude in m, distance between crests in m].
const SHAPES: Dictionary = {
	"graveyard": Vector4(0.98, 2.95, 8.3, 139.0),  # TUNING (not in GDD)
	"crimson_march": Vector4(0.92, 2.6, 6.7, 112.0),  # TUNING (not in GDD)
	"sanctum": Vector4(0.78, 2.3, 9.2, 98.0),  # TUNING (not in GDD)
	"cove": Vector4(1.0, 3.25, 6.6, 101.0),  # TUNING (not in GDD)
	"fleet": Vector4(0.77, 2.25, 5.4, 108.0),  # TUNING (not in GDD)
	"maelstrom": Vector4(0.97, 2.8, 8.4, 115.0),  # TUNING (not in GDD)
}
## Range of slope widths in m to keep short ramps rounded and long ridges local.
const SPREAD: Vector2 = Vector2(29.0, 86.0)  # TUNING (not in GDD)
## Height of the small inherited hill waves relative to their original height.
const RIPPLE: float = 0.44  # TUNING (not in GDD)
## Hold the sampled centre of each lane to its analytical profile plus this much support, m.
const LOCK: float = 6.0  # TUNING (not in GDD)
## Number of four-neighbour smoothing passes across unprotected terrain.
const PASSES: int = 9  # TUNING (not in GDD)
## Height fraction of a bank outside a quarter-pipe's deck, 0..1.
const APRON: float = 0.72  # TUNING (not in GDD)
## Variation in shoulder width, as a fraction of its nominal reach.
const ASYMMETRY: float = 0.18  # TUNING (not in GDD)
## Neighbour weight per diffusion pass, 0..1.
const SMOOTH: float = 0.84  # TUNING (not in GDD)
