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


func _ready() -> void:
	mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # marks roam the whole map


## Redraws every telegraph of the sim as it is now.
func update(sim: Sim) -> void:
	sim_ref = sim
	list.clear()
	for b: EnemyBehavior in sim.spawner.behaviours:
		if b != null:
			b.marks(sim, list)
	for o: MapObject in sim.objects:
		if o is SoulFont and o.alive:
			list.append({"type": "font", "x": o.pos.x, "z": o.pos.z, "r": o.radius, "k": (o as SoulFont).charge / MD.FONT_CHARGE_TIME})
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
				_lane(o, d, l, w, HD.WARN_COLOR)
				_lane(o, d, l * clampf(mk["k"], 0.0, 1.0), w * 0.6, HD.WARN_FILL)
			"disc":
				_band(Vector2(mk["x"], mk["z"]), 0.0, float(mk["r"]), HD.WARN_COLOR)
				_band(Vector2(mk["x"], mk["z"]), 0.0, float(mk["r"]) * clampf(mk["k"], 0.0, 1.0), HD.WARN_FILL)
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
				_band(fc, fr - MD.FONT_RING_WIDTH, fr, MD.FONT_RING_COLOR)
				_band(fc, 0.0, fr * clampf(mk["k"], 0.0, 1.0), MD.FONT_FILL_COLOR)
	im.surface_end()


## A ground point lifted just above the terrain.
func _g(q: Vector2) -> Vector3:
	return Vector3(q.x, sim_ref.ground.height(q.x, q.y) + HD.MARK_LIFT, q.y)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		im.surface_set_color(col)
		im.surface_add_vertex(v)


## A strip of length l and width w from o along unit d, in segments so it follows the ground.
func _lane(o: Vector2, d: Vector2, l: float, w: float, col: Color) -> void:
	if l <= 0.01:
		return
	var side: Vector2 = d.orthogonal() * (w * 0.5)
	var n: int = maxi(1, int(l / 2.0))
	for s in n:
		var p0: Vector2 = o + d * (l * float(s) / float(n))
		var p1: Vector2 = o + d * (l * float(s + 1) / float(n))
		_quad(_g(p0 - side), _g(p0 + side), _g(p1 + side), _g(p1 - side), col)


## A flat ring between radii r0 and r1 around c (r0 = 0 is a disc); dashed draws every other segment.
func _band(c: Vector2, r0: float, r1: float, col: Color, dashed: bool = false) -> void:
	if r1 <= 0.01:
		return
	for s in HD.MARK_SEGMENTS:
		if dashed and s % 2 == 1:
			continue
		var a0: float = TAU * float(s) / float(HD.MARK_SEGMENTS)
		var a1: float = TAU * float(s + 1) / float(HD.MARK_SEGMENTS)
		var u0 := Vector2(cos(a0), sin(a0))
		var u1 := Vector2(cos(a1), sin(a1))
		_quad(_g(c + u0 * r0), _g(c + u0 * r1), _g(c + u1 * r1), _g(c + u1 * r0), col)


## A Shieldbearer's front: a band of radius r round c, `arc` either side of unit facing f.
func _arc(c: Vector2, f: Vector2, r: float, arc: float) -> void:
	var a0: float = atan2(f.y, f.x) - arc
	var n: int = 8
	for s in n:
		var u0 := Vector2.from_angle(a0 + 2.0 * arc * float(s) / float(n))
		var u1 := Vector2.from_angle(a0 + 2.0 * arc * float(s + 1) / float(n))
		_quad(_g(c + u0 * r), _g(c + u0 * (r + HD.SHIELD_WIDTH)), _g(c + u1 * (r + HD.SHIELD_WIDTH)), _g(c + u1 * r), HD.SHIELD_COLOR)


## A thin ribbon from a to b (an aim line), flat side up.
func _line(a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	var side: Vector3 = Vector3(-d.z, 0.0, d.x).normalized() * HD.AIM_WIDTH
	_quad(a - side, a + side, b + side, b - side, HD.AIM_COLOR)
