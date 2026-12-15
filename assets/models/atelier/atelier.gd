## Standalone preview scene. The simulation, save data and combat assets are never opened.
extends Node3D

## Static paths and paired summon IDs.
const Catalog := preload("res://assets/models/atelier/catalog.gd")
## Camera-space cel lighting, set only on the preview instances.
const INK := preload("res://assets/models/atelier/atelier.gdshader")

## Current comparison index, zero through page count minus one.
var page: int = 0
## Orbit angle in radians. Both models use the same angle.
var yaw: float = -0.2
## Enables continuous turntable inspection.
var spinning: bool = false
## Orthographic preview camera. Its size is in metres.
var lens: Camera3D
## Instance pivots on the active page, one per character.
var pivots: Array[Node3D] = []
## Caption and controls in viewport space.
var title: Label
var hint: Label # Bottom row with control bindings.


func _ready() -> void:
	lens = Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.environment = Environment.new()
	lens.environment.background_mode = Environment.BG_COLOR
	lens.environment.background_color = Color("201c31")
	add_child(lens)
	lens.position = Vector3(0, 2.4, 9)
	lens.look_at(Vector3(0, 1.39, 0))
	lens.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	title = _caption(layer, 22, Color("ffe2b2"))
	hint = _caption(layer, 14, Color("92d6ce"))
	hint.text = "←  →   Browse     ·     Drag to turn     ·     Wheel to zoom     ·     Space to spin     ·     R to reset"
	get_viewport().size_changed.connect(_fit)
	_show_page(0)


func _caption(layer: CanvasLayer, pixels: int, color: Color) -> Label:
	var label := Label.new()
	layer.add_child(label)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	return label


func _fit() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	title.size.x = size.x
	title.position.y = 12
	hint.size.x = size.x
	hint.position.y = size.y - 35
	var across: float = 5.96 if pivots.size() == 2 else 3.5
	lens.size = maxf(3.85, across * size.y / maxf(size.x, 1.0))


func _paint(root: Node3D) -> void:
	for child: Node in root.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		for slot: int in range(piece.mesh.get_surface_count()):
			var mat := piece.get_active_material(slot) as BaseMaterial3D
			if mat == null:
				continue
			var ink := ShaderMaterial.new()
			ink.shader = INK
			ink.set_shader_parameter("base_color", mat.albedo_color)
			if mat.albedo_texture != null:
				ink.set_shader_parameter("has_albedo", true)
				ink.set_shader_parameter("albedo_map", mat.albedo_texture)
			if mat.emission_texture != null:
				ink.set_shader_parameter("has_glow", true)
				ink.set_shader_parameter("glow_map", mat.emission_texture)
			piece.set_surface_override_material(slot, ink)


func _show_page(index: int) -> void:
	for old: Node3D in pivots:
		old.free()
	pivots.clear()
	page = posmod(index, Catalog.PAGES.size())
	var ids: Array = Catalog.PAGES[page]
	var names := PackedStringArray()
	for id: String in ids:
		var actor: Node3D = Catalog.make(id)
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position.x = (pivots.size() - 0.5 * (ids.size() - 1)) * 2.84
		pivot.add_child(actor)
		_paint(actor)
		pivots.append(pivot)
		names.append(id.capitalize().replace(" Of The ", " of the "))
	title.text = "%02d   /   %02d      %s" % [page + 1, Catalog.PAGES.size(), "      ·      ".join(names)]
	_fit()
	_process(0.0)


func _process(delta: float) -> void:
	if spinning:
		yaw += 0.58 * delta
	for pivot: Node3D in pivots:
		pivot.rotation.y = yaw


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_RIGHT: _show_page(page + 1)
			KEY_LEFT: _show_page(page - 1)
			KEY_SPACE: spinning = not spinning
			KEY_R:
				yaw = -0.2
				spinning = false
				_fit()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		spinning = false
		yaw += event.relative.x * 0.011
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: lens.size = maxf(1.0, lens.size * 0.9)
			MOUSE_BUTTON_WHEEL_DOWN: lens.size = minf(14.0, lens.size * 1.1)
