## Unlocks: the one answer to "is this offered?" (GDD §15.0 "Save, title screen, Arsenal and
## unlocks"), and the run counters the achievements read. Pure functions on plain data, no file
## access: the view builds a run's `blocked` set from the save once, before the run starts
## (blocked_set()), and hands it to the Sim (`Sim.blocked`); the card draw (LevelUps) and the relic
## roll (Relics) ask offerable() and never look at the save, so the same seed with the same set
## gives the same run. The autotest and the self-check give an empty set: everything is offered.
class_name Unlocks
extends RefCounted

const UD := preload("res://scripts/data/unlock_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")


## True if the weapon, tome or relic `id` may be offered in a run with this blocked set.
static func offerable(blocked: Dictionary, id: String) -> bool:
	return not blocked.has(id)


## True if weapon `id` is an original (always offered, never switchable).
static func is_original(id: String, originals: Array = UD.ORIGINAL_WEAPONS) -> bool:
	return originals.has(id)


## The ids a run must not offer: every target whose achievement row is not earned, and every
## weapon switched off (`weapon_off[id]` true) that is not an original. `rows` are lock rows
## (UnlockData.ROWS format; quest rows whose reward is not a weapon, tome or relic are skipped),
## `earned` holds earned achievement ids as keys.
static func blocked_set(rows: Array, earned: Dictionary, weapon_off: Dictionary, originals: Array = UD.ORIGINAL_WEAPONS) -> Dictionary:
	var out: Dictionary = {}
	for row: Dictionary in rows:
		if not earned.has(row["id"]) and String(row["kind"]) in ["weapon", "tome", "relic"]:
			out[row["target"]] = true
	for id: String in weapon_off:  # only membership is used: order never matters
		if weapon_off[id] and not originals.has(id):
			out[id] = true
	return out


## The lock row whose target is `id` ({} if nothing locks it).
static func row_for(id: String, rows: Array = UD.ROWS) -> Dictionary:
	for row: Dictionary in rows:
		if row["target"] == id:
			return row
	return {}


## This run's value of every condition type (see UnlockData): depth bosses killed, weapons evolved,
## level, enemies killed, s survived past 0:00, gold picked up.
static func counters(sim: Sim) -> Dictionary:
	var bosses: int = 0
	for k in E.KINDS.size():
		if E.KINDS[k].get("boss", false):
			bosses += sim.spawner.killed[k]
	var past: float = sim.reckoning.lasted(sim) if sim.reckoning.active else 0.0
	return {"boss_kills": bosses, "evolutions": sim.arsenal.evolved_at.size(), "level": sim.level, "kills": sim.kills, "reckoning_s": int(past), "gold": sim.gold_picked}


## The rows (in table order) whose condition the counters meet and that are not earned yet.
static func newly_met(rows: Array, counters_now: Dictionary, earned: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in rows:
		if not earned.has(row["id"]) and int(counters_now.get(row["type"], 0)) >= int(row["value"]):
			out.append(row)
	return out
