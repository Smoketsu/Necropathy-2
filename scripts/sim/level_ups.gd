## LevelUps: the card screen's simulation side (GDD §5). Each level-up owes one offer
## of CARDS_PER_LEVEL cards drawn with the run's seeded RNG from: a new weapon (if a
## weapon slot is free), a new tome (if a tome slot is free), and +1 level of each
## weapon or tome held below its top level (weapons 50, tomes 99; a tome whose stat sits at its
## StatData.CAP is not offered); the gold and heal cards fill an offer
## that runs short. The paired tome of a weapon at PAIR_TOME_FROM_LEVEL or higher (and, with
## PAIR_BOOSTS_WEAPON, that weapon's own +1) is drawn as if it were PAIR_TOME_COPIES cards (GDD §15.0
## "Evolutions within reach") until that weapon has evolved or is Mastered. A Mastered weapon
## (Arsenal.mastered_evolutions()) puts one gold Evolve card on every offer until it is taken (the
## first in slot order; at most one per offer; GDD §15.0 "Evolutions: Ready and Mastered"). A new tome and
## every +1 card roll a rarity (RARITY_ODDS, shifted by Luck) that multiplies the gain
## (RARITY_MULT); a new weapon has none. Offers
## queue: Sim pauses while `cards` is not empty and opens the next owed offer after
## each pick. Other systems (a Soul Font) can queue their own cards with queue();
## a card of type "stat" adds its stat gain through RunStats.
##
## A card is a Dictionary: type ("weapon_new", "weapon_up", "tome_new", "tome_up", "evolve",
## "gold", "heal", "stat", and the Ferryman's "buy" / "leave", handed to Ferryman.pick()), id, rarity (0..3), mult (× gain), and for the view
## name, tag (a short line such as "New" or "Lv 3"), desc, icon, synergy (a weapon's army synergy line, "" = none) and hint (a small line: the
## evolution progress of a weapon or its paired tome; "" = none). A "stat" card
## also carries stat (StatData.Stat), flat and pct; an "evolve" card (id = the weapon) carries `by`
## (what evolved it: "card", or "altar" for an altar's choice), and evolves it through Arsenal.evolve().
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
## Cards shown on rolled level-up offers this run, by type: new weapon, weapon +1, new tome, tome +1, gold / heal, evolve.
var offered: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
## Reroll / Banish / Skip charges left this run (GDD §5; from the Ossuary through the loadout, 0 by default).
var charges: Dictionary = {"reroll": 0, "banish": 0, "skip": 0}
## Charges used this run, by kind.
var charges_used: Dictionary = {"reroll": 0, "banish": 0, "skip": 0}
## Item ids banished this run, as keys: never offered as a new weapon or tome again.
var banished: Dictionary = {}
## True while the offer on screen is a rolled level-up offer (the only kind a charge acts on).
var rolled: bool = false
## Cards picked per rarity this run (common, rare, epic, legendary; new weapons and fallbacks count as common).
var picked_rarity: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])


## Queues an offer of ready-made cards (e.g. a Soul Font's boosts).
func queue(offer: Array[Dictionary]) -> void:
	queued.append(offer)


## Opens the next offer if none is on screen and one is owed or queued.
func next(sim: Sim) -> void:
	if not cards.is_empty():
		return
	rolled = false
	if not queued.is_empty():
		cards.assign(queued.pop_front())
	elif pending > 0:
		pending -= 1
		cards = _roll(sim)
		rolled = true
	else:
		return
	offers += 1


## Applies card i of the offer on screen and closes it.
func pick(sim: Sim, i: int) -> void:
	var c: Dictionary = cards[clampi(i, 0, cards.size() - 1)]
	if String(c["type"]) in ["buy", "leave"]:  # the Ferryman's shop: he sells, reopens or departs
		cards.clear()
		for o: MapObject in sim.objects:
			if o is Ferryman and o.alive:
				(o as Ferryman).pick(sim, c)
				break
		return
	var mult: float = c["mult"]
	match String(c["type"]):
		"weapon_new":
			sim.arsenal.add_weapon(c["id"])
		"weapon_up":
			sim.arsenal.weapon(c["id"]).level_up(mult)
		"tome_new", "tome_up":
			sim.arsenal.add_tome(c["id"], mult, sim.stats)
		"evolve":
			sim.arsenal.evolve(c["id"], sim.t, String(c.get("by", "card")))
		"gold":
			sim.gold += R.FALLBACK_GOLD
		"heal":
			sim.heal(R.FALLBACK_HEAL)
		"stat":
			sim.stats.add(int(c["stat"]), float(c["flat"]) * mult, float(c["pct"]) * mult)
	picked_rarity[int(c["rarity"])] += 1
	cards.clear()


