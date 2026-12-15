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

## Feature kinds (the `k` of a row). Sizes per kind (all m unless noted):
##   RAMP, LINE, HALFPIPE, ROLLERS ("channels"): `height` of the top, `back` (the climb behind it),
##     `length` (the descent), `width` (full), `edge` (side falloff); optional `kick`, `kick_len`,
##     `kick_gap`, `kick_drop` (a kicker past the bottom), `wall`, `floor`, `curve`, `grade` (pipe
##     walls `wall` high on both sides of a `floor` half-width: transition() of radius `curve`,
##     steepest `grade`), `bump` and `bumps` (rollers: `bumps` waves `bump` high on the descent);
##   QUARTER: a curved wall `height` high (`curve`, `grade`) facing back along -heading, a `deck`,
##     then a gentle `back` descent; `width`, `edge`;
##   BOWL: dug `depth` into the ground around `top`, a `floor` radius, curved walls (`curve`,
##     `grade`) up to a `berm` above the ground, a `deck`, the berm's `outer` falloff, and an exit
##     lane toward heading (`notch` half-angle rad, `exit` length) so nothing is trapped inside;
##   GAP: a kicker (`kick`, `kick_len`), a `gap` with a pit `pit` deep, then a landing `land` high
##     whose descent runs `land_len`; `width`, `edge`;
##   HILL: a landmark: a smooth bump `height` high, radius `length` along heading, `width` / 2 across;
##   TRENCH: a channel dug `depth` into the ground along heading for `length`, a flat `floor` half-width,
##     curved walls (`curve`, `grade`) back up to the ground on both sides, and end ramps `ramp` long
##     (rideable in and out; a tide channel, a split hull);
##   WHIRLPOOL: a great basin around `top`: a flat `floor` radius at `depth` below the ground, rising to it at
##     `radius`, cut by `arms` spiral ridges `ridge` high winding `turns` times from the floor to the lip (banked
##     turns to ride round and down; ridden straight down they are rollers), broken by `lanes` straight radial
##     exit lanes `lane_width` rad wide where the ridges fade out (the lines up its sides).
enum Kind {
	RAMP,  ## an ordinary ramp
	LINE,  ## a long slide line ending in a kicker
	HALFPIPE,  ## a descending half-pipe ending in a kicker
	ROLLERS,  ## a roller line: pump bumps on a gentle descent
	QUARTER,  ## a quarter-pipe
	BOWL,  ## a dug bowl with an exit lane
	GAP,  ## a kicker, a gap, a landing
	HILL,  ## a landmark hill or ridge
	TRENCH,  ## a dug channel with curved walls and ramped ends
	WHIRLPOOL,  ## a great spiralling basin (the Maelstrom)
}

const MD := preload("res://scripts/data/map_data.gd")


## Height feature f adds at (x, z), m.
static func height(f: Dictionary, x: float, z: float, full_profile: bool = false) -> float:
	var top: Vector2 = f["top"]
	var dir: Vector2 = f["dir"]
	var dx: float = x - top.x
	var dz: float = z - top.y
	var along: float = dx * dir.x + dz * dir.y  # + downhill / forward
	var across: float = absf(-dx * dir.y + dz * dir.x)
	match int(f["k"]):
		Kind.QUARTER:
			return _quarter(f, along, across)
		Kind.BOWL:
			return _bowl(f, along, -dx * dir.y + dz * dir.x)
		Kind.GAP:
			return _gap(f, along, across)
		Kind.TRENCH:
			return _trench(f, along, across)
		Kind.WHIRLPOOL:
			return _whirlpool(f, dx, dz)
		Kind.HILL:
			var q: float = Vector2(along / float(f["length"]), across / (float(f["width"]) * 0.5)).length()
			return float(f["height"]) * (1.0 + cos(PI * q)) * 0.5 if q < 1.0 else 0.0
	return _channel(f, along, across, full_profile)


## Normalized climb and descent, shared by the broad hillside and the precise crown.
static func descent(along: float, back: float, length: float) -> float:
	return smoothstep(-back, 0.0, along) if along < 0.0 else 1.0 - smoothstep(0.0, length, along)


## A ramp-shaped feature: climb, top, descent (with rollers, a kicker and pipe walls if the row
## has them), faded out at the sides.
static func _channel(f: Dictionary, along: float, across: float, full_profile: bool) -> float:
	var half_w: float = float(f["width"]) * 0.5
	if across >= half_w:
		return 0.0
	var length: float = f["length"]
	var back: float = f["back"]
	# The shoulder carries part of the rise. Keep the old footprint for object placement.
	var share: float = 0.0 if full_profile else float(f.get("bed_share", 0.0))
	var h: float = float(f["height"]) * descent(along, back, length) * (1.0 - share)
	var bump: float = f.get("bump", 0.0)
	if bump > 0.0 and along >= 0.0 and along <= length:
		h += bump * (1.0 - cos(TAU * along * float(f["bumps"]) / length)) * 0.5
	var kick: float = f.get("kick", 0.0)
	var end: float = length
	if kick > 0.0:
		var kl: float = f["kick_len"]
		var s: float = along - length - float(f["kick_gap"])
		end = length + float(f["kick_gap"]) + kl
		if s >= 0.0:
			h += kick * (s / kl) * (s / kl) if s < kl else kick * (1.0 - smoothstep(0.0, float(f["kick_drop"]), s - kl))
	var wall: float = f.get("wall", 0.0)
	if wall > 0.0:
		var fade: float = smoothstep(-back, -back + MD.PIPE_WALL_END, along) * (1.0 - smoothstep(end, end + MD.PIPE_WALL_END, along))
		h += transition(across - float(f["floor"]), f["curve"], f["grade"], wall) * fade
	var edge: float = f["edge"]
	return h * (1.0 - smoothstep(half_w - edge, half_w, across))


