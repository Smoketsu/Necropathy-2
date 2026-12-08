## DebugMenu: the in-game debug overlay for testing (GDD §15.0 "Debug menu"), opened and
## closed with F1 or the backquote key (DebugData.TOGGLE_KEYS) in every build, desktop and
## Web. Plain Controls built in code, in tabs: weapons (+1 / take, +10, force-evolve, evolve all
## eligible), tomes (+1, +10), relics (take), player and run (levels, heal, god mode, gold, skip
## the clock, the Boss Gate, the Reckoning, restart with a typed seed), enemies (spawn 1 / 10 /
## 50 of any kind, kill all, stop spawning) and View (opens the Settings screen, which holds the
## effects and 3D model switches since the settings pass), with
## readouts (FPS, frame time, enemies, shots, effects, seed). Lists are built from the data
## tables, so new weapons, tomes, relics and kinds appear by themselves. The Run tab also holds
## the save's Unlock all, +1000 Soul Ash, Complete all quests (none marks the save: Unlock all never
## did) and Reset save (asks first). While it is open Main
## does not step the sim (the run pauses) and the mouse is free; every action is one
## DebugCheats call on the sim between ticks. View only otherwise.
class_name DebugMenu
extends PanelContainer

const D := preload("res://scripts/data/debug_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")
const T := preload("res://scripts/data/tome_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## Asks Main to restart the run on this seed.
signal restart_requested(seed_value: int)
## Asks Main to start a new run on act `act_i` (ActData index) at stage `pos` (1..3), same seed (any act, locked or not).
signal stage_requested(act_i: int, pos: int)
## Asks Main to open the Settings screen over the run (the effects and models switches live there).
signal settings_requested

## True while the menu is open (Main pauses the sim and frees the mouse).
var is_open: bool = false
## The run's seed (shown, and the default of the restart field).
var run_seed: int = 0
## The sim the actions apply to (set by Main).
var sim: Sim = null
## The save (set by Main): the Run tab's Unlock all and Reset save change it (never the running Sim).
var save: SaveGame = null
## The effects node (its drawn-instance count is a readout; set by Main).
var fx: WorldFx = null
## The mouse was captured when the menu opened (it is captured again on close).
var mouse_was_captured: bool = false
## Smoothed frame time, ms (readout only).
var frame_ms: float = 0.0
## The readout line.
var readout: Label
## Per weapon row (WeaponData order): its level label.
var weapon_labels: Array[Label] = []
## Per tome row (TomeData order): its level label.
var tome_labels: Array[Label] = []
## Per relic row (RelicData order): its count label.
var relic_labels: Array[Label] = []
## The god mode switch.
var god_box: CheckBox
## The stop-spawning switch.
var spawn_box: CheckBox
## The typed restart seed.
var seed_edit: LineEdit
## The last action's result (one short line).
var status: Label


func _ready() -> void:
	visible = false
	position = D.PANEL_POS
	custom_minimum_size = D.PANEL_SIZE
	size = D.PANEL_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StyleBoxFlat.new()
	bg.bg_color = D.PANEL_COLOR
	bg.set_content_margin_all(8)
	add_theme_stylebox_override("panel", bg)
	var th := Theme.new()
	th.default_font_size = D.FONT_SIZE
	for state: String in ["normal", "hover", "pressed"]:
		var bs := StyleBoxFlat.new()
		bs.bg_color = D.BUTTON_HOVER if state != "normal" else D.BUTTON_COLOR
		bs.set_content_margin_all(4)
		bs.content_margin_left = 8
		bs.content_margin_right = 8
		th.set_stylebox(state, "Button", bs)
	theme = th
	var root := VBoxContainer.new()
	add_child(root)
	var title := Label.new()
	title.text = "DEBUG  (F1 / ` closes; the run is paused)"
	root.add_child(title)
	readout = Label.new()
	root.add_child(readout)
	status = Label.new()
	root.add_child(status)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)
	_weapons_tab(tabs)
	_tomes_tab(tabs)
	_relics_tab(tabs)
	_player_tab(tabs)
	_enemies_tab(tabs)
	_view_tab(tabs)


## F1 / backquote open and close the menu, whatever has focus.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and D.TOGGLE_KEYS.has(int((event as InputEventKey).physical_keycode)):
		set_open(not is_open)
		get_viewport().set_input_as_handled()


