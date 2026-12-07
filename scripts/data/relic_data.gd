## RelicData: the relics (GDD §6 "Relics come from coffins and bosses, have a rarity,
## and stack without limit"; M1 asks for 15, 19 since Dec 3, 2026, 40 since Dec 7, 2026). One row each. A relic is either a stat
## line (RunStats.add() with `flat` / `pct` / `mult`, applied again for every copy) or
## a triggered effect named by `effect` and run by Relics with the copies held as its
## strength. Adding a stat relic is one row here and its icon. Read by Relics, Coffin,
## the HUD and the autotest. Data only, no logic.
##
## Row keys:
##   id      String  unique id (the autotest and the HUD's counts use it);
##   name    String  HUD name;
##   desc    String  one-line effect text;
##   rarity  int     0 common, 1 rare, 2 epic, 3 legendary (RELIC_RARITY_ODDS picks it);
##   icon    String  32×32 icon path (N1's relic icons);
##   stats   Array   stat lines, each [StatData.Stat, flat, pct, mult] (mult 1.0 = none); may be empty;
##   effect  String  "" or a triggered effect: "cheap_coffins", "regen", "speed_damage", "speed_nova",
##                   "hop_volley", "step_burst", "sled", "slide_magnet"; since Dec 7, 2026 (GDD §15.0 "Relics to 40")
##                   "hop_quake", "jar_gold", "curse_damage", "coffin_heal", "ghost_nova", "portal_heal", "step_fury",
##                   "slide_regen", "kill_tally", "font_speed", "mound_time", "reckoning_damage", "speed_haste",
##                   "evo_damage", "synergy_haste", "altar_short", "low_hp_damage", "elite_damage", "air_guard",
##                   "gold_damage", "chain" (each one's numbers below; every copy adds its step again, linearly, unless
##                   its constant names a cap).
class_name RelicData
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")

## Chance of a common / rare / epic / legendary relic before Luck, % (Luck raises the last three
## the way it does for cards, RunData.LUCK_RARITY_SCALE).
const RELIC_RARITY_ODDS: Array[float] = [60.0, 28.0, 10.0, 2.0]  # GDD §6
## Chance an elite (EnemyData row "elite") also gives a random relic when it dies, 0..1.
const ELITE_RELIC_CHANCE: float = 0.15  # TUNING (not in GDD)

## Mourner's Bell: each copy multiplies coffin prices by this, × (0.8 = 20% less).
const BELL_COST_MULT: float = 0.8  # GDD §6 "coffins cost 20% less"
## Lich's Phylactery: healing per copy, HP/s.
const PHYLACTERY_REGEN: float = 0.5  # TUNING (not in GDD)
## Fallen Halo: Damage gained per copy per m/s of horizontal speed, share (0.01 = +1%).
const HALO_DAMAGE_PER_MPS: float = 0.01  # GDD §6 "+1% damage per m/s of speed"
## Fallen Halo: the bonus moves in whole steps of this many m/s (so the stat is not rewritten every tick), m/s.
const HALO_STEP: float = 1.0  # TUNING (not in GDD)
## Black Banner: the nova fires only while horizontal speed is at least this, m/s.
const BANNER_MIN_SPEED: float = 15.0  # TUNING (not in GDD)
## Black Banner: time between novas, s.
const BANNER_INTERVAL: float = 2.0  # TUNING (not in GDD)
## Black Banner: nova radius, m (× Area).
const BANNER_RADIUS: float = 4.0  # TUNING (not in GDD)
## Black Banner: nova damage per copy, HP (× Damage).
const BANNER_DAMAGE: float = 30.0  # TUNING (not in GDD)

