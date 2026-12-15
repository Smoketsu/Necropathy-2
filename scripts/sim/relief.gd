## Relief: build the wide slopes between seeded features once, before placement.
## A ramp's rise is split between a broad hillside and its original narrow crown.
## The steep pipe walls, kickers, pits and rollers stay exact in Features.height().
## The samples below are physical heights in metres, shared by the mesh and motor.
extends RefCounted

const D := preload("res://scripts/data/relief_data.gd")
## Number of lattice samples per side, including one extra sample at either edge.
const SIDE: int = 2 * int(ceil(WorldData.HALF_SIZE / D.STEP)) + 3
## Lattice coordinate of the disc centre, in samples.
const ORIGIN: int = (SIDE - 1) >> 1
## Heights in metres, stored in row-major order, x first.
var heights := PackedFloat32Array()


## Align each landscape with the first large descent, or the vortex's first escape lane.
## The drawing order and the phases of the existing seeded waves supply all variation.
func build(g: Ground, stage: String) -> void:
	var shape: Vector4 = D.SHAPES[stage]
	var axis: Vector2 = g.features[0].dir if not g.features.is_empty() else Vector2.RIGHT
	var phase: float = g.hills[0].w
	var mask := PackedFloat32Array()
	var bank := PackedFloat32Array()
	var bed := PackedFloat32Array()
	heights.resize(SIDE * SIDE)
	heights.fill(0.0)
	mask.resize(heights.size())
	mask.fill(1.0)
	bank.resize(heights.size())
	bed.resize(heights.size())
	for f: Dictionary in g.features:
		_stamp(f, shape, mask, bank, bed)
	for zi in SIDE:
		var z: float = (zi - ORIGIN) * D.STEP
		for xi in SIDE:
			var x: float = (xi - ORIGIN) * D.STEP
			var p := Vector2(x, z)
			var radius: float = p.length()
			var i: int = zi * SIDE + xi
			if radius >= g.rim_start:
				mask[i] = 0.0
				continue
			var margin: float = g.rim_start - radius
			for a: Vector3 in g.arenas:
				margin = minf(margin, p.distance_to(Vector2(a.x, a.y)) - a.z)
			if margin <= D.LOCK:
				mask[i] = 0.0
				continue
			var taper: float = smoothstep(D.LOCK, D.BUFFER, margin)
			var wave: float = _form(stage, axis.dot(p), axis.cross(p), radius, phase, shape.w)
			var land: float = wave * shape.z + g.wave_height(x, z) * D.RIPPLE
			# A wider slope carries the road into the landscape. Never stack two
			# neighbouring ridges or let one lift another run's centre line.
			var hill: float = maxf(land, bank[i]) + minf(land, 0.0)
			heights[i] = lerpf(bed[i], hill * taper, mask[i])
	_smooth(mask)


## Diffuse ridges into the valleys. Fixed samples protect slide lines and flat arenas.
func _smooth(mask: PackedFloat32Array) -> void:
	var next: PackedFloat32Array = heights.duplicate()
	for pass_i in D.PASSES:
		for i in range(SIDE, heights.size() - SIDE):
			if mask[i] == 0.0:
				continue
			var avg: float = 0.25 * (heights[i - 1] + heights[i + 1] + heights[i - SIDE] + heights[i + SIDE])
			next[i] = lerpf(heights[i], avg, D.SMOOTH)
		var old: PackedFloat32Array = heights
		heights = next
		next = old


