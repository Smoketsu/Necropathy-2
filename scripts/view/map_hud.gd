## MapHud: the HUD's map part (GDD §8, §10): a marker over the Boss Gate (soul-teal over the open portal once the stage's boss is dead) with its
## distance (pinned to the screen edge when the gate is off screen or behind the
## camera), the relics held as a row of icons with their copy counts under the gold
## line, and a short reward line under the clock (a new relic, or a weapon evolved by
## a coffin, an altar or an Evolve card, whichever came last). While a weapon is Ready, a gold marker
## over the nearest Evolution Altar that can be used; while an altar's challenge runs, the marker stays
## on it and a countdown shows under the clock (crimson with the seconds left to get back inside when the
## necromancer is out of the ring), then a won / failed banner (GDD §15.0 "Evolutions: Ready and
## Mastered"). It only reads the Sim (and the view's camera, to place the markers).
class_name MapHud
extends Control

const U := preload("res://scripts/data/ui_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")
const PD := preload("res://scripts/data/poi_data.gd")

## The Boss Gate (or portal) marker.
var gate_label: Label
## The Evolution Altar marker.
var altar_label: Label
## The altar challenge's countdown, or its won / failed banner.
var altar_banner: Label
## The relic row (rebuilt when the relics change; wraps onto more rows at RELIC_ROW_WIDTH, clear of the compass strip).
var relic_row: HFlowContainer
## The "new relic" line.
var toast_label: Label
## Relics.total when the row was last built (-1 = never).
var relics_seen: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_label = _label(U.SIZE_SMALL, U.CRIMSON)
	altar_label = _label(U.SIZE_SMALL, U.GOLD)
	altar_banner = _label(U.SIZE_HEADER, U.GOLD)
	altar_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	altar_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	altar_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	altar_banner.offset_top = U.ALTAR_BANNER_TOP
	relic_row = HFlowContainer.new()
	relic_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	relic_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	relic_row.offset_right = -U.MARGIN
	relic_row.offset_left = -U.MARGIN - U.RELIC_ROW_WIDTH
	relic_row.offset_top = U.XP_BAR_HEIGHT + 72  # under the curse counter
	relic_row.alignment = FlowContainer.ALIGNMENT_END
	relic_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(relic_row)
	toast_label = _label(U.SIZE_BODY, U.GOLD)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.offset_top = U.TOAST_TOP


## Refreshes the marker, the relic row and the toast from the sim.
func update(sim: Sim) -> void:
	_gate(sim)
	_altar(sim)
	if sim.relics.total != relics_seen:
		relics_seen = sim.relics.total
		_build_row(sim)
	var r: Relics = sim.relics
	var evo: String = sim.arsenal.last_evolved
	var evo_t: float = float(sim.arsenal.evolved_at.get(evo, -1e9))
	if evo != "" and evo_t >= r.last_t and sim.t - evo_t < U.RELIC_TOAST_TIME:
		var w: Weapon = sim.arsenal.weapon(evo)
		toast_label.text = "Evolved: %s  (%s)" % [w.row["name"], w.row.get("desc", "")]
	elif r.last >= 0 and sim.t - r.last_t < U.RELIC_TOAST_TIME:
		var row: Dictionary = RD.ROWS[r.last]
		toast_label.text = "Relic: %s  (%s)" % [row["name"], row["desc"]]
	else:
		toast_label.text = ""


func _gate(sim: Sim) -> void:
	var gate: BossGate = null
	for o: MapObject in sim.objects:
		if o is BossGate:
			gate = o
	var cam: Camera3D = get_viewport().get_camera_3d()
	var target: MapObject = sim.portal if sim.portal != null else gate  # an open portal takes the marker
	if target == null or cam == null or (target == gate and gate.opened_at >= 0.0):
		gate_label.visible = false
		return
	gate_label.visible = true
	var p: Vector3 = target.pos + Vector3(0.0, U.GATE_MARKER_HEIGHT, 0.0)
	var d: float = Vector2(p.x - sim.motor.pos.x, p.z - sim.motor.pos.z).length()
	gate_label.text = ("PORTAL  %d m" if target == sim.portal else "BOSS GATE  %d m") % int(d)
	gate_label.add_theme_color_override("font_color", U.SOUL if target == sim.portal else U.CRIMSON)
	_pin(gate_label, cam, p)


