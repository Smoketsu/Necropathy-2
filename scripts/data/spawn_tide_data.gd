## SpawnTideData: Act II's spawn timeline (the Black Tide; GDD §15.0 "Acts: Act II, the Black Tide"), in
## SpawnData's shape (STREAMS, WAVES, RECKONING_STREAMS; the growth, pack spacing and Reckoning numbers stay
## SpawnData's). Spawner and Reckoning read it through ActData's "timeline".
##
## *** PLACEHOLDER TABLE ***: until the pirate kinds exist it fields the Covenant's kinds with Act II's pacing,
## ONE ROW PER ROLE (fodder, fast fodder, ranged, heavy, flier, shielded, support, hazard-maker, elites,
## miniboss). Each row's comment names the N1 Black Tide kind meant to replace it: the kinds agent swaps the
## "kind" id in this one file (and adds the EnemyData row), nothing else. Act II's pacing against Act I's:
## the crews board sooner and in bigger packs (fast fodder from 0:30, the first musket line at 1:30), the
## heavies come later but harder, and the act's miniboss (the stage row's "miniboss", "@miniboss") roams
## from 3:45 (Act I: 4:00). Data only, no logic.
class_name SpawnTideData
extends RefCounted

## Steady streams (SpawnData.STREAMS's keys: kind, from, to, rate, optional pack and stage_mult).
const STREAMS: Array[Dictionary] = [
	# Fodder. Replace with "deckhand" (N1 Deckhand: the crew, cutlass and boots).
	{"kind": "recruit", "from": 0.0, "to": 120.0, "rate": Vector2(2.2, 4.4)},  # TUNING (not in GDD) PLACEHOLDER
	{"kind": "recruit", "from": 120.0, "to": 600.0, "rate": Vector2(4.4, 7.5)},  # TUNING (not in GDD) PLACEHOLDER
	# Fast fodder, in packs (a boarding party). Replace with "powder_runner" (N1 Powder Runner: the keg carrier) or "reef_shark".
	{"kind": "zealot", "from": 30.0, "to": 600.0, "rate": Vector2(0.6, 2.6), "pack": 10, "stage_mult": [1.0, 1.25, 1.5]},  # TUNING (not in GDD) PLACEHOLDER
	# Ranged. Replace with "musketeer" (N1 Musketeer: ranged fodder, ordinary shots).
	{"kind": "acolyte", "from": 90.0, "to": 600.0, "rate": Vector2(0.08, 0.32), "stage_mult": [1.0, 1.3, 1.6]},  # TUNING (not in GDD) PLACEHOLDER
	# Heavy ranged. Replace with "gunnery_mate"'s crew gun or a "swivel gunner" (N1 Gunnery Mate's crossbow role).
	{"kind": "crossbowman", "from": 180.0, "to": 600.0, "rate": Vector2(0.1, 0.35)},  # TUNING (not in GDD) PLACEHOLDER
	# Heavy. Replace with "boarding_bruiser" (N1 Boarding Bruiser: slow, tough).
	{"kind": "footman", "from": 150.0, "to": 600.0, "rate": Vector2(0.4, 2.2)},  # TUNING (not in GDD) PLACEHOLDER
	{"kind": "templar", "from": 330.0, "to": 600.0, "rate": Vector2(0.06, 0.24)},  # TUNING (not in GDD) PLACEHOLDER: replace with "swashbuckler" (N1 Swashbuckler: the duellist)
	# Flier. N1's Black Tide has no flier: replace with a new low flier (a "gull swarm" or the "ghost_longboat" sprite as a drifting wreck).
	{"kind": "censer_angel", "from": 210.0, "to": 600.0, "rate": Vector2(0.04, 0.14), "stage_mult": [1.0, 1.5, 2.0]},  # TUNING (not in GDD) PLACEHOLDER
	# Shielded. Replace with "hull_crab" (N1 Hull Crab: an armoured front).
	{"kind": "shieldbearer", "from": 270.0, "to": 600.0, "rate": Vector2(0.04, 0.12), "stage_mult": [1.0, 1.5, 2.0]},  # TUNING (not in GDD) PLACEHOLDER
	# Support. Replace with "boatswain" (N1 Boatswain: the bellow hastens and shields the crew).
	{"kind": "banner_bearer", "from": 240.0, "to": 600.0, "rate": Vector2(0.03, 0.08)},  # TUNING (not in GDD) PLACEHOLDER
	# Hazard-maker. Replace with "voodoo_navigator" (N1 Voodoo Navigator: curses the ground) or "grappler".
	{"kind": "radiant_inquisitor", "from": 120.0, "to": 600.0, "rate": Vector2(0.06, 0.24)},  # TUNING (not in GDD) PLACEHOLDER
	# Elites. Replace with gold-outlined pirate elites (e.g. "elite_bruiser", "elite_runner").
	{"kind": "elite_footman", "from": 195.0, "to": 600.0, "rate": Vector2(0.018, 0.035)},  # TUNING (not in GDD) PLACEHOLDER
	{"kind": "elite_purifier", "from": 300.0, "to": 600.0, "rate": Vector2(0.018, 0.035)},  # TUNING (not in GDD) PLACEHOLDER
]

