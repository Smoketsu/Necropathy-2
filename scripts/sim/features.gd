## Features: the height of one terrain feature at a ground point, as a pure function of its row
## (GDD §8 "ramps placed so slide lines exist"). MapGen makes the rows; Ground adds the features'
## heights on top of the hills and the rim, so Ground stays the one answer to "where is the ground".
## Every row holds:
##   kind     String   the feature kind (MapData.FEATURE_ORDER);
##   k        int      the kind as a Kind value (a fast switch for height());
##   top      Vector2  the anchor on the ground plane, m (a ramp's top);
##   heading  float    the direction of travel off it, rad (0 = +x, PI/2 = +z);
##   dir      Vector2  (cos heading, sin heading), cached;
##   a, b     Vector2  the ends of its footprint's centre line (first ground it touches to last), m;
##   r        float    its footprint's half-width around that line, m (clearance and the index);
## plus the kind's own sizes (below).
class_name Features
extends RefCounted

## Feature kinds (the `k` of a row).
enum Kind {
	RAMP,  ## a short eased climb (`back`) to a top `height` high, then an eased descent over `length`; `width`, side falloff `edge`
	LINE,  ## a long slide line: a tall RAMP
}


## Height feature f adds at (x, z), m.
static func height(f: Dictionary, x: float, z: float) -> float:
	var top: Vector2 = f["top"]
	var dir: Vector2 = f["dir"]
	var dx: float = x - top.x
	var dz: float = z - top.y
	var along: float = dx * dir.x + dz * dir.y  # + downhill / forward
	var across: float = absf(-dx * dir.y + dz * dir.x)
	return _channel(f, along, across)


## A ramp-shaped feature: climb, top, descent, faded out at the sides.
static func _channel(f: Dictionary, along: float, across: float) -> float:
	var half_w: float = float(f["width"]) * 0.5
	if across >= half_w:
		return 0.0
	var p: float
	if along < 0.0:
		p = smoothstep(-float(f["back"]), 0.0, along)
	else:
		p = 1.0 - smoothstep(0.0, float(f["length"]), along)
	var edge: float = f["edge"]
	return float(f["height"]) * p * (1.0 - smoothstep(half_w - edge, half_w, across))


## Height of a curved wall `s` m out from its foot: a circular transition of `radius` m (flat at
## its foot) until its grade reaches `grade`, then straight at that grade, never above `top` m.
static func transition(s: float, radius: float, grade: float, top: float) -> float:
	if s <= 0.0:
		return 0.0
	var s_arc: float = radius * grade / sqrt(1.0 + grade * grade)
	var h: float
	if s < s_arc:
		h = radius - sqrt(radius * radius - s * s)
	else:
		h = radius * (1.0 - 1.0 / sqrt(1.0 + grade * grade)) + (s - s_arc) * grade
	return minf(h, top)


## Horizontal distance a transition() needs to reach `top`, m.
static func transition_run(radius: float, grade: float, top: float) -> float:
	var c: float = 1.0 / sqrt(1.0 + grade * grade)
	var arc_h: float = radius * (1.0 - c)
	if top <= arc_h:
		return sqrt(radius * radius - (radius - top) * (radius - top))
	return radius * grade * c + (top - arc_h) / grade
