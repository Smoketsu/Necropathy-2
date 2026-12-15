## SettingsMenu: the settings screen (GDD §15.0 "Settings screen"), opened from the title screen and,
## in a run, from the debug menu (there is no pause menu; the debug menu pauses the run). Plain
## Controls in the title / Arsenal look: volume sliders (Master, Music, Sound effects), mouse
## sensitivity, invert look, field of view, fullscreen, combat effects and 3D models, then Back.
## Keyboard, mouse and gamepad focus move down the rows; left / right moves a slider. Every change
## is written into the save's settings at once and announced with `changed` (Main applies it live);
## Main saves when the screen closes (Back or Esc / pad B). On the Web the fullscreen box follows the
## browser's real state (the player can leave fullscreen with Esc). View only: it changes the save's
## settings, never a Sim. Rows come from SettingsData, so a new setting is a data row plus its use.
class_name SettingsMenu
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const SET := preload("res://scripts/data/settings_data.gd")

## A setting changed (the save's settings already hold the new value).
signal changed
## Back was pressed (or Esc / pad B).
signal closed

## The save whose settings are shown and changed (set before the menu enters the tree).
var save: SaveGame
## Colour behind the panel (opaque on the title; Main lets the run show through).
var backdrop: Color = U.TITLE_BACK
## The fullscreen box (kept in step with the window's real mode).
var fullscreen_box: CheckBox
## The first row's control (focused when the screen opens).
var first: Control
## The Back button.
var back_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = backdrop
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var panel := PanelContainer.new()
	var sb := preload("res://scripts/view/grimoire.gd").panel(Color(U.INK, 0.97))
	sb.border_width_top = 3
	sb.border_width_left = 1
	sb.shadow_size = 12
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = SET.PANEL_SIZE
	centre.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", U.SIZE_HEADER)
	title.add_theme_color_override("font_color", U.GOLD)
	v.add_child(title)
	for key: String in SET.LABELS:
		var c: Control = _slider(v, key) if SET.RANGES.has(key) else _box(v, key)
		if first == null:
			first = c
	fullscreen_box = _find_box("fullscreen")
	back_button = Button.new()
	back_button.text = "Back"
	back_button.add_theme_font_size_override("font_size", U.SIZE_BODY)
	back_button.pressed.connect(func() -> void: closed.emit())
	v.add_child(back_button)
	first.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


## The fullscreen box shows the window's real mode (the browser's Esc leaves fullscreen by itself).
func _process(_delta: float) -> void:
	if fullscreen_box != null:
		fullscreen_box.set_pressed_no_signal(is_fullscreen())


## True while the window (or the Web page) is fullscreen.
static func is_fullscreen() -> bool:
	var m: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## A labelled slider row for float setting `key`, with its value beside it.
func _slider(parent: Control, key: String) -> Control:
	var h := _row(parent, key)
	var r: Array = SET.RANGES[key]
	var s := HSlider.new()
	s.min_value = r[0]
	s.max_value = r[1]
	s.step = r[2]
	s.value = float(save.settings[key])
	s.custom_minimum_size = Vector2(SET.SLIDER_WIDTH, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var val := Label.new()
	val.custom_minimum_size = Vector2(70, 0)
	val.text = _shown(key, s.value)
	h.add_child(val)
	s.value_changed.connect(func(x: float) -> void:
		save.settings[key] = x
		val.text = _shown(key, x)
		changed.emit())
	return s


## A labelled check box row for bool setting `key`.
func _box(parent: Control, key: String) -> Control:
	var h := _row(parent, key)
	var b := CheckBox.new()
	b.name = key
	b.button_pressed = is_fullscreen() if key == "fullscreen" else bool(save.settings[key])
	b.toggled.connect(func(on: bool) -> void:
		save.settings[key] = on
		changed.emit())
	h.add_child(b)
	return b


## A row: the setting's label in a fixed-width column.
func _row(parent: Control, key: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	parent.add_child(h)
	var l := Label.new()
	l.text = SET.LABELS[key]
	l.custom_minimum_size = Vector2(330, 0)
	h.add_child(l)
	return h


## The check box made for `key`.
func _find_box(key: String) -> CheckBox:
	return find_child(key, true, false) as CheckBox


## How a slider's value reads: volumes as percent, sensitivity as a multiplier, FOV in degrees.
static func _shown(key: String, x: float) -> String:
	match key:
		"sensitivity":
			return "x%.2f" % x
		"fov":
			return "%d" % roundi(x)
	return "%d%%" % roundi(x * 100.0)
