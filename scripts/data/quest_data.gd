## QuestData: the quests (GDD §9 "about 60 small goals ... so there is always a named next thing";
## §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex"). The quest list is
## UnlockData.ROWS (every achievement lock, including the weapon rows other content adds there, is a
## quest whose reward is its unlock) followed by these rows (Quests.all()). Ordered from the first hour
## to the long term. Read by Quests, SaveGame, the Quests screen, the results panel and the autotest.
## Data only, no logic.
##
## Row keys (UnlockData rows have the same keys, minus `ash` and `scope`):
##   id      String  the quest's id (saved when earned; never reuse one);
##   name    String  the quest's name (Quests screen, banner, results panel);
##   kind    String  its reward: "ash" (Soul Ash), "character" (a playable character), or "weapon",
##                   "tome", "relic" (that item joins the card pool);
##   target  String  the character id (CharacterData) or item id the reward unlocks ("" for ash);
##   ash     int     Soul Ash paid when the quest completes (kind "ash"), Soul Ash;
##   type    String  the counter it reads (Quests.counters()); besides UnlockData's five types:
##                   "top_speed" (fastest momentum speed, m/s), "hop_chain" (longest hop chain),
##                   "grave_steps", "coffins" (opened, free ones too), "fonts" (Soul Fonts claimed),
##                   "mounds" (grave mounds taken), "jars" (Coin Jars broken), "altars_won",
##                   "curses" (Curse Skull stacks), "relics" (relics held), "gold" (gold picked up),
##                   "weapon_level" / "tome_level" (highest held), "weapons_held", "survive_s" (s of
##                   play), "stages_cleared" (portals taken), "nospell_stages" (stages cleared while
##                   holding no spell, else 0), "elites" / "minibosses" (killed), "kill_<kind id>"
##                   (that enemy kind killed), "lv_<weapon id>" (that weapon's level), "flawless_boss"
##                   (stage bosses killed without taking damage since they arrived), "mastered"
##                   (weapons evolved by a gold Evolve card), "won" (1 on a victory), "won_<character
##                   id>" (1 on a victory with that character), "won_curses" (curse stacks of a
##                   victory, else 0), "won_<act id>" (1 on a victory in that act, ActData), "act_n" (the act
##                   played, 1-based; SoulAsh reads it), "runs" (1: every run);
##   value   int     the counter must reach this;
##   scope   String  "run" (in one run; the default) or "life" (summed over every run, this one included);
##   text    String  the condition as the Quests screen writes it.
class_name QuestData
extends RefCounted

## Most quest lines the results panel lists as progressed (the rest are counted), lines.
const RESULTS_LINES: int = 5  # TUNING (not in GDD)

