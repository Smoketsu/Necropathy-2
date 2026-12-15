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
## Playback state persists between comparison pages.
var motion: StringName = &"walk"
## Freeze motion without disabling camera controls.
var paused: bool = false
## Imported players on the current comparison page.
var players: Array[AnimationPlayer] = []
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
	hint = _caption(layer, 13, Color("92d6ce"))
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
	hint.add_theme_font_size_override("font_size", clampi(int(size.x / 78.0), 9, 15))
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
	players.clear()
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
		for node: Node in actor.find_children("*", "AnimationPlayer", true, false):
			players.append(node as AnimationPlayer)
		pivots.append(pivot)
		names.append(id.capitalize().replace(" Of The ", " of the "))
	title.text = "%02d   /   %02d      %s" % [page + 1, Catalog.PAGES.size(), "      ·      ".join(names)]
	_play(motion if _available(motion) else &"walk")
	_fit()
	_process(0.0)


func _available(clip: StringName) -> bool:
	for player: AnimationPlayer in players:
		if not player.has_animation(clip):
			return false
	return not players.is_empty()


func _play(clip: StringName) -> void:
	if not _available(clip):
		return
	motion = clip
	for player: AnimationPlayer in players:
		player.play(motion, 0.12)
		player.seek(0.0, true)
	_update_controls()


func _update_controls() -> void:
	for player: AnimationPlayer in players:
		player.speed_scale = 0.0 if paused else 1.0
	var slide: String = "   4 Slide" if _available(&"slide") else ""
	var state: String = "paused" if paused else "playing"
	hint.text = "%s (%s)    ·    1 Idle   2 Walk   3 Attack%s   P Pause    ·    ← → Browse    Drag Turn    Wheel Zoom    Space Spin    R Reset" % [String(motion).capitalize(), state, slide]


func _process(delta: float) -> void:
	# Replay one-shot clips here without changing the imported animation resources.
	for player: AnimationPlayer in players:
		if not paused and not player.is_playing() and player.has_animation(motion):
			player.play(motion)
			player.seek(0.0, true)
	if spinning:
		yaw += 0.58 * delta
	for pivot: Node3D in pivots:
		pivot.rotation.y = yaw


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _play(&"idle")
			KEY_2: _play(&"walk")
			KEY_3: _play(&"attack")
			KEY_4: _play(&"slide")
			KEY_P:
				paused = not paused
				_update_controls()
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
