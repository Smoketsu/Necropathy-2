## Synergies: the army synergies (GDD §6, §15.0 "Army synergies"), pure functions on the held weapons.
## A SynergyData row is active while every class it names is held at its `level` or higher; mult() is the
## one place a bonus is applied (Weapon.hit_damage() asks it for "damage", Weapon.attack_interval() for
## "interval"). Also the HUD's list (active()) and the card hint (card_hint(): synergies are hinted, never
## secret, unlike evolutions). No state: the same held weapons always give the same answer.
class_name Synergies
extends RefCounted

const SY := preload("res://scripts/data/synergy_data.gd")


## True if row's every class is held at the row's level or higher.
static func is_active(ars: Arsenal, row: Dictionary) -> bool:
	for c: String in row["classes"]:
		var w: Weapon = ars.weapon(c)
		if w == null or w.level < int(row["level"]):
			return false
	return true


## The active rows, in table order.
static func active(ars: Arsenal) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in SY.ROWS:
		if is_active(ars, row):
			out.append(row)
	return out


## The product of the active synergies' multipliers on number `key` of weapon `weapon_id` (1 = none).
static func mult(ars: Arsenal, weapon_id: String, key: String) -> float:
	var m: float = 1.0
	for row: Dictionary in SY.ROWS:
		if (row["classes"] as Array).has(weapon_id) and (row["bonus"] as Dictionary).has(key) and is_active(ars, row):
			m *= float(row["bonus"][key])
	return m


## The synergy line of a card for weapon `weapon_id` ("" if it is in no synergy): the first synergy it is in,
## active or with the partner and level it needs.
static func card_hint(ars: Arsenal, weapon_id: String) -> String:
	for row: Dictionary in SY.ROWS:
		if not (row["classes"] as Array).has(weapon_id):
			continue
		if is_active(ars, row):
			return "Synergy active: %s (%s)" % [row["name"], row["desc"]]
		var names := PackedStringArray()
		for c: String in row["classes"]:
			if c != weapon_id:
				names.append(String(Arsenal.weapon_row(c)["name"]))
		return "Synergy: %s with %s, both Lv %d (%s)" % [row["name"], ", ".join(names), int(row["level"]), row["desc"]]
	return ""
