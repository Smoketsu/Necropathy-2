## TitleScreen: the small title screen (GDD §15.0 "Save, title screen, Arsenal and unlocks"):
## the game's name, Play, Arsenal, Ossuary, Quests, Codex, Settings, the Soul Ash held and the seed
## of the next run (GDD §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex"; Play opens
## the character choice). Plain Controls in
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
## Ossuary, Quests or Codex was pressed (`which`: "ossuary", "quests", "codex").
signal meta_pressed(which: String)

## The seed field (an integer; anything else plays the default seed).
var seed_edit: LineEdit
## The Play button (focused when the screen opens).
var play_button: Button
## Seed shown in the field when the screen opens.
var default_seed: int = 1
## Soul Ash shown under the buttons (set before the screen enters the tree), Soul Ash.
var ash: int = 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	centre.offset_left = 56
	centre.offset_right = 586
	add_child(centre)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 11)
	centre.add_child(v)
	var title := MetaScreen.text(v, U.TITLE_TEXT, 86, U.PAPER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := ColorRect.new()
	line.color = U.GOLD
	line.custom_minimum_size.y = 2
	v.add_child(line)
	play_button = _button(v, "Begin run")
	play_button.add_theme_stylebox_override("normal", preload("res://scripts/view/grimoire.gd").panel(Color("164440"), U.SOUL))
	play_button.add_theme_color_override("font_color", U.SOUL)
	play_button.custom_minimum_size.y = 62
	play_button.pressed.connect(_play)
	var ars: Button = _button(v, "Arsenal")
	ars.pressed.connect(func() -> void: arsenal_pressed.emit())
	for which: String in ["ossuary", "quests", "codex"]:
		var mb: Button = _button(v, which.capitalize())
		mb.pressed.connect(func() -> void: meta_pressed.emit(which))
	var st: Button = _button(v, "Settings")
	st.pressed.connect(func() -> void: settings_pressed.emit())
	var ah := HBoxContainer.new()
	ah.alignment = BoxContainer.ALIGNMENT_CENTER
	ah.add_theme_constant_override("separation", 8)
	v.add_child(ah)
	MetaScreen.icon(ah, U.SOUL_ASH_ICON, 32.0, false)
	var al := Label.new()
	al.text = "%s Soul Ash" % ArsenalMenu._thousands(ash)
	al.add_theme_color_override("font_color", U.SOUL)
	ah.add_child(al)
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
	b.custom_minimum_size = Vector2(U.TITLE_BUTTON_WIDTH, 46)
	b.add_theme_font_size_override("font_size", U.SIZE_BODY)
	parent.add_child(b)
	return b


func _play() -> void:
	play_pressed.emit(int(seed_edit.text) if seed_edit.text.strip_edges().is_valid_int() else default_seed)


## Eclipse behind the actual Gravecaller. Static draw commands are cached between resizes.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("100d1d"))
	var moon := Vector2(935, 325)
	for j in range(40, 0, -1):
		draw_circle(moon, 202.0 + j * 9.0, Color(0.28, 0.18, 0.54, 0.038))
	draw_circle(moon, 219, Color("9c8aab"))
	draw_circle(moon + Vector2(-10, 4), 211, Color("403059"))
	for r: float in [237.0, 250.0, 300.0]:
		draw_arc(moon, r, 0.0, TAU, 180, Color(U.GOLD, 0.55), 1.0, true)
	for j in 72:
		var axis := Vector2.from_angle(TAU * j / 72.0)
		draw_line(moon + axis * 250, moon + axis * (295 if j % 6 == 0 else 258), Color(U.GOLD, 0.8), 2.0, true)
		if j % 6 == 0:
			draw_circle(moon + axis * 300, 4, U.GOLD)
	for i in 153:
		draw_circle(Vector2((i * 331) % 1280, (i * i * 79) % 720), 0.7 + i % 3 * 0.5, Color(U.SOUL, 0.48))
	draw_texture_rect(preload("res://assets/portraits/gravecaller.webp"), Rect2(578, 6, 700, 820), false)
	for i in 100:
		draw_rect(Rect2(372 + i * 2, 0, 2, 720), Color(Color("100d1d"), smoothstep(0, 100, i)))
		draw_rect(Rect2(572 + i * 1.4, 0, 1.5, 720), Color(Color("100d1d"), 1.0 - smoothstep(0, 100, i)))
		draw_rect(Rect2(0, 520 + i * 2, 1280, 2), Color(Color("100d1d"), smoothstep(0, 100, i)))
	draw_rect(Rect2(24, 24, 1232, 672), Color(U.GOLD, 0.42), false, 1.0)
