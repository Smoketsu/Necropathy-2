## UnlockBanner: the line in a run that names a new unlock (GDD §15.0 "Save, title screen,
## Arsenal and unlocks"): "Unlocked: <relic or tome>  (<achievement>)" in gold on a violet strip
## under the clock, for UnlockData.BANNER_TIME s of real time; several queue one after another.
## Main calls show_unlock() when the save earns an achievement. View only.
class_name UnlockBanner
extends CenterContainer

const U := preload("res://scripts/data/ui_data.gd")
const UD := preload("res://scripts/data/unlock_data.gd")

## The banner's strip (centred in this full-width container).
var strip: PanelContainer
## The banner's text.
var label: Label
## Lines waiting to be shown after the current one.
var waiting: PackedStringArray = PackedStringArray()
## Seconds the current line still shows (<= 0 = none showing).
var left: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = U.UNLOCK_BANNER_TOP
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = U.VIOLET
	sb.border_color = U.GOLD
	sb.set_border_width_all(2)
	sb.set_content_margin_all(12)
	strip.add_theme_stylebox_override("panel", sb)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	label = Label.new()
	label.add_theme_color_override("font_color", U.GOLD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	strip.add_child(label)
	visible = false


## Queues one banner line.
func show_unlock(text: String) -> void:
	waiting.append(text)


func _process(delta: float) -> void:
	left -= delta
	if left <= 0.0 and not waiting.is_empty():
		label.text = waiting[0]
		waiting.remove_at(0)
		left = UD.BANNER_TIME
	visible = left > 0.0
