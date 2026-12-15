## MapGen: builds a depth's layout from the run seed and the stage row (GDD §8: "a seeded
## heightmap ... ramps placed so slide lines exist ... points of interest scattered by rule"). It
## runs once in Sim._init, before anything reads the ground, and draws only from the Sim's seeded
## RNG. It gives Ground its shape: the disc and rim of the stage row (StageData), the WorldData hill
## waves with seeded phases (flattened in the arenas around the start and the Boss Gate), and the
## stage's terrain features (Features rows, kinds and counts from the row, sizes from MapData): the
## landmarks (hills, slide lines) anywhere, then the flow kinds (half-pipes, quarter-pipes, bowls,
## rollers, gaps, ramps) in chains, each entry just past the last exit, so the park reads as lines
## to ride; all on the floor inside the rim, clear of the arenas and of each other. Then it fills Sim.objects with the points of interest (the Boss Gate far from
## the start, then the Soul Fonts, coffins and grave mounds) on gentle ground off the features,
## spaced apart. Ground remains the one answer to "where is the ground"; the terrain mesh and the
## clutter are built from it, so the view follows the generated map by itself.
class_name MapGen
extends RefCounted

const MD := preload("res://scripts/data/map_data.gd")


## Shapes sim.ground and places sim.objects for sim.stage, drawing only from `rng` (the stage's own
## generator, Sim._map_rng(): from the run seed and the stage number); it is kept as sim.map_rng, which
## _spot() draws from (so any map object placed later in the same stage's set-up stays seeded).
static func generate(sim: Sim, rng: RandomNumberGenerator) -> void:
	var g: Ground = sim.ground
	sim.map_rng = rng
	g.set_stage(sim.stage)
	var keep: float = sim.stage["hill_scale"]
	var hills: Array[Vector4] = []
	for w: Vector4 in WorldData.HILLS:
		hills.append(Vector4(w.x * keep, w.y, w.z, rng.randf() * TAU if MD.HILL_PHASE_RANDOM else w.w))
	g.hills = hills
	# The Boss Gate's spot first (on the hills alone), so the features keep clear of both arenas.
	var spots: Array[Vector2] = []
	var gate: Vector2
	if sim.stage.has("gate_at"):  # a fixed gate (the Maelstrom's, at its whirlpool's centre)
		gate = sim.stage["gate_at"]
		spots.append(gate)
	else:
		gate = _spot_xz(sim, spots, MD.GATE_MIN_DISTANCE)
	g.arenas = [Vector3(g.start.x, g.start.y, MD.START_ARENA), Vector3(gate.x, gate.y, MD.GATE_ARENA)]
	g.features = _features(g, rng, sim.stage["features"], sim.stage["shapes"])
	g.build_index()
	g.relief = Ground.Relief.new()
	g.relief.build(g, sim.stage["id"])

	# Placement hook: every map object goes in below, each kind through _spot() (gentle ground off the features).
	sim.objects.append(BossGate.new(Vector3(gate.x, g.height(gate.x, gate.y), gate.y)))
	for i in MD.FONTS_PER_DEPTH:
		sim.objects.append(SoulFont.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))
	for i in MD.COFFINS_PER_DEPTH:
		sim.objects.append(Coffin.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))
	for i in MD.MOUNDS_PER_DEPTH:
		sim.objects.append(GraveMound.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))


## The stage's features: the landmarks (slide lines, hills) anywhere, then the flow kinds in chains
## (round-robin over the kinds, largest first; the first ordinary ramp near the start).
static func _features(g: Ground, rng: RandomNumberGenerator, counts: Dictionary, over: Dictionary) -> Array[Dictionary]:
	var feats: Array[Dictionary] = []
	_landmarks(g, rng, counts, over, MD.LANDMARKS, feats)
	var todo: Array[String] = []  # round-robin over FLOW_KINDS (largest first), so each chain mixes kinds
	var left: Dictionary = counts.duplicate()
	var added: bool = true
	while added:
		added = false
		for kind: String in MD.FLOW_KINDS:
			if int(left.get(kind, 0)) > 0:
				left[kind] = int(left[kind]) - 1
				todo.append(kind)
				added = true
	var ramp_at: int = todo.find("ramp")
	if ramp_at > 0:
		todo.remove_at(ramp_at)
		todo.insert(0, "ramp")
	var have_exit: bool = false
	var exit_pos := Vector2.ZERO
	var exit_dir := Vector2.ZERO
	for n in todo.size():
		var kind: String = todo[n]
		for t in MD.PLACE_TRIES:
			var r: Dictionary
			if have_exit and t < MD.FLOW_TRIES:
				var heading: float = exit_dir.angle() + rng.randf_range(-MD.FLOW_TURN, MD.FLOW_TURN)
				r = _make(kind, over, rng, Vector2.ZERO, heading)
				var entry: Vector2 = exit_pos + exit_dir * rng.randf_range(MD.FLOW_GAP.x, MD.FLOW_GAP.y)
				_move(r, entry - (r["a"] as Vector2))
			else:
				r = _make(kind, over, rng, _disc_point(rng, g.rim_start), rng.randf() * TAU)
				if n == 0 and kind == "ramp":
					var d: float = (r["top"] as Vector2).distance_to(g.start)
					if d < MD.FIRST_RAMP_DISTANCE.x or d > MD.FIRST_RAMP_DISTANCE.y:
						continue
			if _fits(g, r, feats):
				feats.append(r)
				have_exit = true
				exit_dir = r["dir"]
				exit_pos = r["b"]
				if kind == "quarter":  # a quarter-pipe sends the rider back the way it came
					exit_dir = -exit_dir
					exit_pos = r["a"]
				break
			if t == MD.PLACE_TRIES - 1:
				have_exit = false
	return feats


