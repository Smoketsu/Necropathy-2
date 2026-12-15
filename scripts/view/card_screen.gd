## CardScreen: the level-up card screen (GDD §5). While the Sim shows an offer it
## dims the view and shows the cards (icon, name, "New" or the next level, rarity in
## its colour, the gain (an Evolve card in gold; the Ferryman's shop: its title, prices as tags, narrower cards so five fit), and a small gold line with the evolution progress when the card has one); the player picks with the mouse or keys 1-3 and the
## screen emits `picked`. Main hands the pick to Sim.pick(). On a level-up offer with Ossuary charges
## (GDD §5, §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex") a row of Reroll /
## Banish / Skip buttons with the charges left shows under the cards (keys R, B, S); Banish arms a
## mode in which the next new-weapon or new-tome card clicked is banished. They emit `charge_used`,
## which Main hands to Sim.use_charge(). It only reads the Sim.
class_name CardScreen
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const R := preload("res://scripts/data/run_data.gd")

## The player picked card `index` of the offer on screen.
signal picked(index: int)

## A charge was used: `kind` 0 reroll / 1 banish card `index` / 2 skip.
signal charge_used(kind: int, index: int)

## The Reroll / Banish / Skip row (hidden without charges or on an offer they do not act on).
var charge_row: HBoxContainer
## True while Banish is armed: the next banishable card clicked is banished, not picked.
var banishing: bool = false
## The cards on screen (for Banish mode).
var shown_cards: Array[Dictionary] = []
## LevelUps.offers of the offer the cards were built for (-1 = none).
var shown_offer: int = -1
## The row of card buttons.
var row: HBoxContainer
## The title line.
var title: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(U.INK, 0.74)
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
	charge_row = HBoxContainer.new()
	charge_row.alignment = BoxContainer.ALIGNMENT_CENTER
	charge_row.add_theme_constant_override("separation", 16)
	box.add_child(charge_row)
	var hint := Label.new()
	hint.text = "Click a card or press its number"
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
	banishing = false
	shown_cards = sim.level_ups.cards.duplicate()
	_charges(sim.level_ups)
	var shop: bool = sim.level_ups.cards.any(func(c: Dictionary) -> bool: return c["type"] == "leave")
	title.text = ("The Ferryman  ·  %d gold" % sim.gold) if shop else "Level %d" % sim.level
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	var n: int = sim.level_ups.cards.size()
	var w: float = minf(U.CARD_SIZE.x, (get_viewport_rect().size.x - U.CARD_ROW_INSET - 20.0 * float(n - 1)) / float(maxi(1, n)))  # more than 3 cards (the shop): narrower, so they fit
	for i in n:
		var b: Button = _card(sim.level_ups.cards[i], i)
		b.custom_minimum_size.x = w
		row.add_child(b)
	if n > 0:
		row.get_child(0).call_deferred("grab_focus")


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var ke := event as InputEventKey
	var k: int = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
	if k >= KEY_1 and k < KEY_1 + row.get_child_count():
		get_viewport().set_input_as_handled()
		_click(k - KEY_1)
	elif charge_row.visible and k in [KEY_R, KEY_B, KEY_S]:
		get_viewport().set_input_as_handled()
		_charge([KEY_R, KEY_B, KEY_S].find(k))


## A card was clicked: banished while Banish is armed (and it can be), else picked.
func _click(i: int) -> void:
	if banishing:
		if LevelUps.can_banish(shown_cards[i]):
			charge_used.emit(1, i)
		return
	picked.emit(i)


## A charge button (or its key): Reroll and Skip act at once, Banish arms or disarms its mode.
func _charge(kind: int) -> void:
	var b: Button = charge_row.get_child(kind) as Button
	if b.disabled:
		return
	if kind == 1:
		banishing = not banishing
		b.text = b.text.trim_suffix("  (pick a new card)") + ("  (pick a new card)" if banishing else "")
		return
	charge_used.emit(kind, 0)


