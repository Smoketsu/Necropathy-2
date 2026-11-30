## Weapon: the base of every weapon a run holds (GDD §5), a spell or a summon class.
## It carries its WeaponData row, its level (1..WEAPON_MAX_LEVEL) and its current
## numbers (`stats`: the row's base plus every level's gains, float gains × the
## card's rarity). Arsenal steps every held weapon once a tick through step(); hits
## go through Sim.damage_enemy() with `id` as the source. Subclasses: Spell, SummonClass.
class_name Weapon
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")
const W := preload("res://scripts/data/weapon_data.gd")

## Weapon id (the row's "id"; also the damage source id).
var id: String = ""
## The WeaponData row.
var row: Dictionary = {}
## Current level, 1..RunData.WEAPON_MAX_LEVEL.
var level: int = 1
## Current numbers by key (see WeaponData for the keys and units).
var stats: Dictionary = {}
## Index of this weapon in Arsenal.weapons (its slot, 0..WEAPON_SLOTS-1).
var slot: int = 0


## Fills the weapon from its row; called once by Arsenal right after new().
func setup(row_: Dictionary, slot_: int) -> void:
	row = row_
	id = row["id"]
	slot = slot_
	stats = (row["base"] as Dictionary).duplicate()


## Goes up one level: adds that level's gains (float gains × rarity_mult, int gains as they are).
func level_up(rarity_mult: float) -> void:
	var gains: Dictionary = (row["levels"] as Array)[level - 1]
	level += 1
	for k: String in gains:  # sums only, so the key order does not matter
		var g: Variant = gains[k]
		if typeof(g) == TYPE_INT:
			stats[k] = int(stats.get(k, 0)) + int(g)
		else:
			stats[k] = float(stats.get(k, 0.0)) + float(g) * rarity_mult


## Advances the weapon one tick (override).
func step(_sim: Sim, _dt: float) -> void:
	pass


## Damage of one hit right now: the weapon's damage × the Damage stat, HP.
func hit_damage(sim: Sim) -> float:
	return float(stats["damage"]) * sim.stats.value(S.Stat.DAMAGE)


## Time between attacks right now: the weapon's interval ÷ the Attack Speed stat, s.
func attack_interval(sim: Sim) -> float:
	return maxf(W.MIN_INTERVAL, float(stats["interval"]) / sim.stats.value(S.Stat.ATTACK_SPEED))
