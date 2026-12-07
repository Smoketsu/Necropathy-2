## OssuaryMenu: the shop (GDD §9 "The Ossuary"; §15.0 "Meta: Soul Ash, quests, the Ossuary,
## characters, the Codex"), from the title: Soul Ash held at the top, one row per MetaData.UPGRADES row
## (icon of Soul Ash, name, gain per level, level pips "Lv 2 / 5", and a Buy button with the next
## price, teal when affordable), then Refund all (asks first, then every Soul Ash spent comes back).
## Buying and refunding go through Ossuary and save at once. Built from the data table. View only.
class_name OssuaryMenu
extends MetaScreen

const MD := preload("res://scripts/data/meta_data.gd")

## The Soul Ash line at the top.
var ash_label: Label
## The rows' column (rebuilt after every purchase).
var list: VBoxContainer


func _build() -> void:
	heading.text = "Ossuary"
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	body.add_child(top)
	MetaScreen.icon(top, U.SOUL_ASH_ICON, 32.0, false)
	ash_label = MetaScreen.text(top, "", U.SIZE_BODY, U.SOUL)
	MetaScreen.text(body, "Flat upgrades apply at the start of every run; charges are per run, used on the level-up cards.", U.SIZE_SMALL, U.MUTED)
	list = MetaScreen.scroll(body)
	var confirm := ConfirmationDialog.new()
	confirm.dialog_text = "Refund every upgrade and charge? All Soul Ash spent comes back."
	confirm.ok_button_text = "Refund"
	confirm.confirmed.connect(func() -> void:
		Ossuary.refund_all(save)
		save.save()
		_refresh())
	add_child(confirm)
	var refund := Button.new()
	refund.text = "Refund all"
	refund.add_theme_font_size_override("font_size", U.SIZE_BODY)
	refund.pressed.connect(func() -> void: confirm.popup_centered())
	body.add_child(refund)
	_refresh()


## Rebuilds the rows and the Soul Ash line from the save (keeps focus on the row bought).
func _refresh(focus_id: String = "") -> void:
	ash_label.text = "%s Soul Ash  (spent %s)" % [MetaScreen.thousands(save.ash), MetaScreen.thousands(Ossuary.spent(save.upgrades))]
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var first: Button = null
	for u: Dictionary in MD.UPGRADES:
		var b: Button = _row(u)
		if first == null or u["id"] == focus_id:
			first = b
	first.call_deferred("grab_focus")


func _row(u: Dictionary) -> Button:
	var id: String = u["id"]
	var lv: int = int(save.upgrades.get(id, 0))
	var top: bool = lv >= int(u["max"])
	var cost: int = Ossuary.price(u, lv)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	list.add_child(h)
	var name_l: Label = MetaScreen.text(h, u["name"], U.SIZE_BODY, U.GOLD if top else Color.WHITE)
	name_l.custom_minimum_size = Vector2(U.META_NAME_WIDTH * 0.8, 0)
	var gain: Label = MetaScreen.text(h, u["text"], U.SIZE_SMALL, U.MUTED)
	gain.custom_minimum_size = Vector2(U.META_NAME_WIDTH * 1.3, 0)
	gain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MetaScreen.text(h, "Lv %d / %d" % [lv, int(u["max"])], U.SIZE_BODY, U.GOLD if top else U.SOUL if lv > 0 else U.MUTED).custom_minimum_size = Vector2(110, 0)
	var b := Button.new()
	b.custom_minimum_size = Vector2(170, 0)
	b.text = "Maxed" if top else "Buy  %s" % MetaScreen.thousands(cost)
	b.disabled = top or save.ash < cost
	b.add_theme_color_override("font_color", U.SOUL)
	b.pressed.connect(func() -> void:
		if Ossuary.buy(save, id):
			save.save()
			_refresh(id))
	h.add_child(b)
	return b
