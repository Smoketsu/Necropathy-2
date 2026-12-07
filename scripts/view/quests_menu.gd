## QuestsMenu: the quest list (GDD §9 "Quests"; §15.0 "Meta: Soul Ash, quests, the Ossuary,
## characters, the Codex"), from the title: every quest of Quests.all() (the unlock rows first, so a
## weapon lock added later shows here by itself) with its name, condition, a progress bar (the best
## single run, or the lifetime total for a "life" quest) and its reward; done ones in gold. Filter
## buttons All / Open / Done. View only: reads the save.
class_name QuestsMenu
extends MetaScreen

## Filter shown: 0 all, 1 open, 2 done.
var filter: int = 1
## The rows' column.
var list: VBoxContainer
## The filter buttons, in filter order.
var filter_buttons: Array[Button] = []


func _build() -> void:
	var done: int = 0
	for q: Dictionary in Quests.all():
		done += 1 if save.earned.has(q["id"]) else 0
	heading.text = "Quests  %d / %d" % [done, Quests.all().size()]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	body.add_child(h)
	var group := ButtonGroup.new()
	for i in 3:
		var b := Button.new()
		b.text = ["All", "Open", "Done"][i]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == filter
		var k: int = i
		b.pressed.connect(func() -> void:
			filter = k
			_refresh())
		h.add_child(b)
		filter_buttons.append(b)
	list = MetaScreen.scroll(body)
	_refresh()
	filter_buttons[filter].call_deferred("grab_focus")


## Rebuilds the list for the current filter.
func _refresh() -> void:
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	for q: Dictionary in Quests.all():
		var done: bool = save.earned.has(q["id"])
		if (filter == 1 and done) or (filter == 2 and not done):
			continue
		_row(q, done)


func _row(q: Dictionary, done: bool) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	list.add_child(h)
	var col: Color = U.GOLD if done else Color.WHITE
	var n: Label = MetaScreen.text(h, ("Done  " if done else "") + String(q["name"]), U.SIZE_BODY, col)
	n.custom_minimum_size = Vector2(U.META_NAME_WIDTH * 0.9, 0)
	n.clip_text = true
	var cond: Label = MetaScreen.text(h, String(q["text"]) + ("  (all runs)" if Quests.is_life(q) else ""), U.SIZE_SMALL, U.MUTED)
	cond.custom_minimum_size = Vector2(U.META_NAME_WIDTH, 0)
	cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var value: int = int(q["value"])
	var got: int = value if done else Quests.progress(q, {}, save.best, save.totals)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(U.QUEST_BAR_WIDTH, 22)
	bar.max_value = value
	bar.value = got
	bar.show_percentage = false
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	MetaScreen.text(h, "%s / %s" % [MetaScreen.thousands(got), MetaScreen.thousands(value)], U.SIZE_SMALL, col).custom_minimum_size = Vector2(110, 0)
	MetaScreen.text(h, Quests.reward_text(q), U.SIZE_SMALL, U.SOUL if not done else U.MUTED)
