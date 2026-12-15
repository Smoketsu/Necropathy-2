## Hud: the in-run HUD (GDD §10), built in code and refreshed from the Sim every
## frame: the XP bar and level across the top, HP, the stage clock and stage number (crimson once the
## Reckoning starts), gold and kills, the weapon and tome slots with their levels,
## the speedometer, hop chain and Grave Step, a map-object prompt, a controls
## line, a DEBUG tag once the debug menu was used, MapHud (the Boss Gate marker and the
## relics), the boss bar, the red edge when the necromancer is hurt (HurtVignette) and the active army
## synergies (SynergyLine), the compass strip (CompassStrip) and the full map on Tab (FullMap).
## It only reads the Sim. A new HUD element is its own Control script added
## in _ready() with one add_child() line and refreshed in update().
class_name Hud
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const DD := preload("res://scripts/data/debug_data.gd")
const PD := preload("res://scripts/data/poi_data.gd")

## The XP bar across the top.
var xp_bar: ProgressBar
## The level number over the XP bar's left end.
var level_label: Label
## Bounded overhead tells and the player's locator.
var cues := preload("res://scripts/view/combat_cues.gd").new()
## The portion recently lost underneath the live HP bar.
var hp_chip: ProgressBar
## The HP bar.
var hp_bar: ProgressBar
## The HP numbers on the bar.
var hp_label: Label
## The depth clock.
var clock_label: Label
## Gold and kills.
var gold_label: Label
## The curse counter under the gold (a lit skull and "×N"), hidden until the first Curse Skull is taken.
var curse_label: Label
## Weapon slot icons (WEAPON_SLOTS).
var weapon_icons: Array[TextureRect] = []
## Weapon slot level labels.
var weapon_levels: Array[Label] = []
## Tome slot icons (TOME_SLOTS).
var tome_icons: Array[TextureRect] = []
## Tome slot level labels.
var tome_levels: Array[Label] = []
## The speedometer.
var speed_label: Label
## Hop chain and Grave Step.
var move_label: Label
## Map-object prompt (empty when nothing is in range).
var prompt_label: Label
## Controls line.
var help_label: Label
## The Boss Gate marker, the relic row and the new-relic line.
var map_hud: MapHud
## The boss's (or miniboss's) health bar.
var boss_bar: BossBar
## The red screen edge that pulses when the necromancer is hurt.
var hurt: HurtVignette
## "DEBUG" beside the level once the debug menu changed this run (Sim.cheated).
var debug_tag: Label
## The active army synergies, above the weapon slots.
var synergy_line: SynergyLine
## The compass strip at the top (GDD §10).
var compass: CompassStrip
## The full map while Tab is held (GDD §10).
var full_map: FullMap


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cues)
	# A compact backing under the current level and health, clear of the relic row.
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = Vector2(0, U.XP_BAR_HEIGHT)
	plate.size = Vector2(U.HP_BAR_SIZE.x + 2 * U.MARGIN, 74)
	plate.add_theme_stylebox_override("panel", preload("res://scripts/view/grimoire.gd").panel(Color(U.INK, 0.84), U.EDGE))
	add_child(plate)
	xp_bar = _bar(U.SOUL, Vector2(0, 0), Vector2(0, U.XP_BAR_HEIGHT))
	xp_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	xp_bar.offset_bottom = U.XP_BAR_HEIGHT
	level_label = _label(U.SIZE_BODY, Color.WHITE, Vector2(U.MARGIN, U.XP_BAR_HEIGHT))
	hp_chip = _bar(U.CHIP, Vector2(U.MARGIN, U.XP_BAR_HEIGHT + 40), U.HP_BAR_SIZE)
	hp_chip.max_value = 1.0
	hp_chip.step = 0.0
	hp_bar = _bar(U.CRIMSON, hp_chip.position, U.HP_BAR_SIZE)
	hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	hp_label = _label(U.SIZE_SMALL, Color.WHITE, Vector2(8, 0), hp_bar)
	clock_label = _label(U.SIZE_HEADER, Color.WHITE, Vector2.ZERO)
	clock_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clock_label.offset_top = U.XP_BAR_HEIGHT + 2
	clock_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_label = _label(U.SIZE_BODY, U.GOLD, Vector2.ZERO)
	gold_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	gold_label.offset_left = -300
	gold_label.offset_right = -U.MARGIN
	gold_label.offset_top = U.XP_BAR_HEIGHT + 4
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	curse_label = _label(U.SIZE_BODY, U.CRIMSON, Vector2.ZERO)
	curse_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	curse_label.offset_left = -300
	curse_label.offset_right = -U.MARGIN
	curse_label.offset_top = U.XP_BAR_HEIGHT + 36
	curse_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var skull := TextureRect.new()
	skull.texture = load(PD.SKULL_LIT_SPRITE)
	skull.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skull.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skull.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skull.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	skull.offset_left = -90
	skull.offset_right = -58
	skull.offset_top = -16
	skull.offset_bottom = 16
	curse_label.add_child(skull)
	curse_label.visible = false
	_slots(weapon_icons, weapon_levels, R.WEAPON_SLOTS, 2.0)
	_slots(tome_icons, tome_levels, R.TOME_SLOTS, 1.0)
	speed_label = _label(U.SIZE_HERO, Color.WHITE, Vector2.ZERO)
	speed_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	speed_label.offset_left = -400
	speed_label.offset_right = -U.MARGIN
	speed_label.offset_top = -110
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	move_label = _label(U.SIZE_SMALL, Color.WHITE, Vector2.ZERO)
	move_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	move_label.offset_left = -400
	move_label.offset_right = -U.MARGIN
	move_label.offset_top = -48
	move_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prompt_label = _label(U.SIZE_BODY, U.GOLD, Vector2.ZERO)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.offset_top = 80
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label = _label(U.SIZE_SMALL, Color(1, 1, 1, 0.6), Vector2.ZERO)
	help_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help_label.offset_top = -26
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	debug_tag = _label(U.SIZE_SMALL, DD.TAG_COLOR, Vector2(U.MARGIN + 238, U.XP_BAR_HEIGHT + 6))
	debug_tag.text = "DEBUG"
	debug_tag.visible = false
	map_hud = MapHud.new()
	add_child(map_hud)
	boss_bar = BossBar.new()
	add_child(boss_bar)
	hurt = HurtVignette.new()
	add_child(hurt)
	synergy_line = SynergyLine.new()
	add_child(synergy_line)
	compass = CompassStrip.new()
	add_child(compass)
	full_map = FullMap.new()
	add_child(full_map)
	help_label.text = "WASD move · mouse look (click to capture, Esc frees) · Space hop · C / Ctrl slide · Shift Grave Step · E interact · Tab map"


