## CharacterData: the playable characters (GDD §9 "Characters: one starting weapon and one innate
## passive each"; §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex"). One row each;
## Loadout.build() turns a row into the plain data a run starts with (starting weapon, stat modifiers
## through RunStats, the innate's id), the one character path. The Gravecaller is the baseline: no
## innate, no modifiers, Shadow Bolt (RunData.START_WEAPONS), so every existing autotest summary stays
## the same with him. The others unlock through quests (QuestData rows of kind "character"). Until
## 3D models exist every character uses the necromancer model with the row's tint; the billboard
## fallback and the portraits are the first game's sprites. Data only, no logic.
##
## Row keys:
##   id        String  the character's id (saved as the chosen character; `--character=ID`);
##   name      String  display name;
##   weapon    String  starting weapon id (WeaponData);
##   fallback  String  starting weapon if `weapon` is not in WeaponData at run start ("" = none needed);
##   innate    String  the innate's id, read by Innates ("" = none);
##   innate_text String  the innate as the character screen writes it;
##   stats     Array   stat modifiers at run start, each [StatData.Stat, flat, pct] through RunStats.add();
##   tint      Color   the necromancer model's albedo multiplier for this character (white = none);
##   sprite    String  portrait and billboard sprite (feet at the bottom edge);
##   desc      String  one line for the character screen.
class_name CharacterData
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")

## The character a fresh save starts with (and the autotest's default).
const DEFAULT: String = "gravecaller"  # GDD §9

## Bone Oracle: speed below which her innate gives nothing, m/s.
const ORACLE_SPEED_FROM: float = 10.0  # TUNING (not in GDD)
## Bone Oracle: extra Damage per m/s above ORACLE_SPEED_FROM, as a pct gain (0.01 = +1%).
const ORACLE_DAMAGE_PER_MS: float = 0.01  # TUNING (not in GDD): +15% at 25 m/s
## Bone Oracle: most extra Damage her innate gives, pct gain (0.3 = +30%, reached at 40 m/s).
const ORACLE_DAMAGE_CAP: float = 0.3  # TUNING (not in GDD)
## Bone Oracle: the bonus moves in steps of this size, pct (fewer RunStats changes per second).
const ORACLE_STEP: float = 0.01  # TUNING (not in GDD)
## Houndmaster: extra Bone Hounds her innate adds to that weapon, ghosts.
const HOUNDMASTER_EXTRA_HOUNDS: int = 1  # GDD §9 (one extra hound; per class level would be too strong)

## Every character, in the character screen's order.
const ROWS: Array[Dictionary] = [
	{"id": "gravecaller", "name": "The Gravecaller", "weapon": "shadow_bolt", "fallback": "", "innate": "",
		"innate_text": "No innate: the baseline", "stats": [], "tint": Color(1, 1, 1),
		"sprite": "res://assets/sprites/necromancer.png", "desc": "The necromancer as he is."},  # GDD §9
	{"id": "bone_oracle", "name": "The Bone Oracle", "weapon": "bone_spear", "fallback": "", "innate": "speed_damage",
		"innate_text": "+1% damage per m/s above 10 (up to +30%)", "stats": [[S.Stat.MAX_HP, -10.0, 0.0]], "tint": Color(1.0, 1.0, 0.45),
		"sprite": "res://assets/sprites/player/bone_oracle.png", "desc": "Reads the bones at speed. 10 less Max HP."},  # GDD §9, numbers TUNING
	{"id": "wither_witch", "name": "The Wither Witch", "weapon": "plague_cloud", "fallback": "soul_chains", "innate": "lingering",
		"innate_text": "Rot and slows last 25% longer (+25% Duration)", "stats": [[S.Stat.DURATION, 0.0, 0.25]], "tint": Color(0.45, 1.0, 0.45),
		"sprite": "res://assets/sprites/player/wither_witch.png", "desc": "Plague Cloud (Soul Chains until it exists)."},  # GDD §9, numbers TUNING
	{"id": "houndmaster", "name": "The Houndmaster", "weapon": "bone_hounds", "fallback": "", "innate": "extra_hound",
		"innate_text": "One extra Bone Hound", "stats": [[S.Stat.STRIKE_RANGE, 0.0, 0.1]], "tint": Color(1.0, 0.5, 0.3),
		"sprite": "res://assets/sprites/player/moon_huntress.png", "desc": "Runs with the pack. +10% Strike Range."},  # GDD §9, numbers TUNING
]
