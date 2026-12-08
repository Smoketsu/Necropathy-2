## UnlockData: what is locked behind an achievement, and which weapons are originals (GDD §9,
## §15.0 "Save, title screen, Arsenal and unlocks"). The eight original weapons are always in the
## pool and can never be switched off (owner: "The original weapons shouldn't be able to be turned
## off, but ones you unlock via achievements will"); every weapon added later gets a row here and
## can be switched off in the Arsenal once unlocked. Tomes and relics are locked sparingly (owner:
## "let's do this more sparingly"), never one an original weapon needs to evolve. Read by Unlocks,
## SaveGame, the Arsenal menu and the autotest. Data only, no logic.
##
## Row keys:
##   id      String  the achievement's id (saved when earned);
##   name    String  the achievement's name (banner, end screen);
##   kind    String  what it unlocks: "weapon", "tome" or "relic";
##   target  String  the id of that weapon (WeaponData), tome (TomeData) or relic (RelicData);
##   type    String  the condition, a run counter (Unlocks.counters()): "boss_kills" (depth bosses
##                   killed in the run), "evolutions" (weapons evolved in the run), "level" (level
##                   reached in the run), "kills" (enemies killed in the run), "reckoning_s" (s
##                   survived past 0:00 in the run), "gold" (gold picked up in the run); and any key of
##                   Quests.counters() (the game checks unlock rows with it: "elites", "coffins", "top_speed",
##                   "hop_chain", "mounds", "minibosses", ...);
##   value   int     the counter must reach this in one run;
##   text    String  the condition as the Arsenal writes it.
class_name UnlockData
extends RefCounted

## Save file format version: 2 since the meta layer (Soul Ash, quests, the Ossuary, characters, the
## Codex), 3 since the acts (the chosen act; Dec 7, 2026); SaveGame migrates a version-1 or -2 file, any
## other version falls back to defaults.
const SAVE_VERSION: int = 3  # TUNING (not in GDD), was 2 before the acts
## The oldest save version SaveGame still reads (and migrates).
const SAVE_FIRST_VERSION: int = 1  # TUNING (not in GDD)
## The save file (on the Web, the browser's storage). Only SaveGame touches it.
const SAVE_PATH: String = "user://necropathy2_save.cfg"  # TUNING (not in GDD)

## The original weapons: always offered, never switchable (owner: "8 weapons total is enough").
const ORIGINAL_WEAPONS: Array[String] = ["shadow_bolt", "skeleton_warrior", "bone_spear", "shadow_blast", "skeleton_archer", "bone_hounds", "orb_shield", "soul_chains"]  # GDD §15.0, owner decision

## Seconds an unlock banner stays on screen in a run, s (real time).
const BANNER_TIME: float = 4.0  # TUNING (not in GDD)

