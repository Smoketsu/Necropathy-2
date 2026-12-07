## Ossuary: the shop's arithmetic (GDD §9 "The Ossuary"; MetaData.UPGRADES): the price of each next
## level, buying one (Soul Ash down, level up) and refunding everything (every Soul Ash spent comes
## back, every level goes to 0). Pure functions on a SaveGame's plain fields; the Ossuary screen calls
## them and saves. Prices rise by the row's growth per level, rounded to whole Soul Ash.
class_name Ossuary
extends RefCounted

const MD := preload("res://scripts/data/meta_data.gd")


## The Ossuary row of `id` ({} if none).
static func row(id: String) -> Dictionary:
	for u: Dictionary in MD.UPGRADES:
		if u["id"] == id:
			return u
	return {}


## Price of taking row `u` from level `lv` to lv + 1, Soul Ash.
static func price(u: Dictionary, lv: int) -> int:
	return int(round(float(u["base"]) * pow(float(u["growth"]), float(lv))))


## Soul Ash paid in all for levels 1..lv of row `u`.
static func spent_on(u: Dictionary, lv: int) -> int:
	var total: int = 0
	for k in lv:
		total += price(u, k)
	return total


## Soul Ash paid in all for the levels in `upgrades` (id -> level).
static func spent(upgrades: Dictionary) -> int:
	var total: int = 0
	for u: Dictionary in MD.UPGRADES:
		total += spent_on(u, int(upgrades.get(u["id"], 0)))
	return total


## Buys the next level of `id` on `save` if affordable and not at its top; returns true if bought.
static func buy(save: SaveGame, id: String) -> bool:
	var u: Dictionary = row(id)
	if u.is_empty():
		return false
	var lv: int = int(save.upgrades.get(id, 0))
	if lv >= int(u["max"]) or save.ash < price(u, lv):
		return false
	save.ash -= price(u, lv)
	save.upgrades[id] = lv + 1
	return true


## Refunds every level bought on `save`; returns the Soul Ash given back.
static func refund_all(save: SaveGame) -> int:
	var back: int = spent(save.upgrades)
	save.ash += back
	save.upgrades.clear()
	return back
