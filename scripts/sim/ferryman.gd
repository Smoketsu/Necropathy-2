## Ferryman: the merchant (GDD §8 "The Ferryman: sells 3 relics and a heal for gold, once per depth"; §15.0 "World
## content"). PoiGen places FERRY_PER_DEPTH on each stage. Interact opens his shop as a card offer (the sim pauses as on
## a level-up, LevelUps.queue()): FERRY_RELICS relics rolled once, on the first visit, with the sim's RNG (Relics.roll(),
## so Luck and the unlocks apply; re-rolled up to FERRY_DISTINCT_TRIES times to avoid a repeat), a heal of
## FERRY_HEAL_SHARE of max HP, and a Leave card. Prices by rarity (FERRY_RELIC_PRICE, FERRY_HEAL_PRICE), × (1 +
## FERRY_STAGE_STEP per stage after the first). Picking a card he can sell (enough gold, not sold yet) pays and grants
## it, then the shop opens again with what is left; picking one the necromancer cannot afford changes nothing and the
## shop opens again; Leave (or buying everything) ends the visit and he departs: one visit per stage.
class_name Ferryman
extends MapObject

const PD := preload("res://scripts/data/poi_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")

## Row indices of the relics on offer (empty until the first visit).
var offer: PackedInt32Array = PackedInt32Array()
## 1 for each item sold: the relics in `offer` order, then the heal.
var sold: PackedByteArray = PackedByteArray()
## Items bought, count, and gold spent, gold.
var bought: int = 0
## See bought.
var spent: int = 0


func _init(at: Vector3) -> void:
	pos = at
	radius = PD.FERRY_RADIUS
	sprite = PD.FERRY_SPRITE


func interact(sim: Sim) -> void:
	if offer.is_empty():
		_roll(sim)
	sim.level_ups.queue(cards(sim))


## The relics on offer, rolled once with the sim's RNG (a repeat is re-rolled up to FERRY_DISTINCT_TRIES times).
func _roll(sim: Sim) -> void:
	for n in PD.FERRY_RELICS:
		var r: int = sim.relics.roll(sim)
		for t in PD.FERRY_DISTINCT_TRIES:
			if not offer.has(r):
				break
			r = sim.relics.roll(sim)
		offer.append(r)
	sold.resize(PD.FERRY_RELICS + 1)
	sold.fill(0)


## Price multiplier on the current stage, ×.
static func stage_mult(depth: int) -> float:
	return 1.0 + PD.FERRY_STAGE_STEP * float(depth - 1)


## Price of relic row `r` on stage `depth`, gold.
static func relic_price(r: int, depth: int) -> int:
	return int(round(float(PD.FERRY_RELIC_PRICE[int(RD.ROWS[r]["rarity"])]) * stage_mult(depth)))


## Price of the heal on stage `depth`, gold.
static func heal_price(depth: int) -> int:
	return int(round(float(PD.FERRY_HEAL_PRICE) * stage_mult(depth)))


## The shop as cards: every unsold item ("buy", `item` = its place: 0..2 the relics, 3 the heal) and Leave.
func cards(sim: Sim) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in offer.size():
		if sold[n] == 1:
			continue
		var row: Dictionary = RD.ROWS[offer[n]]
		var price: int = relic_price(offer[n], sim.depth)
		out.append({"type": "buy", "id": row["id"], "item": n, "price": price, "rarity": int(row["rarity"]), "mult": 1.0,
				"name": row["name"], "tag": "%d gold" % price, "desc": row["desc"], "icon": row["icon"], "synergy": "",
				"hint": "" if sim.gold >= price else "Not enough gold (%d)" % sim.gold})
	if sold[PD.FERRY_RELICS] == 0:
		var hp_price: int = heal_price(sim.depth)
		out.append({"type": "buy", "id": "ferry_heal", "item": PD.FERRY_RELICS, "price": hp_price, "rarity": 0, "mult": 1.0,
				"name": "Obol of Rest", "tag": "%d gold" % hp_price, "desc": "Heal %d%% of your max HP" % roundi(PD.FERRY_HEAL_SHARE * 100.0),
				"icon": "res://assets/icons/heal.png", "synergy": "", "hint": "" if sim.gold >= hp_price else "Not enough gold (%d)" % sim.gold})
	out.append({"type": "leave", "id": "ferry_leave", "rarity": 0, "mult": 1.0, "name": "Leave", "tag": "", "desc": "He will not wait for you again on this stage",
			"icon": "", "synergy": "", "hint": ""})
	return out


## A shop card was picked (LevelUps.pick()): buys it if it can, then reopens the shop, or departs.
func pick(sim: Sim, c: Dictionary) -> void:
	if String(c["type"]) == "leave":
		depart(sim)
		return
	var n: int = int(c["item"])
	var price: int = int(c["price"])
	if sold[n] == 0 and sim.gold >= price:
		sim.gold -= price
		sold[n] = 1
		bought += 1
		spent += price
		if n < offer.size():
			sim.relics.grant(sim, offer[n])
		else:
			sim.heal(sim.max_hp * PD.FERRY_HEAL_SHARE)
	if sold.count(0) == 0:
		depart(sim)
	else:
		sim.level_ups.queue(cards(sim))


## Ends the visit: he leaves the stage.
func depart(sim: Sim) -> void:
	alive = false
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, pos + Vector3(0.0, 1.0, 0.0), PD.FERRY_PULSE_RADIUS, "ferryman")


func prompt(sim: Sim) -> String:
	return "[E] The Ferryman: relics and rest for gold (you have %d)" % sim.gold
