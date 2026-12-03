## RelicData: the relics (GDD §6 "Relics come from coffins and bosses, have a rarity,
## and stack without limit"; M1 asks for 15, 19 since Dec 3, 2026). One row each. A relic is either a stat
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
##                   "hop_volley", "step_burst", "sled", "slide_magnet".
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
]