## Opens or closes the menu (frees the mouse on open, recaptures it on close if it was captured).
func set_open(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	visible = on
	if on:
		mouse_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		seed_edit.text = str(run_seed)
	elif mouse_was_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Refreshes the readouts and labels while open.
func update(delta: float) -> void:
	frame_ms = lerpf(frame_ms, delta * 1000.0, 0.1)
	if not is_open or sim == null:
		return
	var shots: int = 0
	for b in sim.shots.life.size():
		shots += 1 if sim.shots.life[b] > 0.0 else 0
	readout.text = "%d fps  %.1f ms   enemies %d   shots %d   effects %d   seed %d%s" % [
			Engine.get_frames_per_second(), frame_ms, sim.swarm.count, shots, fx.drawn if fx != null else 0,
			run_seed, "   DEBUG run" if sim.cheated else ""]
	for i in W.ROWS.size():
		var w: Weapon = sim.arsenal.weapon(W.ROWS[i]["id"])
		weapon_labels[i].text = "%s  %s" % [W.ROWS[i]["name"], ("Lv %d%s" % [w.level, " (evolved)" if w.evolved else ""]) if w != null else "-"]
	for i in T.ROWS.size():
		var lv: int = sim.arsenal.tome_level(T.ROWS[i]["id"])
		tome_labels[i].text = "%s  %s" % [T.ROWS[i]["name"], ("Lv %d" % lv) if lv > 0 else "-"]
	for i in RD.ROWS.size():
		relic_labels[i].text = "x%d" % sim.relics.counts[i]
	god_box.set_pressed_no_signal(sim.god)
	spawn_box.set_pressed_no_signal(sim.spawns_off)


## A scrolling page in the tabs, returning its row container.
func _page(tabs: TabContainer, title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


## One row: a label that takes the spare width, then buttons.
func _row(parent: Control, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


## A button that runs `action` and reports `what` on the status line.
func _button(parent: Control, text: String, what: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE  # keys stay with the game
	b.pressed.connect(func() -> void:
		if sim == null:
			return
		var r: Variant = action.call()
		if typeof(r) == TYPE_BOOL and not r:
			status.text = what + ": nothing to do"
		elif typeof(r) == TYPE_INT:
			status.text = "%s: %d" % [what, r]
		else:
			status.text = what)
	parent.add_child(b)
	return b


func _weapons_tab(tabs: TabContainer) -> void:
	var v: VBoxContainer = _page(tabs, "Weapons")
	_button(v, "Evolve all eligible", "evolved", func() -> Variant: return DebugCheats.evolve_eligible(sim))
	for row: Dictionary in W.ROWS:
		var id: String = row["id"]
		var h: HBoxContainer = _row(v, row["name"])
		weapon_labels.append(h.get_child(0) as Label)
		_button(h, "Take / +1", "%s +1" % row["name"], func() -> Variant: return DebugCheats.weapon_up(sim, id))
		_button(h, "+%d" % D.LEVEL_JUMP, "%s +%d" % [row["name"], D.LEVEL_JUMP], func() -> Variant: return DebugCheats.weapon_up(sim, id, D.LEVEL_JUMP))
		_button(h, "Evolve", "%s evolved" % row["name"], func() -> Variant: return DebugCheats.force_evolve(sim, id))


func _tomes_tab(tabs: TabContainer) -> void:
	var v: VBoxContainer = _page(tabs, "Tomes")
	for row: Dictionary in T.ROWS:
		var id: String = row["id"]
		var h: HBoxContainer = _row(v, row["name"])
		tome_labels.append(h.get_child(0) as Label)
		_button(h, "Take / +1", "%s +1" % row["name"], func() -> Variant: return DebugCheats.tome_up(sim, id))
		_button(h, "+%d" % D.LEVEL_JUMP, "%s +%d" % [row["name"], D.LEVEL_JUMP], func() -> Variant: return DebugCheats.tome_up(sim, id, D.LEVEL_JUMP))


func _relics_tab(tabs: TabContainer) -> void:
	var v: VBoxContainer = _page(tabs, "Relics")
	for i in RD.ROWS.size():
		var row: Dictionary = RD.ROWS[i]
		var h: HBoxContainer = _row(v, "%s  (%s)" % [row["name"], row["desc"]])
		var count := Label.new()
		h.add_child(count)
		relic_labels.append(count)
		var idx: int = i
		_button(h, "Take", "took %s" % row["name"], func() -> void: DebugCheats.give_relic(sim, idx))


func _player_tab(tabs: TabContainer) -> void:
	var v: VBoxContainer = _page(tabs, "Run")
	var h: HBoxContainer = _row(v, "Level")
	for n: int in D.LEVEL_STEPS:
		var k: int = n
		_button(h, "+%d" % k, "+%d levels (cards when play resumes)" % k, func() -> void: DebugCheats.levels(sim, k))
	h = _row(v, "Health")
	_button(h, "Heal full", "healed", func() -> void: DebugCheats.heal_full(sim))
	god_box = CheckBox.new()
	god_box.text = "God mode"
	god_box.focus_mode = Control.FOCUS_NONE
	god_box.toggled.connect(func(on: bool) -> void:
		DebugCheats.set_god(sim, on)
		status.text = "god mode %s" % ("on" if on else "off"))
	h.add_child(god_box)
	h = _row(v, "Gold")
	_button(h, "+%d gold" % D.GOLD, "+%d gold" % D.GOLD, func() -> void: DebugCheats.add_gold(sim))
	_button(h, "+1 curse", "+1 curse", func() -> void: DebugCheats.add_curse(sim))
	h = _row(v, "Clock")
	_button(h, "Skip %d:%02d" % [int(D.SKIP_SECONDS) / 60, int(D.SKIP_SECONDS) % 60], "clock skipped", func() -> void: DebugCheats.skip_clock(sim))
	_button(h, "Reckoning now", "the Reckoning starts", func() -> void: DebugCheats.reckoning_now(sim))
	h = _row(v, "Boss")
	_button(h, "Open Boss Gate", "Boss Gate open", func() -> void: DebugCheats.open_gate(sim))
	_button(h, "Open portal", "portal open at the Boss Gate", func() -> void: DebugCheats.open_portal(sim))
	_button(h, "Next stage", "on to the next stage", func() -> void: DebugCheats.next_stage(sim))
	for ai in ActData.ACTS.size():  # a new run on any act's stage (built from ActData)
		var ar: Dictionary = ActData.ACTS[ai]
		h = _row(v, String(ar["name"]))
		for pos in (ar["stages"] as Array).size():
			var a_i: int = ai
			var p_i: int = pos + 1
			_button(h, "Stage %d" % p_i, "a new run: %s stage %d" % [ar["name"], p_i], func() -> void: stage_requested.emit(a_i, p_i))
	h = _row(v, "Save")
	_button(h, "Unlock all", "every achievement earned (saved; the next run offers everything)", func() -> void:
		save.unlock_all()
		save.save())
	_button(h, "+%d Soul Ash" % MetaData.DEBUG_ASH, "+%d Soul Ash (saved)" % MetaData.DEBUG_ASH, func() -> void:
		save.earn_ash(MetaData.DEBUG_ASH)
		save.save())
	_button(h, "Complete all quests", "every quest earned, no Soul Ash paid (saved)", func() -> void:
		save.complete_all()
		save.save())
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "Erase every achievement, quest, best, total, Soul Ash, Ossuary level, Codex entry and weapon switch?"
	confirm.ok_button_text = "Reset"
	confirm.confirmed.connect(func() -> void:
		save.reset()
		save.save()
		status.text = "save reset")
	add_child(confirm)
	var reset_b := Button.new()
	reset_b.text = "Reset save"
	reset_b.focus_mode = Control.FOCUS_NONE
	reset_b.pressed.connect(func() -> void: confirm.popup_centered())
	h.add_child(reset_b)
	h = _row(v, "Restart on seed")
	seed_edit = LineEdit.new()
	seed_edit.custom_minimum_size = Vector2(120, 0)
	h.add_child(seed_edit)
	var rb := Button.new()
	rb.text = "Restart"
	rb.focus_mode = Control.FOCUS_NONE
	rb.pressed.connect(func() -> void:
		set_open(false)
		restart_requested.emit(int(seed_edit.text) if seed_edit.text.is_valid_int() else run_seed))
	h.add_child(rb)


func _enemies_tab(tabs: TabContainer) -> void:
	var v: VBoxContainer = _page(tabs, "Enemies")
	var h: HBoxContainer = _row(v, "All")
	_button(h, "Kill all", "killed all", func() -> void: DebugCheats.kill_all(sim))
	spawn_box = CheckBox.new()
	spawn_box.text = "Stop spawning"
	spawn_box.focus_mode = Control.FOCUS_NONE
	spawn_box.toggled.connect(func(on: bool) -> void:
		DebugCheats.set_spawns_off(sim, on)
		status.text = "spawning %s" % ("stopped" if on else "resumed"))
	h.add_child(spawn_box)
	for row: Dictionary in E.KINDS:
		var id: String = row["id"]
		var boss: bool = row.get("boss", false)
		var r: HBoxContainer = _row(v, String(row["name"]) + ("  (opens the Boss Gate)" if boss else ""))
		for n: int in ([1] if boss else D.SPAWN_COUNTS):
			var k: int = n
			_button(r, str(k), "spawned %s" % row["name"], func() -> Variant: return DebugCheats.spawn(sim, id, k))


func _view_tab(tabs: TabContainer) -> void:
	var v: VBoxContainer = _page(tabs, "View")
	var b := Button.new()
	b.text = "Settings (volume, look, field of view, effects, 3D models)"
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: settings_requested.emit())
	v.add_child(b)
