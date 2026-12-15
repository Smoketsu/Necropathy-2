## CharacterSelect: the pre-run character choice (GDD §9 "Characters"; §15.0 "Meta: Soul Ash,
## quests, the Ossuary, characters, the Codex"): Play on the title opens it, a card per CharacterData
## row (portrait, name, starting weapon, innate, line), and picking an open one starts the run with
## it and remembers it in the save. A locked character shows its quest and progress instead and
## cannot be picked. The remembered character has focus when the screen opens (keyboard, mouse and
## gamepad focus move along the cards). Above the cards, the act choice (GDD §15.0 "Acts: Act II, the Black
## Tide"): a button per ActData act, the chosen one pressed and remembered in the save; a locked act shows its
## unlock quest's condition and progress and cannot be chosen. View only.
class_name CharacterSelect
extends MetaScreen

const CD := preload("res://scripts/data/character_data.gd")

## An open character was picked: start the run with it.
signal chosen(id: String)


func _build() -> void:
	heading.text = "Choose your necromancer"
	_acts()
	var centre := CenterContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(centre)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	centre.add_child(h)
	var focus: Button = null
	for row: Dictionary in CD.ROWS:
		var b: Button = _card(h, row)
		if focus == null or (row["id"] == save.character and not b.disabled):
			focus = b
	focus.call_deferred("grab_focus")


## The act row: one toggle button per act (pressing an open one chooses it and saves).
func _acts() -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	body.add_child(h)
	var group := ButtonGroup.new()
	var chosen_i: int = save.act_index()
	for i in ActData.ACTS.size():
		var ar: Dictionary = ActData.ACTS[i]
		var open: bool = Quests.act_open(i, save.earned)
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = U.ACT_BUTTON
		b.disabled = not open
		b.button_pressed = i == chosen_i
		b.add_theme_font_size_override("font_size", U.SIZE_SMALL)
		var lines := PackedStringArray(["%s: %s" % [ar["name"], ar["title"]]])
		if open:
			lines.append(String(ar["faction"]))
		else:
			var q: Dictionary = Quests.row(ar["unlock"])
			lines.append("Locked: %s  %d / %d" % [q["text"], Quests.progress(q, {}, save.best, save.totals), int(q["value"])])
		b.text = "\n".join(lines)
		var id: String = ar["id"]
		b.pressed.connect(func() -> void:
			save.act = id
			save.save())
		h.add_child(b)


func _card(parent: Control, row: Dictionary) -> Button:
	var id: String = row["id"]
	var open: bool = Quests.character_open(id, save.earned)
	var b := Button.new()
	b.custom_minimum_size = U.CHARACTER_CARD
	b.disabled = not open
	b.pressed.connect(func() -> void:
		save.character = id
		save.save()
		chosen.emit(id))
	parent.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.offset_top = 12
	v.offset_bottom = -12
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var p: TextureRect = MetaScreen.icon(v, U.PORTRAITS + id + ".webp", U.CHARACTER_PORTRAIT, false)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if not open:
		p.modulate = Color(0.64, 0.59, 0.72)
	var rule := ColorRect.new()
	rule.color = U.SOUL if open else U.EDGE
	rule.custom_minimum_size.y = 2
	v.add_child(rule)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	MetaScreen.text(v, row["name"], U.SIZE_BODY, U.GOLD if open else U.MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lines := PackedStringArray()
	if open:
		lines.append("Starts with %s" % Quests.item_name("weapon", Loadout.start_weapon(row)))
		lines.append(row["innate_text"])
		lines.append(row["desc"])
	else:
		var q: Dictionary = Quests.character_quest(id)
		var got: int = Quests.progress(q, {}, save.best, save.totals)
		lines.append("Locked   ·   " + Quests.item_name("weapon", Loadout.start_weapon(row)))
		lines.append("Quest: %s" % q["name"])
		lines.append("%s\n%d / %d" % [q["text"], got, int(q["value"])])
	var d: Label = MetaScreen.text(v, "\n".join(lines), U.SIZE_SMALL, Color(0.9, 0.9, 0.9) if open else U.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.custom_minimum_size = Vector2(U.CHARACTER_CARD.x - 24, 0)
	for c: Control in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b
