## CardScreen: the level-up card screen (GDD §5). While the Sim shows an offer it
## dims the view and shows the cards (icon, name, "New" or the next level, rarity in
## its colour, the gain (an Evolve card in gold), and a small gold line with the evolution progress when the card has one); the player picks with the mouse or keys 1-3 and the
## screen emits `picked`. Main hands the pick to Sim.pick(). It only reads the Sim.
class_name CardScreen
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const R := preload("res://scripts/data/run_data.gd")

## The player picked card `index` of the offer on screen.
signal picked(index: int)

## LevelUps.offers of the offer the cards were built for (-1 = none).
var shown_offer: int = -1
## The row of card buttons.
var row: HBoxContainer
## The title line.
var title: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	add_child(box)
	title = Label.new()
	title.add_theme_font_size_override("font_size", U.SIZE_HERO)
	title.add_theme_color_override("font_color", U.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var hint := Label.new()
	hint.text = "Click a card or press 1-3"
	hint.add_theme_font_size_override("font_size", U.SIZE_SMALL)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	visible = false


## Shows the sim's offer (building the cards once per offer) or hides.
func update(sim: Sim) -> void:
	var on: bool = sim.state == Sim.State.CARDS
	visible = on
	if not on or shown_offer == sim.level_ups.offers:
		return
	shown_offer = sim.level_ups.offers
	title.text = "Level %d" % sim.level
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for i in sim.level_ups.cards.size():
		row.add_child(_card(sim.level_ups.cards[i], i))


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var ke := event as InputEventKey
	var k: int = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
	if k >= KEY_1 and k < KEY_1 + row.get_child_count():
		get_viewport().set_input_as_handled()
		picked.emit(k - KEY_1)


func _card(c: Dictionary, i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = U.CARD_SIZE
	b.focus_mode = Control.FOCUS_NONE
	var rarity: int = c["rarity"]
	var sb := StyleBoxFlat.new()
	sb.bg_color = U.VIOLET
	var evo: bool = c["type"] == "evolve"  # the gold Evolve card (GDD §15.0 "Evolutions: Ready and Mastered")
	sb.border_color = U.GOLD if evo else (U.RARITY_COLORS[rarity] if c["type"] != "weapon_new" else U.SOUL)
	sb.set_border_width_all(6 if evo else 3)
	if evo:
		sb.bg_color = U.VIOLET.lerp(U.GOLD, 0.25)
	sb.set_corner_radius_all(0)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = U.VIOLET.lightened(0.15)
	hover.border_color = U.GOLD
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(func() -> void: picked.emit(i))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 16
	v.offset_bottom = -16
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var key := _text("%d" % (i + 1), U.SIZE_SMALL, Color(1, 1, 1, 0.6))
	v.add_child(key)
	if String(c["icon"]) != "":
		var icon := TextureRect.new()
		icon.texture = load(c["icon"])
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(96, 96)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(icon)
	v.add_child(_text(c["name"], U.SIZE_HEADER, Color.WHITE))
	var tag: String = c["tag"]
	if c["type"] in ["weapon_up", "tome_new", "tome_up"]:
		tag += "  ·  " + R.RARITY_NAMES[rarity]
	v.add_child(_text(tag, U.SIZE_BODY, U.GOLD if evo else (U.SOUL if c["type"] == "weapon_new" else U.RARITY_COLORS[rarity])))
	var desc := _text(c["desc"], U.SIZE_BODY, Color(0.9, 0.9, 0.9))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	if String(c.get("synergy", "")) != "":  # the weapon's army synergy (GDD §6: hinted on cards), soul-teal
		var syn := _text(c["synergy"], U.SIZE_SMALL, U.SOUL)
		syn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(syn)
	if String(c.get("hint", "")) != "":  # the evolution progress of the weapon (or of the weapon this tome evolves)
		var hint := _text(c["hint"], U.SIZE_SMALL, U.GOLD.darkened(0.1))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hint)
	return b


func _text(s: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
