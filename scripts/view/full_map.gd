## FullMap: the full map on a held key (GDD §10 "the full map on a held key"; §15.0 "World content: compass strip and
## full map"). While Tab is held (no rebinding yet) a MAP_SIZE square shows the stage's disc: its terrain shaded from the
## heightfield (a single grid of Ground.height() samples, rendered once per stage into an ImageTexture of MAP_RES² pixels;
## no screen reads), every point of interest as its own sprite (dimmed once used: CompassStrip.pending()), the open
## portal, a running Evolution Altar's ring and a woken Challenge Cairn's pack count, the stage boss (a crimson dot), and
## the necromancer as an arrow along his facing. North is the world's -z (up on the map). View only: it reads the Sim.
class_name FullMap
extends Control

const U := preload("res://scripts/data/ui_data.gd")
## Height bands and common route geometry for the chart and world.
const D := preload("res://scripts/data/trail_data.gd")
## Derives routes from the current stage's features.
const Trails := preload("res://scripts/view/trail_art.gd")
const PD := preload("res://scripts/data/poi_data.gd")

## The Sim being drawn (set by update()).
var sim_ref: Sim = null
## The terrain image of the current stage (null until the map is first opened on it).
var terrain: ImageTexture = null
## The run seed, act and stage the terrain image was rendered for ([-1, -1, -1] = none).
var terrain_of: Array = [-1, -1, -1]
## Loaded sprite textures by path (view only; never iterated).
var textures: Dictionary = {}
## The text font.
var font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -U.MAP_SIZE * 0.5
	offset_right = U.MAP_SIZE * 0.5
	offset_top = -U.MAP_SIZE * 0.5
	offset_bottom = U.MAP_SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load(U.FONT)
	visible = false


## Shows the map while Tab is held (or `force`, the screenshot tool), rendering the terrain once per stage.
func update(sim: Sim, force: bool = false) -> void:
	sim_ref = sim
	visible = force or Input.is_physical_key_pressed(KEY_TAB)
	if not visible:
		return
	if terrain_of != [sim.run_seed, sim.act, sim.depth]:
		terrain = ImageTexture.create_from_image(render(sim.ground, sim.stage, U.MAP_RES))
		terrain_of = [sim.run_seed, sim.act, sim.depth]
	queue_redraw()


## Sample once per pixel and reuse neighbours for both hill shading and contours.
## A one-pixel margin gives the outer rim the same central difference as the floor.
static func render(g: Ground, stage: Dictionary, n: int) -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var r: float = g.edge_radius
	var step_m: float = 2.0 * r / n
	var stride: int = n + 2
	var heights := PackedFloat32Array()
	heights.resize(stride * stride)
	for py in stride:
		var z: float = (py - 0.5) * step_m - r
		for px in stride:
			var x: float = (px - 0.5) * step_m - r
			if x*x + z*z <= (r + step_m) * (r + step_m):
				heights[py * stride + px] = g.height(x, z)
	var base: Color = stage["ground_color"]
	var feature: Color = stage["feature_color"]
	var light := Vector2(-0.7, -0.7)
	for py in n:
		var z: float = (py + 0.5) * step_m - r
		for px in n:
			var x: float = (px + 0.5) * step_m - r
			if x*x + z*z > r*r:
				continue
			var i: int = (py + 1) * stride + px + 1
			var h: float = heights[i]
			var grad := Vector2(heights[i+1] - heights[i-1], heights[i+stride] - heights[i-stride]) / (2.0 * step_m)
			var grade: float = grad.length()
			var tone: float = clampf(0.78 + grad.dot(light) * -0.68, 0.4, 1.22)
			var level: float = clampf(h / U.MAP_SHADE_HEIGHT, -0.7, 1.0)
			var c := base.lerp(feature, smoothstep(0.0, 0.6, absf(level)))
			c = (c * tone).lightened(maxf(level, 0.0) * 0.43).darkened(maxf(-level, 0.0) * 0.68)
			# Drop contours on cliff faces and the outer wall where spacing would alias.
			var edge: float = absf(fposmod(h + D.CONTOUR * 0.5, D.CONTOUR) - D.CONTOUR * 0.5)
			var thickness: float = maxf(0.025, grade * step_m)
			var ink: float = (1.0 - smoothstep(0.0, thickness * 0.73, edge)) * smoothstep(0.07, 0.2, grade)
			c = c.darkened(0.26 * ink * (1.0 - smoothstep(0.6, 0.9, grade)))
			c.a = 0.94
			img.set_pixel(px, py, c)
	_trace(img, g, n, step_m)
	return img


## A warm stroke with a dark keyline and a single arrowhead per run, under interactive icons.
static func _trace(img: Image, g: Ground, n: int, step_m: float) -> void:
	var ink := Color("ffda91")
	var border := Color("302635")
	for run: Dictionary in Trails.routes(g):
		var axis: Vector2 = run.dir
		var origin: Vector2 = (run.start + Vector2.ONE * g.edge_radius) / step_m
		var length: float = float(run.length) / step_m
		var head: float = length * 0.82
		var wing: float = clampf(length * 0.33, 3.0, 5.0)
		var end: Vector2 = origin + axis * length
		var lo: Vector2i = Vector2i(origin.min(end).floor()) - Vector2i(6, 6)
		var hi: Vector2i = Vector2i(origin.max(end).ceil()) + Vector2i(6, 6)
		for y in range(maxi(lo.y, 0), mini(hi.y, n)):
			for x in range(maxi(lo.x, 0), mini(hi.x, n)):
				var d := Vector2(x + 0.5, y + 0.5) - origin
				var v: float = axis.dot(d)
				var u: float = absf(axis.cross(d))
				if u > wing + 2.0:
					continue
				var a := Vector2(v - head, u)
				var line: float = Vector2(v - clampf(v, 0.0, length), u).length()
				var closest := Geometry2D.get_closest_point_to_segment(a, Vector2.ZERO, Vector2(-wing, wing * 0.74))
				var dist: float = minf(line, a.distance_to(closest))
				if dist > 2.0:
					continue
				var c := img.get_pixel(x, y).lerp(border, 1.0 - smoothstep(0.85, 1.95, dist))
				img.set_pixel(x, y, c.lerp(ink, 1.0 - smoothstep(0.16, 1.03, dist)))