## The quests after UnlockData's rows, first hour first.
const ROWS: Array[Dictionary] = [
	# --- The first hour: one normal run meets several ---
	{"id": "q_kills100", "name": "First Graves", "kind": "ash", "target": "", "ash": 25, "type": "kills", "value": 100, "text": "Kill 100 enemies in one run"},  # TUNING (not in GDD)
	{"id": "q_level10", "name": "Apprentice", "kind": "ash", "target": "", "ash": 25, "type": "level", "value": 10, "text": "Reach level 10 in one run"},  # TUNING (not in GDD)
	{"id": "q_speed20", "name": "Twenty a Second", "kind": "ash", "target": "", "ash": 25, "type": "top_speed", "value": 20, "text": "Reach 20 m/s"},  # TUNING (not in GDD), GDD §9's example
	{"id": "q_hop5", "name": "Hopscotch", "kind": "ash", "target": "", "ash": 25, "type": "hop_chain", "value": 5, "text": "Chain 5 hops"},  # TUNING (not in GDD)
	{"id": "q_jars5", "name": "Pot Breaker", "kind": "ash", "target": "", "ash": 25, "type": "jars", "value": 5, "text": "Break 5 Coin Jars in one run"},  # TUNING (not in GDD)
	{"id": "q_steps10", "name": "Shadow Stepper", "kind": "ash", "target": "", "ash": 25, "type": "grave_steps", "value": 10, "text": "Grave Step 10 times in one run"},  # TUNING (not in GDD)
	{"id": "q_font", "name": "Font of Souls", "kind": "ash", "target": "", "ash": 30, "type": "fonts", "value": 1, "text": "Claim a Soul Font"},  # TUNING (not in GDD)
	{"id": "q_coffin", "name": "Gravedigger", "kind": "ash", "target": "", "ash": 30, "type": "coffins", "value": 1, "text": "Open a coffin"},  # TUNING (not in GDD)
	{"id": "q_mound", "name": "Risen from the Mound", "kind": "ash", "target": "", "ash": 30, "type": "mounds", "value": 1, "text": "Take a grave mound's ghost"},  # TUNING (not in GDD)
	{"id": "q_gold100", "name": "Grave Tithe", "kind": "ash", "target": "", "ash": 30, "type": "gold", "value": 100, "text": "Pick up 100 gold in one run"},  # TUNING (not in GDD)
	{"id": "q_relics2", "name": "Collector", "kind": "ash", "target": "", "ash": 30, "type": "relics", "value": 2, "text": "Hold 2 relics"},  # TUNING (not in GDD)
	{"id": "q_survive5", "name": "Five Minutes", "kind": "ash", "target": "", "ash": 40, "type": "survive_s", "value": 300, "text": "Survive 5:00"},  # TUNING (not in GDD)
	{"id": "q_weapons4", "name": "Full Arsenal", "kind": "ash", "target": "", "ash": 40, "type": "weapons_held", "value": 4, "text": "Fill all four weapon slots"},  # TUNING (not in GDD)
	{"id": "q_curse1", "name": "Tempting Fate", "kind": "ash", "target": "", "ash": 40, "type": "curses", "value": 1, "text": "Take a Curse Skull"},  # TUNING (not in GDD)
	{"id": "q_level20", "name": "Adept", "kind": "ash", "target": "", "ash": 50, "type": "level", "value": 20, "text": "Reach level 20 in one run"},  # TUNING (not in GDD)
	{"id": "q_speed30", "name": "Thirty", "kind": "ash", "target": "", "ash": 50, "type": "top_speed", "value": 30, "text": "Reach 30 m/s"},  # TUNING (not in GDD)
	{"id": "q_hop15", "name": "Barrow Bunny", "kind": "ash", "target": "", "ash": 50, "type": "hop_chain", "value": 15, "text": "Chain 15 hops"},  # TUNING (not in GDD)
	{"id": "q_kills500", "name": "Five Hundred", "kind": "ash", "target": "", "ash": 50, "type": "kills", "value": 500, "text": "Kill 500 enemies in one run"},  # TUNING (not in GDD)
	{"id": "q_weapon8", "name": "Honed", "kind": "ash", "target": "", "ash": 50, "type": "weapon_level", "value": 8, "text": "Raise a weapon to Lv 8"},  # TUNING (not in GDD)
	{"id": "q_guardian", "name": "Guardian Felled", "kind": "ash", "target": "", "ash": 60, "type": "kill_cathedral_guardian", "value": 1, "text": "Kill the Cathedral Guardian"},  # TUNING (not in GDD)
	{"id": "q_elites5", "name": "Elite Hunter", "kind": "ash", "target": "", "ash": 60, "type": "elites", "value": 5, "text": "Kill 5 elites in one run"},  # TUNING (not in GDD)
	{"id": "q_altar", "name": "Trial of the Altar", "kind": "ash", "target": "", "ash": 60, "type": "altars_won", "value": 1, "text": "Win an Evolution Altar's challenge"},  # TUNING (not in GDD)
	# --- The characters (GDD §9: "Characters other than the Gravecaller unlock through quests") ---
	{"id": "q_char_oracle", "name": "The Oracle Wakes", "kind": "character", "target": "bone_oracle", "type": "top_speed", "value": 35, "text": "Reach 35 m/s"},  # TUNING (not in GDD): her innate rewards speed
	{"id": "q_char_witch", "name": "Wither and Wane", "kind": "character", "target": "wither_witch", "type": "curses", "value": 3, "text": "Take 3 Curse Skulls in one run"},  # TUNING (not in GDD)
	{"id": "q_char_hounds", "name": "Pack Leader", "kind": "character", "target": "houndmaster", "type": "lv_bone_hounds", "value": 8, "text": "Raise Bone Hounds to Lv 8"},  # TUNING (not in GDD)
	# --- The middle: a full act, its bosses, deeper builds ---
	{"id": "q_stage1", "name": "The Graveyard Behind", "kind": "ash", "target": "", "ash": 100, "type": "stages_cleared", "value": 1, "text": "Take a stage's portal"},  # TUNING (not in GDD)
	{"id": "q_vael", "name": "Bulwark Broken", "kind": "ash", "target": "", "ash": 120, "type": "kill_vael", "value": 1, "text": "Defeat Marshal Vael"},  # TUNING (not in GDD)
	{"id": "q_seraphine", "name": "Inquisition Silenced", "kind": "ash", "target": "", "ash": 150, "type": "kill_seraphine", "value": 1, "text": "Defeat Grand Inquisitor Seraphine"},  # TUNING (not in GDD)
	{"id": "q_victory", "name": "Act I Ended", "kind": "ash", "target": "", "ash": 200, "type": "won_covenant", "value": 1, "text": "Take the Sanctum's portal (victory)"},  # TUNING (not in GDD); type "won" -> "won_covenant" Dec 7, 2026 (Act II's victory is not Act I's; it unlocks Act II, ActData)
	{"id": "q_flawless", "name": "Untouched", "kind": "ash", "target": "", "ash": 150, "type": "flawless_boss", "value": 1, "text": "Kill a stage boss without being hit after it arrives"},  # TUNING (not in GDD)
	{"id": "q_coffins5", "name": "Ossuary Raider", "kind": "ash", "target": "", "ash": 80, "type": "coffins", "value": 5, "text": "Open 5 coffins in one run"},  # TUNING (not in GDD)
	{"id": "q_jars30", "name": "Jar Smasher", "kind": "ash", "target": "", "ash": 60, "type": "jars", "value": 30, "text": "Break 30 Coin Jars in one run"},  # TUNING (not in GDD)
	{"id": "q_hop30", "name": "Endless Hop", "kind": "ash", "target": "", "ash": 80, "type": "hop_chain", "value": 30, "text": "Chain 30 hops"},  # TUNING (not in GDD)
	{"id": "q_speed45", "name": "Faster than Death", "kind": "ash", "target": "", "ash": 100, "type": "top_speed", "value": 45, "text": "Reach 45 m/s"},  # TUNING (not in GDD)
	{"id": "q_curses5", "name": "Cursed Ground", "kind": "ash", "target": "", "ash": 100, "type": "curses", "value": 5, "text": "Take 5 Curse Skulls in one run"},  # TUNING (not in GDD)
	{"id": "q_level50", "name": "Archmage", "kind": "ash", "target": "", "ash": 100, "type": "level", "value": 50, "text": "Reach level 50 in one run"},  # TUNING (not in GDD)
	{"id": "q_weapon15", "name": "Sharpened", "kind": "ash", "target": "", "ash": 100, "type": "weapon_level", "value": 15, "text": "Raise a weapon to Lv 15"},  # TUNING (not in GDD)
	{"id": "q_mastered", "name": "Mastered", "kind": "ash", "target": "", "ash": 120, "type": "mastered", "value": 1, "text": "Evolve a weapon with a gold Evolve card"},  # TUNING (not in GDD)
	{"id": "q_evolve3", "name": "Transfiguration", "kind": "ash", "target": "", "ash": 120, "type": "evolutions", "value": 3, "text": "Evolve 3 weapons in one run"},  # TUNING (not in GDD)
	{"id": "q_altars3", "name": "Altar Champion", "kind": "ash", "target": "", "ash": 100, "type": "altars_won", "value": 3, "text": "Win 3 altar challenges in one run"},  # TUNING (not in GDD)
	{"id": "q_relics8", "name": "Reliquary", "kind": "ash", "target": "", "ash": 100, "type": "relics", "value": 8, "text": "Hold 8 relics"},  # TUNING (not in GDD)
	{"id": "q_nospell", "name": "No Spells Needed", "kind": "ash", "target": "", "ash": 150, "type": "nospell_stages", "value": 2, "text": "Clear 2 stages holding no spell"},  # TUNING (not in GDD), GDD §9's example
	{"id": "q_kills5000", "name": "Mass Grave", "kind": "ash", "target": "", "ash": 120, "type": "kills", "value": 5000, "text": "Kill 5,000 enemies in one run"},  # TUNING (not in GDD)
	{"id": "q_reckoning3", "name": "Defy the End", "kind": "ash", "target": "", "ash": 150, "type": "reckoning_s", "value": 180, "text": "Survive 3:00 of the Reckoning"},  # TUNING (not in GDD)
	{"id": "q_coffins15", "name": "Fifteen Coffins", "kind": "ash", "target": "", "ash": 150, "type": "coffins", "value": 15, "text": "Open 15 coffins in one run"},  # TUNING (not in GDD), GDD §9's example
	{"id": "q_weapon30", "name": "Honed to a Point", "kind": "ash", "target": "", "ash": 150, "type": "weapon_level", "value": 30, "text": "Raise a weapon to Lv 30"},  # TUNING (not in GDD)
	# --- The long term: every character's victory, cursed victories, lifetime totals ---
	{"id": "q_win_oracle", "name": "The Oracle's Road", "kind": "ash", "target": "", "ash": 250, "type": "won_bone_oracle", "value": 1, "text": "Win a run as the Bone Oracle"},  # TUNING (not in GDD)
	{"id": "q_win_witch", "name": "The Witch's Harvest", "kind": "ash", "target": "", "ash": 250, "type": "won_wither_witch", "value": 1, "text": "Win a run as the Wither Witch"},  # TUNING (not in GDD)
	{"id": "q_win_hounds", "name": "The Pack's Hunt", "kind": "ash", "target": "", "ash": 250, "type": "won_houndmaster", "value": 1, "text": "Win a run as the Houndmaster"},  # TUNING (not in GDD)
	{"id": "q_win_cursed", "name": "Cursed Victory", "kind": "ash", "target": "", "ash": 300, "type": "won_curses", "value": 5, "text": "Win a run with 5 curse stacks"},  # TUNING (not in GDD)
	{"id": "q_life_runs10", "name": "Returning Soul", "kind": "ash", "target": "", "ash": 100, "type": "runs", "value": 10, "scope": "life", "text": "Play 10 runs"},  # TUNING (not in GDD)
	{"id": "q_life_kills10k", "name": "Ten Thousand Dead", "kind": "ash", "target": "", "ash": 100, "type": "kills", "value": 10000, "scope": "life", "text": "Kill 10,000 enemies in all"},  # TUNING (not in GDD)
	{"id": "q_life_steps500", "name": "Shade of the Barrows", "kind": "ash", "target": "", "ash": 100, "type": "grave_steps", "value": 500, "scope": "life", "text": "Grave Step 500 times in all"},  # TUNING (not in GDD)
	{"id": "q_life_coffins50", "name": "Coffin Collector", "kind": "ash", "target": "", "ash": 150, "type": "coffins", "value": 50, "scope": "life", "text": "Open 50 coffins in all"},  # TUNING (not in GDD)
	{"id": "q_life_jars200", "name": "Potter's Bane", "kind": "ash", "target": "", "ash": 150, "type": "jars", "value": 200, "scope": "life", "text": "Break 200 Coin Jars in all"},  # TUNING (not in GDD)
	{"id": "q_life_runs25", "name": "Undying Habit", "kind": "ash", "target": "", "ash": 200, "type": "runs", "value": 25, "scope": "life", "text": "Play 25 runs"},  # TUNING (not in GDD)
	{"id": "q_life_bosses10", "name": "Bane of the Covenant", "kind": "ash", "target": "", "ash": 200, "type": "boss_kills", "value": 10, "scope": "life", "text": "Defeat 10 stage bosses in all"},  # TUNING (not in GDD)
	{"id": "q_life_altars10", "name": "Altar Regular", "kind": "ash", "target": "", "ash": 200, "type": "altars_won", "value": 10, "scope": "life", "text": "Win 10 altar challenges in all"},  # TUNING (not in GDD)
	{"id": "q_life_kills100k", "name": "A Hundred Thousand", "kind": "ash", "target": "", "ash": 300, "type": "kills", "value": 100000, "scope": "life", "text": "Kill 100,000 enemies in all"},  # TUNING (not in GDD)
	{"id": "q_life_wins5", "name": "Five Times the End", "kind": "ash", "target": "", "ash": 400, "type": "won", "value": 5, "scope": "life", "text": "Win 5 runs"},  # TUNING (not in GDD)
]
