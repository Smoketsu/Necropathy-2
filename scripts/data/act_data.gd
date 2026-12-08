## ActData: the acts (GDD §8, §15.0 "Acts: Act II, the Black Tide"). An act is an ordered list of
## three StageData rows played one after another in one run, with its name, its faction, its own spawn
## timeline (a SpawnData-shaped script: STREAMS, WAVES, RECKONING_STREAMS) and the rule that unlocks it.
## A run plays one act. The per-position difficulty (stage 1, 2, 3 of any act) is written once here
## (POSITIONS); an act may lean on it with its own modest multipliers. Sim composes the stage row it plays
## (Sim.stage_row(): the StageData row with the position's and the act's multipliers filled in), so every
## reader keeps reading sim.stage["hp_mult"] and the rest. Read by Sim, Spawner, Quests, SoulAsh, the
## Codex, the act choice, the HUD, the debug menu and the autotest. Data only, no logic.
##
## POSITIONS row keys (one row per stage position, 1..3):
##   hp_mult        float  enemy and boss HP × (Spawner, BossKit);
##   damage_mult    float  all damage to the necromancer × (Sim.damage_player());
##   spawn_mult     float  spawn timeline stream rates × (Spawner);
##   timeline_shift float  the spawn timeline is read this many seconds further on, s (Spawner).
## ACTS row keys:
##   id           String  the act's id (saved as the chosen act; quest counters "won_<id>");
##   name         String  short name ("Act I"; the HUD, the act choice);
##   title        String  the act's title (the act choice, the results panel, the Codex);
##   faction      String  who fights the necromancer in it (the act choice);
##   stages       Array   the StageData ids of its three stages, in run order;
##   timeline     String  res:// path of its spawn timeline script (SpawnData's shape);
##   unlock       String  the quest id (Quests.all()) whose earning opens the act ("" = always open);
##   hp_mult      float   the act's own enemy and boss HP × on top of the position's;
##   damage_mult  float   the act's own damage-to-the-necromancer × on top of the position's;
##   ash_mult     float   Soul Ash of a run in this act × (SoulAsh.breakdown(); its own line above 1).
class_name ActData
extends RefCounted

## The difficulty of each stage position (the first, second and third stage of any act).
const POSITIONS: Array[Dictionary] = [
	{"hp_mult": 1.0, "damage_mult": 1.0, "spawn_mult": 1.0, "timeline_shift": 0.0},  # GDD §8 DEPTH_HP_MULT[0]; the rest TUNING (not in GDD)
	{"hp_mult": 2.5, "damage_mult": 1.3, "spawn_mult": 1.15, "timeline_shift": 120.0},  # GDD §8 DEPTH_HP_MULT[1]; the rest TUNING (not in GDD): the 2:00 mix from the start
	{"hp_mult": 6.0, "damage_mult": 1.6, "spawn_mult": 1.3, "timeline_shift": 210.0},  # GDD §8 DEPTH_HP_MULT[2]; the rest TUNING (not in GDD): the 3:30 mix from the start
]

## The acts, in the order the act choice lists them.
const ACTS: Array[Dictionary] = [
	{
		"id": "covenant",  # TUNING (not in GDD)
		"name": "Act I",  # GDD §8
		"title": "The Crimson Covenant",  # N1's Act I
		"faction": "Holy soldiers and inquisitors",  # GDD §7 (the Crimson Covenant)
		"stages": ["graveyard", "crimson_march", "sanctum"],  # GDD §8, owner Dec 4, 2026
		"timeline": "res://scripts/data/spawn_data.gd",  # GDD §7
		"unlock": "",  # TUNING (not in GDD): always open
		"hp_mult": 1.0,  # TUNING (not in GDD)
		"damage_mult": 1.0,  # TUNING (not in GDD)
		"ash_mult": 1.0,  # TUNING (not in GDD)
	},
	{
		"id": "black_tide",  # TUNING (not in GDD)
		"name": "Act II",  # owner Dec 7, 2026: "make a few more levels based on the ones in the original game"
		"title": "The Black Tide",  # N1's act (final slot II)
		"faction": "Pirates and the drowned",  # N1's Black Tide
		"stages": ["cove", "fleet", "maelstrom"],  # N1's Smuggler's Cutter, Treasure Galleon, Maelstrom, reimagined as places to ride
		"timeline": "res://scripts/data/spawn_tide_data.gd",  # TUNING (not in GDD): a placeholder table of the Covenant kinds until the pirate kinds land
		"unlock": "q_victory",  # TUNING (not in GDD): clear Act I once (its third stage's portal)
		# A step above Act I at the same position (N1 put its Black Tide a step above the Sanctum too): +15% HP, +10% damage.
		"hp_mult": 1.15,  # TUNING (not in GDD)
		"damage_mult": 1.1,  # TUNING (not in GDD)
		"ash_mult": 1.25,  # TUNING (not in GDD): the harder act pays a quarter more
	},
]
