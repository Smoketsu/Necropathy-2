## Main: the entry point. With `-- --autotest [--seed=N] [--seconds=S] [--weapons=a,b]
## [--tomes=a,b] [--evolve-at=T] [--boss-at=T]` or `-- --selfcheck` it runs that headless and quits with its exit
## code. With `-- --bot` (or `?bot` on the Web) the bot plays in the 3D view, picking
## its own cards (`--boss-at=T`, `--weapons=` and `--tomes=` work here too, and `--gold=N` starts the view's
## run with N gold, for testing; `--quit-at=S` quits after S real seconds with the audio stopped first;
## `--stage=N` starts the view's run on stage N, `--portal` opens its portal at once, testing). Otherwise it builds the 3D view of the run: the terrain mesh from
## Ground, the stage's atmosphere (Atmosphere: fog, sky, light, motes, hollow mist, the arrival card), the hashed clutter, the orbit camera with its speed effects (FOV,
## pull-back, lag, roll, landing dip, edge streaks), the billboards (WorldSprites) and the
## rigged models (WorldModels),
## the HUD, the card screen (the mouse is released while it shows and recaptured
## after), the results panel with Restart and Title and the debug menu (F1 / backquote; it pauses
## the run); it steps the Sim at the fixed 60 Hz. At launch, and after Title, it shows the title
## screen (Play, Arsenal, Settings, seed) instead; `-- --bot` / `?bot` and a Restart go straight into a run.
## It owns the save (SaveGame): a run's blocked set comes from it before the run starts, and new
## unlocks are earned, bannered and saved as their conditions come true (never in a cheated run)
## physics tick. It owns the sound (Sfx: made only in the view, never in the autotest or the
## self-check) and applies the save's settings (SettingsData) at launch and live while the Settings
## screen (from the title, or the debug menu in a run) changes them: volumes, look sensitivity and
## invert, the resting field of view, fullscreen (desktop only at launch), effects and models.
## The view only reads the Sim and hands it one PlayerInput per tick
## or a card pick (GDD §13: simulation separate from view); the debug menu acts on it only
## through DebugCheats, between ticks.
extends Node3D

## The light batches belong to the terrain and retire with it.
const StageLights := preload("res://scripts/view/stage_lights.gd")
## Stage's projected contacts and decorative illumination.
var lights: StageLights
## Builds the models for small scatter and rims together.
const Detail := preload("res://scripts/view/clutter_models.gd")
## Stage-specific scenery shared by the mesh and clutter passes.
const Landmarks := preload("res://scripts/view/landmarks.gd")
## Instance locations and camera clearance for the current stage.
var landmarks := Landmarks.new()

## Generated route geometry and stage-specific surface palettes.
const Trails := preload("res://scripts/view/trail_art.gd")
## Colour and material choices keyed by stage ID.
const TrailData := preload("res://scripts/data/trail_data.gd")
const V := preload("res://scripts/data/view_data.gd")
const U := preload("res://scripts/data/ui_data.gd")
const UD := preload("res://scripts/data/unlock_data.gd")
const SET := preload("res://scripts/data/settings_data.gd")

## The simulation being shown.
var sim: Sim
## The input handed to the sim each tick (reused).
var inp: PlayerInput = PlayerInput.new()
## When set (`-- --bot`, or `?bot` in the Web page's URL), the autotest bot plays and the camera follows it.
var bot: Bot = null
## Camera yaw, rad (also the movement frame); 0 looks toward -z.
var yaw: float = 0.0
## Camera pitch, rad (negative looks down).
var pitch: float = V.CAM_PITCH_START
## Last mirror sign of the necromancer sprite (+1 or -1).
var player_flip: float = 1.0
## Camera look-at point, trailing the real one by CAM_FOLLOW_LAG (view only), m.
var cam_pivot: Vector3 = Vector3.ZERO
## The necromancer's position at the start of the latest physics tick, before the sim's step, m.
var tick_start_pos: Vector3 = Vector3.ZERO
## Where the necromancer is drawn this frame, m: between tick_start_pos and its sim position, by
## the frame's place between two ticks (drawing only; the sim never reads it).
var view_pos: Vector3 = Vector3.ZERO
## Smoothed speed-effect strength, 0..1 (from horizontal speed between SPEED_FX_START and SPEED_FX_FULL, shaped by SPEED_FX_CURVE).
var speed_fx: float = 0.0
## Smoothed streak strength, 0..1.
var streak_fx: float = 0.0
## Smoothed Grave Step kick, 0..1 (1 while dashing).
var step_fx: float = 0.0
## Current camera roll, rad.
var roll: float = 0.0
## Current landing dip of the camera, m (decays to 0).
var dip: float = 0.0
## The necromancer was in the air on the previous frame (for the landing dip).
var was_airborne: bool = false
## Vertical speed seen on the previous frame, m/s (the fall speed at landing).
var prev_vy: float = 0.0

