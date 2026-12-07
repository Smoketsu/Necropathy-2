## CodexMenu: the Codex (GDD §9 "Codex: fills in as runs meet things"; §15.0 "Meta: Soul Ash,
## quests, the Ossuary, characters, the Codex"), from the title: a tab per Codex.sections() section
## (Weapons, Evolutions, Tomes, Relics, Enemies, Bosses, Places), each entry its icon or sprite, name,
## line and count (runs held, times found, kills); an entry not yet met is a dark silhouette named
## "???", and an evolution not yet obtained shows nothing of its name or recipe. Built from the data
## tables, so new content appears by itself. View only: reads the save.
class_name CodexMenu
extends MetaScreen

## The section tabs.
var tabs: TabContainer


func _build() -> void:
	var c: Array[int] = Codex.completion(save.codex)
	heading.text = "Codex  %d / %d" % [c[0], c[1]]
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(tabs)
	for sec: Array in Codex.sections():
		var sc := ScrollContainer.new()
		sc.name = sec[0]
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tabs.add_child(sc)
		var grid := GridContainer.new()
		grid.columns = U.CODEX_COLUMNS
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 24)
		grid.add_theme_constant_override("v_separation", 8)
		sc.add_child(grid)
		for e: Dictionary in sec[1]:
			_entry(grid, e)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_ALL
	tabs.get_tab_bar().call_deferred("grab_focus")


func _entry(parent: Control, e: Dictionary) -> void:
	var n: int = int(save.codex.get(e["key"], 0))
	var met: bool = n > 0
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	MetaScreen.icon(h, e["icon"], U.META_ICON, not met)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	MetaScreen.text(v, String(e["name"]) if met else "???", U.SIZE_BODY, Color.WHITE if met else U.MUTED)
	var line: String
	if met:
		line = "%s%s%s %s" % [e["desc"], "  ·  " if String(e["desc"]) != "" else "", MetaScreen.thousands(n), e["unit"]]
	else:
		line = "Undiscovered" if e.get("secret", false) else "Not met yet"
	var d: Label = MetaScreen.text(v, line, U.SIZE_SMALL, U.MUTED)
	d.custom_minimum_size = Vector2(U.META_NAME_WIDTH * 1.4, 0)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
