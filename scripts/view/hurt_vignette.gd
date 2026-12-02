## HurtVignette: a red edge around the screen that pulses when the necromancer is hurt (GDD §10
## crimson = danger; GDD §15.0 "Reactions on the models"). One full-screen TextureRect with a
## radial gradient (clear in the middle, FxData.HURT_VIGNETTE_COLOR at the corners) whose alpha
## follows a short flash each time the sim's damage taken rises (at most every HURT_REPEAT, so
## steady contact damage pulses). A plain texture with alpha: it reads no screen. View only:
## it reads the Sim, never writes it; timing is view time.
class_name HurtVignette
extends TextureRect

const FX := preload("res://scripts/data/fx_data.gd")

## The sim's damage taken when last seen, HP (-1 = not seen yet).
var last_taken: float = -1.0
## View time, s.
var view_t: float = 0.0
## View time of the latest flash, s.
var hurt_at: float = -1e9


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch_mode = TextureRect.STRETCH_SCALE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var g := Gradient.new()
	var edge := Color(FX.HURT_VIGNETTE_COLOR, 1.0)
	g.set_color(0, Color(edge, 0.0))
	g.set_offset(0, FX.HURT_VIGNETTE_INNER)
	g.set_color(1, edge)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 1.0)  # radius = the centre-to-corner distance
	gt.width = 128
	gt.height = 128
	texture = gt
	modulate.a = 0.0


## Flashes on a rise in the sim's damage taken; fades the edge out over HURT_TIME.
func update(sim: Sim) -> void:
	view_t += get_process_delta_time()
	if last_taken >= 0.0 and sim.damage_taken > last_taken and view_t - hurt_at >= FX.HURT_REPEAT:
		hurt_at = view_t
	last_taken = sim.damage_taken
	modulate.a = FX.HURT_VIGNETTE_COLOR.a * clampf(1.0 - (view_t - hurt_at) / FX.HURT_TIME, 0.0, 1.0)
	visible = modulate.a > 0.0