## True keeps the full map open without Tab (the screenshot tool's --shot-world=map).
var force_map: bool = false


## Refreshes every element from the sim.
func update(sim: Sim, cam: Camera3D, hero: Vector3) -> void:
	cues.update(sim, cam, hero)
	hp_chip.value = cues.player_chip
	xp_bar.max_value = sim.xp_needed()
	xp_bar.value = sim.xp
	level_label.text = "Lv %d     ·     %d / %d XP" % [sim.level, int(sim.xp), int(sim.xp_needed())]
	help_label.visible = sim.t < U.HELP_SECONDS and sim.state == Sim.State.PLAYING
	debug_tag.visible = sim.cheated
	hp_bar.max_value = sim.max_hp
	hp_bar.value = maxf(sim.hp, 0.0)
	hp_label.text = "%d / %d" % [int(ceil(maxf(sim.hp, 0.0))), int(sim.max_hp)]
	var left: float = sim.clock()
	var clock_text: String = "RECKONING" if sim.reckoning.active else "%d:%02d" % [int(left) / 60, int(left) % 60]
	clock_label.text = "%s   %s  Stage %d/%d" % [clock_text, ActData.ACTS[sim.act]["name"], sim.depth, sim.last_stage]  # the stage's name is Atmosphere's arrival card
	clock_label.modulate = U.CRIMSON if sim.reckoning.active or left < 60.0 else Color.WHITE
	gold_label.text = "%d gold   %d kills" % [sim.gold, sim.kills]
	curse_label.visible = sim.curses > 0
	curse_label.text = "×%d" % sim.curses
	var ready_ids := sim.arsenal.eligible_evolutions()
	for i in R.WEAPON_SLOTS:
		var has: bool = i < sim.arsenal.weapons.size()
		weapon_icons[i].texture = load(sim.arsenal.weapons[i].row["icon"]) if has else null
		weapon_levels[i].text = str(sim.arsenal.weapons[i].level) if has else ""
		var ready: bool = has and ready_ids.has(sim.arsenal.weapons[i].id)
		weapon_levels[i].add_theme_color_override("font_color", U.GOLD if ready else Color.WHITE)  # gold: Ready to evolve
	for i in R.TOME_SLOTS:
		var has2: bool = i < sim.arsenal.tomes.size()
		tome_icons[i].texture = load(Arsenal.tome_row(sim.arsenal.tomes[i])["icon"]) if has2 else null
		tome_levels[i].text = str(sim.arsenal.tome_levels[i]) if has2 else ""
	var m: NecroMotor = sim.motor
	speed_label.text = "%.1f m/s" % m.speed()
	move_label.modulate = U.SOUL if m.step_cooldown <= 0 else U.PAPER
	move_label.text = "Hop chain %d   Grave Step %s" % [m.chain, "ready" if m.step_cooldown <= 0.0 else "%.1fs" % m.step_cooldown]
	var prompt: String = ""
	for o: MapObject in sim.objects:
		if o.alive and (o is RibVault or o.distance_to_player(sim) <= o.radius):
			prompt = o.prompt(sim)
			if prompt != "":
				break
	prompt_label.text = prompt
	map_hud.update(sim)
	boss_bar.update(sim)
	hurt.update(sim)
	synergy_line.update(sim)
	compass.update(sim)
	full_map.update(sim, force_map)


