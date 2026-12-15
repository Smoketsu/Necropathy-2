## Shared menu styles. Keep focus independent of hover for keyboard and controller navigation.
extends RefCounted

## HUD and menu palette.
const U := preload("res://scripts/data/ui_data.gd")


static func panel(ink: Color = U.INK, line: Color = U.EDGE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = ink
	sb.border_color = line
	sb.set_border_width_all(1)
	sb.border_width_left = 3
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = load(U.FONT)
	t.default_font_size = U.SIZE_BODY
	var normal := panel(Color("241d38"))
	var focus := panel(Color.TRANSPARENT, U.GOLD)
	focus.set_border_width_all(2)
	focus.expand_margin_left = 2
	focus.expand_margin_right = 2
	focus.expand_margin_top = 2
	focus.expand_margin_bottom = 2
	var hover := panel(Color("3a3054"), U.SOUL)
	var on := panel(Color("483258"), U.GOLD)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", on)
	t.set_stylebox("hover_pressed", "Button", on)
	t.set_stylebox("disabled", "Button", panel(Color("1b1729"), Color("423953")))
	t.set_color("font_color", "Button", U.PAPER)
	t.set_color("font_pressed_color", "Button", U.GOLD)
	t.set_color("font_disabled_color", "Button", Color("aca3bb"))
	t.set_stylebox("normal", "LineEdit", panel())
	t.set_stylebox("focus", "LineEdit", focus)
	for kind: String in ["TabBar", "TabContainer"]:
		t.set_stylebox("tab_selected", kind, on)
		t.set_stylebox("tab_unselected", kind, normal)
		t.set_stylebox("tab_hovered", kind, hover)
	t.set_stylebox("panel", "TabContainer", panel())
	return t