## A quarter-pipe: its curved face starts at along = 0 and rises toward +along.
static func _quarter(f: Dictionary, along: float, across: float) -> float:
	var half_w: float = float(f["width"]) * 0.5
	if across >= half_w or along <= 0.0:
		return 0.0
	var top: float = f["height"]
	var run: float = transition_run(f["curve"], f["grade"], top)
	var h: float
	if along < run:
		h = transition(along, f["curve"], f["grade"], top)
	else:
		h = top * (1.0 - smoothstep(0.0, float(f["back"]), along - run - float(f["deck"])))
	var edge: float = f["edge"]
	return h * (1.0 - smoothstep(half_w - edge, half_w, across))


## A dug bowl around `top`; `side` is the signed offset across heading (for the exit lane's angle).
static func _bowl(f: Dictionary, along: float, side: float) -> float:
	var r: float = Vector2(along, side).length()
	var depth: float = f["depth"]
	var berm: float = f["berm"]
	var fl: float = f["floor"]
	var run: float = transition_run(f["curve"], f["grade"], depth + berm)
	var steep: float
	if r < fl + run:
		steep = -depth + transition(r - fl, f["curve"], f["grade"], depth + berm)
	else:
		steep = berm * (1.0 - smoothstep(0.0, float(f["outer"]), r - fl - run - float(f["deck"])))
	var gentle: float = -depth * (1.0 - smoothstep(fl, fl + float(f["exit"]), r))
	var angle: float = absf(atan2(side, along))
	var lane: float = 1.0 - smoothstep(float(f["notch"]), float(f["notch"]) + float(f["notch_blend"]), angle)
	return lerpf(steep, gentle, lane)


## A trench: dug `depth` along 0..length, its walls curving back up to the ground, its ends ramped.
static func _trench(f: Dictionary, along: float, across: float) -> float:
	var length: float = f["length"]
	if along <= 0.0 or along >= length:
		return 0.0
	var depth: float = f["depth"]
	var s: float = across - float(f["floor"])
	if s >= transition_run(f["curve"], f["grade"], depth):
		return 0.0
	var ramp: float = f["ramp"]
	var e: float = smoothstep(0.0, ramp, along) * (1.0 - smoothstep(length - ramp, length, along))
	return (transition(s, f["curve"], f["grade"], depth) - depth) * e


## A whirlpool basin around its anchor (dx, dz from it): the bowl, its spiral ridges and its clear exit lanes.
static func _whirlpool(f: Dictionary, dx: float, dz: float) -> float:
	var r: float = sqrt(dx * dx + dz * dz)
	var rad: float = f["radius"]
	if r >= rad:
		return 0.0
	var fl: float = f["floor"]
	var h: float = -float(f["depth"]) * (1.0 - smoothstep(fl, rad, r))
	var band: float = smoothstep(fl, fl + float(f["ridge_in"]), r) * (1.0 - smoothstep(rad - float(f["ridge_out"]), rad, r))
	if band <= 0.0:
		return h
	var theta: float = atan2(dz, dx)
	var phase: float = float(f["arms"]) * theta + TAU * float(f["turns"]) * (r - fl) / (rad - fl)
	var lanes: float = f["lanes"]
	var clear: float = 1.0 - smoothstep(cos(float(f["lane_width"]) * lanes * 0.5), 1.0, cos(lanes * (theta - float(f["heading"]))))
	return h + float(f["ridge"]) * sin(phase) * band * clear


## A gap: kicker, pit, landing.
static func _gap(f: Dictionary, along: float, across: float) -> float:
	var half_w: float = float(f["width"]) * 0.5
	if across >= half_w or along <= 0.0:
		return 0.0
	var kick: float = f["kick"]
	var kl: float = f["kick_len"]
	var gap: float = f["gap"]
	var pit: float = f["pit"]
	var land: float = f["land"]
	var h: float
	if along < kl:
		h = kick * (along / kl) * (along / kl)
	elif along < kl + gap:
		var g: float = (along - kl) / gap
		if g < 0.3:
			h = lerpf(kick, -pit, smoothstep(0.0, 0.3, g))
		elif g < 0.5:
			h = -pit
		else:
			h = lerpf(-pit, land, smoothstep(0.5, 1.0, g))
	else:
		h = land * (1.0 - smoothstep(0.0, float(f["land_len"]), along - kl - gap))
	var edge: float = f["edge"]
	return h * (1.0 - smoothstep(half_w - edge, half_w, across))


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
