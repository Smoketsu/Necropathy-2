## MapGen: builds a depth's layout from the run seed and the stage row (GDD §8: "a seeded
## heightmap ... ramps placed so slide lines exist ... points of interest scattered by rule"). It
## runs once in Sim._init, before anything reads the ground, and draws only from the Sim's seeded
## RNG. It gives Ground its shape: the disc and rim of the stage row (StageData), the WorldData hill
## waves with seeded phases, and the stage's terrain features (Features rows, kinds and counts from
## the row, sizes from MapData) placed so they stay on the floor inside the rim, clear of the start
## and of each other. Then it fills Sim.objects with the points of interest (the Boss Gate far from
## the start, then the Soul Fonts, coffins and grave mounds) on gentle ground off the features,
## spaced apart. Ground remains the one answer to "where is the ground"; the terrain mesh and the
## clutter are built from it, so the view follows the generated map by itself.
class_name MapGen
extends RefCounted

const MD := preload("res://scripts/data/map_data.gd")


## Shapes sim.ground and places sim.objects for this seed and sim.stage.
static func generate(sim: Sim) -> void:
	var g: Ground = sim.ground
	var rng: RandomNumberGenerator = sim.rng
	g.set_stage(sim.stage)
	var hills: Array[Vector4] = []
	for w: Vector4 in WorldData.HILLS:
		hills.append(Vector4(w.x, w.y, w.z, rng.randf() * TAU if MD.HILL_PHASE_RANDOM else w.w))
	g.hills = hills
	var counts: Dictionary = sim.stage["features"]
	var feats: Array[Dictionary] = []
	if int(counts.get("ramp", 0)) > 0:
		_place_ramp(g, rng, feats, "ramp", MD.RAMP_HEIGHT, MD.RAMP_LENGTH, MD.RAMP_BACK, MD.RAMP_WIDTH, MD.FIRST_RAMP_DISTANCE)
	for kind: String in MD.FEATURE_ORDER:
		var n: int = int(counts.get(kind, 0)) - (1 if kind == "ramp" and int(counts.get("ramp", 0)) > 0 else 0)
		for i in n:
			match kind:
				"line":
					_place_ramp(g, rng, feats, "line", MD.LINE_HEIGHT, MD.LINE_LENGTH, MD.LINE_BACK, MD.LINE_WIDTH)
				"ramp":
					_place_ramp(g, rng, feats, "ramp", MD.RAMP_HEIGHT, MD.RAMP_LENGTH, MD.RAMP_BACK, MD.RAMP_WIDTH)
	g.features = feats
	g.build_index()

	var spots: Array[Vector2] = []
	sim.objects.append(BossGate.new(_spot(sim, spots, MD.GATE_MIN_DISTANCE)))
	for i in MD.FONTS_PER_DEPTH:
		sim.objects.append(SoulFont.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))
	for i in MD.COFFINS_PER_DEPTH:
		sim.objects.append(Coffin.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))
	for i in MD.MOUNDS_PER_DEPTH:
		sim.objects.append(GraveMound.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))


## A uniformly random ground point inside the disc of radius `lim` (rejection from the square; RNG only).
static func _disc_point(rng: RandomNumberGenerator, lim: float) -> Vector2:
	while true:
		var p := Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))
		if p.length() <= lim:
			return p
	return Vector2.ZERO


## A Features row of `kind` with its anchor, heading and sizes; fills the cached and footprint keys.
static func _row(kind: String, k: int, top: Vector2, heading: float, sizes: Dictionary, from: float, to: float, half: float) -> Dictionary:
	var dir := Vector2(cos(heading), sin(heading))
	var r: Dictionary = {"kind": kind, "k": k, "top": top, "heading": heading, "dir": dir,
		"a": top + dir * from, "b": top + dir * to, "r": half}
	r.merge(sizes)
	return r


## True if footprint row r lies on the floor inside the rim and clear of the start and of every row in feats.
static func _fits(g: Ground, r: Dictionary, feats: Array[Dictionary]) -> bool:
	var lim: float = g.rim_start - MD.RAMP_EDGE_CLEARANCE - float(r["r"])
	var a: Vector2 = r["a"]
	var b: Vector2 = r["b"]
	if a.length() > lim or b.length() > lim:
		return false
	var c: Vector2 = Geometry2D.get_closest_point_to_segment(WorldData.START, a, b)
	if c.distance_to(WorldData.START) < float(r["r"]) + MD.START_CLEARANCE:
		return false
	for o: Dictionary in feats:
		var pts: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, o["a"], o["b"])
		if pts[0].distance_to(pts[1]) < float(r["r"]) + float(o["r"]) + MD.RAMP_GAP:
			return false
	return true


## Tries to add one ramp of `kind` with sizes drawn from the (min, max) ranges, its top within
## `top_range` (min, max m) of the start if given; skips it after PLACE_TRIES.
static func _place_ramp(g: Ground, rng: RandomNumberGenerator, feats: Array[Dictionary], kind: String,
		height: Vector2, length: Vector2, back: Vector2, width: Vector2, top_range: Vector2 = Vector2(0.0, INF)) -> void:
	for t in MD.PLACE_TRIES:
		var heading: float = rng.randf() * TAU
		var sizes: Dictionary = {
			"height": rng.randf_range(height.x, height.y),
			"length": rng.randf_range(length.x, length.y),
			"back": rng.randf_range(back.x, back.y),
			"width": rng.randf_range(width.x, width.y),
			"edge": WorldData.RAMP_EDGE,
		}
		var top: Vector2 = _disc_point(rng, g.rim_start)
		var from_start: float = top.distance_to(WorldData.START)
		if from_start < top_range.x or from_start > top_range.y:
			continue
		var k: int = Features.Kind.LINE if kind == "line" else Features.Kind.RAMP
		var r: Dictionary = _row(kind, k, top, heading, sizes, -float(sizes["back"]), float(sizes["length"]), float(sizes["width"]) * 0.5)
		if _fits(g, r, feats):
			feats.append(r)
			return


## A ground point for one point of interest, at least `min_start` m from the start and
## following the placement rules; the rules are dropped after POI_TRIES (the last try is used).
static func _spot(sim: Sim, spots: Array[Vector2], min_start: float) -> Vector3:
	var g: Ground = sim.ground
	var lim: float = g.rim_start - MD.POI_EDGE_CLEARANCE
	var p := Vector2.ZERO
	for t in MD.POI_TRIES:
		p = _disc_point(sim.rng, lim)
		if p.distance_to(WorldData.START) < min_start:
			continue
		if g.gradient(p.x, p.y).length() > MD.POI_MAX_GRADE or absf(g.feature_height(p.x, p.y)) > MD.POI_MAX_RAMP_HEIGHT:
			continue
		var spaced: bool = true
		for q: Vector2 in spots:
			if q.distance_to(p) < MD.POI_SPACING:
				spaced = false
				break
		if spaced:
			break
	spots.append(p)
	return Vector3(p.x, g.height(p.x, p.y), p.y)
