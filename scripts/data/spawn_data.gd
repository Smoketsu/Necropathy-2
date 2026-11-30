## SpawnData: the depth's spawn timeline, the growth of enemy HP and damage with run
## time (GDD §7), and the placeholder Reckoning (GDD §8). Read by Spawner and
## Reckoning. Data only, no logic.
class_name SpawnData
extends RefCounted

## Steady streams. Each row spawns `kind` on the spawn ring at a rate ramping linearly
## from rate.x (at `from`) to rate.y (at `to`), enemies per second, while from <= elapsed < to.
## Rows add up; the Curse stat multiplies every rate by (1 + Curse).
const STREAMS: Array[Dictionary] = [
	{"kind": "recruit", "from": 0.0, "to": 120.0, "rate": Vector2(2.0, 4.0)},  # TUNING (not in GDD)
	{"kind": "recruit", "from": 120.0, "to": 600.0, "rate": Vector2(4.0, 7.0)},  # TUNING (not in GDD)
	{"kind": "footman", "from": 120.0, "to": 600.0, "rate": Vector2(0.3, 2.0)},  # TUNING (not in GDD)
	{"kind": "purifier", "from": 240.0, "to": 600.0, "rate": Vector2(0.3, 2.0)},  # TUNING (not in GDD)
]

## One-off packs. Each row spawns `count` of `kind` at once when elapsed reaches `at`, s.
const WAVES: Array[Dictionary] = [
	{"kind": "footman", "at": 90.0, "count": 12},  # TUNING (not in GDD)
	{"kind": "purifier", "at": 210.0, "count": 25},  # TUNING (not in GDD)
	{"kind": "footman", "at": 330.0, "count": 30},  # TUNING (not in GDD)
	{"kind": "purifier", "at": 450.0, "count": 40},  # TUNING (not in GDD)
	{"kind": "footman", "at": 540.0, "count": 50},  # TUNING (not in GDD)
]

## Enemy HP growth with run time: HP × (1 + HP_GROWTH × minutes elapsed), 1/min.
const HP_GROWTH: float = 0.15  # TUNING (not in GDD)
## Enemy contact damage growth with run time: damage × (1 + DAMAGE_GROWTH × minutes elapsed), 1/min.
const DAMAGE_GROWTH: float = 0.08  # TUNING (not in GDD)

# --- The Reckoning (placeholder until the boss work replaces it) ----------------------

## Kind the placeholder Reckoning floods the map with.
const RECKONING_KIND: String = "footman"  # TUNING (not in GDD)
## Enemies per second the placeholder Reckoning spawns (on top of nothing: the streams end at 0:00).
const RECKONING_RATE: float = 25.0  # TUNING (not in GDD)
## HP and contact damage multiplier of Reckoning enemies, × (near-unbeatable, GDD §8).
const RECKONING_MULT: float = 8.0  # TUNING (not in GDD)
