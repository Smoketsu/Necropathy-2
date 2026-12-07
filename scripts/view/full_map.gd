## FullMap: the full map on a held key (GDD §10 "the full map on a held key"; §15.0 "World content: compass strip and
## full map"). While Tab is held (no rebinding yet) a MAP_SIZE square shows the stage's disc: its terrain shaded from the
## heightfield (Ground.height() and Ground.gradient(), rendered once per stage into an ImageTexture of MAP_RES² pixels;
## no screen reads), every point of interest as its own sprite (dimmed once used: CompassStrip.pending()), the open
## portal, a running Evolution Altar's ring and a woken Challenge Cairn's pack count, the stage boss (a crimson dot), and
## the necromancer as an arrow along his facing. North is the world's -z (up on the map). View only: it reads the Sim.
class_name FullMap
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const PD := preload("res://scripts/data/poi_data.gd")

## The Sim being drawn (set by update()).
var sim_ref: Sim = null
## The terrain image of the current stage (null until the map is first opened on it).
var terrain: ImageTexture = null
## The run seed and stage the terrain image was rendered for ([-1, -1] = none).
var terrain_of: Array = [-1, -1]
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
	if terrain_of != [sim.run_seed, sim.depth]:
		terrain = ImageTexture.create_from_image(render(sim.ground, sim.stage, U.MAP_RES))
		terrain_of = [sim.run_seed, sim.depth]
	queue_redraw()


## The terrain of `g` as an n×n image of its whole disc (outside it transparent): the stage's ground colour lit by a
## fixed light from the north-west through the slope, lightened with height.
static func render(g: Ground, stage: Dictionary, n: int) -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var r: float = g.edge_radius
	var base: Color = stage["ground_color"]
	var light := Vector2(-0.7, -0.7)
	for py in n:
		for px in n:
			var x: float = (float(px) + 0.5) / float(n) * 2.0 * r - r
			var z: float = (float(py) + 0.5) / float(n) * 2.0 * r - r
			if x * x + z * z > r * r:
				img.set_pixel(px, py, Color(0, 0, 0, 0))
				continue
			var grad: Vector2 = g.gradient(x, z)
			var shade: float = clampf(0.75 - grad.dot(light) * 0.6, 0.35, 1.25)
			var hk: float = clampf(g.height(x, z) / U.MAP_SHADE_HEIGHT, -0.5, 1.0)
			var c: Color = (base * shade).lightened(maxf(0.0, hk) * 0.35).darkened(maxf(0.0, -hk) * 0.5)
			c.a = 0.92
			img.set_pixel(px, py, c)
	return img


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
		_icon(o.sprite, at, col)
	var boss: BossKit = sim.stage_boss()
	if boss != null and boss.boss_slot(sim) >= 0:
		var b: int = boss.boss_slot(sim)
		draw_circle(_to_map(sim.swarm.xs[b], sim.swarm.zs[b]), 6.0, U.CRIMSON)
	var me: Vector2 = _to_map(sim.motor.pos.x, sim.motor.pos.z)
	var f: Vector2 = sim.motor.facing.normalized() if sim.motor.facing.length() > 0.01 else Vector2(0, -1)
	var a: float = U.MAP_ARROW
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
