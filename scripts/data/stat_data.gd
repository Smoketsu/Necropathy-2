## StatData: the run stats of GDD §6 (the twelve tome lines) as ids, base values and
## names, read by RunStats (the one stat path), the tomes, the HUD and the autotest.
## Data only, no logic.
class_name StatData
extends RefCounted

## Run stat ids (GDD §6). Every modifier names one of these.
enum Stat {
	DAMAGE,         ## × on every weapon's damage (base 1).
	ATTACK_SPEED,   ## × on every weapon's attack rate; intervals are divided by it (base 1).
	AREA,           ## × on blast and hit radii (base 1).
	DURATION,       ## × on how long effects last (base 1).
	MAX_HP,         ## the necromancer's maximum health, HP (base PLAYER_MAX_HP).
	MOVE_SPEED,     ## × on RUN_SPEED only; no other movement value changes (base 1).
	PICKUP_RADIUS,  ## distance at which crystals and gold fly to the necromancer, m (base 3).
	LUCK,           ## raises the odds of the better card rarities, 0+ (base 0).
	XP_GAIN,        ## × on soul crystal XP (base 1).
	GHOST_COUNT,    ## extra ghosts per summon class, ghosts (base 0; read rounded down).
	STRIKE_RANGE,   ## × on the range ghosts pick targets in (base 1).
	CURSE,          ## more enemies for more reward: spawn rate and gold × (1 + curse), 0+ (base 0).
}

## Number of run stats (size of Stat).
const COUNT: int = 12

## Base value of each stat, indexed by Stat (before any modifier).
const BASE: Array[float] = [
	1.0,    # DAMAGE  # GDD §6
	1.0,    # ATTACK_SPEED  # GDD §6
	1.0,    # AREA  # GDD §6
	1.0,    # DURATION  # GDD §6
	100.0,  # MAX_HP  # GDD §3 PLAYER_MAX_HP
	1.0,    # MOVE_SPEED  # GDD §6
	3.0,    # PICKUP_RADIUS  # GDD §3
	0.0,    # LUCK  # GDD §5
	1.0,    # XP_GAIN  # GDD §6
	0.0,    # GHOST_COUNT  # GDD §4
	1.0,    # STRIKE_RANGE  # GDD §4
	0.0,    # CURSE  # GDD §6
]

## Ceiling of each stat's value, indexed by Stat (INF = none), applied once in RunStats.add() to every
## source (tomes, relics, fonts, mounds). Added Dec 4, 2026 with the tomes to Lv 99 (GDD §15.0 "Levels to 50
## and 99"): set where an unbounded stat breaks the game (attack speed against MIN_INTERVAL, the ghost count
## against the screen, a pickup radius past the screen, Luck past any meaning, Curse past playable spawn
## rates); each sits above what Lv 5 of its tome gives today with common cards.
const CAP: Array[float] = [
	INF,    # DAMAGE  # TUNING (not in GDD)
	2.5,    # ATTACK_SPEED  # TUNING (not in GDD)
	3.0,    # AREA  # TUNING (not in GDD)
	3.0,    # DURATION  # TUNING (not in GDD)
	INF,    # MAX_HP  # TUNING (not in GDD)
	INF,    # MOVE_SPEED  # TUNING (not in GDD): its tome stops at Lv 5 instead (TomeData "max_level")
	20.0,   # PICKUP_RADIUS  # TUNING (not in GDD)
	4.0,    # LUCK  # TUNING (not in GDD)
	3.0,    # XP_GAIN  # TUNING (not in GDD)
	8.0,    # GHOST_COUNT  # TUNING (not in GDD)
	2.5,    # STRIKE_RANGE  # TUNING (not in GDD)
	2.0,    # CURSE  # TUNING (not in GDD)
]

## Display name of each stat, indexed by Stat.
const NAMES: Array[String] = [
	"Damage", "Attack Speed", "Area", "Duration", "Max HP", "Move Speed",
	"Pickup Radius", "Luck", "XP Gain", "Ghost Count", "Strike Range", "Curse",
]
