## SpawnData: the depth's spawn timeline, the growth of enemy HP and damage with run
## time (GDD §7), and the Reckoning (GDD §8). Read by Spawner and
## Reckoning. Data only, no logic.
class_name SpawnData
extends RefCounted

## Steady streams. Each row spawns `kind` on the spawn ring at a rate ramping linearly
## from rate.x (at `from`) to rate.y (at `to`), enemies per second, while from <= elapsed < to.
## Rows add up; the Curse stat multiplies every rate by (1 + Curse). Optional keys: `pack` (enemies come in packs of
## this many, placed together by Spawner.spawn_pack(); the rate still counts enemies) and `stage_mult` (one rate
## multiplier per stage, run order: later stages lean on the kind more).
const STREAMS: Array[Dictionary] = [
	{"kind": "recruit", "from": 0.0, "to": 120.0, "rate": Vector2(2.0, 4.0)},  # TUNING (not in GDD)
	{"kind": "recruit", "from": 120.0, "to": 600.0, "rate": Vector2(4.0, 7.0)},  # TUNING (not in GDD); the M1 enemies' cut to 6 reverted (owner, Nov 30, 2026: do not tune difficulty to the bot)
	{"kind": "footman", "from": 120.0, "to": 600.0, "rate": Vector2(0.3, 2.0)},  # TUNING (not in GDD); the M1 enemies' cut to 1.7 reverted (owner, Nov 30, 2026)
	{"kind": "purifier", "from": 240.0, "to": 600.0, "rate": Vector2(0.3, 2.0)},  # TUNING (not in GDD)
	{"kind": "crossbowman", "from": 180.0, "to": 600.0, "rate": Vector2(0.1, 0.35)},  # TUNING (not in GDD)
	{"kind": "templar", "from": 300.0, "to": 600.0, "rate": Vector2(0.05, 0.2)},  # TUNING (not in GDD)
	{"kind": "elite_footman", "from": 210.0, "to": 600.0, "rate": Vector2(0.015, 0.03)},  # TUNING (not in GDD), an elite every ~65 s at first, ~33 s at the end
	{"kind": "elite_purifier", "from": 330.0, "to": 600.0, "rate": Vector2(0.015, 0.03)},  # TUNING (not in GDD)
	{"kind": "radiant_inquisitor", "from": 150.0, "to": 600.0, "rate": Vector2(0.05, 0.22)},  # TUNING (not in GDD), added Dec 3, 2026 (on top of the rest): one every ~20 s at first, ~5 s at the end
	{"kind": "banner_bearer", "from": 270.0, "to": 600.0, "rate": Vector2(0.025, 0.07)},  # TUNING (not in GDD), added Dec 3, 2026: one every ~40 s at first, ~14 s at the end
	{"kind": "zealot", "from": 45.0, "to": 600.0, "rate": Vector2(0.5, 2.4), "pack": 8, "stage_mult": [1.0, 1.25, 1.5]},  # TUNING (not in GDD), added Dec 7, 2026 (on top of the rest): a pack of 8 every ~16 s at first, ~3 s at the end
	{"kind": "acolyte", "from": 195.0, "to": 600.0, "rate": Vector2(0.06, 0.25), "stage_mult": [1.0, 1.3, 1.6]},  # TUNING (not in GDD), added Dec 7, 2026
	{"kind": "censer_angel", "from": 255.0, "to": 600.0, "rate": Vector2(0.03, 0.12), "stage_mult": [1.0, 1.5, 2.0]},  # TUNING (not in GDD), added Dec 7, 2026: one every ~30 s at first, ~8 s at the end (stage 1)
	{"kind": "shieldbearer", "from": 300.0, "to": 600.0, "rate": Vector2(0.03, 0.1), "stage_mult": [1.0, 1.5, 2.0]},  # TUNING (not in GDD), added Dec 7, 2026
]

