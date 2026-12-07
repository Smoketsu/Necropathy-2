## Codex: what the Codex knows (GDD §9 "Codex: fills in as runs meet things"; §15.0 "Meta: Soul
## Ash, quests, the Ossuary, characters, the Codex"). record() adds a finished run to the save's codex
## counts: every weapon held, evolution obtained, tome, relic, enemy kind killed (kills per kind) and
## point of interest used. sections() lists every entry from the data tables (WeaponData,
## EvolutionData, TomeData, RelicData, EnemyData, CodexData.PLACES), so new content appears by itself;
## an entry with no count is drawn as a silhouette, and an evolution stays undiscovered (no name, no
## recipe) until obtained. Pure: Main calls record() at the run's end (never for a cheated run).
class_name Codex
extends RefCounted

const W := preload("res://scripts/data/weapon_data.gd")
const T := preload("res://scripts/data/tome_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const EV := preload("res://scripts/data/evolution_data.gd")
const CX := preload("res://scripts/data/codex_data.gd")


## Adds what run `sim` met (with its quest counters `c`) to `codex` (key -> count).
static func record(codex: Dictionary, sim: Sim, c: Dictionary) -> void:
	for w: Weapon in sim.arsenal.weapons:
		_add(codex, "weapon:" + w.id, 1)
	for wid: String in sim.arsenal.evolved_at:  # each key is added once: order never matters
		_add(codex, "evo:" + wid, 1)
	for id: String in sim.arsenal.tomes:
		_add(codex, "tome:" + id, 1)
	for i in sim.relics.counts.size():
		if sim.relics.counts[i] > 0:
			_add(codex, "relic:" + String(RD.ROWS[i]["id"]), sim.relics.counts[i])
	for k in E.KINDS.size():
		if sim.spawner.killed[k] > 0:
			_add(codex, "enemy:" + String(E.KINDS[k]["id"]), sim.spawner.killed[k])
	for p: Dictionary in CX.PLACES:
		if int(c.get(p["counter"], 0)) > 0:
			_add(codex, "poi:" + String(p["id"]), int(c[p["counter"]]))


static func _add(codex: Dictionary, key: String, n: int) -> void:
	codex[key] = int(codex.get(key, 0)) + n


## Every Codex section as [title, entries]; an entry is {key, name, icon, desc, count_text}, read
## against `codex` by the screen (an entry whose key has no count is unmet).
static func sections() -> Array:
	var weapons: Array = []
	for r: Dictionary in W.ROWS:
		weapons.append({"key": "weapon:" + String(r["id"]), "name": r["name"], "icon": r["icon"], "desc": r["desc"], "unit": "runs"})
	var evos: Array = []
	for r: Dictionary in EV.ROWS:
		evos.append({"key": "evo:" + String(r["weapon"]), "name": r["name"], "icon": r["icon"], "desc": r["desc"], "unit": "times", "secret": true})
	var tomes: Array = []
	for r: Dictionary in T.ROWS:
		tomes.append({"key": "tome:" + String(r["id"]), "name": r["name"], "icon": r["icon"], "desc": "Raises " + StatData.NAMES[int(r["stat"])], "unit": "runs"})
	var relics: Array = []
	for r: Dictionary in RD.ROWS:
		relics.append({"key": "relic:" + String(r["id"]), "name": r["name"], "icon": r["icon"], "desc": r["desc"], "unit": "found"})
	var enemies: Array = []
	var bosses: Array = []
	for r: Dictionary in E.KINDS:
		var e: Dictionary = {"key": "enemy:" + String(r["id"]), "name": r["name"], "icon": r["sprite"], "desc": "", "unit": "killed"}
		if r.get("boss", false) or r.get("miniboss", false):
			bosses.append(e)
		else:
			enemies.append(e)
	var places: Array = []
	for p: Dictionary in CX.PLACES:
		places.append({"key": "poi:" + String(p["id"]), "name": p["name"], "icon": p["sprite"], "desc": p["desc"], "unit": "used"})
	return [["Weapons", weapons], ["Evolutions", evos], ["Tomes", tomes], ["Relics", relics], ["Enemies", enemies],
			["Bosses", bosses], ["Places", places]]


## How many entries of `codex` are met out of all, [met, all].
static func completion(codex: Dictionary) -> Array[int]:
	var met: int = 0
	var n: int = 0
	for sec: Array in sections():
		for e: Dictionary in sec[1]:
			n += 1
			met += 1 if codex.has(e["key"]) else 0
	return [met, n]