## Leaper's Skull: a volley fires on every this-many-th chained hop of the run, hops.
const LEAPER_HOPS: int = 5  # GDD §6 "every 5th hop fires a free Shadow Bolt volley"
## Leaper's Skull: bolts in one volley per copy, count (each at a different one of the nearest enemies).
const LEAPER_BOLTS: int = 4  # TUNING (not in GDD)
## Leaper's Skull: damage of one bolt, HP (× Damage).
const LEAPER_DAMAGE: float = 25.0  # TUNING (not in GDD), a Lv 1 Shadow Bolt's
## Leaper's Skull: farthest enemy a volley aims at, m.
const LEAPER_RANGE: float = 20.0  # TUNING (not in GDD), = Shadow Bolt's range
## Leaper's Skull: bolt flight speed, m/s.
const LEAPER_SPEED: float = 22.0  # TUNING (not in GDD), = Shadow Bolt's
## Leaper's Skull: bolt lifetime, s.
const LEAPER_LIFE: float = 1.6  # TUNING (not in GDD), = Shadow Bolt's
## Leaper's Skull: bolt homing turn rate, rad/s.
const LEAPER_TURN: float = 8.0  # TUNING (not in GDD), = Shadow Bolt's
## Leaper's Skull: bolt hit radius, m.
const LEAPER_HIT_RADIUS: float = 0.7  # TUNING (not in GDD), = Shadow Bolt's
## Leaper's Skull: the bolts' sprite.
const LEAPER_SPRITE: String = "res://assets/sprites/shadow_bolt.png"  # TUNING (not in GDD)
## Shroud of the Step: damage of the soul burst a Grave Step leaves where it began, per copy, HP (× Damage).
const STEP_BURST_DAMAGE: float = 40.0  # TUNING (not in GDD)
## Shroud of the Step: radius of that burst, m (× Area).
const STEP_BURST_RADIUS: float = 3.5  # TUNING (not in GDD)
## Sled of Ribs: least horizontal speed at which a slide cuts, m/s.
const SLED_MIN_SPEED: float = 12.0  # TUNING (not in GDD)
## Sled of Ribs: an enemy whose body centre comes within this of the sliding necromancer's is cut, m (× Area).
const SLED_RADIUS: float = 1.4  # TUNING (not in GDD)
## Sled of Ribs: damage of one cut per copy, HP (× Damage).
const SLED_DAMAGE: float = 25.0  # TUNING (not in GDD)
## Sled of Ribs: least time before the same enemy is cut again, s.
const SLED_REHIT: float = 0.5  # TUNING (not in GDD)
## Gravedigger's Lodestone: Pickup Radius multiplier while sliding with one copy, × (each copy adds this minus 1).
const LODESTONE_MULT: float = 3.0  # TUNING (not in GDD)

# --- The 21 relics of Dec 7, 2026 (GDD §6 "where builds break", §15.0 "Relics to 40") ---------------------------
# Every effect is per copy and linear (n copies = n steps) unless a cap or a soft cap is named.

