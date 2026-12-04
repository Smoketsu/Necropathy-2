## TomeData: the tomes (GDD §6), one row each: a plain stat line that grows by `flat`
## and / or `pct` per level (times the card's rarity) through RunStats. Adding a tome
## is one row here (and its icon). Read by LevelUps, the bot, the HUD and the autotest.
## Data only, no logic.
##
## Row keys:
##   id    String  unique id (used by cards, the bot's --tomes list and the autotest);
##   name  String  card and HUD name (the card text is made from stat, flat and pct);
##   stat  int     StatData.Stat it modifies;
##   flat  float   flat gain per level (in the stat's own unit), before rarity;
##   pct   float   additive share gain per level (0.1 = +10% of the stat), before rarity;
##   beyond float  share of flat / pct each level past RunData.TOME_TABLE_LEVEL gives, 0..1 (owner Dec 4,
##                 2026: tomes level to 99; a full step to 99 would break the game, GDD §15.0 "Levels to
##                 50 and 99"); the stat's own ceiling is StatData.CAP;
##   max_level int optional: the tome's own top level (default RunData.TOME_MAX_LEVEL);
##   icon  String  icon texture path (32×32 N1 icon).
class_name TomeData
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")

## Every tome, in card order. All twelve GDD §6 stat lines (M1 asks for 6; the rest cost nothing as rows).
const ROWS: Array[Dictionary] = [
	{"id": "damage", "name": "Tome of Ruin", "stat": S.Stat.DAMAGE, "flat": 0.0, "pct": 0.10, "beyond": 0.15, "icon": "res://assets/icons/umbral_potency.png"},  # TUNING (not in GDD)
	{"id": "attack_speed", "name": "Tome of Haste", "stat": S.Stat.ATTACK_SPEED, "flat": 0.0, "pct": 0.08, "beyond": 0.15, "icon": "res://assets/icons/quickened_rites.png"},  # TUNING (not in GDD)
	{"id": "area", "name": "Tome of Reach", "stat": S.Stat.AREA, "flat": 0.0, "pct": 0.10, "beyond": 0.15, "icon": "res://assets/icons/widening_dark.png"},  # TUNING (not in GDD)
	{"id": "duration", "name": "Tome of Lingering", "stat": S.Stat.DURATION, "flat": 0.0, "pct": 0.10, "beyond": 0.15, "icon": "res://assets/icons/lingering_malediction.png"},  # TUNING (not in GDD)
	{"id": "max_hp", "name": "Tome of Flesh", "stat": S.Stat.MAX_HP, "flat": 20.0, "pct": 0.0, "beyond": 0.25, "icon": "res://assets/icons/grave_fortitude.png"},  # TUNING (not in GDD)
	{"id": "move_speed", "name": "Tome of the Shade", "stat": S.Stat.MOVE_SPEED, "flat": 0.0, "pct": 0.05, "beyond": 0.0, "max_level": 5, "icon": "res://assets/icons/fleet_shade.png"},  # TUNING (not in GDD); stops at Lv 5 (Dec 4, 2026): the owner-accepted movement moves no further than the old cap allowed
	{"id": "pickup_radius", "name": "Tome of Hunger", "stat": S.Stat.PICKUP_RADIUS, "flat": 0.0, "pct": 0.25, "beyond": 0.2, "icon": "res://assets/icons/soul_magnet.png"},  # TUNING (not in GDD)
	{"id": "luck", "name": "Tome of Fate", "stat": S.Stat.LUCK, "flat": 0.15, "pct": 0.0, "beyond": 0.2, "icon": "res://assets/icons/fates_thread.png"},  # TUNING (not in GDD)
	{"id": "xp_gain", "name": "Tome of Insight", "stat": S.Stat.XP_GAIN, "flat": 0.0, "pct": 0.10, "beyond": 0.15, "icon": "res://assets/icons/forbidden_knowledge.png"},  # TUNING (not in GDD)
	{"id": "ghost_count", "name": "Tome of the Legion", "stat": S.Stat.GHOST_COUNT, "flat": 1.0, "pct": 0.0, "beyond": 0.1, "icon": "res://assets/icons/legion_of_bone.png"},  # TUNING (not in GDD)
	{"id": "strike_range", "name": "Tome of Command", "stat": S.Stat.STRIKE_RANGE, "flat": 0.0, "pct": 0.10, "beyond": 0.15, "icon": "res://assets/icons/dark_command.png"},  # TUNING (not in GDD)
	{"id": "curse", "name": "Tome of the Pact", "stat": S.Stat.CURSE, "flat": 0.10, "pct": 0.0, "beyond": 0.2, "icon": "res://assets/icons/profane_pact.png"},  # TUNING (not in GDD)
]