## The altar marker (the running challenge's altar, else the nearest usable one while a weapon is Ready),
## and the countdown or the latest result's banner.
func _altar(sim: Sim) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var target: EvoAltar = null
	var latest: EvoAltar = null
	var best: float = INF
	for o: MapObject in sim.objects:
		if not (o is EvoAltar):
			continue
		var a := o as EvoAltar
		if latest == null or a.result_at > latest.result_at:
			latest = a
		var d: float = a.distance_to_player(sim)
		if a.active:
			target = a
			best = -1.0
		elif best >= 0.0 and d < best and a.can_start(sim):
			best = d
			target = a
	altar_label.visible = target != null and cam != null
	if altar_label.visible:
		var p: Vector3 = target.pos + Vector3(0.0, U.ALTAR_MARKER_HEIGHT, 0.0)
		altar_label.text = "ALTAR  %d m" % int(target.distance_to_player(sim))
		_pin(altar_label, cam, p)
	if target != null and target.active:
		var out: bool = target.outside > 0.0
		altar_banner.text = ("BACK TO THE ALTAR  %.1f s" % (PD.ALTAR_LEAVE_GRACE - target.outside)) if out \
				else "EVOLUTION ALTAR  hold the ring  %d" % ceili(target.time_left(sim))
		altar_banner.add_theme_color_override("font_color", U.CRIMSON if out else U.GOLD)
	elif latest != null and latest.result != 0 and sim.t - latest.result_at < U.ALTAR_BANNER_TIME:
		altar_banner.text = "THE ALTAR ANSWERS" if latest.result > 0 else "THE ALTAR GOES COLD"
		altar_banner.add_theme_color_override("font_color", U.GOLD if latest.result > 0 else U.CRIMSON)
	else:
		altar_banner.text = ""


## Places marker l over world point p, pinned inside the screen (mirrored to the bottom edge when behind the camera).
func _pin(l: Label, cam: Camera3D, p: Vector3) -> void:
	var size: Vector2 = get_viewport_rect().size
	var s: Vector2 = cam.unproject_position(p)
	if cam.is_position_behind(p):
		s = Vector2(size.x - s.x, size.y)  # behind: mirror it and pin it to the bottom edge
	var inset := Vector2(U.GATE_MARKER_INSET, U.GATE_MARKER_INSET)
	s = s.clamp(Vector2(inset.x, U.GATE_MARKER_TOP), size - inset)
	if s.x < 310 or s.x > size.x - 280:
		s.y = minf(s.y, size.y - 160)
	l.position = s - l.size * 0.5


func _build_row(sim: Sim) -> void:
	for c: Node in relic_row.get_children():
		c.queue_free()
	for i in RD.ROWS.size():
		var n: int = sim.relics.counts[i]
		if n == 0:
			continue
		var icon := TextureRect.new()
		icon.texture = load(RD.ROWS[i]["icon"])
		icon.custom_minimum_size = Vector2(U.RELIC_ICON_SIZE, U.RELIC_ICON_SIZE)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relic_row.add_child(icon)
		if n > 1:
			var l := Label.new()
			l.text = "x%d" % n
			l.add_theme_font_size_override("font_size", U.SIZE_SMALL)
			l.add_theme_color_override("font_outline_color", Color.BLACK)
			l.add_theme_constant_override("outline_size", 5)
			l.position = Vector2(U.RELIC_ICON_SIZE - 14, U.RELIC_ICON_SIZE - 18)
			icon.add_child(l)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l