## Smoothly connect a channel to the surrounding terrain, yielding to the nearest
## protected corridor. Reserve existing bowls, trenches and the full vortex floor.
func _stamp(f: Dictionary, shape: Vector4, mask: PackedFloat32Array, bank: PackedFloat32Array, bed: PackedFloat32Array) -> void:
	var channel: bool = f.kind in ["line", "ramp", "halfpipe", "rollers"]
	var quarter: bool = f.kind == "quarter"
	var a: Vector2 = f.a
	var b: Vector2 = f.b
	var width: float = f.r
	var reach: float = D.CLEAR
	var rise: float = 0.0
	var top: Vector2 = f.top
	var dir: Vector2 = f.dir
	var back: float = 0.0
	var length: float = 0.0
	if channel:
		width = maxf(width - float(f.edge), D.PAD)
		rise = float(f.height) * shape.x
		f.bed_share = shape.x
		back = f.back
		length = f.length
		reach = clampf(rise * shape.y, D.SPREAD.x, D.SPREAD.y)
	elif quarter:
		# Give the deck an earth bank along the sides while keeping the curved face intact.
		width -= float(f.edge)
		rise = float(f.height) * D.APRON
		back = f.back
		length = a.distance_to(b) - back
	var lock: float = D.LOCK if channel else width
	if f.kind == "whirlpool":
		lock += D.LOCK
	var pad: float = maxf(width + D.PAD, lock) + reach * (1.0 + D.ASYMMETRY)
	var lo := Vector2i(((a.min(b) - Vector2.ONE * pad) / D.STEP).floor()) + Vector2i.ONE * ORIGIN
	var hi := Vector2i(((a.max(b) + Vector2.ONE * pad) / D.STEP).ceil()) + Vector2i.ONE * ORIGIN
	for zi in range(maxi(lo.y, 0), mini(hi.y + 1, SIDE)):
		for xi in range(maxi(lo.x, 0), mini(hi.x + 1, SIDE)):
			var p := Vector2(xi - ORIGIN, zi - ORIGIN) * D.STEP
			var dist: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			var d: float = dist - width - D.PAD
			if d >= reach * (1.0 + D.ASYMMETRY) and dist >= lock + D.CLEAR:
				continue
			var i: int = zi * SIDE + xi
			var blend: float = smoothstep(0.0, D.CLEAR, dist - lock)
			var h: float = 0.0
			if channel:
				var along: float = dir.dot(p - top)
				h = rise * Features.descent(along, back, length)
				# Vary the two flanks independently, while leaving the ride axis straight.
				var side: float = signf(dir.cross(p - top))
				var spread: float = reach * (1.0 + D.ASYMMETRY * side * sin(along / reach * 2.0 + dir.x))
				bank[i] = maxf(bank[i], h * (1.0 - smoothstep(0.0, spread, d)))
			elif quarter:
				var along: float = dir.dot(p - top)
				var shoulder: float = rise * Features.descent(along - length, length, back)
				bank[i] = maxf(bank[i], shoulder * (1.0 - smoothstep(0.0, reach, d)))
				blend = smoothstep(0.0, float(f.edge), dist - lock)
			if blend < mask[i]:
				mask[i] = blend
				bed[i] = h


## Large-scale stage silhouettes. Coordinates are along and across the local axis, m.
static func _form(stage: String, u: float, v: float, r: float, phase: float, span: float) -> float:
	var k: float = TAU / span
	match stage:
		"graveyard":  # Offset barrows with saddles between the burial mounds.
			return 0.64 * cos(v * k + sin(u * k)) + 0.52 * sin(u * k + phase)
		"crimson_march":  # Paired earthworks beside a long sunken road.
			return -cos(v * k + 0.45 * sin(u * k + phase)) * (0.86 + 0.14 * cos(u * k))
		"sanctum":  # Octagonal terraces cut through by two broad crossing aisles.
			var ring: float = maxf(maxf(absf(u), absf(v)), (absf(u) + absf(v)) * sqrt(0.5))
			return smoothstep(-0.72, 0.72, -cos(ring * k)) * smoothstep(0.06, 0.42, minf(absf(u), absf(v)) / span)
		"cove":  # Crescent dunes around a low beach.
			return sin((r + 0.23 * u) * k + 0.58 * sin(v * k + phase))
		"fleet":  # Oblique sandbars with a diagonal channel between the wrecks.
			return 0.68 * cos((u + 0.52 * v) * k) - 0.48 * cos((v - 0.32 * u) * k + phase)
		"maelstrom":  # Three curling banks on the outer shelf, clear of the basin.
			return sin(3.0 * atan2(v, u) + (r - span) * k) * smoothstep(span, span * 1.4, r)
	return 0.0


## Sample continuously between lattice sites. Outside the disc only the original rim contributes.
func sample(x: float, z: float) -> float:
	var u: float = x / D.STEP + ORIGIN
	var v: float = z / D.STEP + ORIGIN
	var xi: int = floori(u)
	var zi: int = floori(v)
	if xi < 0 or zi < 0 or xi >= SIDE - 1 or zi >= SIDE - 1:
		return 0.0
	var i: int = zi * SIDE + xi
	return lerpf(lerpf(heights[i], heights[i + 1], u - xi),
			lerpf(heights[i + SIDE], heights[i + SIDE + 1], u - xi), v - zi)
