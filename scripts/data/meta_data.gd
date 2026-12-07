## MetaData: the numbers of the meta layer (GDD §9; §15.0 "Meta: Soul Ash, quests, the Ossuary,
## characters, the Codex"): the Soul Ash a run earns (SoulAsh reads these) and the Ossuary's shop
## (Ossuary reads its rows): flat upgrades through RunStats at run start, and the Reroll / Banish /
## Skip charges of the level-up screen. Nothing here changes how the necromancer moves.
##
## Pacing target, on paper (never tuned to the bot): a good run (Act I cleared, ~12,000 kills, three
## bosses, a few curses) earns ~1,000 Soul Ash, a death at 5:00 ~70; the quests pay ~6,300 once in
## all; the whole shop costs ~23,300. So the full Ossuary takes about 17 good runs plus the quests, or
## ~20 ordinary ones. Data only, no logic.
##
## Upgrade row keys:
##   id       String  the upgrade's id (saved with its level);
##   name     String  display name;
##   stat     int     the StatData.Stat it raises (-1 for a charge row);
##   flat     float   flat gain per level, in the stat's unit;
##   pct      float   pct gain per level (0.05 = +5%);
##   charge   String  "" or the level-up charge it adds one of per level: "reroll", "banish", "skip";
##   max      int     top level;
##   base     int     price of level 1, Soul Ash;
##   growth   float   each next level costs this many times the one before, ×;
##   text     String  the gain per level as the Ossuary writes it.
class_name MetaData
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")

# --- Soul Ash (GDD §9: "kills, bosses, depth reached, Pact stacks", kept on death) ---

## Soul Ash per enemy killed, Soul Ash.
const ASH_PER_KILL: float = 0.04  # TUNING (not in GDD): 25 kills = 1
## Soul Ash per stage boss killed, Soul Ash.
const ASH_PER_BOSS: int = 60  # TUNING (not in GDD)
## Soul Ash per miniboss killed, Soul Ash.
const ASH_PER_MINIBOSS: int = 15  # TUNING (not in GDD)
## Soul Ash per stage cleared (its portal taken), Soul Ash.
const ASH_PER_STAGE: int = 50  # TUNING (not in GDD)
## Soul Ash for a victory (the last stage's portal), Soul Ash.
const ASH_VICTORY: int = 150  # TUNING (not in GDD)
## Extra share of the run's Soul Ash per curse stack (the Pact's reward, GDD §9), 0.05 = +5%.
const ASH_PER_CURSE: float = 0.05  # TUNING (not in GDD)

# --- The Ossuary (GDD §9: "a small set of flat upgrades"; §5 Reroll / Banish / Skip) ---

## Every Ossuary row, in the shop's order: six flat upgrades, then the three charges.
const UPGRADES: Array[Dictionary] = [
	{"id": "vigor", "name": "Grave Vigor", "stat": S.Stat.MAX_HP, "flat": 8.0, "pct": 0.0, "charge": "", "max": 5, "base": 200, "growth": 1.5, "text": "+8 Max HP"},  # TUNING (not in GDD)
	{"id": "might", "name": "Necrotic Might", "stat": S.Stat.DAMAGE, "flat": 0.0, "pct": 0.04, "charge": "", "max": 5, "base": 300, "growth": 1.5, "text": "+4% Damage"},  # TUNING (not in GDD)
	{"id": "haste", "name": "Quickened Rites", "stat": S.Stat.ATTACK_SPEED, "flat": 0.0, "pct": 0.03, "charge": "", "max": 5, "base": 300, "growth": 1.5, "text": "+3% Attack Speed"},  # TUNING (not in GDD)
	{"id": "insight", "name": "Forbidden Insight", "stat": S.Stat.XP_GAIN, "flat": 0.0, "pct": 0.04, "charge": "", "max": 5, "base": 250, "growth": 1.5, "text": "+4% XP Gain"},  # TUNING (not in GDD)
	{"id": "reach", "name": "Soul Lodestone", "stat": S.Stat.PICKUP_RADIUS, "flat": 0.4, "pct": 0.0, "charge": "", "max": 5, "base": 150, "growth": 1.5, "text": "+0.4 m Pickup Radius"},  # TUNING (not in GDD)
	{"id": "fortune", "name": "Fate's Favour", "stat": S.Stat.LUCK, "flat": 0.04, "pct": 0.0, "charge": "", "max": 5, "base": 200, "growth": 1.5, "text": "+0.04 Luck"},  # TUNING (not in GDD)
	{"id": "reroll", "name": "Reroll", "stat": -1, "flat": 0.0, "pct": 0.0, "charge": "reroll", "max": 3, "base": 300, "growth": 1.8, "text": "+1 Reroll a run: redraw an offer"},  # GDD §5, numbers TUNING
	{"id": "banish", "name": "Banish", "stat": -1, "flat": 0.0, "pct": 0.0, "charge": "banish", "max": 3, "base": 300, "growth": 1.8, "text": "+1 Banish a run: a new item never offered again"},  # GDD §5, numbers TUNING
	{"id": "skip", "name": "Skip", "stat": -1, "flat": 0.0, "pct": 0.0, "charge": "skip", "max": 3, "base": 200, "growth": 1.8, "text": "+1 Skip a run: pass an offer"},  # GDD §5, numbers TUNING
]

## Soul Ash the debug menu's "+1000 Soul Ash" adds, Soul Ash.
const DEBUG_ASH: int = 1000  # TUNING (not in GDD), testing only