## Uses a charge on the offer on screen: `kind` 0 Reroll (a fresh offer, drawn with the run's RNG),
## 1 Banish card i (a new weapon or tome: never offered again this run, then a fresh offer for free),
## 2 Skip (the offer closes, nothing taken). Only on a rolled level-up offer with a charge left;
## returns true if it acted. The bot never calls it, so its runs are unchanged.
func use_charge(sim: Sim, kind: int, i: int = 0) -> bool:
	var key: String = ["reroll", "banish", "skip"][clampi(kind, 0, 2)]
	if not rolled or cards.is_empty() or int(charges.get(key, 0)) <= 0:
		return false
	if key == "banish":
		var c: Dictionary = cards[clampi(i, 0, cards.size() - 1)]
		if not can_banish(c):
			return false
		banished[c["id"]] = true
	charges[key] = int(charges[key]) - 1
	charges_used[key] = int(charges_used[key]) + 1
	if key == "skip":
		cards.clear()
		rolled = false
	else:
		cards = _roll(sim)
		offers += 1  # a new offer on screen (the card screen rebuilds)
	return true


## True if card c may be banished (a new weapon or a new tome).
static func can_banish(c: Dictionary) -> bool:
	return String(c["type"]) in ["weapon_new", "tome_new"]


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
		if weapon_free and ars.weapon(row["id"]) == null and Unlocks.offerable(sim.blocked, row["id"]) and not banished.has(row["id"]):
			if forced_weapons.has(row["id"]):
				forced.append({"type": "weapon_new", "id": row["id"]})
			elif forced_weapons.is_empty():
				pool.append({"type": "weapon_new", "id": row["id"]})
	for w: Weapon in ars.weapons:
		if w.level < R.WEAPON_MAX_LEVEL:
			pool.append({"type": "weapon_up", "id": w.id})
	for row: Dictionary in T.ROWS:
		if tome_free and ars.tome_level(row["id"]) == 0 and Unlocks.offerable(sim.blocked, row["id"]) and not banished.has(row["id"]):
			if forced_tomes.has(row["id"]):
				forced.append({"type": "tome_new", "id": row["id"]})
			elif forced_tomes.is_empty():
				pool.append({"type": "tome_new", "id": row["id"]})
	for id: String in ars.tomes:
		var stat: int = int(Arsenal.tome_row(id)["stat"])
		if ars.tome_level(id) < Arsenal.tome_max(id) and sim.stats.value(stat) < S.CAP[stat]:
			pool.append({"type": "tome_up", "id": id})
	var mastered: Array[String] = ars.mastered_evolutions()
	if not mastered.is_empty():
		forced.push_front({"type": "evolve", "id": mastered[0], "by": "card"})  # one per offer, ahead of the rest
	for w: Weapon in ars.weapons:  # extra copies of a ripe pairing's cards (none when PAIR_TOME_COPIES is 1)
		if w.level < R.PAIR_TOME_FROM_LEVEL or w.evolved or mastered.has(w.id):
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
		offered[["weapon_new", "weapon_up", "tome_new", "tome_up", "gold", "evolve"].find("gold" if t == "heal" else t)] += 1
		c["rarity"] = roll_rarity(sim) if t in ["weapon_up", "tome_new", "tome_up"] else 0
		c["mult"] = R.RARITY_MULT[int(c["rarity"])]
		_describe(sim, c)
	return out


