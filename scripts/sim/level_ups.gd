## LevelUps: the card screen's simulation side (GDD §5). Each level-up owes one offer
## of CARDS_PER_LEVEL cards drawn with the run's seeded RNG from: a new weapon (if a
## weapon slot is free), a new tome (if a tome slot is free), and +1 level of each
## weapon or tome held below its top level; the gold and heal cards fill an offer
## that runs short. The paired tome of a weapon at PAIR_TOME_FROM_LEVEL or higher (and, with
## PAIR_BOOSTS_WEAPON, that weapon's own +1) is drawn as if it were PAIR_TOME_COPIES cards (GDD §15.0 "Evolutions within reach"). A new tome and
## every +1 card roll a rarity (RARITY_ODDS, shifted by Luck) that multiplies the gain
## (RARITY_MULT); a new weapon has none. Offers
## queue: Sim pauses while `cards` is not empty and opens the next owed offer after
## each pick. Other systems (a Soul Font) can queue their own cards with queue();
## a card of type "stat" adds its stat gain through RunStats.
##
## A card is a Dictionary: type ("weapon_new", "weapon_up", "tome_new", "tome_up",
## "gold", "heal", "stat"), id, rarity (0..3), mult (× gain), and for the view
## name, tag (a short line such as "New" or "Lv 3"), desc and icon. A "stat" card
## also carries stat (StatData.Stat), flat and pct.
class_name LevelUps
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")
const T := preload("res://scripts/data/tome_data.gd")
const S := preload("res://scripts/data/stat_data.gd")

## Level-ups whose offer has not been shown yet.
var pending: int = 0
## Offers queued by other systems (each an Array of cards), shown before owed level-ups.
var queued: Array = []
## The offer on screen (empty = none; the simulation is paused while it is not).
var cards: Array[Dictionary] = []
## Autotest: weapon ids always put on an offer while not held and a slot is free; while it is
## not empty no other new weapon is offered (the offer fills with upgrades, then gold / heal).
var forced_weapons: PackedStringArray = PackedStringArray()
## Autotest: tome ids always put on an offer while not held and a slot is free; while it is not
## empty no other new tome is offered.
var forced_tomes: PackedStringArray = PackedStringArray()
## Offers shown this run.
var offers: int = 0
## Cards shown on rolled level-up offers this run, by type: new weapon, weapon +1, new tome, tome +1, gold / heal.
var offered: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
## Cards picked per rarity this run (common, rare, epic, legendary; new weapons and fallbacks count as common).
var picked_rarity: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])


## Queues an offer of ready-made cards (e.g. a Soul Font's boosts).
func queue(offer: Array[Dictionary]) -> void:
	queued.append(offer)


## Opens the next offer if none is on screen and one is owed or queued.
func next(sim: Sim) -> void:
	if not cards.is_empty():
		return
	if not queued.is_empty():
		cards.assign(queued.pop_front())
	elif pending > 0:
		pending -= 1
		cards = _roll(sim)
	else:
		return
	offers += 1


## Applies card i of the offer on screen and closes it.
func pick(sim: Sim, i: int) -> void:
	var c: Dictionary = cards[clampi(i, 0, cards.size() - 1)]
	var mult: float = c["mult"]
	match String(c["type"]):
		"weapon_new":
			sim.arsenal.add_weapon(c["id"])
		"weapon_up":
			sim.arsenal.weapon(c["id"]).level_up(mult)
		"tome_new", "tome_up":
			sim.arsenal.add_tome(c["id"], mult, sim.stats)
		"gold":
			sim.gold += R.FALLBACK_GOLD
		"heal":
			sim.heal(R.FALLBACK_HEAL)
		"stat":
			sim.stats.add(int(c["stat"]), float(c["flat"]) * mult, float(c["pct"]) * mult)
	picked_rarity[int(c["rarity"])] += 1
	cards.clear()


## Draws one rarity with the run's RNG: RARITY_ODDS, every non-common weight × (1 + Luck).
func roll_rarity(sim: Sim) -> int:
	var luck: float = sim.stats.value(S.Stat.LUCK)
	var w := PackedFloat64Array()
	var total: float = 0.0
	for r in R.RARITY_ODDS.size():
		var x: float = R.RARITY_ODDS[r] * (1.0 if r == 0 else 1.0 + R.LUCK_RARITY_SCALE * luck)
		w.append(x)
		total += x
	var roll: float = sim.rng.randf() * total
	for r in w.size():
		roll -= w[r]
		if roll < 0.0:
			return r
	return 0


