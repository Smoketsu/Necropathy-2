## BossBar: the boss's health bar at the top of the HUD (GDD §7, §10): the name over a
## wide crimson bar under the depth clock, shown while a boss (or, with none, the
## miniboss) lives. It asks every EnemyBehavior's bar() and shows the boss's first.
## View only: it reads the Sim.
class_name BossBar
extends Control

const U := preload("res://scripts/data/ui_data.gd")

## The boss's name.
var name_label: Label
## The health bar.
var bar: ProgressBar


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -U.BOSS_BAR_SIZE.x * 0.5
	offset_right = U.BOSS_BAR_SIZE.x * 0.5
	offset_top = U.BOSS_BAR_TOP
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label = Label.new()
	name_label.add_theme_font_size_override("font_size", U.SIZE_BODY)
	name_label.add_theme_color_override("font_color", U.GOLD)
	name_label.add_theme_color_override("font_outline_color", Color.BLACK)
	name_label.add_theme_constant_override("outline_size", 6)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.size = Vector2(U.BOSS_BAR_SIZE.x, 30)
	add_child(name_label)
	bar = ProgressBar.new()
	bar.position = Vector2(0, 32)
	bar.size = U.BOSS_BAR_SIZE
	bar.show_percentage = false
	var back := StyleBoxFlat.new()
	back.bg_color = U.BAR_BACK
	var fill := StyleBoxFlat.new()
	fill.bg_color = U.CRIMSON
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	visible = false


## Shows the boss's (else the miniboss's) health, or hides.
func update(sim: Sim) -> void:
	var best: Dictionary = {}
	for b: EnemyBehavior in sim.spawner.behaviours:
		if b == null:
			continue
		var d: Dictionary = b.bar(sim)
		if not d.is_empty() and (best.is_empty() or (d["boss"] and not best["boss"])):
			best = d
	visible = not best.is_empty()
	if visible:
		name_label.text = best["name"]
		bar.max_value = best["max"]
		bar.value = best["hp"]
