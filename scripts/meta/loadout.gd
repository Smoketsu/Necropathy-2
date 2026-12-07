## Loadout: the one path from the meta layer into a run (GDD §9; §15.0 "Meta: Soul Ash, quests, the
## Ossuary, characters, the Codex"). build() turns a character id and the Ossuary's purchased levels
## into the plain data Sim.new() takes: the character, its starting weapon (a fallback when the row's
## weapon is not in WeaponData at run start), its innate id, every stat modifier (the character's and
## the Ossuary's, applied once through RunStats.add()) and the level-up charges. Pure: reads data
## tables only, never the save file (Main passes the save's values; the autotest and the self-check
## pass none). build(CharacterData.DEFAULT, {}) is the baseline run.
class_name Loadout
extends RefCounted

const CD := preload("res://scripts/data/character_data.gd")
const MD := preload("res://scripts/data/meta_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")


## The character row of `id` (the default character's row for an unknown id).
static func character_row(id: String) -> Dictionary:
	for row: Dictionary in CD.ROWS:
		if row["id"] == id:
			return row
	return CD.ROWS[0]


## True if weapon `id` is in WeaponData.
static func weapon_exists(id: String) -> bool:
	for row: Dictionary in W.ROWS:
		if row["id"] == id:
			return true
	return false


## The weapon character row `row` starts with (its fallback if its own is not in WeaponData).
static func start_weapon(row: Dictionary) -> String:
	return row["weapon"] if weapon_exists(row["weapon"]) or String(row["fallback"]) == "" else row["fallback"]


## The run's starting data for character `character_id` with the Ossuary levels `upgrades` (id -> level).
static func build(character_id: String, upgrades: Dictionary) -> Dictionary:
	var row: Dictionary = character_row(character_id)
	var stats: Array = []
	for m: Array in row["stats"]:
		stats.append(m.duplicate())
	var charges: Dictionary = {"reroll": 0, "banish": 0, "skip": 0}
	for u: Dictionary in MD.UPGRADES:  # table order: the same sums every time
		var lv: int = clampi(int(upgrades.get(u["id"], 0)), 0, int(u["max"]))
		if lv == 0:
			continue
		if String(u["charge"]) != "":
			charges[u["charge"]] = int(charges[u["charge"]]) + lv
		else:
			stats.append([int(u["stat"]), float(u["flat"]) * lv, float(u["pct"]) * lv])
	return {"character": row["id"], "weapons": [start_weapon(row)], "innate": row["innate"], "stats": stats, "charges": charges}
