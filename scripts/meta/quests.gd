## Quests: the quest system (GDD §9 "Quests: about 60 small goals"; §15.0 "Meta: Soul Ash, quests,
## the Ossuary, characters, the Codex"). It generalises the achievement locks: the quest list is
## UnlockData.ROWS (every lock, including weapon rows added later, is a quest whose reward is its
## unlock) followed by QuestData.ROWS (all()). A quest reads one counter of the run (counters(), a
## superset of Unlocks.counters()) in one run ("run" scope) or summed over every run ("life": the
## save's totals plus this run). Pure functions on plain data and a read-only Sim; Main earns,
## rewards and saves (SaveGame), the Quests screen and the results panel show progress().
class_name Quests
extends RefCounted

const UD := preload("res://scripts/data/unlock_data.gd")
const QD := preload("res://scripts/data/quest_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")
const CD := preload("res://scripts/data/character_data.gd")


## Every quest: the lock rows first (in their order), then QuestData's.
static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(UD.ROWS)
	out.append_array(QD.ROWS)
	return out


## The quest row of `id` ({} if none).
static func row(id: String) -> Dictionary:
	for q: Dictionary in all():
		if q["id"] == id:
			return q
	return {}


## True for a lifetime quest.
static func is_life(q: Dictionary) -> bool:
	return String(q.get("scope", "run")) == "life"


## This run's value of every quest counter (QuestData lists them): Unlocks.counters() plus the rest.
static func counters(sim: Sim) -> Dictionary:
	var c: Dictionary = Unlocks.counters(sim)
	var u: Dictionary = sim.used()
	for k: String in u:
		c[k] = u[k]
	c["top_speed"] = int(sim.top_speed)
	c["hop_chain"] = sim.motor.chain_best
	c["grave_steps"] = sim.motor.steps_used
	c["curses"] = sim.curses
	c["skulls"] = sim.curses - sim.pacts * PoiData.PACT_STACKS
	c["pacts"] = sim.pacts
	c["vaults"] = sim.vaults
	c["relics"] = sim.relics.total
	c["gold"] = sim.gold_picked
	c["survive_s"] = int(sim.t)
	c["weapons_held"] = sim.arsenal.weapons.size()
	var wl: int = 0
	var spell: bool = false
	for w: Weapon in sim.arsenal.weapons:
		wl = maxi(wl, w.level)
		c["lv_" + w.id] = w.level
		spell = spell or String(w.row.get("kind", "")) == "spell"
	c["weapon_level"] = wl
	var tl: int = 0
	for id: String in sim.arsenal.tomes:
		tl = maxi(tl, sim.arsenal.tome_level(id))
	c["tome_level"] = tl
	var cleared: int = 0
	for e: Dictionary in sim.stage_log:
		if float(e["portal_at"]) >= 0.0:
			cleared += 1
	c["stages_cleared"] = cleared
	c["nospell_stages"] = 0 if spell else cleared
	var elites: int = 0
	var minis: int = 0
	for k in E.KINDS.size():
		var n: int = sim.spawner.killed[k]
		if E.KINDS[k].get("elite", false):
			elites += n
		if E.KINDS[k].get("miniboss", false):
			minis += n
		if n > 0:
			c["kill_" + String(E.KINDS[k]["id"])] = n
	c["elites"] = elites
	c["minibosses"] = minis
	c["flawless_boss"] = sim.flawless_bosses
	var mastered: int = 0
	for wid: String in sim.arsenal.evolved_by:  # only counted: order never matters
		if sim.arsenal.evolved_by[wid] == "card":
			mastered += 1
	c["mastered"] = mastered
	var won: bool = sim.state == Sim.State.CLEARED
	c["won"] = 1 if won else 0
	c["won_" + sim.character] = 1 if won else 0
	c["won_curses"] = sim.curses if won else 0
	c["won_" + String(ActData.ACTS[sim.act]["id"])] = 1 if won else 0
	c["act_n"] = sim.act + 1
	c["runs"] = 1
	return c


## Quest q's progress now: the counter in one run (the best of `best` and this run's `c`), or the
## lifetime sum (`totals` + `c`), capped at the quest's value.
static func progress(q: Dictionary, c: Dictionary, best: Dictionary, totals: Dictionary) -> int:
	var key: String = q["type"]
	var v: int
	if is_life(q):
		v = int(totals.get(key, 0)) + int(c.get(key, 0))
	else:
		v = maxi(int(best.get(key, 0)), int(c.get(key, 0)))
	return mini(v, int(q["value"]))


## The quests of `rows` (in order) that are not earned and whose condition is met now.
static func newly_met(rows: Array, c: Dictionary, earned: Dictionary, totals: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q: Dictionary in rows:
		if earned.has(q["id"]):
			continue
		var v: int = int(c.get(q["type"], 0)) + (int(totals.get(q["type"], 0)) if is_life(q) else 0)
		if v >= int(q["value"]):
			out.append(q)
	return out


## The reward of quest q as one line ("+50 Soul Ash", "Character: The Bone Oracle", "Relic: ...").
static func reward_text(q: Dictionary) -> String:
	match String(q["kind"]):
		"ash":
			return "+%d Soul Ash" % int(q.get("ash", 0))
		"character":
			return "Character: %s" % Loadout.character_row(q["target"])["name"]
	return "%s: %s" % [String(q["kind"]).capitalize(), item_name(q["kind"], q["target"])]


## The display name of a weapon, tome or relic id.
static func item_name(kind: String, id: String) -> String:
	var tables: Dictionary = {"weapon": W.ROWS, "tome": TomeData.ROWS, "relic": RelicData.ROWS}
	for r: Dictionary in tables.get(kind, []):
		if r["id"] == id:
			return r["name"]
	return id


## True if character `id` may be chosen: no quest locks it, or that quest is earned.
static func character_open(id: String, earned: Dictionary) -> bool:
	for q: Dictionary in QD.ROWS:
		if q["kind"] == "character" and q["target"] == id:
			return earned.has(q["id"])
	return true


## True if act `act_i` (ActData.ACTS index) may be chosen: it has no unlock quest, or that quest is earned.
static func act_open(act_i: int, earned: Dictionary) -> bool:
	var q: String = ActData.ACTS[act_i]["unlock"]
	return q == "" or earned.has(q)


## The quest that unlocks character `id` ({} if none).
static func character_quest(id: String) -> Dictionary:
	for q: Dictionary in QD.ROWS:
		if q["kind"] == "character" and q["target"] == id:
			return q
	return {}