## Map point (px) of world ground point (x, z).
func _to_map(x: float, z: float) -> Vector2:
	var r: float = sim_ref.ground.edge_radius
	return Vector2((x + r) / (2.0 * r), (z + r) / (2.0 * r)) * size


func _draw() -> void:
	var sim: Sim = sim_ref
	if sim == null or terrain == null:
		return
	draw_rect(Rect2(Vector2(-8, -8), size + Vector2(16, 16)), U.VIOLET)
	draw_texture_rect(terrain, Rect2(Vector2.ZERO, size), false)
	draw_string(font, Vector2(8, U.SIZE_SMALL), "North", HORIZONTAL_ALIGNMENT_LEFT, -1, U.SIZE_SMALL, Color.WHITE)
	draw_string(font, Vector2(0, size.y - 10), "Ride lines", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8, U.SIZE_SMALL, Color("ffda91"))
	draw_line(size - Vector2(132, 17), size - Vector2(106, 17), Color("ffda91"), 2.0, true)
	draw_polyline(PackedVector2Array([size - Vector2(112, 22), size - Vector2(106, 17), size - Vector2(112, 12)]), Color("ffda91"), 2.0, true)
	_icon(PD.PACT_ICON, Vector2(18, size.y - 10), Color.WHITE)
	_icon(PD.RIB_ICON, Vector2(148, size.y - 10), Color.WHITE)
	draw_string(font, Vector2(36, size.y - 12), "Pact Altar", HORIZONTAL_ALIGNMENT_LEFT, -1, U.SIZE_SMALL, U.PAPER)
	draw_string(font, Vector2(166, size.y - 12), "Rib Vault", HORIZONTAL_ALIGNMENT_LEFT, -1, U.SIZE_SMALL, U.PAPER)
	var k: float = size.x / (2.0 * sim.ground.edge_radius)  # px per m
	draw_arc(_to_map(0.0, 0.0), sim.ground.rim_start * k, 0.0, TAU, 96, Color(1, 1, 1, 0.25), 1.0)  # the rim's foot
	for o: MapObject in sim.objects:
		var kind: String = CompassStrip.kind_of(o)
		if kind == "" or (not o.alive and not (o is Coffin)):
			continue
		var at: Vector2 = _to_map(o.pos.x, o.pos.z)
		var col := Color(1, 1, 1, 1.0 if CompassStrip.pending(sim, o) else U.MAP_USED_ALPHA)
		if o is Portal:
			draw_circle(at, 7.0, U.SOUL)
			continue
		if o is EvoAltar and (o as EvoAltar).active:
			draw_arc(at, PD.ALTAR_RING_RADIUS * k, 0.0, TAU, 48, U.GOLD, 2.0)
		if o is ChallengeCairn and (o as ChallengeCairn).active:
			draw_string(font, at + Vector2(-30, -U.MAP_ICON - 2), "%d left" % (o as ChallengeCairn).left, HORIZONTAL_ALIGNMENT_CENTER, 60.0, U.SIZE_SMALL, U.CRIMSON)
		if o is RibVault:
			var axis: Vector2 = (o as RibVault).axis
			draw_line(at - axis * 11, at + axis * 11, U.SOUL, 2.0, true)
			for side: float in [-0.7, 0.7]:
				draw_line(at + axis * 11, at + axis * 11 - axis.rotated(side) * 6, U.SOUL, 2.0, true)
		_icon(o.sprite, at, col)
	var boss: BossKit = sim.stage_boss()
	if boss != null and boss.boss_slot(sim) >= 0:
		var b: int = boss.boss_slot(sim)
		draw_circle(_to_map(sim.swarm.xs[b], sim.swarm.zs[b]), 6.0, U.CRIMSON)
	var me: Vector2 = _to_map(sim.motor.pos.x, sim.motor.pos.z)
	var f: Vector2 = sim.motor.facing.normalized() if sim.motor.facing.length() > 0.01 else Vector2(0, -1)
	var a: float = U.MAP_ARROW
	draw_circle(me, a * 1.12, Color("181426"))
	draw_colored_polygon(PackedVector2Array([me + f * a, me + f.rotated(2.5) * a * 0.7, me + f.rotated(-2.5) * a * 0.7]), U.SOUL)
	draw_string(font, Vector2(0, size.y + 4 + U.SIZE_SMALL), "%s   (Tab)" % sim.stage["name"], HORIZONTAL_ALIGNMENT_CENTER, size.x, U.SIZE_SMALL, Color.WHITE)


## Draws sprite `path` fitted into a MAP_ICON-high box standing on map point `at` (its feet), tinted `col`.
func _icon(path: String, at: Vector2, col: Color) -> void:
	if path == "":
		return
	var tex: Texture2D = textures.get(path)
	if tex == null:
		tex = load(path)
		textures[path] = tex
	var s: Vector2 = tex.get_size() * (U.MAP_ICON / tex.get_size().y)
	draw_texture_rect(tex, Rect2(at - Vector2(s.x * 0.5, s.y), s), false, col)