## Gravel Heel: each chained hop's landing cracks the ground: damage per copy, HP (× Damage).
const QUAKE_DAMAGE: float = 12.0  # TUNING (not in GDD)
## Gravel Heel: radius of that crack round the feet, m (× Area; a ground strike: fliers high up are not hit).
const QUAKE_RADIUS: float = 2.5  # TUNING (not in GDD)
## Potter's Glove: extra gold coins a broken Coin Jar spills per copy, coins.
const GLOVE_COINS: int = 1  # TUNING (not in GDD)
## Cursed Tooth: Damage per curse stack per copy, share (0.04 = +4%).
const TOOTH_DAMAGE: float = 0.04  # TUNING (not in GDD)
## Coffin Nail: HP healed per copy when a coffin is opened (bought or free), HP.
const NAIL_HEAL: float = 15.0  # TUNING (not in GDD)
## Drummer's Femur: a nova fires on every this-many-th ghost attack of the run, attacks.
const FEMUR_EVERY: int = 15  # TUNING (not in GDD)
## Drummer's Femur: nova damage per copy, HP (× Damage).
const FEMUR_DAMAGE: float = 20.0  # TUNING (not in GDD)
## Drummer's Femur: nova radius round the necromancer's body centre, m (× Area).
const FEMUR_RADIUS: float = 3.0  # TUNING (not in GDD)
## Portal Shard: extra share of max HP a portal heals per copy, share (added to StageData.PORTAL_HEAL).
const SHARD_HEAL: float = 0.15  # TUNING (not in GDD)
## Bloodied Spur: Damage per copy for a while after each Grave Step, share.
const SPUR_DAMAGE: float = 0.2  # TUNING (not in GDD)
## Bloodied Spur: how long that lasts after the step, s.
const SPUR_TIME: float = 2.0  # TUNING (not in GDD)
## Slide Salve: healing per copy while sliding, HP/s.
const SALVE_REGEN: float = 1.0  # TUNING (not in GDD)
## Reaper's Tally: a step comes on every this-many-th kill of the run, kills.
const TALLY_EVERY: int = 500  # TUNING (not in GDD)
## Reaper's Tally: Damage per step per copy, share (kept for the run; ~+10% per copy after one stage, ~+30% after three).
const TALLY_DAMAGE: float = 0.01  # TUNING (not in GDD)
## Font Water: extra Soul Font fill rate per copy, share (0.25 = 25% faster).
const FONT_WATER_RATE: float = 0.25  # TUNING (not in GDD)
## Barrow Dirt: extra grave-mound ghost time per copy, share.
const BARROW_TIME: float = 0.5  # TUNING (not in GDD)
## Last Rites: Damage per copy while the Reckoning lasts, share.
const RITES_DAMAGE: float = 0.3  # TUNING (not in GDD)
## Racing Heart: least horizontal speed for its bonus, m/s.
const HEART_MIN_SPEED: float = 20.0  # TUNING (not in GDD)
## Racing Heart: Attack Speed per copy above that speed, share.
const HEART_HASTE: float = 0.15  # TUNING (not in GDD)
## Alchemist's Dregs: Damage per evolved weapon per copy, share.
const DREGS_DAMAGE: float = 0.06  # TUNING (not in GDD)
## Twin Bones: Attack Speed per active army synergy per copy, share.
const TWIN_HASTE: float = 0.06  # TUNING (not in GDD)
## Alchemist's Dregs and Twin Bones: their counts are read every this many ticks, ticks (cheap; deterministic).
const SLOW_READ_TICKS: int = 30  # TUNING (not in GDD)
## Altar Ember: seconds an altar challenge is shortened per copy, s.
const EMBER_CUT: float = 4.0  # TUNING (not in GDD)
## Altar Ember: the shortest a challenge gets, s (the cap on stacking).
const EMBER_MIN_TIME: float = 10.0  # TUNING (not in GDD)
## Martyr's Ember: its bonus is on below this share of max HP, 0..1.
const MARTYR_HP: float = 0.4  # TUNING (not in GDD)
## Martyr's Ember: Damage per copy while low, share.
const MARTYR_DAMAGE: float = 0.25  # TUNING (not in GDD)
## Trophy Hook: extra damage taken by elites, the miniboss and stage bosses per copy, share.
const HOOK_DAMAGE: float = 0.12  # TUNING (not in GDD)
## Featherbone: damage taken while airborne is × this per copy (soft cap: 0.88^n), ×.
const FEATHER_MULT: float = 0.88  # TUNING (not in GDD)
## Featherbone: the least that multiplier gets with any number of copies, ×.
const FEATHER_FLOOR: float = 0.3  # TUNING (not in GDD)
## Featherbone: the feet count as airborne this far above the ground, m (a hop's apex is ~1 m).
const FEATHER_CLEAR: float = 0.4  # TUNING (not in GDD)
## Miser's Skull: Damage per MISER_STEP gold held per copy, share.
const MISER_DAMAGE: float = 0.01  # TUNING (not in GDD)
## Miser's Skull: gold per step, gold.
const MISER_STEP: int = 10  # TUNING (not in GDD)
## Miser's Skull: the most Damage it gives per copy, share (the cap on hoarding).
const MISER_CAP: float = 0.4  # TUNING (not in GDD)
## Ouroboros Vertebra: share of each hit's damage that chains to the nearest other enemy per copy (GDD §6 "strikes chain once").
const CHAIN_SHARE: float = 0.3  # GDD §6 (the example), share TUNING
## Ouroboros Vertebra: the most share with any number of copies, 0..1.
const CHAIN_CAP: float = 1.0  # TUNING (not in GDD)
## Ouroboros Vertebra: farthest the chain leaps from the struck enemy's body centre, m.
const CHAIN_RANGE: float = 5.0  # TUNING (not in GDD)

