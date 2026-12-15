## Check the full upgrade pool, including long evolution names and narrow shop slots.
extends SceneTree

## Card under test, its description and intended width in pixels.
var samples: Array[Array] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var panel := CardScreen.new()
	panel.theme = preload("res://scripts/view/grimoire.gd").theme()
	root.add_child(panel)
	panel.show()
	var sim := Sim.new(4)
	for row: Dictionary in WeaponData.ROWS:
		if sim.arsenal.weapon(row.id) == null:
			sim.arsenal.add_weapon(row.id)
		for kind: String in ["weapon_new", "weapon_up"]:
			var c := {"id": row.id, "type": kind, "mult": 1.0, "rarity": 0}
			LevelUps._describe(sim, c)
			_measure(panel, c, UiData.CARD_SIZE.x)
		_measure(panel, LevelUps.evolve_card(sim, row.id, "card"), UiData.CARD_SIZE.x)
	for i in 8:
		var ferry := Ferryman.new(Vector3.ZERO)
		ferry._roll(sim)
		for c: Dictionary in ferry.cards(sim):
			_measure(panel, c, (1280.0 - UiData.CARD_ROW_INSET - 80) / 5)
	for i in 4:
		await process_frame
	var failures: int = 0
	for test: Array in samples:
		var card: Button = test[0]
		var stack: VBoxContainer = card.get_child(0)
		if stack.size.x * stack.scale.x > card.size.x - 16 or stack.size.y * stack.scale.y > card.size.y - 16:
			failures += 1
			print(test[1], " ", stack.size, " in ", card.size)
	print("cards: %d checked, %d failures" % [samples.size(), failures])
	quit(int(failures > 0))


func _measure(panel: CardScreen, c: Dictionary, width: float) -> void:
	var b: Button = panel._card(c, 0)
	b.custom_minimum_size.x = width
	b.size = b.custom_minimum_size
	panel.add_child(b)
	samples.append([b, c.name])