## Fills a card's view text (name, tag, desc, icon, hint).
static func _describe(sim: Sim, c: Dictionary) -> void:
	var mult: float = c["mult"]
	c["hint"] = ""
	c["synergy"] = Synergies.card_hint(sim.arsenal, c["id"]) if String(c["type"]).begins_with("weapon") else ""  # GDD §6: hinted on cards
	match String(c["type"]):
		"weapon_new":
			var row: Dictionary = Arsenal.weapon_row(c["id"])
			c.merge({"name": row["name"], "tag": "New weapon", "desc": row["desc"], "icon": row["icon"]})
		"weapon_up":
			var w: Weapon = sim.arsenal.weapon(c["id"])
			var gains: Dictionary = w.next_gains(mult)
			var parts := PackedStringArray()
			for k: String in gains:
				var v: float = float(gains[k])
				var label: Array = W.LABELS.get(k, [k, ""])
				parts.append("%s%s%s %s" % ["+" if v >= 0.0 else "", _num(v), label[1], label[0]])
			c.merge({"name": w.row["name"], "tag": "Lv %d" % (w.level + 1), "desc": ", ".join(parts), "icon": w.row["icon"],
					"hint": evolve_hint(sim, w)}, true)
		"tome_new", "tome_up":
			var row2: Dictionary = Arsenal.tome_row(c["id"])
			var lv: int = sim.arsenal.tome_level(c["id"]) + 1
			var stat_name: String = S.NAMES[int(row2["stat"])]
			var g: Array[float] = Arsenal.tome_gain(c["id"], lv)
			var desc: String
			if float(row2["pct"]) != 0.0:
				desc = "+%s%% %s" % [_num(g[1] * mult * 100.0), stat_name]
			else:
				desc = "+%s %s" % [_num(g[0] * mult), stat_name]
			var hint: String = ""
			for w2: Weapon in sim.arsenal.weapons:  # the first held weapon this tome evolves
				if w2.row.get("tome", "") == c["id"] and not w2.evolved:
					hint = evolve_hint(sim, w2)
					break
			c.merge({"name": row2["name"], "tag": "New tome" if lv == 1 else "Lv %d" % lv, "desc": desc, "icon": row2["icon"], "hint": hint}, true)
		"evolve":
			var w3: Weapon = sim.arsenal.weapon(c["id"])
			var evo: Dictionary = Arsenal.evolution_row(c["id"])
			c.merge({"name": evo["name"], "tag": "Evolve %s" % w3.row["name"], "desc": evo["desc"], "icon": evo["icon"]})
		"gold":
			c.merge({"name": "Grave Tithe", "tag": "", "desc": "+%d gold" % R.FALLBACK_GOLD, "icon": ""})
		"heal":
			c.merge({"name": "Dark Mending", "tag": "", "desc": "Heal %d HP" % int(R.FALLBACK_HEAL), "icon": ""})


## A ready-made, described Evolve card for held weapon `id` (an altar's choice of its Ready weapons);
## `by` is what the evolution is recorded as.
static func evolve_card(sim: Sim, id: String, by: String) -> Dictionary:
	var c: Dictionary = {"type": "evolve", "id": id, "by": by, "rarity": 0, "mult": 1.0}
	_describe(sim, c)
	return c


## The evolution progress line of weapon w for its cards ("" once evolved or with no evolution). Names
## the paired tome and the levels, never the evolved form (GDD §6: recipes are discovered, never hinted
## by name; the progress is shown because there are now two thresholds and three routes).
static func evolve_hint(sim: Sim, w: Weapon) -> String:
	var tome_id: String = w.row.get("tome", "")
	if w.evolved or Arsenal.evolution_row(w.id).is_empty() or tome_id == "":
		return ""
	var tname: String = Arsenal.tome_row(tome_id)["name"]
	var tl: int = sim.arsenal.tome_level(tome_id)
	if w.level < R.EVO_READY_WEAPON or tl < R.EVO_READY_TOME:
		return "Evolution: Lv %d/%d + %s %d/%d, then an altar or a coffin" % [w.level, R.EVO_READY_WEAPON, tname, tl, R.EVO_READY_TOME]
	return "Ready: an altar or a coffin evolves it. Evolve card at Lv %d/%d + %s %d/%d" % [w.level, R.EVO_MASTERED_WEAPON, tname, tl,
			Arsenal.tome_needed(tome_id, R.EVO_MASTERED_TOME)]


## A number for card text: whole numbers without decimals, others with up to two.
static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else String.num(v, 2)
