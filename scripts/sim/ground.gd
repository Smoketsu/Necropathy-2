## Ground: the world's surface as a pure function. height(x, z) and normal(x, z)
## answer "where is the ground and what is its slope" anywhere (GDD §13); the
## momentum simulation, the enemies and the terrain mesh all read this one function.
## The world is a disc (owner Dec 4, 2026): rolling `hills` (flattened inside the `arenas`), the
## outer rim that curves up like a bowl's edge (sizes from the stage row), and the terrain
## `features` (Features rows) that MapGen places from the run seed, once, before anything reads the
## ground. A coarse index (INDEX_CELL squares) lists the features that reach each square, so a
## height costs one lookup of the baked relief, the rim and only nearby precise features.
## A Ground made with plane() is a flat or tilted test plane for the self-check.
class_name Ground
extends RefCounted

const Relief := preload("res://scripts/sim/relief.gd")
const SD := preload("res://scripts/data/stage_data.gd")

## Step for the central-difference slope, m.
const NORMAL_EPS: float = 0.05

## True for the world, false for a test plane.
var is_world: bool = true
## Test plane only: height change per metre along x and z (dh/dx, dh/dz), unitless.
var plane_grad: Vector2 = Vector2.ZERO
## Rolling hills, rows as WorldData.HILLS ([amplitude m, x freq rad/m, z freq rad/m, phase rad]).
var hills: Array[Vector4] = WorldData.HILLS.duplicate()
## Baked slopes in generated stages only. Test grounds and early gate placement use the waves.
var relief: Relief
## Terrain features (Features rows), placed by MapGen.
var features: Array[Dictionary] = []
## Flat arenas: (x m, z m, radius m) where the hills are flattened (the start, the Boss Gate).
var arenas: Array[Vector3] = []
## Radius where the rim begins to curve up, m (the floor lies inside it).
var rim_start: float = 0.0
## Height of the rim's top above the floor, m.
var rim_height: float = 0.0
## Radius of the rim's curved foot, m.
var rim_curve: float = 1.0
## Steepest grade of the rim above its curve, unitless.
var rim_grade: float = 1.0
## Radius of the rim's top, m: nothing on the map goes past it (EDGE_MARGIN inside it).
var edge_radius: float = 0.0
## Where the necromancer starts on this stage, m (the row's optional "start", else WorldData.START).
var start: Vector2 = WorldData.START
## Feature indices per index square (row-major, index_side × index_side squares over ±HALF_SIZE).
var index: Array[PackedInt32Array] = []
## Index squares per side.
var index_side: int = 0


func _init() -> void:
	set_stage(SD.STAGES[0])


## A test plane through the origin with the given slope (dh/dx, dh/dz).
static func plane(grad: Vector2) -> Ground:
	var g := Ground.new()
	g.is_world = false
	g.plane_grad = grad
	return g


## Takes the disc's size and rim from a StageData row.
func set_stage(row: Dictionary) -> void:
	relief = null
	rim_start = row["rim_start"]
	rim_height = row["rim_height"]
	rim_curve = row["rim_curve"]
	rim_grade = row["rim_grade"]
	start = row.get("start", WorldData.START)
	edge_radius = rim_start + Features.transition_run(rim_curve, rim_grade, rim_height)


## Ground height at (x, z), m.
func height(x: float, z: float) -> float:
	if not is_world:
		return plane_grad.x * x + plane_grad.y * z
	return hill_height(x, z) + rim_height_at(sqrt(x * x + z * z)) + feature_height(x, z)


## The hills' share of the height at (x, z), flattened inside the arenas, m.
func hill_height(x: float, z: float) -> float:
	if relief != null:
		return relief.sample(x, z)
	return wave_height(x, z)


## Original seeded waves, also used for small undulations during the relief bake.
func wave_height(x: float, z: float) -> float:
	var h: float = 0.0
	for w: Vector4 in hills:
		h += w.x * sin(w.y * x + w.z * z + w.w)
	var keep: float = 1.0
	for a: Vector3 in arenas:
		var d: float = Vector2(x - a.x, z - a.y).length()
		keep = minf(keep, lerpf(WorldData.ARENA_HILL_KEEP, 1.0, smoothstep(a.z, a.z + WorldData.ARENA_BLEND, d)))
	return h * keep


## The rim's share of the height at distance r from the centre, m.
func rim_height_at(r: float) -> float:
	return Features.transition(r - rim_start, rim_curve, rim_grade, rim_height)


## The features' share, m. Use full_profile for placement checks including the hillside share.
func feature_height(x: float, z: float, full_profile: bool = false) -> float:
	if index_side == 0:
		return 0.0
	var h: float = 0.0
	for i: int in index[_cell(x, z)]:
		h += Features.height(features[i], x, z, full_profile)
	return h


## Unit surface normal at (x, z) (y up).
func normal(x: float, z: float) -> Vector3:
	var g := gradient(x, z)
	return Vector3(-g.x, 1.0, -g.y).normalized()


## Height gradient (dh/dx, dh/dz) at (x, z), unitless.
func gradient(x: float, z: float) -> Vector2:
	if not is_world:
		return plane_grad
	var e: float = NORMAL_EPS
	return Vector2((height(x + e, z) - height(x - e, z)) / (2.0 * e),
		(height(x, z + e) - height(x, z - e)) / (2.0 * e))


## Ground point q (x, z) pulled inside the disc of radius edge_radius - margin, m.
func clamp_inside(q: Vector2, margin: float) -> Vector2:
	var lim: float = edge_radius - margin
	var d: float = q.length()
	return q * (lim / d) if d > lim else q


## Ground point q (x, z) pulled onto the floor inside the rim (rim_start - margin), m.
func clamp_floor(q: Vector2, margin: float) -> Vector2:
	var lim: float = rim_start - margin
	var d: float = q.length()
	return q * (lim / d) if d > lim else q


## Rebuilds the feature index (MapGen calls it after placing the features).
func build_index() -> void:
	var cell: float = WorldData.INDEX_CELL
	index_side = int(ceil(WorldData.HALF_SIZE * 2.0 / cell))
	index.resize(index_side * index_side)
	for c in index.size():
		index[c] = PackedInt32Array()
	var reach: float = cell * 0.7072  # half a square's diagonal: the square's centre to its corner
	for i in features.size():
		var f: Dictionary = features[i]
		for zi in index_side:
			for xi in index_side:
				var c := Vector2(-WorldData.HALF_SIZE + (float(xi) + 0.5) * cell, -WorldData.HALF_SIZE + (float(zi) + 0.5) * cell)
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(c, f["a"], f["b"])
				if q.distance_to(c) <= float(f["r"]) + reach:
					index[zi * index_side + xi].append(i)


## Index square holding (x, z) (clamped to the index).
func _cell(x: float, z: float) -> int:
	var cell: float = WorldData.INDEX_CELL
	var xi: int = clampi(int(floor((x + WorldData.HALF_SIZE) / cell)), 0, index_side - 1)
	var zi: int = clampi(int(floor((z + WorldData.HALF_SIZE) / cell)), 0, index_side - 1)
	return zi * index_side + xi