## Places the stage's count of each landmark kind in `kinds` anywhere it fits (PLACE_TRIES each).
## A whirlpool is centred on the Boss Gate (g.arenas[1]) and placed first, without the fit test (the gate's arena
## is its floor); a kind whose shape override has "inward" true (the Cove's cliff lines) starts at the rim's foot
## and heads in toward the centre (within INWARD_TURN).
static func _landmarks(g: Ground, rng: RandomNumberGenerator, counts: Dictionary, over: Dictionary, kinds: Array[String], feats: Array[Dictionary]) -> void:
	for kind: String in kinds:
		for i in int(counts.get(kind, 0)):
			if kind == "whirlpool":
				feats.append(_make(kind, over, rng, Vector2(g.arenas[1].x, g.arenas[1].y), rng.randf() * TAU))
				break
			var inward: bool = (over.get(kind, {}) as Dictionary).get("inward", false)
			for t in MD.PLACE_TRIES:
				var r: Dictionary
				if inward:
					var ang: float = rng.randf() * TAU
					r = _make(kind, over, rng, Vector2.ZERO, ang + PI + rng.randf_range(-MD.INWARD_TURN, MD.INWARD_TURN))
					var foot: float = g.rim_start - MD.RAMP_EDGE_CLEARANCE - float(r["r"]) - 1.0
					_move(r, Vector2(cos(ang), sin(ang)) * foot - (r["a"] as Vector2))
				else:
					r = _make(kind, over, rng, _disc_point(rng, g.rim_start), rng.randf() * TAU)
				if _fits(g, r, feats):
					feats.append(r)
					break


## A Features row of `kind` at anchor `top` along `heading`, its sizes drawn from MapData.SHAPES
## (with the stage row's `over` overrides for the kind) and kept rideable (RIDE_GRADE); its
## footprint (a, b, r) set from the shape.
static func _make(kind: String, over: Dictionary, rng: RandomNumberGenerator, top: Vector2, heading: float) -> Dictionary:
	var sz: Dictionary = {}
	var shape: Dictionary = (MD.SHAPES[kind] as Dictionary).duplicate()
	shape.merge(over.get(kind, {}), true)  # overwritten keys keep their place, so the draw order stays fixed
	for key: String in shape:  # SHAPES rows are const literals: their key order is the source order
		var v: Variant = shape[key]
		sz[key] = rng.randf_range(v.x, v.y) if v is Vector2 else v
	var from: float = 0.0
	var to: float = 0.0
	var half: float = 0.0
	var k: int = Features.Kind.RAMP
	match kind:
		"hill":
			k = Features.Kind.HILL
			var ra: float = sz["length"]
			var rc: float = float(sz["width"]) * 0.5
			sz["height"] = minf(sz["height"], MD.RIDE_GRADE * 2.0 * minf(ra, rc) / PI)
			half = minf(ra, rc)
			from = -maxf(0.0, ra - half)
			to = -from
		"quarter":
			k = Features.Kind.QUARTER
			sz["back"] = maxf(sz["back"], 1.5 * float(sz["height"]) / MD.RIDE_GRADE)
			to = Features.transition_run(sz["curve"], sz["grade"], sz["height"]) + float(sz["deck"]) + float(sz["back"])
			half = float(sz["width"]) * 0.5
		"bowl":
			k = Features.Kind.BOWL
			sz["exit"] = maxf(sz["exit"], 1.5 * float(sz["depth"]) / MD.RIDE_GRADE)
			half = float(sz["floor"]) + Features.transition_run(sz["curve"], sz["grade"], float(sz["depth"]) + float(sz["berm"])) \
					+ float(sz["deck"]) + float(sz["outer"])
			from = -half
			to = half
		"trench":
			k = Features.Kind.TRENCH
			sz["ramp"] = maxf(sz["ramp"], 1.5 * float(sz["depth"]) / MD.RIDE_GRADE)
			to = float(sz["length"])
			half = float(sz["floor"]) + Features.transition_run(sz["curve"], sz["grade"], sz["depth"])
		"whirlpool":
			k = Features.Kind.WHIRLPOOL
			half = float(sz["radius"])  # a = b = top: its footprint is the disc itself
		"gap":
			k = Features.Kind.GAP
			sz["gap"] = maxf(sz["gap"], 2.0 * 1.5 * (float(sz["land"]) + float(sz["pit"])) / MD.RIDE_GRADE)
			to = float(sz["kick_len"]) + float(sz["gap"]) + float(sz["land_len"])
			half = float(sz["width"]) * 0.5
		_:  # the channels: ramp, line, halfpipe, rollers
			k = {"line": Features.Kind.LINE, "halfpipe": Features.Kind.HALFPIPE, "rollers": Features.Kind.ROLLERS}.get(kind, Features.Kind.RAMP)
			sz["back"] = maxf(sz["back"], 1.5 * float(sz["height"]) / MD.RIDE_GRADE)
			# Short descents on the outer shelf need the same grade limit as the climb.
			if kind == "ramp":
				sz["height"] = minf(sz.height, MD.RIDE_GRADE * float(sz.length) / 1.5)
			if sz.has("bumps"):
				sz["bumps"] = roundf(sz["bumps"])
			if sz.has("wall"):
				sz["width"] = 2.0 * (float(sz["floor"]) + Features.transition_run(sz["curve"], sz["grade"], sz["wall"]) + float(sz["deck"]) + float(sz["edge"]))
			from = -float(sz["back"])
			to = float(sz["length"])
			if sz.has("kick"):
				to += float(sz["kick_gap"]) + float(sz["kick_len"]) + float(sz["kick_drop"])
			half = float(sz["width"]) * 0.5
	var dir := Vector2(cos(heading), sin(heading))
	var r: Dictionary = {"kind": kind, "k": k, "top": top, "heading": heading, "dir": dir,
		"a": top + dir * from, "b": top + dir * to, "r": half}
	r.merge(sz)
	return r


