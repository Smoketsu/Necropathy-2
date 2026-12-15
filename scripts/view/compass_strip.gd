## CompassStrip: the compass strip at the top of the HUD (GDD §10 "a compass strip with the nearest unvisited points of
## interest and the Boss Gate"; §15.0 "World content: compass strip and full map"). For each kind of point of interest
## it shows the nearest one still to visit (an unclaimed Soul Font, a closed coffin, an untaken grave mound, an unused
## Curse Skull, an Evolution Altar that can start, a sleeping Challenge Cairn, an unrung Soul Bell, the Ferryman) as its
## own billboard sprite placed by its bearing from the camera's view (straight ahead in the middle, behind pinned at
## an edge) with its distance under it, plus the Boss Gate (or, once the boss is dead, the portal). A woken cairn shows
## its pack's count. The pinned gate and altar markers of MapHud stay as they were. It only reads the Sim and the
## camera; drawn with _draw() (a few textures and strings a frame).
class_name CompassStrip
extends Control

const U := preload("res://scripts/data/ui_data.gd")

## The Sim being drawn (set by update()).
var sim_ref: Sim = null
## Loaded sprite textures by path (view only; never iterated).
var textures: Dictionary = {}
## The text font.
var font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -U.COMPASS_WIDTH * 0.5
	offset_right = U.COMPASS_WIDTH * 0.5
	offset_top = U.COMPASS_TOP
	offset_bottom = U.COMPASS_TOP + U.COMPASS_HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load(U.FONT)


## Redraws from the sim this frame.
func update(sim: Sim) -> void:
	sim_ref = sim
	queue_redraw()


## The compass kind of map object o ("" = not shown): one entry per kind on the strip and the full map.
static func kind_of(o: MapObject) -> String:
	if o is PactAltar:
		return "pact"
	if o is RibVault:
		return "vault"
	if o is SoulFont:
		return "font"
	if o is Coffin:
		return "coffin"
	if o is GraveMound:
		return "mound"
	if o is CurseSkull:
		return "skull"
	if o is EvoAltar:
		return "altar"
	if o is ChallengeCairn:
		return "cairn"
	if o is SoulBell:
		return "bell"
	if o is Ferryman:
		return "ferry"
	if o is BossGate or o is Portal:
		return "gate"
	return ""


## True while map object o is still worth a visit (the strip's "unvisited"; the full map dims the rest).
static func pending(sim: Sim, o: MapObject) -> bool:
	if o is PactAltar:
		return not (o as PactAltar).used
	if o is RibVault:
		return not (o as RibVault).ridden
	if not o.alive:
		return false
	if o is SoulFont:
		return not (o as SoulFont).claimed
	if o is GraveMound:
		return not (o as GraveMound).taken
	if o is CurseSkull:
		return not (o as CurseSkull).used
	if o is EvoAltar:
		return (o as EvoAltar).active or (o as EvoAltar).can_start(sim)
	if o is ChallengeCairn:
		return not (o as ChallengeCairn).won
	if o is SoulBell:
		return not (o as SoulBell).rung
	if o is BossGate:
		return sim.portal == null and (o as BossGate).opened_at < 0.0
	return true


func _draw() -> void:
	var sim: Sim = sim_ref
	var cam: Camera3D = get_viewport().get_camera_3d()
	if sim == null or cam == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), U.COMPASS_BACK)
	draw_line(Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, 8.0), Color(1, 1, 1, 0.8), 2.0)
	var fwd: Vector3 = -cam.global_transform.basis.z
	var right: Vector3 = cam.global_transform.basis.x
	var f := Vector2(fwd.x, fwd.z).normalized()
	var r := Vector2(right.x, right.z).normalized()
	var p := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var best: Dictionary = {}  # kind -> [object, distance]; looked up by kind, drawn in the fixed order below
	for o: MapObject in sim.objects:
		var k: String = kind_of(o)
		if k == "" or not pending(sim, o):
			continue
		var d: float = p.distance_to(Vector2(o.pos.x, o.pos.z))
		if d > U.COMPASS_RANGE and k != "gate":
			continue
		if not best.has(k) or d < float(best[k][1]):
			best[k] = [o, d]
	var order: Array = []  # [distance, kind] in the fixed kind order, then sorted nearest first (ties keep that order)
	for k: String in ["font", "coffin", "mound", "skull", "altar", "cairn", "bell", "ferry", "pact", "vault", "gate"]:
		if best.has(k):
			order.append([float(best[k][1]) if k != "gate" else -1.0, k])  # the gate's label always shows
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var labelled := PackedFloat32Array()  # x of each label drawn: a farther one that would overlap shows its icon only
	for e: Array in order:
		var k: String = e[1]
		var o: MapObject = best[k][0]
		var to: Vector2 = Vector2(o.pos.x, o.pos.z) - p
		var bearing: float = atan2(to.dot(r), to.dot(f))
		var x: float = size.x * 0.5 + clampf(bearing / (U.COMPASS_FOV * 0.5), -1.0, 1.0) * (size.x * 0.5 - U.COMPASS_ICON)
		var col: Color = Color.WHITE
		var label: String = "%d m" % int(best[k][1])
		if k == "gate":
			col = U.SOUL if o is Portal else U.CRIMSON
		elif k == "altar" or (k == "coffin" and sim.gold >= (o as Coffin).cost(sim)):
			col = U.GOLD
		elif k == "cairn" and (o as ChallengeCairn).active:
			col = U.CRIMSON
			label = "%d left" % (o as ChallengeCairn).left
		_icon(o.sprite if not (o is Portal) else "res://assets/sprites/objects/boss_gate.png", Vector2(x, 2.0), col)
		var free: bool = true
		for lx: float in labelled:
			free = free and absf(lx - x) >= U.COMPASS_LABEL_GAP
		if free:
			labelled.append(x)
			draw_string(font, Vector2(x - 40.0, size.y - 2.0), label, HORIZONTAL_ALIGNMENT_CENTER, 80.0, U.SIZE_SMALL, col)


## Draws sprite `path` fitted into a COMPASS_ICON-high box centred on top-middle point `at`, tinted `col`.
func _icon(path: String, at: Vector2, col: Color) -> void:
	if path == "":
		return
	var tex: Texture2D = textures.get(path)
	if tex == null:
		tex = load(path)
		textures[path] = tex
	var s: Vector2 = tex.get_size() * (U.COMPASS_ICON / tex.get_size().y)
	draw_texture_rect(tex, Rect2(at - Vector2(s.x * 0.5, 0.0), s), false, col)