## The orbit camera.
var cam: Camera3D
## Every billboard of the run.
var sprites: WorldSprites
## The HUD.
var hud: Hud
## The level-up card screen.
var cards: CardScreen
## The end-of-run panel.
var results: ResultsPanel
## The edge speed streaks.
var streaks: SpeedStreaks
## The enemies' telegraphs (charge lanes, slam warnings, shockwave rings, aim lines).
var marks: HazardMarks
## The debug overlay (F1 / backquote); the sim does not step while it is open.
var debug: DebugMenu
## The rigged models (kept here so the debug menu can switch WorldSprites to billboards and back).
var models_node: WorldModels
## The clutter props (gravestones, standing stones, dead trees as 3D models).
var prop_clutter: Node3D
## The billboard clutter layers those props replace (shown only while models are off).
var clutter_swapped: Array[Node3D] = []
## The seed of this run (the debug menu shows it).
var run_seed: int = 0
## The combat effects (slash arcs, impacts, trails, blast rings, death puffs, cast flashes; one additive MultiMesh).
var fx: WorldFx
## Run time at which the view opens the boss's gate (`--boss-at=T`, testing; -1 = never), s.
var boss_at: float = -1.0
## True if the mouse was captured when the card screen opened (it is recaptured after the pick).
var mouse_was_captured: bool = false
## Seed of the next run after a Restart (-1 = take it from the command line).
static var restart_seed: int = -1
## The act and stage the next run starts on after a reload (the debug menu's act / stage buttons), ActData index and
## 1-based position (-1 = the save's act, stage 1).
static var restart_act: int = -1
## See restart_act.
static var restart_stage: int = -1
## The act a Web page's `?act=N` asks for (1-based in the URL; ActData index here, -1 = none; testing).
var web_act: int = -1
## Memory, MB, at the last "memory:" console line (_mem_watch), and the growth that prints the next one, MB.
var mem_logged: int = -MEM_LOG_STEP_MB  # so the first reading prints
## See mem_logged.
const MEM_LOG_STEP_MB: int = 100
## The stage a Web page's `?stage=N` asks for (1..3 within the act, 0 = none; testing, like `--stage=N`).
var web_stage: int = 0
## Per-launch reduced rendering for slower browsers. Does not change the player's save.
var web_lite: bool = false
## True: the next scene load goes straight into a run (Restart); false: it shows the title screen.
static var skip_title: bool = false
## The save (achievements, best counters, weapon switches); loaded at startup, written only through SaveGame.
var save: SaveGame
## The title screen's layer while it shows (null in a run).
var title_layer: CanvasLayer = null
## `--weapons=` from the command line, for the view's runs (testing).
var start_weapons := PackedStringArray()
## `--tomes=` from the command line, for the view's runs (testing).
var start_tomes := PackedStringArray()
## `--gold=N` from the command line: gold a view run starts with (testing), gold.
var start_gold_arg: int = 0
## The in-run unlock banner.
var banner: UnlockBanner
## Banner lines of the unlocks this run earned (listed on the results panel).
var earned_lines := PackedStringArray()
## True once this run's end was recorded in the save.
var run_recorded: bool = false
## The sound (music, effects, the movement loops); made in _ready outside the autotest and self-check.
var sfx: Sfx
## The Settings screen while it shows (null otherwise).
var settings_menu: SettingsMenu = null
## The HUD's root Control (the Settings screen opens on it in a run).
var hud_root: Control
## Parent of the current stage's terrain mesh and clutter (rebuilt on a new stage).
var terrain_root: Node3D = null
## The stage the terrain was built for (Sim.depth; another value = rebuild).
var shown_stage: int = 0
## The stage's fog, sky, light, motes, hollow mist and arrival card (AtmosphereData).
var atmo: Atmosphere
## The open portal's beacon.
var beacon: PortalBeacon
## The terrain's material (its mist follows the Atmosphere setting).
var terrain_mat: ShaderMaterial
## The Evolution Altars' columns, the challenge's ring and its marked enemies.
var altar_beacons: AltarBeacons
## The screenshot helper (`--shot=`, testing; its path is "" in a normal run).
var shot: ShotTool


