## SpeedStreaks: wind lines at the screen edges that show speed (view only). Each
## streak runs outward from the vanishing point of the necromancer's motion on a
## fixed angle, its pass rate and length growing with strength (0..1). Drawn as
## additive lines in one draw call; no shader reads the screen (N1's phone crash).
class_name SpeedStreaks
extends Node2D

const V := preload("res://scripts/data/view_data.gd")

## Effect strength, 0..1 (0 draws nothing). Set by the view every frame.
var strength: float = 0.0
## Screen point the streaks fly out from, px.
var focus: Vector2 = Vector2.ZERO
## Phase of each streak's current pass, 0..1 (advanced on real frame time; view only).
var phase: PackedFloat32Array = PackedFloat32Array()
## Fixed angle of each streak around the focus, rad.
var angle: PackedFloat32Array = PackedFloat32Array()
## Pass-rate multiplier of each streak, x (0.6..1.4).
var rate: PackedFloat32Array = PackedFloat32Array()
## Line end points, reused each frame (2 per streak).
var points: PackedVector2Array = PackedVector2Array()
## Line colours, reused each frame (1 per streak).
var colors: PackedColorArray = PackedColorArray()


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	for i in V.STREAK_COUNT:
		angle.append(TAU * (float(i) + Clutter.hash01(i, 7, 3)) / float(V.STREAK_COUNT))
		rate.append(0.6 + 0.8 * Clutter.hash01(i, 7, 4))
		phase.append(Clutter.hash01(i, 7, 5))
	points.resize(V.STREAK_COUNT * 2)
	colors.resize(V.STREAK_COUNT)


## Advances the streaks by delta seconds (frame time).
func advance(delta: float) -> void:
	for i in V.STREAK_COUNT:
		phase[i] = fmod(phase[i] + delta * V.STREAK_RATE * rate[i] * (0.4 + strength), 1.0)
	queue_redraw()


func _draw() -> void:
	if strength <= 0.01:
		return
	var half_diag: float = get_viewport_rect().size.length() * 0.5
	for i in V.STREAK_COUNT:
		var u: float = phase[i]
		var dir := Vector2(cos(angle[i]), sin(angle[i]))
		var r: float = lerpf(V.STREAK_INNER, V.STREAK_OUTER, u) * half_diag
		var length: float = V.STREAK_LENGTH * half_diag * strength * (0.5 + u)
		points[i * 2] = focus + dir * r
		points[i * 2 + 1] = focus + dir * (r + length)
		var c: Color = V.STREAK_COLOR
		c.a *= strength * sin(PI * u)  # fades in and out over its pass
		colors[i] = c
	draw_multiline_colors(points, colors, V.STREAK_WIDTH)