## One-off packs. Each row spawns `count` of `kind` at once when elapsed reaches `at`, s (optional `pack`: in tight
## packs of that many, each round its own point of the spawn ring).
const WAVES: Array[Dictionary] = [
	{"kind": "footman", "at": 90.0, "count": 12},  # TUNING (not in GDD)
	{"kind": "purifier", "at": 210.0, "count": 25},  # TUNING (not in GDD)
	{"kind": "footman", "at": 330.0, "count": 30},  # TUNING (not in GDD)
	{"kind": "purifier", "at": 450.0, "count": 40},  # TUNING (not in GDD)
	{"kind": "footman", "at": 540.0, "count": 50},  # TUNING (not in GDD)
	{"kind": "banner_bearer", "at": 330.0, "count": 2},  # TUNING (not in GDD), added Dec 3, 2026: banners drive the 5:30 footman wave
	{"kind": "banner_bearer", "at": 540.0, "count": 3},  # TUNING (not in GDD), added Dec 3, 2026: and the 9:00 one
	{"kind": "cathedral_guardian", "at": 240.0, "count": 1},  # GDD §7: the miniboss roams from 4:00 elapsed
	{"kind": "zealot", "at": 150.0, "count": 24, "pack": 12},  # TUNING (not in GDD), added Dec 7, 2026: two packs of 12
	{"kind": "zealot", "at": 420.0, "count": 45, "pack": 15},  # TUNING (not in GDD), added Dec 7, 2026: three packs of 15
	{"kind": "shieldbearer", "at": 330.0, "count": 3},  # TUNING (not in GDD), added Dec 7, 2026: a shield line with the 5:30 footman wave
	{"kind": "censer_angel", "at": 480.0, "count": 4},  # TUNING (not in GDD), added Dec 7, 2026: a flight of four at 8:00
]

## A timeline row of this kind brings the stage row's "miniboss" kind instead (Spawner.row_kind()): one
## timeline serves an act whose stages each have their own miniboss.
const MINIBOSS_KIND: String = "@miniboss"  # TUNING (not in GDD)
## A pack's enemies stand on a golden-angle spiral this far apart (the n-th at PACK_SPACING × √n from its centre), m.
const PACK_SPACING: float = 0.85  # TUNING (not in GDD)
## Angle between two neighbours of a pack's spiral, rad (the golden angle: an even spread, no RNG).
const PACK_ANGLE_STEP: float = 2.39996  # TUNING (not in GDD)

## Enemy HP growth with run time: HP × (1 + HP_GROWTH × minutes elapsed), 1/min.
const HP_GROWTH: float = 0.15  # TUNING (not in GDD)
## Enemy contact damage growth with run time: damage × (1 + DAMAGE_GROWTH × minutes elapsed), 1/min.
const DAMAGE_GROWTH: float = 0.08  # TUNING (not in GDD)

# --- The Reckoning (GDD §8: escalating, near-unbeatable) -----------------------------

## What the Reckoning spawns at 0:00 on top of nothing (the streams end at 0:00). Each row
## spawns `kind` on the spawn ring at `rate` + `rate_growth` × seconds since 0:00, enemies/s.
## Rows add up; the Curse stat does not touch them.
const RECKONING_STREAMS: Array[Dictionary] = [
	{"kind": "executioner", "rate": 1.0, "rate_growth": 0.1},  # TUNING (not in GDD), N1's Inquisitors of the End
	{"kind": "footman", "rate": 6.0, "rate_growth": 0.3},  # TUNING (not in GDD), the crowd that hems the necromancer in
]
## HP and damage multiplier of Reckoning enemies at 0:00, × (on top of the run-time growth).
const RECKONING_MULT: float = 1.5  # TUNING (not in GDD)
## The multiplier grows by this factor every minute past 0:00, × per minute.
const RECKONING_MULT_GROWTH: float = 4.0  # TUNING (not in GDD)
## Executioners walk this much faster for every second past 0:00, m/s per s (enemies always advance; at last they catch a hop chain).
const RECKONING_SPEED_GROWTH: float = 0.15  # TUNING (not in GDD)
## Fastest an executioner walks, m/s (a perfect hop chain settles near 28, GDD §15.0).
const RECKONING_SPEED_CAP: float = 30.0  # TUNING (not in GDD)
## The kind whose speed the Reckoning ramps (others keep their row's speed).
const RECKONING_FAST_KIND: String = "executioner"  # TUNING (not in GDD)