## One-off packs (SpawnData.WAVES's keys). MINIBOSS_KIND ("@miniboss") brings the stage row's "miniboss".
const WAVES: Array[Dictionary] = [
	{"kind": "zealot", "at": 75.0, "count": 30, "pack": 15},  # TUNING (not in GDD) PLACEHOLDER: the first boarding party (fast fodder)
	{"kind": "footman", "at": 165.0, "count": 18},  # TUNING (not in GDD) PLACEHOLDER: heavies come over the side
	{"kind": "acolyte", "at": 240.0, "count": 8},  # TUNING (not in GDD) PLACEHOLDER: a musket line
	{"kind": "zealot", "at": 300.0, "count": 48, "pack": 16},  # TUNING (not in GDD) PLACEHOLDER
	{"kind": "banner_bearer", "at": 360.0, "count": 2},  # TUNING (not in GDD) PLACEHOLDER: boatswains drive the next wave
	{"kind": "footman", "at": 360.0, "count": 36},  # TUNING (not in GDD) PLACEHOLDER
	{"kind": "shieldbearer", "at": 420.0, "count": 4},  # TUNING (not in GDD) PLACEHOLDER: a crab line
	{"kind": "censer_angel", "at": 450.0, "count": 5},  # TUNING (not in GDD) PLACEHOLDER: the fliers' flock
	{"kind": "zealot", "at": 510.0, "count": 64, "pack": 16},  # TUNING (not in GDD) PLACEHOLDER: the last boarding
	{"kind": "footman", "at": 555.0, "count": 50},  # TUNING (not in GDD) PLACEHOLDER
	{"kind": "@miniboss", "at": 225.0, "count": 1},  # TUNING (not in GDD): the stage's miniboss (Bosun Gorran, Old Hollow-Eye, the Ghost Bosun) roams from 3:45 elapsed (stage 2 at 1:45, stage 3 at 0:15)
]

## The Reckoning's streams on an Act II stage (SpawnData.RECKONING_STREAMS's keys). PLACEHOLDER: N1's Black Tide
## Reckoning had every boat close at once; replace "footman" with the act's crew. The fast kind stays
## SpawnData.RECKONING_FAST_KIND (the Inquisitors of the End) until a pirate kind takes its role.
const RECKONING_STREAMS: Array[Dictionary] = [
	{"kind": "executioner", "rate": 1.0, "rate_growth": 0.1},  # TUNING (not in GDD), as Act I
	{"kind": "footman", "rate": 6.0, "rate_growth": 0.3},  # TUNING (not in GDD) PLACEHOLDER: the crowd (replace with "deckhand")
]