## Rebuilds the charge buttons for `lu`'s offer; hidden when it holds no charge or the offer is not a level-up's.
func _charges(lu: LevelUps) -> void:
	for c in charge_row.get_children():
		charge_row.remove_child(c)
		c.queue_free()
	var any: bool = false
	for kind in 3:
		var key: String = ["reroll", "banish", "skip"][kind]
		var n: int = int(lu.charges.get(key, 0))
		any = any or n > 0
		var b := Button.new()
		b.text = "%s %d  [%s]" % [key.capitalize(), n, "RBS"[kind]]
		b.focus_mode = Control.FOCUS_ALL
		b.disabled = n <= 0 or (kind == 1 and not lu.cards.any(func(c: Dictionary) -> bool: return LevelUps.can_banish(c)))
		b.add_theme_font_size_override("font_size", U.SIZE_BODY)
		var k: int = kind
		b.pressed.connect(func() -> void: _charge(k))
		charge_row.add_child(b)
	charge_row.visible = any and lu.rolled


func _card(c: Dictionary, i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = U.CARD_SIZE
	b.focus_mode = Control.FOCUS_ALL
	var rarity: int = c["rarity"]
	var sb := StyleBoxFlat.new()
	sb.bg_color = U.INK
	var evo: bool = c["type"] == "evolve"  # the gold Evolve card (GDD §15.0 "Evolutions: Ready and Mastered")
	sb.border_color = U.GOLD if evo else (U.RARITY_COLORS[rarity] if c["type"] != "weapon_new" else U.SOUL)
	sb.set_border_width_all(2)
	sb.border_width_top = 8 if evo else 5
	sb.shadow_size = 10
	if evo:
		sb.bg_color = U.INK.lerp(U.GOLD, 0.25)
	sb.set_corner_radius_all(6)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = U.VIOLET.lightened(0.15)
	hover.border_color = U.GOLD
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(func() -> void: _click(i))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 16
	v.offset_bottom = -16
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var category: String = String(c["type"]).get_slice("_", 0).to_upper()
	category = {"EVOLVE": "EVOLUTION", "BUY": "SHOP", "LEAVE": "EXIT", "BOOST": "BLESSING"}.get(category, category)
	var key := _text("[ %d ]    %s" % [i + 1, category], U.SIZE_SMALL, sb.border_color)
	v.add_child(key)
	if String(c["icon"]) != "":
		var icon := TextureRect.new()
		icon.texture = load(c["icon"])
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(84, 84)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(icon)
	var rule := ColorRect.new()
	rule.color = Color(sb.border_color, 0.48)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	v.add_child(rule)
	var label := _text(c["name"], U.SIZE_BODY if c["type"] in ["buy", "leave"] else U.SIZE_HEADER, U.PAPER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(label)
	var tag: String = c["tag"]
	if c["type"] in ["weapon_up", "tome_new", "tome_up"]:
		tag += "  ·  " + R.RARITY_NAMES[rarity]
	if not tag.is_empty():
		var badge := _text(tag, U.SIZE_BODY, U.GOLD if evo else (U.SOUL if c["type"] == "weapon_new" else U.RARITY_COLORS[rarity]))
		badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(badge)
	var desc := _text(c["desc"], 24, Color(0.9, 0.9, 0.9))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	if String(c.get("synergy", "")) != "":  # the weapon's army synergy (GDD §6: hinted on cards), soul-teal
		var syn := _text(c["synergy"], U.SIZE_SMALL, U.SOUL)
		syn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(syn)
	if String(c.get("hint", "")) != "":  # the evolution progress of the weapon (or of the weapon this tome evolves); a shop's "not enough gold"
		var hint := _text(c["hint"], U.SIZE_SMALL, U.CRIMSON if c["type"] == "buy" else U.GOLD.darkened(0.1))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hint)
	# A long description, recipe and synergy can all be present. Fit the finished
	# column without clipping the last line or moving the card button's hit box.
	v.resized.connect(_fit.bind(v))
	b.resized.connect(_fit.bind(v))
	return b


func _fit(v: VBoxContainer) -> void:
	var area := (v.get_parent() as Button).size - Vector2(32, 32)
	if area.x <= 0 or area.y <= 0 or v.size.x <= 0 or v.size.y <= 0:
		return
	v.pivot_offset = Vector2(v.size.x * 0.5, 0)
	v.scale = Vector2.ONE * minf(1, minf(area.x / v.size.x, area.y / v.size.y))


func _text(s: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
