## ArsenalMenu: what the pool holds (GDD §15.0 "Save, title screen, Arsenal and unlocks"), in
## three tabs, Weapons, Tomes and Relics, each row an icon and a name. Originals say "Original"
## and have no switch; an unlocked weapon that is not an original has an on / off switch, saved at
## once (a weapon switched off is never offered on a card); a locked item shows a dark silhouette
## of its icon and its unlock condition, with progress where the condition is a counter
## (owner: "show the unlock conditions in the arsenal"). Tomes and relics only show locked or
## unlocked (switches are for weapons, owner). Built from the data tables, so new content appears
## by itself. Keyboard, mouse and gamepad focus reach the tabs, the switches and Back. View only:
## it changes only the save (SaveGame), never a running Sim.
class_name ArsenalMenu
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const UD := preload("res://scripts/data/unlock_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")
const T := preload("res://scripts/data/tome_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")

## Back was pressed.
signal closed

## The save shown and changed (set before the menu enters the tree).
var save: SaveGame
## The three tabs.
var tabs: TabContainer
## The Back button.
var back_button: Button
## Tab shown when the menu opens (0 weapons, 1 tomes, 2 relics).
var start_tab: int = 0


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
	panel.custom_minimum_size = U.ARSENAL_SIZE
	centre.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "Arsenal"
	title.add_theme_font_size_override("font_size", U.SIZE_HEADER)
	title.add_theme_color_override("font_color", U.GOLD)
	v.add_child(title)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(tabs)
	var wl: VBoxContainer = _page("Weapons")
	for row: Dictionary in W.ROWS:
		_weapon_row(wl, row)
	var tl: VBoxContainer = _page("Tomes")
	for row: Dictionary in T.ROWS:
		_item_row(tl, row["id"], row["name"], "", row["icon"])
	var rl: VBoxContainer = _page("Relics")
	for row: Dictionary in RD.ROWS:
		_item_row(rl, row["id"], row["name"], row["desc"], row["icon"])
	back_button = Button.new()
	back_button.text = "Back"
	back_button.add_theme_font_size_override("font_size", U.SIZE_BODY)
	back_button.pressed.connect(func() -> void: closed.emit())
	v.add_child(back_button)
	tabs.current_tab = start_tab
	tabs.get_tab_bar().focus_mode = Control.FOCUS_ALL
	tabs.get_tab_bar().call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()


## One scrolling page of the tabs.
func _page(title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	sc.add_child(v)
	return v


## A row's icon, name and (relics) short effect text; the icon is a dark silhouette when locked.
func _start_row(parent: Control, name_text: String, desc: String, icon: String, locked: bool) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	parent.add_child(h)
	var tr := TextureRect.new()
	tr.texture = load(icon)
	tr.custom_minimum_size = Vector2(U.ARSENAL_ICON, U.ARSENAL_ICON)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if locked:
		tr.modulate = U.LOCKED_ICON
	h.add_child(tr)
	var l := Label.new()
	l.text = name_text
	l.custom_minimum_size = Vector2(U.ARSENAL_NAME_WIDTH, 0)
	l.clip_text = true
	if locked:
		l.add_theme_color_override("font_color", U.MUTED)
	h.add_child(l)
	if desc != "":
		var d := Label.new()
		d.text = desc
		d.custom_minimum_size = Vector2(U.ARSENAL_DESC_WIDTH, 0)
		d.clip_text = true
		d.add_theme_font_size_override("font_size", U.SIZE_SMALL)
		d.add_theme_color_override("font_color", U.MUTED)
		h.add_child(d)
	return h


## A status line at the end of a row.
func _status(h: HBoxContainer, text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", U.SIZE_SMALL)
	l.add_theme_color_override("font_color", col)
	h.add_child(l)


func _weapon_row(parent: Control, row: Dictionary) -> void:
	var id: String = row["id"]
	var lock: Dictionary = Unlocks.row_for(id)
	var locked: bool = not lock.is_empty() and not save.earned.has(lock["id"])
	var h: HBoxContainer = _start_row(parent, row["name"], "", row["icon"], locked)
	if Unlocks.is_original(id):
		_status(h, "Original", U.MUTED)
	elif locked:
		_status(h, _condition(lock), U.MUTED)
	else:
		var sw := CheckButton.new()
		sw.text = "In the pool"
		sw.button_pressed = save.weapon_on(id)
		sw.toggled.connect(func(on: bool) -> void:
			save.set_weapon_on(id, on)
			save.save())
		h.add_child(sw)


func _item_row(parent: Control, id: String, name_text: String, desc: String, icon: String) -> void:
	var lock: Dictionary = Unlocks.row_for(id)
	var locked: bool = not lock.is_empty() and not save.earned.has(lock["id"])
	var h: HBoxContainer = _start_row(parent, name_text, desc, icon, locked)
	if lock.is_empty():
		return
	if locked:
		_status(h, _condition(lock), U.MUTED)
	else:
		_status(h, "Unlocked: %s" % lock["name"], U.SOUL)


## A lock's condition with progress for a counter ("Kill 1,000 enemies in one run  640 / 1,000").
func _condition(lock: Dictionary) -> String:
	var value: int = lock["value"]
	if value <= 1:
		return "Locked: %s" % lock["text"]
	var got: int = mini(int(save.best.get(lock["type"], 0)), value)
	if lock["type"] == "reckoning_s":
		return "Locked: %s  %d:%02d / %d:%02d" % [lock["text"], got / 60, got % 60, value / 60, value % 60]
	return "Locked: %s  %s / %s" % [lock["text"], _thousands(got), _thousands(value)]


## An integer with comma thousands separators.
static func _thousands(n: int) -> String:
	var s: String = str(n)
	var out: String = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
