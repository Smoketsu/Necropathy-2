## TitleScreen: the small title screen (GDD §15.0 "Save, title screen, Arsenal and unlocks"):
## the game's name, Play, Arsenal, Settings and the seed of the next run, nothing else. Plain Controls in
## the HUD's look (Jersey 10, violet base, gold title); keyboard, mouse and gamepad focus move
## between Play, Arsenal, Settings and the seed field. Main shows it at launch and after "Title" on the
## results panel; `?bot` on the Web, `-- --bot`, the autotest and a Restart skip it. View only.
class_name TitleScreen
extends Control

const U := preload("res://scripts/data/ui_data.gd")

## Play was pressed: start a run on this seed.
signal play_pressed(seed_value: int)
## Arsenal was pressed.
signal arsenal_pressed
## Settings was pressed.
signal settings_pressed

## The seed field (an integer; anything else plays the default seed).
var seed_edit: LineEdit
## The Play button (focused when the screen opens).
var play_button: Button
## Seed shown in the field when the screen opens.
var default_seed: int = 1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = U.TITLE_BACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	centre.add_child(v)
	var title := Label.new()
	title.text = U.TITLE_TEXT
	title.add_theme_font_size_override("font_size", U.SIZE_HERO)
	title.add_theme_color_override("font_color", U.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	play_button = _button(v, "Play")
	play_button.pressed.connect(_play)
	var ars: Button = _button(v, "Arsenal")
	ars.pressed.connect(func() -> void: arsenal_pressed.emit())
	var st: Button = _button(v, "Settings")
	st.pressed.connect(func() -> void: settings_pressed.emit())
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var l := Label.new()
	l.text = "Seed"
	l.add_theme_color_override("font_color", U.MUTED)
	h.add_child(l)
	seed_edit = LineEdit.new()
	seed_edit.text = str(default_seed)
	seed_edit.custom_minimum_size = Vector2(160, 0)
	seed_edit.text_submitted.connect(func(_t: String) -> void: _play())
	h.add_child(seed_edit)
	play_button.call_deferred("grab_focus")


## A wide button in the title's column.
func _button(parent: Control, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(U.TITLE_BUTTON_WIDTH, 0)
	b.add_theme_font_size_override("font_size", U.SIZE_HEADER)
	parent.add_child(b)
	return b


func _play() -> void:
	play_pressed.emit(int(seed_edit.text) if seed_edit.text.strip_edges().is_valid_int() else default_seed)