## Every relic, in a fixed order (the order the roll and the HUD walk them in).
const ROWS: Array[Dictionary] = [
	{"id": "tallow_candle", "name": "Tallow Candle", "desc": "+10% Area", "rarity": 0, "icon": "res://assets/icons/relic_tallow_candle.png", "stats": [[S.Stat.AREA, 0.0, 0.10, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "war_drum", "name": "War Drum", "desc": "+8% Attack Speed", "rarity": 0, "icon": "res://assets/icons/relic_war_drum.png", "stats": [[S.Stat.ATTACK_SPEED, 0.0, 0.08, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "bone_abacus", "name": "Bone Abacus", "desc": "+10% XP Gain", "rarity": 0, "icon": "res://assets/icons/relic_bone_abacus.png", "stats": [[S.Stat.XP_GAIN, 0.0, 0.10, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "grave_lantern", "name": "Grave Lantern", "desc": "+1 m Pickup Radius", "rarity": 0, "icon": "res://assets/icons/relic_grave_lantern.png", "stats": [[S.Stat.PICKUP_RADIUS, 1.0, 0.0, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "leaden_shroud", "name": "Leaden Shroud", "desc": "+15 Max HP", "rarity": 0, "icon": "res://assets/icons/relic_leaden_shroud.png", "stats": [[S.Stat.MAX_HP, 15.0, 0.0, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "shade_cloak", "name": "Shade Cloak", "desc": "+6% Move Speed", "rarity": 1, "icon": "res://assets/icons/relic_shade_cloak.png", "stats": [[S.Stat.MOVE_SPEED, 0.0, 0.06, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "seers_eye", "name": "Seer's Eye", "desc": "+0.15 Luck", "rarity": 1, "icon": "res://assets/icons/relic_seers_eye.png", "stats": [[S.Stat.LUCK, 0.15, 0.0, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "martyrs_nail", "name": "Martyr's Nail", "desc": "+12% Damage", "rarity": 1, "icon": "res://assets/icons/relic_martyrs_nail.png", "stats": [[S.Stat.DAMAGE, 0.0, 0.12, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "mourners_bell", "name": "Mourner's Bell", "desc": "Coffins cost 20% less", "rarity": 1, "icon": "res://assets/icons/relic_mourners_bell.png", "stats": [], "effect": "cheap_coffins"},  # GDD §6
	{"id": "black_banner", "name": "Black Banner", "desc": "Above 15 m/s, a soul nova every 2 s", "rarity": 1, "icon": "res://assets/icons/relic_black_banner.png", "stats": [], "effect": "speed_nova"},  # TUNING (not in GDD)
	{"id": "hollow_crown", "name": "Hollow Crown", "desc": "x1.15 Damage", "rarity": 2, "icon": "res://assets/icons/relic_hollow_crown.png", "stats": [[S.Stat.DAMAGE, 0.0, 0.0, 1.15]], "effect": ""},  # TUNING (not in GDD)
	{"id": "bone_flute", "name": "Bone Flute", "desc": "+1 Ghost Count", "rarity": 2, "icon": "res://assets/icons/relic_bone_flute.png", "stats": [[S.Stat.GHOST_COUNT, 1.0, 0.0, 1.0]], "effect": ""},  # TUNING (not in GDD)
	{"id": "lichs_phylactery", "name": "Lich's Phylactery", "desc": "Heal 0.5 HP per second", "rarity": 2, "icon": "res://assets/icons/relic_lichs_phylactery.png", "stats": [], "effect": "regen"},  # TUNING (not in GDD)
	{"id": "fallen_halo", "name": "Fallen Halo", "desc": "+1% Damage per m/s of speed", "rarity": 3, "icon": "res://assets/icons/relic_fallen_halo.png", "stats": [], "effect": "speed_damage"},  # GDD §6
	{"id": "step_shroud", "name": "Shroud of the Step", "desc": "Each Grave Step leaves a soul burst where it began", "rarity": 0, "icon": "res://assets/icons/relic_step_shroud.png", "stats": [], "effect": "step_burst"},  # TUNING (not in GDD), added Dec 3, 2026
	{"id": "leapers_skull", "name": "Leaper's Skull", "desc": "Every 5th chained hop fires a volley of soul bolts", "rarity": 1, "icon": "res://assets/icons/relic_leapers_skull.png", "stats": [], "effect": "hop_volley"},  # GDD §6, added Dec 3, 2026
	{"id": "sled_ribs", "name": "Sled of Ribs", "desc": "Sliding at 12+ m/s cuts every enemy you pass through", "rarity": 1, "icon": "res://assets/icons/relic_sled_ribs.png", "stats": [], "effect": "sled"},  # TUNING (not in GDD), added Dec 3, 2026
	{"id": "lodestone", "name": "Gravedigger's Lodestone", "desc": "x3 Pickup Radius while sliding", "rarity": 2, "icon": "res://assets/icons/relic_lodestone.png", "stats": [], "effect": "slide_magnet"},  # TUNING (not in GDD), added Dec 3, 2026
	{"id": "deathlords_seal", "name": "Deathlord's Seal", "desc": "x1.1 Damage and Attack Speed", "rarity": 3, "icon": "res://assets/icons/relic_deathlords_seal.png", "stats": [[S.Stat.DAMAGE, 0.0, 0.0, 1.1], [S.Stat.ATTACK_SPEED, 0.0, 0.0, 1.1]], "effect": ""},  # TUNING (not in GDD)
	{"id": "gravel_heel", "name": "Gravel Heel", "desc": "Each chained hop's landing cracks the ground round you", "rarity": 0, "icon": "res://assets/icons/relic_gravel_heel.png", "stats": [], "effect": "hop_quake"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "potters_glove", "name": "Potter's Glove", "desc": "Coin Jars spill +1 gold", "rarity": 0, "icon": "res://assets/icons/relic_potters_glove.png", "stats": [], "effect": "jar_gold"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "cursed_tooth", "name": "Cursed Tooth", "desc": "+4% Damage per curse stack", "rarity": 0, "icon": "res://assets/icons/relic_cursed_tooth.png", "stats": [], "effect": "curse_damage"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "coffin_nail", "name": "Coffin Nail", "desc": "Opening a coffin heals 15 HP", "rarity": 0, "icon": "res://assets/icons/relic_coffin_nail.png", "stats": [], "effect": "coffin_heal"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "drummers_femur", "name": "Drummer's Femur", "desc": "Every 15th ghost attack, a soul nova round you", "rarity": 0, "icon": "res://assets/icons/relic_drummers_femur.png", "stats": [], "effect": "ghost_nova"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "portal_shard", "name": "Portal Shard", "desc": "A portal heals 15% more of your max HP", "rarity": 0, "icon": "res://assets/icons/relic_portal_shard.png", "stats": [], "effect": "portal_heal"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "bloodied_spur", "name": "Bloodied Spur", "desc": "+20% Damage for 2 s after a Grave Step", "rarity": 0, "icon": "res://assets/icons/relic_bloodied_spur.png", "stats": [], "effect": "step_fury"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "slide_salve", "name": "Slide Salve", "desc": "Heal 1 HP per second while sliding", "rarity": 0, "icon": "res://assets/icons/relic_slide_salve.png", "stats": [], "effect": "slide_regen"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "reapers_tally", "name": "Reaper's Tally", "desc": "Every 500th kill: +1% Damage for the run", "rarity": 0, "icon": "res://assets/icons/relic_reapers_tally.png", "stats": [], "effect": "kill_tally"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "font_water", "name": "Font Water", "desc": "Soul Fonts fill 25% faster", "rarity": 0, "icon": "res://assets/icons/relic_font_water.png", "stats": [], "effect": "font_speed"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "barrow_dirt", "name": "Barrow Dirt", "desc": "Grave mound ghosts last 50% longer", "rarity": 0, "icon": "res://assets/icons/relic_barrow_dirt.png", "stats": [], "effect": "mound_time"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "last_rites", "name": "Last Rites", "desc": "+30% Damage during the Reckoning", "rarity": 0, "icon": "res://assets/icons/relic_last_rites.png", "stats": [], "effect": "reckoning_damage"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "racing_heart", "name": "Racing Heart", "desc": "Above 20 m/s, +15% Attack Speed", "rarity": 1, "icon": "res://assets/icons/relic_racing_heart.png", "stats": [], "effect": "speed_haste"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "alchemists_dregs", "name": "Alchemist's Dregs", "desc": "+6% Damage per evolved weapon", "rarity": 1, "icon": "res://assets/icons/relic_alchemists_dregs.png", "stats": [], "effect": "evo_damage"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "twin_bones", "name": "Twin Bones", "desc": "+6% Attack Speed per active army synergy", "rarity": 1, "icon": "res://assets/icons/relic_twin_bones.png", "stats": [], "effect": "synergy_haste"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "altar_ember", "name": "Altar Ember", "desc": "Altar challenges are 4 s shorter (10 s at least)", "rarity": 1, "icon": "res://assets/icons/relic_altar_ember.png", "stats": [], "effect": "altar_short"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "martyrs_ember", "name": "Martyr's Ember", "desc": "Below 40% HP, +25% Damage", "rarity": 1, "icon": "res://assets/icons/relic_martyrs_ember.png", "stats": [], "effect": "low_hp_damage"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "trophy_hook", "name": "Trophy Hook", "desc": "Elites, the miniboss and bosses take +12% damage", "rarity": 1, "icon": "res://assets/icons/relic_trophy_hook.png", "stats": [], "effect": "elite_damage"},  # TUNING (not in GDD), added Dec 7, 2026
	{"id": "featherbone", "name": "Featherbone", "desc": "Take 12% less damage while airborne", "rarity": 2, "icon": "res://assets/icons/relic_featherbone.png", "stats": [], "effect": "air_guard"},  # TUNING (not in GDD), added Dec 7, 2026 (quest-locked)
	{"id": "miser_skull", "name": "Miser's Skull", "desc": "+1% Damage per 10 gold held (up to +40%)", "rarity": 2, "icon": "res://assets/icons/relic_miser_skull.png", "stats": [], "effect": "gold_damage"},  # TUNING (not in GDD), added Dec 7, 2026 (quest-locked)
	{"id": "ouroboros", "name": "Ouroboros Vertebra", "desc": "Every hit chains once to the nearest enemy for 30% of its damage", "rarity": 3, "icon": "res://assets/icons/relic_ouroboros.png", "stats": [], "effect": "chain"},  # GDD §6 "strikes chain once", added Dec 7, 2026 (quest-locked)
]