func _roll(sim: Sim) -> Array[Dictionary]:
	var ars: Arsenal = sim.arsenal
	var forced: Array[Dictionary] = []
	var pool: Array[Dictionary] = []
	var weapon_free: bool = ars.weapons.size() < R.WEAPON_SLOTS
	var tome_free: bool = ars.tomes.size() < R.TOME_SLOTS
	for row: Dictionary in W.ROWS:
		if weapon_free and ars.weapon(row["id"]) == null and Unlocks.offerable(sim.blocked, row["id"]):
			if forced_weapons.has(row["id"]):
				forced.append({"type": "weapon_new", "id": row["id"]})
			elif forced_weapons.is_empty():
				pool.append({"type": "weapon_new", "id": row["id"]})
	for w: Weapon in ars.weapons:
		if w.level < R.WEAPON_MAX_LEVEL:
			pool.append({"type": "weapon_up", "id": w.id})
	for row: Dictionary in T.ROWS:
		if tome_free and ars.tome_level(row["id"]) == 0 and Unlocks.offerable(sim.blocked, row["id"]):
			if forced_tomes.has(row["id"]):
				forced.append({"type": "tome_new", "id": row["id"]})
			elif forced_tomes.is_empty():
				pool.append({"type": "tome_new", "id": row["id"]})
	for id: String in ars.tomes:
		if ars.tome_level(id) < R.TOME_MAX_LEVEL:
			pool.append({"type": "tome_up", "id": id})
	for w: Weapon in ars.weapons:  # extra copies of a ripe pairing's cards (none when PAIR_TOME_COPIES is 1)
		if w.level < R.PAIR_TOME_FROM_LEVEL:
			continue
		for c: Dictionary in pool.duplicate():
			if (c["id"] == w.row.get("tome", "") and String(c["type"]).begins_with("tome")) \
					or (R.PAIR_BOOSTS_WEAPON and c["type"] == "weapon_up" and c["id"] == w.id):
				for n in R.PAIR_TOME_COPIES - 1:
					pool.append(c)
	var out: Array[Dictionary] = []
	for c: Dictionary in forced:
		if out.size() < R.CARDS_PER_LEVEL:
			out.append(c)
	while out.size() < R.CARDS_PER_LEVEL and not pool.is_empty():
		var j: int = sim.rng.randi_range(0, pool.size() - 1)
		var drawn: Dictionary = pool[j]
		out.append(drawn.duplicate())  # its own copy: the card is filled in below
		for m in range(pool.size() - 1, -1, -1):  # every copy of the drawn card leaves the draw
			if pool[m] == drawn:
				pool.remove_at(m)
	for fill: String in ["gold", "heal"]:
		if out.size() < R.CARDS_PER_LEVEL:
			out.append({"type": fill, "id": fill})
	for c: Dictionary in out:
		var t: String = c["type"]
		offered[maxi(0, ["weapon_new", "weapon_up", "tome_new", "tome_up"].find(t)) if t != "gold" and t != "heal" else 4] += 1
		c["rarity"] = roll_rarity(sim) if t in ["weapon_up", "tome_new", "tome_up"] else 0
		c["mult"] = R.RARITY_MULT[int(c["rarity"])]
		_describe(sim, c)
	return out


## Fills a card's view text (name, tag, desc, icon).
func _describe(sim: Sim, c: Dictionary) -> void:
	var mult: float = c["mult"]
	match String(c["type"]):
		"weapon_new":
			var row: Dictionary = Arsenal.weapon_row(c["id"])
			c.merge({"name": row["name"], "tag": "New weapon", "desc": row["desc"], "icon": row["icon"]})
		"weapon_up":
			var w: Weapon = sim.arsenal.weapon(c["id"])
			var gains: Dictionary = (w.row["levels"] as Array)[w.level - 1]
			var parts := PackedStringArray()
			for k: String in gains:
				var g: Variant = gains[k]
				var v: float = float(g) * (1.0 if typeof(g) == TYPE_INT else mult)
				var label: Array = W.LABELS.get(k, [k, ""])
				parts.append("%s%s%s %s" % ["+" if v >= 0.0 else "", _num(v), label[1], label[0]])
			c.merge({"name": w.row["name"], "tag": "Lv %d" % (w.level + 1), "desc": ", ".join(parts), "icon": w.row["icon"]})
		"tome_new", "tome_up":
			var row2: Dictionary = Arsenal.tome_row(c["id"])
			var lv: int = sim.arsenal.tome_level(c["id"]) + 1
			var stat_name: String = S.NAMES[int(row2["stat"])]
			var desc: String
			if float(row2["pct"]) != 0.0:
				desc = "+%s%% %s" % [_num(float(row2["pct"]) * mult * 100.0), stat_name]
			else:
				desc = "+%s %s" % [_num(float(row2["flat"]) * mult), stat_name]
			c.merge({"name": row2["name"], "tag": "New tome" if lv == 1 else "Lv %d" % lv, "desc": desc, "icon": row2["icon"]})
		"gold":
			c.merge({"name": "Grave Tithe", "tag": "", "desc": "+%d gold" % R.FALLBACK_GOLD, "icon": ""})
		"heal":
			c.merge({"name": "Dark Mending", "tag": "", "desc": "Heal %d HP" % int(R.FALLBACK_HEAL), "icon": ""})


## A number for card text: whole numbers without decimals, others with up to two.
static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else String.num(v, 2)
