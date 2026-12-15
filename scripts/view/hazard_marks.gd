## HazardMarks: draws the enemies' telegraphs (GDD §7: threats you dodge by moving
## must read at speed) from every EnemyBehavior's marks(): charge lanes filling up
## until the charge, slam windup discs, travelling shockwave rings, and aim lines from a
## ranged enemy to the necromancer, a Radiant Inquisitor's burning holy ground (a gold disc that
## fades as it goes out), a Banner Bearer's aura (a dashed crimson-gold circle), the bosses' strikes
## (BossKit: a burning beam in gold, a Judgment's darkening disc with its soul-teal safe discs, the Last
## Light's closing ring of holy fire), a flier's dark shadow (FlierKit) and a Shieldbearer's crimson front arc
## (ShieldKit); also each Soul Font's circle (a soul-teal ring, filling
## as it charges). Ground marks hug the terrain (Ground.height per
## vertex). One ImmediateMesh rebuilt each frame. View only: it reads the Sim.
class_name HazardMarks
extends MeshInstance3D

const HD := preload("res://scripts/data/hostile_data.gd")
const MD := preload("res://scripts/data/map_data.gd")

## The mesh rebuilt each frame.
var im: ImmediateMesh = ImmediateMesh.new()
## Scratch list of this frame's marks (view only).
var list: Array = []
## The Sim being drawn (set at the start of update()).
var sim_ref: Sim
## Frustum for small ground decorations, refreshed once per camera frame.
var planes: Array[Plane] = []
## Cached stationary ring edges for this stage, keyed by the font centre.
var font_edges: Dictionary = {}
## Owner of the cached height samples.
var terrain: Ground
## Heights from Ground used by the current stage mesh, shared read-only.
var surface := PackedFloat32Array()
## Grid width in vertices, minimum x/z in metres and inverse spacing in 1/m.
var stride: int = 0
var origin: float = 0.0
var inverse: float = 0.0


## Share the displayed triangles so tells follow the rendered slope between samples.
func bind_surface(g: Ground, samples: PackedFloat32Array, n: int, lo: float, q: float) -> void:
	terrain = g
	surface = samples
	stride = n + 1
	origin = lo
	inverse = 1.0 / q
	font_edges.clear()


func _ready() -> void:
	mesh = im
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hazard.gdshader")
	mat.render_priority = 2
	material_override = mat
	custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # marks roam the whole map