## Moves row r (its anchor and footprint) by offset d, m.
static func _move(r: Dictionary, d: Vector2) -> void:
	for key: String in ["top", "a", "b"]:
		r[key] = (r[key] as Vector2) + d


## A uniformly random ground point inside the disc of radius `lim` (rejection from the square; RNG only).
static func _disc_point(rng: RandomNumberGenerator, lim: float) -> Vector2:
	while true:
		var p := Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))
		if p.length() <= lim:
			return p
	return Vector2.ZERO


## True if footprint row r lies on the floor inside the rim, clear of the arenas and of every row in feats.
static func _fits(g: Ground, r: Dictionary, feats: Array[Dictionary]) -> bool:
	var lim: float = g.rim_start - MD.RAMP_EDGE_CLEARANCE - float(r["r"])
	var a: Vector2 = r["a"]
	var b: Vector2 = r["b"]
	if a.length() > lim or b.length() > lim:
		return false
	for ar: Vector3 in g.arenas:
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(ar.x, ar.y), a, b)
		if c.distance_to(Vector2(ar.x, ar.y)) < float(r["r"]) + ar.z:
			return false
	for o: Dictionary in feats:
		var pts: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, o["a"], o["b"])
		if pts[0].distance_to(pts[1]) < float(r["r"]) + float(o["r"]) + MD.RAMP_GAP:
			return false
	return true


## A ground point for one point of interest, at least `min_start` m from the start and
## following the placement rules; the rules are dropped after POI_TRIES (the last try is used).
static func _spot_xz(sim: Sim, spots: Array[Vector2], min_start: float) -> Vector2:
	var g: Ground = sim.ground
	var lim: float = g.rim_start - MD.POI_EDGE_CLEARANCE
	var p := Vector2.ZERO
	for t in MD.POI_TRIES:
		p = _disc_point(sim.map_rng, lim)
		if p.distance_to(g.start) < min_start:
			continue
		if g.gradient(p.x, p.y).length() > MD.POI_MAX_GRADE or absf(g.feature_height(p.x, p.y, true)) > MD.POI_MAX_RAMP_HEIGHT:
			continue
		var spaced: bool = true
		for q: Vector2 in spots:
			if q.distance_to(p) < MD.POI_SPACING:
				spaced = false
				break
		if spaced:
			break
	spots.append(p)
	return p


## _spot_xz() as a point on the ground (x, height, z): the placement hook every map object uses.
static func _spot(sim: Sim, spots: Array[Vector2], min_start: float) -> Vector3:
	var p: Vector2 = _spot_xz(sim, spots, min_start)
	return Vector3(p.x, sim.ground.height(p.x, p.y), p.y)