func _label(size: int, color: Color, pos: Vector2, parent: Control = self) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _bar(color: Color, pos: Vector2, size_px: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.position = pos
	b.size = size_px
	b.show_percentage = false
	var back := StyleBoxFlat.new()
	back.bg_color = U.BAR_BACK
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("background", back)
	b.add_theme_stylebox_override("fill", fill)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	return b


## One row of slots at the bottom left; row 1 is the lowest.
func _slots(icons: Array[TextureRect], levels: Array[Label], n: int, row: float) -> void:
	for i in n:
		var back := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = U.BAR_BACK
		sb.border_color = U.EDGE
		sb.set_border_width_all(1)
		sb.border_width_bottom = 3
		sb.set_corner_radius_all(4)
		back.add_theme_stylebox_override("panel", sb)
		back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		back.offset_left = U.MARGIN + i * (U.SLOT_SIZE + 6.0)
		back.offset_right = back.offset_left + U.SLOT_SIZE
		back.offset_top = -U.MARGIN - row * (U.SLOT_SIZE + 6.0) + 6.0
		back.offset_bottom = back.offset_top + U.SLOT_SIZE
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(back)
		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 4
		icon.offset_top = 4
		icon.offset_right = -4
		icon.offset_bottom = -4
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(icon)
		icons.append(icon)
		var lv := Label.new()
		lv.add_theme_font_size_override("font_size", U.SIZE_SMALL)
		lv.add_theme_color_override("font_outline_color", Color.BLACK)
		lv.add_theme_constant_override("outline_size", 5)
		lv.position = Vector2(U.SLOT_SIZE - 40, U.SLOT_SIZE - 22)  # right-aligned in a 36 px box: two-digit levels (50, 99) fit
		lv.size = Vector2(36, 20)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(lv)
		levels.append(lv)