## Redraws every telegraph of the sim as it is now.
func update(sim: Sim) -> void:
	sim_ref = sim
	if terrain != sim.ground:
		terrain = sim.ground
		stride = 0
		font_edges.clear()
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		planes = cam.get_frustum()
	else:
		planes.clear()
	list.clear()
	for b: EnemyBehavior in sim.spawner.behaviours:
		if b != null:
			b.marks(sim, list)
	for o: MapObject in sim.objects:
		if o is SoulFont and o.alive and _in_view(o.pos, o.radius * 2.0):
			list.append({"type": "font", "x": o.pos.x, "z": o.pos.z, "r": o.radius, "k": (o as SoulFont).charge / MD.FONT_CHARGE_TIME})
	# Cull before opening the mesh so an empty frustum cannot end an empty surface.
	var written: int = 0
	for mk: Dictionary in list:
		if mk.type == "shield" and not _in_view(Vector3(mk.x, mk.y, mk.z), 2.0 * float(mk.r)):
			continue
		list[written] = mk
		written += 1
	list.resize(written)
	im.clear_surfaces()
	if list.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for mk: Dictionary in list:
		match String(mk["type"]):
			"lane":
				var o := Vector2(mk["x"], mk["z"])
				var d := Vector2(mk["dx"], mk["dz"])
				var w: float = mk["width"]
				var l: float = mk["length"]
				_lane(o, d, l, w, HD.WARN_COLOR, Vector2(2, clampf(mk["k"], 0.0, 1.0)))
			"disc":
				_disc(Vector2(mk["x"], mk["z"]), mk["r"], clampf(mk["k"], 0.0, 1.0))
			"ring":
				var r: float = mk["r"]
				var hw: float = float(mk["width"]) * 0.5
				_band(Vector2(mk["x"], mk["z"]), maxf(0.0, r - hw), r + hw, HD.RING_COLOR)
			"line":
				_line(mk["from"], mk["to"])
			"zone":
				var zc := Vector2(mk["x"], mk["z"])
				var zr: float = mk["r"]
				var fade: float = clampf(float(mk["k"]) * HD.ZONE_FADE, 0.0, 1.0)  # goes out over its last 1 / ZONE_FADE of life
				var ring: Color = HD.ZONE_RING
				var fill: Color = HD.ZONE_FILL
				ring.a *= fade
				fill.a *= fade
				_band(zc, 0.0, zr - HD.ZONE_RING_WIDTH, fill)
				_band(zc, zr - HD.ZONE_RING_WIDTH, zr, ring)
			"aura":
				var ac := Vector2(mk["x"], mk["z"])
				var ar: float = mk["r"]
				_band(ac, 0.0, ar, HD.AURA_FILL)
				_band(ac, ar - HD.AURA_WIDTH, ar, HD.AURA_COLOR, true)
			"beam":
				var bo := Vector2(mk["x"], mk["z"])
				var bd := Vector2(mk["dx"], mk["dz"])
				_lane(bo, bd, float(mk["length"]), float(mk["width"]), HD.BEAM_COLOR)
				_lane(bo, bd, float(mk["length"]), float(mk["width"]) * HD.BEAM_CORE, HD.BEAM_CORE_COLOR)
			"judge":
				var jc := Vector2(mk["x"], mk["z"])
				var jr: float = mk["r"]
				var jk: float = clampf(mk["k"], 0.0, 1.0)
				var jf: Color = HD.WARN_FILL
				jf.a *= 0.25 + 0.5 * jk  # the judged ground darkens as it nears
				_band(jc, 0.0, jr, jf)
				_band(jc, jr - HD.SAFE_RING_WIDTH, jr, HD.WARN_FILL)
				var sr: float = mk["sr"]
				for sc: Vector2 in mk["safe"]:
					_band(sc, 0.0, sr, HD.SAFE_FILL)
					_band(sc, sr - HD.SAFE_RING_WIDTH, sr, HD.SAFE_RING)
			"wall":
				var wc := Vector2(mk["x"], mk["z"])
				var wr: float = mk["r"]
				_band(wc, wr, wr + HD.WALL_EDGE, HD.WALL_COLOR)
				_band(wc, wr + HD.WALL_EDGE, wr + HD.WALL_DEPTH, HD.WALL_FILL)
			"shadow":
				_band(Vector2(mk["x"], mk["z"]), 0.0, float(mk["r"]), HD.SHADOW_COLOR)
			"shield":
				_arc(Vector2(mk["x"], mk["z"]), Vector2(mk["dx"], mk["dz"]), float(mk["r"]), float(mk["arc"]))
			"font":
				var fc := Vector2(mk["x"], mk["z"])
				var fr: float = mk["r"]
				_font(fc, fr)
				_band(fc, 0.0, fr * clampf(mk["k"], 0.0, 1.0), MD.FONT_FILL_COLOR)
	im.surface_end()


## Only cull small non-attacking markers. Always submit damage zones and windups.
func _in_view(p: Vector3, radius: float) -> bool:
	for plane: Plane in planes:
		if plane.distance_to(p) > radius:
			return false
	return true


## The outer ring never changes height or radius. Only the charging disc moves.
func _font(c: Vector2, r: float) -> void:
	var strip: PackedVector3Array = font_edges.get(c, PackedVector3Array())
	if strip.is_empty():
		for i in HD.MARK_SEGMENTS + 1:
			var d := Vector2.from_angle(TAU * float(i) / HD.MARK_SEGMENTS)
			strip.append(_g(c + d * (r - MD.FONT_RING_WIDTH)))
			strip.append(_g(c + d * r))
		font_edges[c] = strip
	for i in range(0, strip.size() - 2, 2):
		_quad(strip[i], strip[i+1], strip[i+3], strip[i+2], MD.FONT_RING_COLOR)


## A ground point lifted just above the terrain.
func _g(q: Vector2) -> Vector3:
	var x: float = (q.x - origin) * inverse
	var z: float = (q.y - origin) * inverse
	var i := floori(x)
	var j := floori(z)
	if i < 0 or j < 0 or i + 1 >= stride or j + 1 >= stride:
		return Vector3(q.x, sim_ref.ground.height(q.x, q.y) + HD.MARK_LIFT, q.y)
	x -= i
	z -= j
	var a := j * stride + i
	var y: float
	if x + z <= 1.0:
		y = surface[a] * (1.0 - x - z) + surface[a+1] * x + surface[a+stride] * z
	else:
		y = surface[a+stride+1] * (x + z - 1.0) + surface[a+1] * (1.0 - z) + surface[a+stride] * (1.0 - x)
	return Vector3(q.x, y + HD.MARK_LIFT, q.y)


