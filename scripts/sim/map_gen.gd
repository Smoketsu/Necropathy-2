## MapGen: builds a depth's layout from the run seed (GDD §8: "a seeded heightmap ...
## ramps placed so slide lines exist ... points of interest scattered by rule"). It
## runs once in Sim._init, before anything reads the ground, and draws only from the
## Sim's seeded RNG. It gives Ground its shape (the WorldData hill waves with seeded
## phases, one ordinary ramp near the start (the first slide, as on the M0 map), LINE_COUNT
## long slide lines and the other ordinary ramps, placed so they
## stay inside the world, clear of the start and of each other) and fills Sim.objects
## with the points of interest (the Boss Gate far from the start, then the Soul Fonts,
## coffins and grave mounds) on gentle ground off the ramps, spaced apart. Ground
## remains the one answer to "where is the ground"; the terrain mesh and the clutter
## are built from it, so the view follows the generated map by itself.
class_name MapGen
extends RefCounted

const MD := preload("res://scripts/data/map_data.gd")


## Shapes sim.ground and places sim.objects for this seed.
static func generate(sim: Sim) -> void:
	var g: Ground = sim.ground
	var rng: RandomNumberGenerator = sim.rng
	var hills: Array[Vector4] = []
	for w: Vector4 in WorldData.HILLS:
		hills.append(Vector4(w.x, w.y, w.z, rng.randf() * TAU if MD.HILL_PHASE_RANDOM else w.w))
	g.hills = hills
	var ramps: Array[Dictionary] = []
	_place_ramp(rng, ramps, "ramp", MD.RAMP_HEIGHT, MD.RAMP_LENGTH, MD.RAMP_BACK, MD.RAMP_WIDTH, MD.FIRST_RAMP_DISTANCE)
	for i in MD.LINE_COUNT:
		_place_ramp(rng, ramps, "line", MD.LINE_HEIGHT, MD.LINE_LENGTH, MD.LINE_BACK, MD.LINE_WIDTH)
	for i in MD.RAMP_COUNT - 1:
		_place_ramp(rng, ramps, "ramp", MD.RAMP_HEIGHT, MD.RAMP_LENGTH, MD.RAMP_BACK, MD.RAMP_WIDTH)
	g.ramps = ramps

	var spots: Array[Vector2] = []
	sim.objects.append(BossGate.new(_spot(sim, spots, MD.GATE_MIN_DISTANCE)))
	for i in MD.FONTS_PER_DEPTH:
		sim.objects.append(SoulFont.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))
	for i in MD.COFFINS_PER_DEPTH:
		sim.objects.append(Coffin.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))
	for i in MD.MOUNDS_PER_DEPTH:
		sim.objects.append(GraveMound.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))


## Height ramps and lines add at (x, z) above the hills, m.
static func ramp_height(g: Ground, x: float, z: float) -> float:
	var h: float = 0.0
	for r: Dictionary in g.ramps:
		h += Ground._ramp(r, x, z)
	return h


## Tries to add one ramp of `kind` with sizes drawn from the (min, max) ranges, its top within
## `top_range` (min, max m) of the start if given; skips it after PLACE_TRIES.
static func _place_ramp(rng: RandomNumberGenerator, ramps: Array[Dictionary], kind: String,
		height: Vector2, length: Vector2, back: Vector2, width: Vector2, top_range: Vector2 = Vector2(0.0, INF)) -> void:
	var lim: float = WorldData.HALF_SIZE - MD.RAMP_EDGE_CLEARANCE
	for t in MD.PLACE_TRIES:
		var heading: float = rng.randf() * TAU
		var r: Dictionary = {
			"kind": kind,
			"heading": heading,
			"height": rng.randf_range(height.x, height.y),
			"length": rng.randf_range(length.x, length.y),
			"back": rng.randf_range(back.x, back.y),
			"width": rng.randf_range(width.x, width.y),
			"top": Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim)),
		}
		var from_start: float = (r["top"] as Vector2).distance_to(WorldData.START)
		if from_start < top_range.x or from_start > top_range.y:
			continue
		var dir := Vector2(cos(heading), sin(heading))
		var a: Vector2 = r["top"] - dir * float(r["back"])
		var b: Vector2 = r["top"] + dir * float(r["length"])
		if absf(a.x) > lim or absf(a.y) > lim or absf(b.x) > lim or absf(b.y) > lim:
			continue
		var half: float = float(r["width"]) * 0.5
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(WorldData.START, a, b)
		if c.distance_to(WorldData.START) < half + MD.START_CLEARANCE:
			continue
		var clear: bool = true
		for o: Dictionary in ramps:
			var od := Vector2(cos(float(o["heading"])), sin(float(o["heading"])))
			var oa: Vector2 = o["top"] - od * float(o["back"])
			var ob: Vector2 = o["top"] + od * float(o["length"])
			var pts: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, oa, ob)
			if pts[0].distance_to(pts[1]) < half + float(o["width"]) * 0.5 + MD.RAMP_GAP:
				clear = false
				break
		if clear:
			ramps.append(r)
			return


## A ground point for one point of interest, at least `min_start` m from the start and
## following the placement rules; the rules are dropped after POI_TRIES (the last try is used).
static func _spot(sim: Sim, spots: Array[Vector2], min_start: float) -> Vector3:
	var g: Ground = sim.ground
	var lim: float = WorldData.HALF_SIZE - MD.POI_EDGE_CLEARANCE
	var p := Vector2.ZERO
	for t in MD.POI_TRIES:
		p = Vector2(sim.rng.randf_range(-lim, lim), sim.rng.randf_range(-lim, lim))
		if p.distance_to(WorldData.START) < min_start:
			continue
		if g.gradient(p.x, p.y).length() > MD.POI_MAX_GRADE or ramp_height(g, p.x, p.y) > MD.POI_MAX_RAMP_HEIGHT:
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
