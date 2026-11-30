## Ground: the world's surface as a pure function. height(x, z) and normal(x, z)
## answer "where is the ground and what is its slope" anywhere (GDD §13); the
## momentum simulation, the enemies and the terrain mesh all read this one function.
## Its shape is `hills` plus `ramps`: WorldData's grey box until MapGen replaces them
## from the run seed (once, before anything reads the ground). A Ground made with plane() is a flat or tilted test plane for the self-check.
class_name Ground
extends RefCounted

## Step for the central-difference slope, m.
const NORMAL_EPS: float = 0.05

## True for the world (hills + ramps), false for a test plane.
var is_world: bool = true
## Test plane only: height change per metre along x and z (dh/dx, dh/dz), unitless.
var plane_grad: Vector2 = Vector2.ZERO
## Rolling hills, rows as WorldData.HILLS ([amplitude m, x freq rad/m, z freq rad/m, phase rad]).
var hills: Array[Vector4] = WorldData.HILLS.duplicate()
## Ramps and slide lines, rows as WorldData.RAMPS (top, heading, length, back, width, height).
var ramps: Array[Dictionary] = WorldData.RAMPS.duplicate()


## A test plane through the origin with the given slope (dh/dx, dh/dz).
static func plane(grad: Vector2) -> Ground:
	var g := Ground.new()
	g.is_world = false
	g.plane_grad = grad
	return g


## Ground height at (x, z), m.
func height(x: float, z: float) -> float:
	if not is_world:
		return plane_grad.x * x + plane_grad.y * z
	var h: float = 0.0
	for w: Vector4 in hills:
		h += w.x * sin(w.y * x + w.z * z + w.w)
	for r: Dictionary in ramps:
		h += _ramp(r, x, z)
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


## One ramp's height contribution at (x, z), m: a short eased climb up to the top,
## then an eased descent over its length, faded out at the sides.
static func _ramp(r: Dictionary, x: float, z: float) -> float:
	var top: Vector2 = r["top"]
	var heading: float = r["heading"]
	var d := Vector2(x, z) - top
	var along: float = d.x * cos(heading) + d.y * sin(heading)  # + downhill
	var across: float = absf(-d.x * sin(heading) + d.y * cos(heading))
	var half_w: float = float(r["width"]) * 0.5
	if across >= half_w:
		return 0.0
	var f: float
	if along < 0.0:
		f = smoothstep(-float(r["back"]), 0.0, along)
	else:
		f = 1.0 - smoothstep(0.0, float(r["length"]), along)
	var side: float = 1.0 - smoothstep(half_w - WorldData.RAMP_EDGE, half_w, across)
	return float(r["height"]) * f * side
