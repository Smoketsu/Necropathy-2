## MetaScreen: the frame the title's meta screens share (Ossuary, Quests, Codex, the character
## choice; GDD §10, §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex"): the title's
## backdrop, a centred violet panel of UiData.META_SIZE (fits 1280×720) with a gold heading and a
## Back button at the bottom; Back and ui_cancel emit `closed`. Subclasses fill `body` in _build().
## The plain look of the Arsenal (a proper art pass comes later). View only.
class_name MetaScreen
extends Control

const U := preload("res://scripts/data/ui_data.gd")

## Back was pressed (or ui_cancel).
signal closed

## The save shown and changed (set before the screen enters the tree).
var save: SaveGame
## The heading label (subclasses may rewrite it).
var heading: Label
## The panel's column between the heading and Back (subclasses fill it).
var body: VBoxContainer
## The Back button.
var back_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = U.TITLE_BACK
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
	panel.custom_minimum_size = U.META_SIZE
	centre.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	heading = Label.new()
	heading.add_theme_font_size_override("font_size", U.SIZE_HEADER)
	heading.add_theme_color_override("font_color", U.GOLD)
	v.add_child(heading)
	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	v.add_child(body)
	back_button = Button.new()
	back_button.text = "Back"
	back_button.add_theme_font_size_override("font_size", U.SIZE_BODY)
	back_button.pressed.connect(func() -> void: closed.emit())
	v.add_child(back_button)
	_build()


## Fills `body` (override).
func _build() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


## A label of `size` in `col`, added to `parent`.
static func text(parent: Control, s: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


## A pixel icon of `px` px from `path` (a dark silhouette when `dark`), added to `parent`.
static func icon(parent: Control, path: String, px: float, dark: bool) -> TextureRect:
	var tr := TextureRect.new()
	if path != "" and ResourceLoader.exists(path):
		tr.texture = load(path)
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if dark:
		tr.modulate = U.LOCKED_ICON
	parent.add_child(tr)
	return tr


## A scroll area filling the rest of `parent`, with its inner column returned.
static func scroll(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	return v


## An integer with comma thousands separators.
static func thousands(n: int) -> String:
	return ArsenalMenu._thousands(n)