func _ready() -> void:
	var args: PackedStringArray = user_args()
	var seed_value: int = 1
	var seconds: float = Autotest.RUN_SECONDS
	var weapons := PackedStringArray()
	var tomes := PackedStringArray()
	var evolve_at: float = -1.0
	var start_gold: int = 0  # gold the view's run starts with (`--gold=N`, testing), gold
	for a: String in args:
		if a.begins_with("--seed="):
			seed_value = int(a.get_slice("=", 1))
		elif a.begins_with("--seconds="):
			seconds = float(a.get_slice("=", 1))
		elif a.begins_with("--weapons="):
			weapons = a.get_slice("=", 1).split(",", false)
		elif a.begins_with("--tomes="):
			tomes = a.get_slice("=", 1).split(",", false)
		elif a.begins_with("--evolve-at="):
			evolve_at = float(a.get_slice("=", 1))
		elif a.begins_with("--boss-at="):
			boss_at = float(a.get_slice("=", 1))
		elif a.begins_with("--gold="):
			start_gold = int(a.get_slice("=", 1))
	if args.has("--selfcheck"):
		get_tree().quit(SelfCheck.run())
		return
	if args.has("--autotest"):
		get_tree().quit(Autotest.run(seed_value, seconds, weapons, tomes, evolve_at, boss_at))
		return
	InputSetup.ensure()
	shot = ShotTool.from_args(args)
	save = SaveGame.load_from()
	sfx = Sfx.new()
	add_child(sfx)
	_apply_settings()
	if not OS.has_feature("web") and bool(save.settings["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)  # the Web never restores it (needs a click)
	if restart_seed >= 0:
		seed_value = restart_seed
	start_weapons = weapons
	start_tomes = tomes
	start_gold_arg = start_gold
	var web_bot: bool = OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("bot")
	if OS.has_feature("web"):  # `?act=N` (testing): the run plays act N and starts at once
		web_lite = args.has("--lite")
		get_window().size_changed.connect(_web_resolution)
		_web_resolution()
		var q: String = str(JavaScriptBridge.eval("location.search"))
		var at: int = q.find("act=")
		if at >= 0:
			web_act = clampi(int(q.substr(at + 4, 2)) - 1, 0, ActData.ACTS.size() - 1)
			skip_title = true
		if q.contains("god"):  # `?god` (testing, like --shot-god): the necromancer cannot be hurt
			shot.god = true
		var st: int = q.find("stage=")
		if st >= 0:
			web_stage = clampi(int(q.substr(st + 6, 1)), 1, 3)
			skip_title = true
	var want_bot: bool = args.has("--bot") or web_bot
	var shot_menu: String = ""  # `--shot-menu=title|characters|ossuary|quests|codex|cards|results` (with --shot=FILE): a meta screen's screenshot
	for a: String in args:
		if a.begins_with("--shot-menu="):
			shot_menu = a.get_slice("=", 1)
	if shot_menu != "":
		_shot_menu(shot_menu, seed_value)
	elif want_bot or skip_title or shot.path != "":
		skip_title = false
		_start_run(seed_value, want_bot)
	else:
		_show_title(seed_value)
	for a: String in args:
		if a.begins_with("--quit-at="):  # testing: quit after S real seconds, letting the audio stop first
			get_tree().create_timer(float(a.get_slice("=", 1)), true, false, true).timeout.connect(sfx.quit_cleanly)
	if args.has("--capture-mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Builds the run's world, sim and HUD on `seed_value` (`with_bot`: the bot plays). The run's
## blocked set (Unlocks) comes from the save once, here, before the first tick.
func _start_run(seed_value: int, with_bot: bool) -> void:
	if title_layer != null:
		title_layer.queue_free()
		title_layer = null
	run_seed = seed_value
	var act: int = save.act_index()  # the chosen act (a locked one plays Act I); `--act=N` (testing, 1-based) overrides it
	var start_stage: int = 1  # `--stage=N` (testing): the view's run starts on stage N of the act
	for a: String in user_args():
		if a.begins_with("--act="):
			act = clampi(int(a.get_slice("=", 1)) - 1, 0, ActData.ACTS.size() - 1)
		elif a.begins_with("--stage="):
			start_stage = clampi(int(a.get_slice("=", 1)), 1, 3)
	if web_act >= 0:
		act = web_act
	if web_stage > 0:
		start_stage = web_stage
	if restart_act >= 0:  # the debug menu's act / stage buttons
		act = restart_act
		start_stage = restart_stage
		restart_act = -1
	var character: String = save.character  # the remembered choice; `--character=ID` (testing) overrides it
	for a: String in user_args():
		if a.begins_with("--character="):
			character = a.get_slice("=", 1)
	if not Quests.character_open(character, save.earned) and not a_flag("--character="):
		character = CharacterData.DEFAULT  # a locked one (e.g. after a reset): the baseline
	sim = Sim.new(seed_value, start_stage, Loadout.build(character, save.upgrades), act)  # the loadout: plain data fixed here
	sim.blocked = save.blocked()
	if with_bot:
		bot = Bot.new()
		bot.allowed_weapons = start_weapons  # --weapons / --tomes work for the view's bot as in the autotest
		bot.allowed_tomes = start_tomes
	sim.gold = start_gold_arg  # --gold=N (view testing: coffins right away)
	sim.level_ups.forced_weapons = start_weapons  # and put those on the offers in any view run (testing)
	sim.level_ups.forced_tomes = start_tomes
	cam_pivot = sim.motor.pos
	marks = HazardMarks.new()
	add_child(marks)
	_build_world()
	var crow: Dictionary = Loadout.character_row(sim.character)
	sprites = WorldSprites.new()
	sprites.ring_pos = sim.motor.pos
	sprites.player_sprite = crow["sprite"]
	add_child(sprites)
	models_node = WorldModels.new()
	models_node.hero_id = sim.character
	sprites.models = models_node
	add_child(models_node)
	beacon = PortalBeacon.new()
	add_child(beacon)
	altar_beacons = AltarBeacons.new()
	add_child(altar_beacons)
	fx = WorldFx.new()
	add_child(fx)
	_build_hud()
	_apply_settings()
	restart_seed = seed_value + 1
	shot.start(sim)
	if shot.world == "vault":
		yaw = atan2(-sim.motor.facing.x, -sim.motor.facing.y)
		cam_pivot = sim.motor.pos
	if user_args().has("--portal"):
		DebugCheats.open_portal(sim)  # testing: the stage's portal opens on the first tick
	for arg: String in user_args():  # `--evolved=a,b` (testing): the run starts with weapons a, b at the Ready level, evolved
		if arg.begins_with("--evolved="):
			for id: String in arg.get_slice("=", 1).split(",", false):
				DebugCheats.weapon_up(sim, id)
				DebugCheats.weapon_up(sim, id, preload("res://scripts/data/run_data.gd").EVO_READY_WEAPON - 1)
				DebugCheats.force_evolve(sim, id)


## Shows the title screen (and from it the Arsenal); Play starts a run on the seed in its field.
func _show_title(seed_value: int) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	title_layer = CanvasLayer.new()
	add_child(title_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = preload("res://scripts/view/grimoire.gd").theme()
	title_layer.add_child(root)
	sfx.set_music("title")
	var title := TitleScreen.new()
	title.default_seed = seed_value
	title.ash = save.ash
	title.play_pressed.connect(func(s: int) -> void:
		title.visible = false
		var pick := CharacterSelect.new()
		pick.save = save
		pick.chosen.connect(func(_id: String) -> void: _start_run(s, false))
		pick.closed.connect(func() -> void:
			pick.queue_free()
			title.visible = true
			title.play_button.grab_focus())
		root.add_child(pick))
	title.meta_pressed.connect(func(which: String) -> void:
		title.visible = false
		var screen: MetaScreen = {"ossuary": OssuaryMenu, "quests": QuestsMenu, "codex": CodexMenu}[which].new()
		screen.save = save
		screen.closed.connect(func() -> void:  # rebuild the title: its Soul Ash may have changed
			title_layer.queue_free()
			title_layer = null
			_show_title(int(title.seed_edit.text) if title.seed_edit.text.is_valid_int() else seed_value))
		root.add_child(screen))
	title.arsenal_pressed.connect(func() -> void:
		title.visible = false
		var menu := ArsenalMenu.new()
		menu.save = save
		menu.closed.connect(func() -> void:
			menu.queue_free()
			title.visible = true
			title.play_button.grab_focus())
		root.add_child(menu))
	title.settings_pressed.connect(func() -> void:
		title.visible = false
		_open_settings(root, U.TITLE_BACK, func() -> void:
			title.visible = true
			title.play_button.grab_focus()))
	root.add_child(title)


## Testing (documentation screenshots): shows the title (or, for "cards" / "results", a run) with a staged in-memory save (some Soul Ash,
## quests, Ossuary levels and Codex entries; never written), opens screen `which` on it, saves the
## frame to the --shot path after --shot-after s and quits.
func _shot_menu(which: String, seed_value: int) -> void:
	save.path = OS.get_cache_dir().path_join("necropathy2_shot_save.cfg")  # never the real save
	save.earn_ash(2480)
	save.upgrades = {"vigor": 3, "might": 1, "reroll": 2}
	for q: Dictionary in Quests.all().slice(0, 22):
		save.earned[q["id"]] = true
	save.best = {"kills": 3400, "level": 41, "top_speed": 38, "hop_chain": 22, "coffins": 6, "curses": 2, "lv_bone_hounds": 5}
	save.totals = {"runs": 7, "kills": 12000, "coffins": 21, "jars": 80}
	save.character = "bone_oracle"
	save.earned["q_victory"] = true  # Act I cleared: Act II open and chosen on the act row
	save.act = "black_tide"
	for k: String in ["weapon:shadow_bolt", "weapon:bone_spear", "weapon:skeleton_warrior", "evo:shadow_bolt", "tome:damage", "tome:area",
			"relic:martyrs_nail", "enemy:recruit", "enemy:footman", "enemy:purifier", "enemy:alaric", "enemy:cathedral_guardian", "poi:coffin", "poi:font"]:
		save.codex[k] = 12
	if which == "cards" or which == "results":  # in a run: the charge row on a level-up offer, or the results panel
		save.upgrades = {"reroll": 2, "banish": 1, "skip": 3}
		_start_run(seed_value, false)
		if which == "cards":
			sim.collect(Pickups.CRYSTAL, sim.xp_needed())  # one level's XP through the one XP path: an offer opens
		else:
			sim.kills = 1840  # staged tallies for the panel's Soul Ash lines, then death on the next tick
			sim.spawner.killed[sim.spawner.kind_index("cathedral_guardian")] = 1
			sim.hp = 0.0
	else:
		_show_title(seed_value)
	if title_layer == null:
		get_tree().create_timer(shot.after).timeout.connect(func() -> void:
			get_viewport().get_texture().get_image().save_png(shot.path)
			get_tree().quit())
		return
	var root: Control = title_layer.get_child(0)
	var title: TitleScreen = root.get_child(0)
	if which == "characters":
		title.play_pressed.emit(seed_value)
	elif which != "title":
		title.meta_pressed.emit(which)
	get_tree().create_timer(shot.after).timeout.connect(func() -> void:
		get_viewport().get_texture().get_image().save_png(shot.path)
		get_tree().quit())


## True if any command-line user argument begins with `prefix`.
static func a_flag(prefix: String) -> bool:
	for a: String in user_args():
		if a.begins_with(prefix):
			return true
	return false


## Opens the Settings screen on `parent` over `backdrop`; `on_close` runs after it closes and saves.
func _open_settings(parent: Control, backdrop: Color, on_close: Callable) -> void:
	settings_menu = SettingsMenu.new()
	settings_menu.save = save
	settings_menu.backdrop = backdrop
	settings_menu.changed.connect(_apply_settings)
	settings_menu.closed.connect(func() -> void:
		save.save()
		settings_menu.queue_free()
		settings_menu = null
		on_close.call())
	parent.add_child(settings_menu)


## Applies the save's settings that live outside the per-frame reads (volumes, fullscreen when it
## changed on the screen, effects and models in a run); sensitivity, invert and FOV are read where used.
func _apply_settings() -> void:
	var st: Dictionary = save.settings
	sfx.set_volumes(float(st["master"]), float(st["music"]), float(st["sfx"]))
	if settings_menu != null and bool(st["fullscreen"]) != SettingsMenu.is_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if bool(st["fullscreen"]) else DisplayServer.WINDOW_MODE_WINDOWED)
	if sim == null or fx == null:
		return
	fx.effects_enabled = bool(st["effects"])
	atmo.apply(sim.stage, _atmo_full(), shot.no_fog or web_lite)
	atmo.terrain_params(terrain_mat, sim.ground.rim_start)
	lights.enable(_atmo_full())
	var on: bool = bool(st["models"])
	models_node.visible = on
	models_node.warder = bool(st["warder"])
	Detail.toggle(prop_clutter, clutter_swapped, on)
	sprites.models = models_node if on else null


## Completes every quest this run's counters meet (Quests; the unlock rows are quests too; not in a
## run that used a debug cheat): earns it, pays its Soul Ash, saves and queues its banner. At the end
## of the run, once: the bests and lifetime totals, the Codex, the run's Soul Ash (none if cheated),
## and the results panel's Soul Ash and quest lines.
func _check_unlocks() -> void:
	if sim.cheated or run_recorded:
		return
	var c: Dictionary = Quests.counters(sim)
	var got: Array[Dictionary] = Quests.newly_met(Quests.all(), c, save.earned, save.totals)
	for q: Dictionary in got:
		save.earned[q["id"]] = true
		if q["kind"] == "ash":
			save.earn_ash(int(q.get("ash", 0)))
		var line: String
		if q["kind"] in ["weapon", "tome", "relic"]:
			line = "Unlocked: %s  (%s)" % [_target_name(q), q["name"]]
		else:
			line = "Quest complete: %s  (%s)" % [q["name"], Quests.reward_text(q)]
		earned_lines.append(line)
		banner.show_unlock(line)
		sfx.play("unlock")
	var over: bool = sim.state == Sim.State.DEAD or sim.state == Sim.State.CLEARED
	if over:
		var progressed: PackedStringArray = _quest_progress(c)
		var ash_lines: Array = SoulAsh.breakdown(c, sim.cheated)
		save.earn_ash(SoulAsh.total(ash_lines))
		save.record(c)
		save.add_totals(c)
		Codex.record(save.codex, sim, c)
		run_recorded = true
		results.set_unlocks(earned_lines)
		results.set_rewards(ash_lines, progressed, save.ash)
	if over or not got.is_empty():
		save.save()


## The results panel's quest lines: open quests this run advanced past their saved progress (at most
## QuestData.RESULTS_LINES, then a count of the rest). Read before the save records the run.
func _quest_progress(c: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var more: int = 0
	for q: Dictionary in Quests.all():
		if save.earned.has(q["id"]):
			continue
		var before: int = Quests.progress(q, {}, save.best, save.totals)
		var now: int = Quests.progress(q, c, save.best, save.totals)
		if now > before:
			if out.size() < QuestData.RESULTS_LINES:
				out.append("%s  %s / %s" % [q["name"], ArsenalMenu._thousands(now), ArsenalMenu._thousands(int(q["value"]))])
			else:
				more += 1
	if more > 0:
		out.append("and %d more" % more)
	return out


## The display name of a lock row's target (a weapon, tome or relic).
static func _target_name(row: Dictionary) -> String:
	var tables: Dictionary = {"weapon": WeaponData.ROWS, "tome": TomeData.ROWS, "relic": RelicData.ROWS}
	for r: Dictionary in tables[row["kind"]]:
		if r["id"] == row["target"]:
			return r["name"]
	return row["target"]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens: float = V.MOUSE_SENSITIVITY * float(save.settings["sensitivity"])
		yaw -= mm.relative.x * sens
		pitch = clampf(pitch - mm.relative.y * sens * _invert(), V.CAM_PITCH_MIN, V.CAM_PITCH_MAX)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and sim != null and sim.state == Sim.State.PLAYING \
			and not debug.is_open:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if sim == null:
		return
	tick_start_pos = sim.motor.pos  # before this tick's step (stays equal to pos while the sim is paused)
	if debug.is_open or settings_menu != null:
		return  # the debug menu (and the Settings screen opened from it) pauses the run
	if sim.state == Sim.State.CARDS:
		if bot != null or shot.ride:
			sim.pick(bot.choose(sim) if bot != null else 0)
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			mouse_was_captured = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if sim.state != Sim.State.PLAYING:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_check_unlocks()  # the run just ended: record it once
		return
	if boss_at >= 0.0 and sim.t >= boss_at:
		sim.boss_requested = true
	if shot.ride:
		sim.step(shot.ride_input(sim, inp))
		yaw = lerp_angle(yaw, inp.yaw, 0.2)
		return
	if bot != null:
		var b: PlayerInput = bot.think(sim)
		sim.step(b)
		yaw = lerp_angle(yaw, b.yaw, 0.08)  # the camera eases after the bot's aim
		_check_unlocks()
		return
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= look.x * V.STICK_LOOK_SPEED * delta
	pitch = clampf(pitch - look.y * V.STICK_LOOK_SPEED * delta * _invert(), V.CAM_PITCH_MIN, V.CAM_PITCH_MAX)
	inp.move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	inp.yaw = yaw
	inp.jump_held = Input.is_action_pressed("jump")
	inp.jump_pressed = Input.is_action_just_pressed("jump")
	inp.slide_held = Input.is_action_pressed("slide")
	inp.step_pressed = Input.is_action_just_pressed("grave_step")
	inp.interact_pressed = Input.is_action_just_pressed("interact")
	sim.step(inp)
	_check_unlocks()


## Limit the 3D pixel count on high-DPI displays without shrinking the HUD or moving input.
func _web_resolution() -> void:
	var size: Vector2i = get_window().size
	var budget: float = V.WEB_LITE_PIXELS if web_lite else V.WEB_PIXELS
	get_viewport().scaling_3d_scale = clampf(sqrt(budget / maxf(1.0, size.x * size.y)), V.WEB_MIN_SCALE, 1.0)


## True with the Atmosphere setting on Full (motes, mist, shadows), false on Low.
func _atmo_full() -> bool:
	return not web_lite and bool(save.settings["atmosphere"])


## -1 with Invert look set, else 1 (multiplies the vertical look).
func _invert() -> float:
	return -1.0 if bool(save.settings["invert_y"]) else 1.0


func _process(delta: float) -> void:
	_mem_watch()
	if sim == null:
		if sfx != null:  # null in the autotest and the self-check (they quit from _ready)
			sfx.update(null, Vector3.ZERO, [], settings_menu != null, settings_menu != null, delta)
		return
	var m: NecroMotor = sim.motor
	var cam_right := Vector3(cos(yaw), 0.0, -sin(yaw))
	# The sim moves in 60 Hz steps but frames fall anywhere between them: draw the necromancer
	# where it is between the last two ticks, or it visibly jitters against the smooth camera.
	view_pos = m.pos
	if tick_start_pos.distance_to(m.pos) < V.CAM_TELEPORT_DISTANCE:
		view_pos = tick_start_pos.lerp(m.pos, Engine.get_physics_interpolation_fraction())
	if sim.depth != shown_stage:
		_build_terrain()  # through a portal: the next stage's map
		_apply_settings()
	sprites.player_pos = view_pos
	beacon.update(sim, delta)
	altar_beacons.update(sim)
	_camera(m, cam_right, delta)
	landmarks.follow(view_pos)
	atmo.update(cam, delta)
	lights.follow(view_pos, cam.global_position, sim.swarm)
	if not web_lite:
		terrain_mat.set_shader_parameter("rider", view_pos)
	if shot.path != "":
		shot.update(self, cam, delta)

	# Necromancer, mirrored by its screen-space motion.
	var side: float = m.vel.dot(cam_right)
	if absf(side) > 0.3:
		player_flip = signf(side)
	sprites.update(sim, delta, cam_right, player_flip, fx.effects_enabled)
	marks.update(sim)
	var menu_open: bool = debug.is_open or settings_menu != null
	sfx.update(sim, view_pos, marks.list, menu_open or sim.state == Sim.State.CARDS, menu_open, delta)  # before fx drains the events
	fx.update(sim, sprites, delta)
	hud.update(sim, cam, view_pos)
	cards.update(sim)
	banner.set_process(sim.state == Sim.State.PLAYING and not menu_open)
	if not banner.is_processing():
		banner.hide()
	results.update(sim)
	debug.update(delta)
	if OS.has_feature("web") and Engine.get_process_frames() % 5 == 0:
		# Test hook for browser checks (Playwright): the run state and level, read-only.
		JavaScriptBridge.eval("window.necroState=%d;window.necroLevel=%d;window.necroTime=%.1f;window.necroArrival=%d;window.necroScale=%.3f" % [sim.state, sim.level, sim.t, int(atmo.arrival_layer.visible), get_viewport().scaling_3d_scale])


## A card was picked on the card screen: hand it to the sim, recapture the mouse if it was captured.
func _on_card(i: int) -> void:
	sfx.play_ui("card_pick")
	sim.pick(i)
	if sim.state == Sim.State.PLAYING and mouse_was_captured:
		mouse_was_captured = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Orbit camera behind the necromancer with the speed effects (all view only):
## FOV widening and pull-back with speed, a follow lag, a Grave Step kick, a roll
## when moving across the view, a dip on hard landings, and the edge streaks.
func _camera(m: NecroMotor, cam_right: Vector3, delta: float) -> void:
	var spd: float = m.speed()
	var k_fx: float = 1.0 - exp(-delta / V.SPEED_FX_SMOOTH)
	speed_fx = lerpf(speed_fx, pow(clampf((spd - V.SPEED_FX_START) / (V.SPEED_FX_FULL - V.SPEED_FX_START), 0.0, 1.0), V.SPEED_FX_CURVE), k_fx)
	streak_fx = lerpf(streak_fx, pow(clampf((spd - V.STREAK_START) / (V.SPEED_FX_FULL - V.STREAK_START), 0.0, 1.0), V.SPEED_FX_CURVE), k_fx)
	step_fx = lerpf(step_fx, 1.0 if m.step_left > 0.0 else 0.0, 1.0 - exp(-delta / (V.SPEED_FX_SMOOTH * 0.5)))

	# Landing dip: only hard falls (a ramp jump), never ordinary hops.
	if was_airborne and m.on_ground:
		dip = maxf(dip, clampf((-prev_vy - V.LAND_DIP_MIN_FALL) * V.LAND_DIP_PER_MPS, 0.0, V.LAND_DIP_MAX))
	was_airborne = not m.on_ground
	prev_vy = m.vel.y
	dip *= exp(-delta / V.LAND_DIP_RECOVER)

	var target: Vector3 = view_pos + Vector3(0.0, V.CAM_PIVOT_HEIGHT - dip, 0.0)
	cam_pivot = cam_pivot.lerp(target, 1.0 - exp(-delta / V.CAM_FOLLOW_LAG))
	if cam_pivot.distance_to(target) > V.CAM_TELEPORT_DISTANCE:
		cam_pivot = target  # a run reset teleports
	var back := Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch))
	var cp: Vector3 = cam_pivot + back * (V.CAM_DISTANCE + V.CAM_PULLBACK * speed_fx)
	cp.y = maxf(cp.y, sim.ground.height(cp.x, cp.z) + V.CAM_GROUND_CLEARANCE)
	cam.global_position = cp
	cam.look_at(cam_pivot, Vector3.UP)
	var side: float = clampf(m.vel.dot(cam_right) / V.CAM_ROLL_REF, -1.0, 1.0)
	roll = lerpf(roll, -side * V.CAM_ROLL_MAX, 1.0 - exp(-delta / V.CAM_ROLL_SMOOTH))
	cam.rotate_object_local(Vector3(0.0, 0.0, 1.0), roll)
	cam.fov = float(save.settings["fov"]) + (V.CAM_FOV_FAST - V.CAM_FOV) * speed_fx + V.CAM_FOV_STEP_KICK * step_fx  # the speed widening on top of the chosen resting FOV

	# Streaks fly out from where the motion is heading on screen (screen centre if behind).
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aim: Vector3 = view_pos + Vector3(m.vel.x, 0.0, m.vel.z).normalized() * V.STREAK_AIM_DISTANCE + Vector3(0.0, V.CAM_PIVOT_HEIGHT, 0.0)
	var focus: Vector2 = size * 0.5
	if spd > 0.5 and not cam.is_position_behind(aim):
		focus = focus.lerp(cam.unproject_position(aim).clamp(Vector2.ZERO, size), 0.6)
	streaks.focus = streaks.focus.lerp(focus, k_fx) if streaks.strength > 0.01 else focus
	streaks.strength = maxf(streak_fx, step_fx)
	streaks.advance(delta)


## Web only (diagnosis of the Dec 8, 2026 out-of-memory freeze): once a second reads the game's memory size from
## the page (window.__mem, set by the export preset's head include) and prints one console line each time it has
## grown another MEM_LOG_STEP_MB, with what the run is doing, so a player's console shows where the growth began.
func _mem_watch() -> void:
	if not OS.has_feature("web") or Engine.get_process_frames() % 60 != 0:
		return
	var mb: int = int(float(JavaScriptBridge.eval("window.__mem ? window.__mem.buffer.byteLength : 0")) / 1048576.0)
	if mb < mem_logged + MEM_LOG_STEP_MB:
		return
	mem_logged = mb
	var what: String = "menus"
	if sim != null:
		var ids := PackedStringArray()
		for w: Weapon in sim.arsenal.weapons:
			ids.append("%s Lv%d%s" % [w.id, w.level, " evo" if w.evolved else ""])
		what = "stage %d t=%.0f s level %d enemies %d state %d weapons [%s]" % [sim.depth, sim.t, sim.level, sim.swarm.count, sim.state, ", ".join(ids)]
	print("memory: %d MB  %s" % [mb, what])


## The run's test flags: the command line's user arguments and, on the Web, the page's query as the same flags
## (`?bot&stage=2&shot-class=bone_hounds` reads as `--bot --stage=2 --shot-class=bone_hounds`; testing only).
static func user_args() -> PackedStringArray:
	var out: PackedStringArray = OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		for part: String in str(JavaScriptBridge.eval("location.search")).trim_prefix("?").split("&", false):
			out.append("--" + part)
	return out


func _build_world() -> void:
	atmo = Atmosphere.new()
	add_child(atmo)
	if web_lite:
		atmo.env.background_mode = Environment.BG_COLOR

	cam = Camera3D.new()
	cam.fov = V.CAM_FOV
	cam.far = 400.0
	add_child(cam)
	_build_terrain()


## Builds the current stage's terrain mesh and clutter under terrain_root (freeing the last stage's)
## and gives it the stage's atmosphere (fog, sky, light, hollow mist, the arrival card); at the
## start of a run and on every new stage.
func _build_terrain() -> void:
	if terrain_root != null:
		terrain_root.queue_free()
	terrain_root = Node3D.new()
	add_child(terrain_root)
	shown_stage = sim.depth
	atmo.apply(sim.stage, _atmo_full(), shot.no_fog or web_lite)
	if web_lite:
		atmo.env.background_color = atmo.row.fog_color
	atmo.arrive(sim.stage["name"])
	# Terrain: a grid mesh sampled from the same Ground function the sim uses.
	var t0: int = Time.get_ticks_usec()  # startup cost, printed below (view only)
	# The disc only: heights are sampled once per vertex inside the skirt, and the normals come from
	# the neighbouring samples (what the mesh actually shows), so a vertex costs one height.
	var g: Ground = sim.ground
	var q: float = WorldData.MESH_QUAD
	var ext: float = g.edge_radius + WorldData.MESH_SKIRT  # mesh radius, m
	var n: int = int(ceil(ext / q)) * 2 + 2  # quads per side of the bounding square (one spare ring)
	var lo: float = -float(n) * 0.5 * q
	var ground_col: Color = sim.stage["ground_color"]
	var feature_col: Color = sim.stage["feature_color"]
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	var colors := PackedColorArray()
	colors.resize((n + 1) * (n + 1))
	for zi in n + 1:
		for xi in n + 1:
			var x: float = lo + q * float(xi)
			var z: float = lo + q * float(zi)
			if Vector2(x, z).length() > ext + 2.0 * q:
				continue
			# Use the complete route for its surface colour, even where the hillside now
			# supplies most of the rise. Mesh vertices follow the motor's exact ground.
			var fh: float = g.feature_height(x, z, true) + g.rim_height_at(Vector2(x, z).length())
			hs[zi * (n + 1) + xi] = g.height(x, z)
			colors[zi * (n + 1) + xi] = ground_col.lerp(feature_col, clampf(absf(fh) / 2.0, 0.0, 1.0))
	marks.bind_surface(g, hs, n, lo, q)
	var hol: PackedFloat32Array = Atmosphere.hollows(hs, n)  # hollow depth per vertex, 0..1 (colour alpha)
	for i in hol.size():
		colors[i].a = hol[i]
	var verts := PackedVector3Array()
	verts.resize((n + 1) * (n + 1))
	var normals := PackedVector3Array()
	normals.resize((n + 1) * (n + 1))
	for zi in n + 1:
		for xi in n + 1:
			var i: int = zi * (n + 1) + xi
			verts[i] = Vector3(lo + q * float(xi), hs[i], lo + q * float(zi))
			var dx: float = (hs[zi * (n + 1) + mini(xi + 1, n)] - hs[zi * (n + 1) + maxi(xi - 1, 0)]) / (2.0 * q)
			var dz: float = (hs[mini(zi + 1, n) * (n + 1) + xi] - hs[maxi(zi - 1, 0) * (n + 1) + xi]) / (2.0 * q)
			normals[i] = Vector3(-dx, 1.0, -dz).normalized()
	var idx := PackedInt32Array()
	for zi in n:
		for xi in n:
			if Vector2(lo + q * (float(xi) + 0.5), lo + q * (float(zi) + 0.5)).length() > ext:
				continue
			var a: int = zi * (n + 1) + xi
			idx.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	var trails: Array[Dictionary] = Trails.routes(g)
	var style: Array = TrailData.STYLES.get(sim.stage["id"], TrailData.STYLES["graveyard"])
	landmarks.plan(sim, trails)
	landmarks.shade(colors, n, lo, q)
	arrays[Mesh.ARRAY_COLOR] = colors
	Trails.paint(arrays, trails, n, lo, q)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain_lite.gdshader" if web_lite else "res://shaders/terrain.gdshader")
	mat.set_shader_parameter("ground_style", style[0])
	mat.set_shader_parameter("inlay", style[4])
	mat.set_shader_parameter("checker_size", V.CHECKER_SIZE)
	mat.set_shader_parameter("fine_size", V.FINE_SIZE)
	mat.set_shader_parameter("fine_contrast", V.FINE_CONTRAST)
	mat.set_shader_parameter("fine_fade_near", V.FINE_FADE_NEAR)
	mat.set_shader_parameter("fine_fade_far", V.FINE_FADE_FAR)
	atmo.terrain_params(mat, g.rim_start)
	terrain_mat = mat
	var terrain := MeshInstance3D.new()
	terrain.mesh = mesh
	terrain.material_override = mat
	terrain_root.add_child(terrain)
	Trails.build(terrain_root, g, trails, style)
	var sites := preload("res://scripts/view/bone_sites.gd").new()
	terrain_root.add_child(sites)
	sites.build(sim)
	landmarks.build(terrain_root)
	if not web_lite:
		atmo.build_mist(terrain_root, hs, hol, n, lo, q, g.rim_start)
	prop_clutter = Node3D.new()  # the clutter kinds that are 3D props (shown while models are on)
	terrain_root.add_child(prop_clutter)
	var detail := Detail.new(sim, prop_clutter, landmarks, hs)
	lights = StageLights.new()
	terrain_root.add_child(lights)
	if not web_lite:
		detail.lights = lights
		lights.terrain = mat
		lights.setup(hs, q, atmo.sun.transform.basis.z, StageLights.D.LOOK[sim.stage.id][2])
		for site: Dictionary in landmarks.sites:
			var frame: Transform3D = site.frame
			lights.register(landmarks.kit[0][site.slot], frame.origin, frame.basis.x.length())
	var billboard: Shader = load("res://shaders/billboard.gdshader")
	clutter_swapped = Clutter.build(terrain_root, g, billboard, prop_clutter, sim.stage["clutter"], trails, landmarks, detail)
	clutter_swapped.append_array(FeatureProps.build(terrain_root, g, billboard, sim.stage.get("lip_props", []), trails, landmarks, detail))
	lights.enable(_atmo_full())
	landmarks.follow(sim.motor.pos)
	Detail.toggle(prop_clutter, clutter_swapped, true)
	atmo.build_water_wall(terrain_root, g)  # the Maelstrom's wall of standing water
	print("world: terrain %d triangles, terrain + clutter built in %d ms" % [idx.size() / 3, (Time.get_ticks_usec() - t0) / 1000])


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	streaks = SpeedStreaks.new()
	layer.add_child(streaks)  # first, so it draws under the HUD
	var root := Control.new()
	hud_root = root
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = preload("res://scripts/view/grimoire.gd").theme()
	layer.add_child(root)
	hud = Hud.new()
	root.add_child(hud)
	cards = CardScreen.new()
	cards.picked.connect(_on_card)
	cards.charge_used.connect(func(kind: int, i: int) -> void:
		sfx.play_ui("card_pick")
		sim.use_charge(kind, i)
		if sim.state == Sim.State.PLAYING and mouse_was_captured:
			mouse_was_captured = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	root.add_child(cards)
	banner = UnlockBanner.new()
	root.add_child(banner)
	results = ResultsPanel.new()
	results.restart.connect(func() -> void:
		skip_title = true
		get_tree().reload_current_scene())
	results.title_requested.connect(func() -> void: get_tree().reload_current_scene())
	root.add_child(results)
	debug = DebugMenu.new()
	debug.sim = sim
	debug.fx = fx
	debug.run_seed = run_seed
	debug.save = save
	debug.restart_requested.connect(func(seed_value: int) -> void:
		restart_seed = seed_value
		skip_title = true
		get_tree().reload_current_scene())
	debug.stage_requested.connect(func(act_i: int, pos: int) -> void:
		restart_seed = run_seed
		restart_act = act_i
		restart_stage = pos
		skip_title = true
		get_tree().reload_current_scene())
	debug.settings_requested.connect(func() -> void:
		if settings_menu == null:
			var bd: Color = U.TITLE_BACK
			bd.a = SET.RUN_BACKDROP_ALPHA
			_open_settings(root, bd, func() -> void: pass))
	root.add_child(debug)