## Every lock, in Arsenal order.
const ROWS: Array[Dictionary] = [
	{"id": "ach_evolve", "name": "Transfigured", "kind": "relic", "target": "leapers_skull", "type": "evolutions", "value": 1, "text": "Evolve any weapon in a run"},  # TUNING (not in GDD)
	{"id": "ach_kills", "name": "Thousand Graves", "kind": "relic", "target": "sled_ribs", "type": "kills", "value": 1000, "text": "Kill 1,000 enemies in one run"},  # TUNING (not in GDD)
	{"id": "ach_level", "name": "Deep Lore", "kind": "relic", "target": "lodestone", "type": "level", "value": 30, "text": "Reach level 30 in one run"},  # TUNING (not in GDD)
	{"id": "ach_alaric", "name": "Gravebreaker Broken", "kind": "tome", "target": "curse", "type": "kill_alaric", "value": 1, "text": "Defeat Sir Alaric"},  # TUNING (not in GDD); type "boss_kills" -> "kill_alaric" Dec 7, 2026 (Act II's first boss is not Sir Alaric)
	{"id": "ach_reckoning", "name": "Outlast the End", "kind": "tome", "target": "luck", "type": "reckoning_s", "value": 60, "text": "Survive 1:00 of the Reckoning"},  # TUNING (not in GDD)
	{"id": "ach_siphon", "name": "First Taste", "kind": "weapon", "target": "soul_siphon", "type": "kills", "value": 500, "text": "Kill 500 enemies in one run"},  # TUNING (not in GDD)
	{"id": "ach_plague", "name": "Spreading Rot", "kind": "weapon", "target": "plague_cloud", "type": "level", "value": 15, "text": "Reach level 15 in one run"},  # TUNING (not in GDD)
	{"id": "ach_wither", "name": "Into the Dark", "kind": "weapon", "target": "wither", "type": "reckoning_s", "value": 30, "text": "Survive 0:30 of the Reckoning"},  # TUNING (not in GDD)
	{"id": "ach_ray", "name": "Twice Remade", "kind": "weapon", "target": "death_ray", "type": "evolutions", "value": 2, "text": "Evolve two weapons in one run"},  # TUNING (not in GDD)
	{"id": "ach_meteor", "name": "Hoard of the Dead", "kind": "weapon", "target": "meteor_call", "type": "gold", "value": 150, "text": "Pick up 150 gold in one run"},  # TUNING (not in GDD): was 200; measured Dec 7, 2026 (seed 1): a full stage-1 clear (--god) picks up 444, all three stages 1798, a run dying at 5:53 only 60
	{"id": "ach_sword", "name": "Marshal Felled", "kind": "weapon", "target": "flaming_sword", "type": "boss_kills", "value": 2, "text": "Defeat two stage bosses in one run"},  # TUNING (not in GDD)
	{"id": "ach_mage", "name": "Apprentice of Bone", "kind": "weapon", "target": "skeleton_mage", "type": "level", "value": 12, "text": "Reach level 12 in one run"},  # TUNING (not in GDD)
	{"id": "ach_abomination", "name": "Charnel Heap", "kind": "weapon", "target": "corpse_abomination", "type": "kills", "value": 600, "text": "Kill 600 enemies in one run"},  # TUNING (not in GDD)
	{"id": "ach_rogue", "name": "Twice Transfigured", "kind": "weapon", "target": "grave_rogue", "type": "evolutions", "value": 2, "text": "Evolve two weapons in one run"},  # TUNING (not in GDD)
	{"id": "ach_gargoyle", "name": "Bulwark Toppled", "kind": "weapon", "target": "crypt_gargoyle", "type": "boss_kills", "value": 2, "text": "Defeat two stage bosses in one run"},  # TUNING (not in GDD)
	{"id": "ach_wraith", "name": "Into the Cold", "kind": "weapon", "target": "frost_wraith", "type": "reckoning_s", "value": 20, "text": "Survive 0:20 of the Reckoning"},  # TUNING (not in GDD)
	{"id": "ach_act", "name": "The Act Undone", "kind": "relic", "target": "ouroboros", "type": "boss_kills", "value": 3, "text": "Defeat all three stage bosses in one run"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "ach_hoard", "name": "Grave Hoard", "kind": "relic", "target": "miser_skull", "type": "gold", "value": 300, "text": "Pick up 300 gold in one run"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "ach_airborne", "name": "Long Fall", "kind": "relic", "target": "featherbone", "type": "reckoning_s", "value": 90, "text": "Survive 1:30 of the Reckoning"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "ach_banshee", "name": "Grave Riches", "kind": "weapon", "target": "banshee", "type": "gold", "value": 350, "text": "Pick up 350 gold in one run"},  # TUNING (not in GDD)
	{"id": "ach_spawn", "name": "Tide of Corpses", "kind": "weapon", "target": "spawn_of_the_deep", "type": "kills", "value": 1500, "text": "Kill 1,500 enemies in one run"},  # TUNING (not in GDD)
	{"id": "ach_powder", "name": "Thrice Transfigured", "kind": "weapon", "target": "powder_wraith", "type": "evolutions", "value": 3, "text": "Evolve three weapons in one run"},  # TUNING (not in GDD)
	{"id": "ach_succubus", "name": "Lingering Dark", "kind": "weapon", "target": "bound_succubus", "type": "reckoning_s", "value": 45, "text": "Survive 0:45 of the Reckoning"},  # TUNING (not in GDD)
	{"id": "ach_mender", "name": "Seasoned Necromancer", "kind": "weapon", "target": "grave_mender", "type": "level", "value": 20, "text": "Reach level 20 in one run"},  # TUNING (not in GDD)
	{"id": "ach_corpse", "name": "Grave Harvest", "kind": "weapon", "target": "corpse_explosion", "type": "elites", "value": 3, "text": "Kill 3 elites in one run"},  # TUNING (not in GDD)
	{"id": "ach_undertow", "name": "Coffin Diver", "kind": "weapon", "target": "undertow", "type": "coffins", "value": 2, "text": "Open 2 coffins in one run"},  # TUNING (not in GDD)
	{"id": "ach_mines", "name": "Breakneck", "kind": "weapon", "target": "bone_mines", "type": "top_speed", "value": 25, "text": "Reach 25 m/s"},  # TUNING (not in GDD): the momentum weapon, unlocked by speed
	{"id": "ach_wheel", "name": "Rolling Bones", "kind": "weapon", "target": "wheel_of_eyes", "type": "hop_chain", "value": 10, "text": "Chain 10 bunny-hops"},  # TUNING (not in GDD)
	{"id": "ach_wall", "name": "Gravedigger", "kind": "weapon", "target": "bone_wall", "type": "mounds", "value": 2, "text": "Take 2 grave mounds in one run"},  # TUNING (not in GDD)
	{"id": "ach_fist", "name": "Giant Slayer", "kind": "weapon", "target": "heros_fist", "type": "minibosses", "value": 1, "text": "Defeat the Cathedral Guardian"},  # TUNING (not in GDD)
]
