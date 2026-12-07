## SynergyData: the army synergies (GDD §6, §15.0 "Army synergies"): a bonus that switches on while every
## required summon class is held at `level` or higher. Version 1 ships the three GDD §6 names. Read by
## Synergies (the one place a bonus is applied), the HUD's synergy line, the card hints and the autotest.
## Data only, no logic.
##
## Row keys:
##   id       String              unique id;
##   name     String              HUD and card name;
##   classes  Array[String]       the summon class ids (WeaponData) that must all be held;
##   level    int                 the least class level of each, 1..50;
##   bonus    Dictionary          weapon number key -> multiplier, on every class in `classes` while active:
##                                "damage" (× each hit, Weapon.hit_damage()) or "interval" (× the time between
##                                attacks, Weapon.attack_interval(); below 1 = faster);
##   desc     String              the bonus as the HUD and the cards write it.
class_name SynergyData
extends RefCounted

## Every synergy, in HUD order.
const ROWS: Array[Dictionary] = [
	{"id": "steel_and_sorcery", "name": "Steel and Sorcery", "classes": ["skeleton_warrior", "skeleton_mage"], "level": 2,  # GDD §6 (Warriors + Mages), Lv 2
			"bonus": {"damage": 1.15}, "desc": "+15% damage"},  # TUNING (not in GDD)
	{"id": "hunting_party", "name": "Hunting Party", "classes": ["skeleton_archer", "bone_hounds"], "level": 2,  # GDD §6 (Archers + Hounds), Lv 2
			"bonus": {"interval": 0.88}, "desc": "attack 12% sooner"},  # TUNING (not in GDD)
	{"id": "earth_and_sky", "name": "Earth and Sky", "classes": ["corpse_abomination", "crypt_gargoyle"], "level": 2,  # GDD §6 (Abomination + Gargoyle), Lv 2
			"bonus": {"damage": 1.2}, "desc": "+20% damage"},  # TUNING (not in GDD)
]
