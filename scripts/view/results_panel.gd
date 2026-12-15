## ResultsPanel: the plain end-of-run panel (M1): shown once the necromancer dies or
## the depth is cleared, with the time survived, level, kills and gold, the unlocks this
## run earned (set_unlocks(), from Main), the Soul Ash it earned line by line and the quests it
## advanced (set_rewards(), from Main; GDD §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the
## Codex"), a Restart button (or R) that emits `restart` and a
## Title button that emits `title`. It only reads the Sim.
class_name ResultsPanel
extends Control

const U := preload("res://scripts/data/ui_data.gd")

## The player asked for a new run.
signal restart
## The player asked to go back to the title screen.
signal title_requested

## The headline ("Defeat" or "Depth cleared").
var title: Label
## The numbers.
var body: Label
## The unlocks this run earned (hidden when none).
var unlocks: Label
## The Soul Ash breakdown and the quests advanced (hidden until set_rewards()).
var meta: Label
## The Restart button (focused when the panel shows).
var restart_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	var sb := preload("res://scripts/view/grimoire.gd").panel(Color(U.INK, 0.97))
	sb.border_width_top = 3
	sb.border_width_left = 1
	sb.shadow_size = 12
	sb.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	title = Label.new()
	title.add_theme_font_size_override("font_size", U.SIZE_HERO)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	body = Label.new()
	body.add_theme_font_size_override("font_size", U.SIZE_BODY)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)
	unlocks = Label.new()
	unlocks.add_theme_font_size_override("font_size", U.SIZE_BODY)
	unlocks.add_theme_color_override("font_color", U.GOLD)
	unlocks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlocks.visible = false
	v.add_child(unlocks)
	meta = Label.new()
	meta.add_theme_font_size_override("font_size", U.SIZE_SMALL)
	meta.add_theme_color_override("font_color", U.SOUL)
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.visible = false
	v.add_child(meta)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	restart_button = Button.new()
	restart_button.text = "Restart"
	restart_button.add_theme_font_size_override("font_size", U.SIZE_HEADER)
	restart_button.pressed.connect(func() -> void: restart.emit())
	h.add_child(restart_button)
	var tb := Button.new()
	tb.text = "Title"
	tb.add_theme_font_size_override("font_size", U.SIZE_HEADER)
	tb.pressed.connect(func() -> void: title_requested.emit())
	h.add_child(tb)
	visible = false


## Lists the unlocks this run earned ("" lines = none: the line hides).
func set_unlocks(names: PackedStringArray) -> void:
	unlocks.text = "Quests and unlocks\n" + "\n".join(names) if not names.is_empty() else ""
	unlocks.visible = not names.is_empty()


## Shows the run's Soul Ash (`ash_lines`: [label, amount] lines, SoulAsh.breakdown()), the quests
## it advanced (`quest_lines`) and the Soul Ash now held.
func set_rewards(ash_lines: Array, quest_lines: PackedStringArray, held: int) -> void:
	var parts := PackedStringArray()
	var total: int = 0
	for p: Array in ash_lines:
		parts.append("%s %d" % [p[0], int(p[1])])
		total += int(p[1])
	var text: String = "Soul Ash  +%d  (%s)   held %s" % [total, ", ".join(parts) if not parts.is_empty() else "none", ArsenalMenu._thousands(held)]
	if not quest_lines.is_empty():
		text += "\nQuests advanced\n" + "\n".join(quest_lines)
	meta.text = text
	meta.visible = true


## Shows the results once the run is over.
func update(sim: Sim) -> void:
	var over: bool = sim.state == Sim.State.DEAD or sim.state == Sim.State.CLEARED
	if over and not visible:
		var won: bool = sim.state == Sim.State.CLEARED
		title.text = "Victory" if won else "Defeat"
		title.add_theme_color_override("font_color", U.GOLD if won else U.CRIMSON)
		body.text = "%s  %s\nStage  %d / %d  %s\nTime  %d:%02d\nLevel  %d\nKills  %d\nGold  %d" % [ActData.ACTS[sim.act]["name"], ActData.ACTS[sim.act]["title"], sim.depth, sim.last_stage, sim.stage["name"],
				int(sim.t) / 60, int(sim.t) % 60, sim.level, sim.kills, sim.gold]
		restart_button.call_deferred("grab_focus")
	visible = over


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_R:
		get_viewport().set_input_as_handled()
		restart.emit()