## A single fan carries both the fixed impact radius and its advancing front.
func _disc(c: Vector2, radius: float, progress: float) -> void:
	var centre := _g(c)
	var u := Vector2.RIGHT
	var last := _g(c + u * radius)
	im.surface_set_color(HD.WARN_COLOR)
	im.surface_set_uv2(Vector2(1, progress))
	for i in HD.MARK_SEGMENTS:
		im.surface_set_uv(Vector2.ZERO)
		im.surface_add_vertex(centre)
		im.surface_set_uv(u)
		im.surface_add_vertex(last)
		u = Vector2.from_angle(TAU * float(i + 1) / HD.MARK_SEGMENTS)
		last = _g(c + u * radius)
		im.surface_set_uv(u)
		im.surface_add_vertex(last)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, style := Vector2.ZERO, start := 0.0, end := 1.0, x0 := -1.0, x1 := 1.0) -> void:
	im.surface_set_color(col)
	im.surface_set_uv2(style)
	im.surface_set_uv(Vector2(x0, start))
	im.surface_add_vertex(a)
	im.surface_set_uv(Vector2(x1, start))
	im.surface_add_vertex(b)
	im.surface_set_uv(Vector2(x1, end))
	im.surface_add_vertex(c)
	im.surface_set_uv(Vector2(x0, start))
	im.surface_add_vertex(a)
	im.surface_set_uv(Vector2(x1, end))
	im.surface_add_vertex(c)
	im.surface_set_uv(Vector2(x0, end))
	im.surface_add_vertex(d)


## A strip of length l and width w from o along unit d, in segments so it follows the ground.
func _lane(o: Vector2, d: Vector2, l: float, w: float, col: Color, style := Vector2.ZERO) -> void:
	if l <= 0.01:
		return
	var side: Vector2 = d.orthogonal() * (w * 0.5)
	var n: int = maxi(1, int(l / 2.0))
	var left := _g(o - side)
	var right := _g(o + side)
	for s in n:
		var p := o + d * (l * float(s + 1) / float(n))
		var next_left := _g(p - side)
		var next_right := _g(p + side)
		_quad(left, right, next_right, next_left, col, style, float(s) / n, float(s + 1) / n)
		left = next_left
		right = next_right


## A flat ring between radii r0 and r1 around c (r0 = 0 is a disc); dashed draws every other segment.
func _band(c: Vector2, r0: float, r1: float, col: Color, dashed: bool = false) -> void:
	if r1 <= 0.01:
		return
	var inner := _g(c + Vector2.RIGHT * r0)
	var outer := _g(c + Vector2.RIGHT * r1)
	for s in HD.MARK_SEGMENTS:
		var u := Vector2.from_angle(TAU * float(s + 1) / HD.MARK_SEGMENTS)
		var next_inner := _g(c + u * r0) if r0 > 0 else inner
		var next_outer := _g(c + u * r1)
		if not dashed or s % 2 == 0:
			_quad(inner, outer, next_outer, next_inner, col)
		inner = next_inner
		outer = next_outer


## Clip the front arc analytically in UV space. Sample the terrain at the two
## rear and front corners and both midpoints.
func _arc(c: Vector2, f: Vector2, r: float, arc: float) -> void:
	var outer := r + HD.SHIELD_WIDTH
	var side := f.orthogonal() * outer
	var front := f * outer
	var style := Vector2(4.0 + r / outer, cos(arc))
	var mid := _g(c)
	var tip := _g(c + front)
	_quad(_g(c - side), mid, tip, _g(c + front - side), HD.SHIELD_COLOR, style, 0.0, 1.0, -1.0, 0.0)
	_quad(mid, _g(c + side), _g(c + front + side), tip, HD.SHIELD_COLOR, style, 0.0, 1.0, 0.0, 1.0)


## Face the aim ribbon towards the camera so it stays visible at grazing angles.
func _line(a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position - a if cam != null else Vector3.UP
	var side := d.cross(eye).normalized() * HD.AIM_WIDTH
	_quad(a - side, a + side, b + side, b - side, HD.AIM_COLOR, Vector2(3, 0))
