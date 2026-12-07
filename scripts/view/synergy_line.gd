## SynergyLine: the HUD's list of active army synergies (GDD §6, §10, §15.0 "Army synergies"): one soul-teal
## line above the weapon slots, "Steel and Sorcery +15% damage · ...", empty while none is active. Reads the
## Sim only (Synergies.active()).
class_name SynergyLine
extends Label

const U := preload("res://scripts/data/ui_data.gd")


func _ready() -> void:
	add_theme_font_size_override("font_size", U.SIZE_SMALL)
	add_theme_color_override("font_color", U.SOUL)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = U.MARGIN
	offset_right = U.MARGIN + U.SYNERGY_LINE_WIDTH
	offset_top = -U.SYNERGY_LINE_UP
	offset_bottom = -U.SYNERGY_LINE_UP + 30
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lists the active synergies.
func update(sim: Sim) -> void:
	var parts := PackedStringArray()
	for row: Dictionary in Synergies.active(sim.arsenal):
		parts.append("%s %s" % [row["name"], row["desc"]])
	text = ("Synergy: " + "  ·  ".join(parts)) if not parts.is_empty() else ""
