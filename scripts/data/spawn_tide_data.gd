## SpawnTideData: Act II's spawn timeline (the Black Tide; GDD §15.0 "Acts: Act II, the Black Tide"), in
## SpawnData's shape (STREAMS, WAVES, RECKONING_STREAMS; the growth, pack spacing and Reckoning numbers stay
## SpawnData's). Spawner and Reckoning read it through ActData's "timeline".
##
## ONE ROW PER ROLE (fodder, fast fodder, ranged, heavy, flier, shielded, support, hazard-maker, elites,
## miniboss), each fielding the Black Tide kind that takes that role (GDD §15.0 "Black Tide kinds"; the rows
## began as placeholders of the Covenant's kinds, and their pacing was kept). Act II's pacing against Act I's:
## the crews board sooner and in bigger packs (fast fodder from 0:30, the first musket line at 1:30), the
## heavies come later but harder, and the act's miniboss (the stage row's "miniboss", "@miniboss") roams
## from 3:45 (Act I: 4:00). Data only, no logic.
class_name SpawnTideData
extends RefCounted

## Steady streams (SpawnData.STREAMS's keys: kind, from, to, rate, optional pack and stage_mult).
const STREAMS: Array[Dictionary] = [
	# Fodder: the Deckhand (N1's crew, cutlass and boots).
	{"kind": "deckhand", "from": 0.0, "to": 120.0, "rate": Vector2(2.2, 4.4)},  # TUNING (not in GDD)
	{"kind": "deckhand", "from": 120.0, "to": 600.0, "rate": Vector2(4.4, 7.5)},  # TUNING (not in GDD)
	# Fast fodder, in packs: Reef Sharks.
	{"kind": "reef_shark", "from": 30.0, "to": 600.0, "rate": Vector2(0.6, 2.6), "pack": 10, "stage_mult": [1.0, 1.25, 1.5]},  # TUNING (not in GDD)
	# Ranged: the Musketeer (N1's ranged fodder, ordinary shots).
	{"kind": "musketeer", "from": 90.0, "to": 600.0, "rate": Vector2(0.08, 0.32), "stage_mult": [1.0, 1.3, 1.6]},  # TUNING (not in GDD)
	# Heavy ranged: the Gunnery Mate's swivel-gun grapeshot.
	{"kind": "gunnery_mate", "from": 180.0, "to": 600.0, "rate": Vector2(0.1, 0.35)},  # TUNING (not in GDD)
	# Heavy: the Boarding Bruiser (N1's slow, tough heavy) and the Swashbuckler (the duellist's lunge).
	{"kind": "boarding_bruiser", "from": 150.0, "to": 600.0, "rate": Vector2(0.4, 2.2)},  # TUNING (not in GDD)
	{"kind": "swashbuckler", "from": 330.0, "to": 600.0, "rate": Vector2(0.06, 0.24)},  # TUNING (not in GDD)
	# Flier: N1's Black Tide has none; the Ghost Longboat (the Ghost Bosun's spectral boat) sails and swoops.
	{"kind": "ghost_longboat", "from": 210.0, "to": 600.0, "rate": Vector2(0.04, 0.14), "stage_mult": [1.0, 1.5, 2.0]},  # TUNING (not in GDD)
	# Shielded: the Hull Crab (N1's armoured front).
	{"kind": "hull_crab", "from": 270.0, "to": 600.0, "rate": Vector2(0.04, 0.12), "stage_mult": [1.0, 1.5, 2.0]},  # TUNING (not in GDD)
	# Support: the Boatswain (N1's bellow, here a haste aura).
	{"kind": "boatswain", "from": 240.0, "to": 600.0, "rate": Vector2(0.03, 0.08)},  # TUNING (not in GDD)
	# Hazard-maker: the Voodoo Navigator (N1's cursed ground).
	{"kind": "voodoo_navigator", "from": 120.0, "to": 600.0, "rate": Vector2(0.06, 0.24)},  # TUNING (not in GDD)
	# Elites, gold-outlined: the Iron-Shod Bruiser (a stamp to jump) and the Powder Hauler (splits into Powder Runners).
	{"kind": "elite_bruiser", "from": 195.0, "to": 600.0, "rate": Vector2(0.018, 0.035)},  # TUNING (not in GDD)
	{"kind": "elite_runner", "from": 300.0, "to": 600.0, "rate": Vector2(0.018, 0.035)},  # TUNING (not in GDD)
	# Powder Runners (N1's keg carriers) in small packs, appended after the roles: a keg lights 2.5 m from the necromancer.
	{"kind": "powder_runner", "from": 100.0, "to": 600.0, "rate": Vector2(0.15, 0.6), "pack": 4, "stage_mult": [1.0, 1.25, 1.5]},  # TUNING (not in GDD)
]

## One-off packs (SpawnData.WAVES's keys). MINIBOSS_KIND ("@miniboss") brings the stage row's "miniboss".
const WAVES: Array[Dictionary] = [
	{"kind": "reef_shark", "at": 75.0, "count": 30, "pack": 15},  # TUNING (not in GDD): the first shoal (fast fodder)
	{"kind": "boarding_bruiser", "at": 165.0, "count": 18},  # TUNING (not in GDD): heavies come over the side
	{"kind": "musketeer", "at": 240.0, "count": 8},  # TUNING (not in GDD): a musket line
	{"kind": "reef_shark", "at": 300.0, "count": 48, "pack": 16},  # TUNING (not in GDD)
	{"kind": "boatswain", "at": 360.0, "count": 2},  # TUNING (not in GDD): boatswains drive the next wave
	{"kind": "boarding_bruiser", "at": 360.0, "count": 36},  # TUNING (not in GDD)
	{"kind": "hull_crab", "at": 420.0, "count": 4},  # TUNING (not in GDD): a crab line
	{"kind": "ghost_longboat", "at": 450.0, "count": 5},  # TUNING (not in GDD): the ghost boats' flotilla
	{"kind": "reef_shark", "at": 510.0, "count": 64, "pack": 16},  # TUNING (not in GDD): the last shoal
	{"kind": "boarding_bruiser", "at": 555.0, "count": 50},  # TUNING (not in GDD)
	{"kind": "@miniboss", "at": 225.0, "count": 1},  # TUNING (not in GDD): the stage's miniboss (Bosun Gorran, Old Hollow-Eye, the Ghost Bosun) roams from 3:45 elapsed (stage 2 at 1:45, stage 3 at 0:15)
]

## The Reckoning's streams on an Act II stage (SpawnData.RECKONING_STREAMS's keys): N1's Black Tide Reckoning had every
## boat close at once with its heavy, the Boarding Bruiser, and its crews. The fast kind stays
## SpawnData.RECKONING_FAST_KIND (the Inquisitors of the End: Reckoning reads it by that one constant).
const RECKONING_STREAMS: Array[Dictionary] = [
	{"kind": "executioner", "rate": 1.0, "rate_growth": 0.1},  # TUNING (not in GDD), as Act I
	{"kind": "boarding_bruiser", "rate": 6.0, "rate_growth": 0.3},  # TUNING (not in GDD): the crowd (the footman's numbers, N1's Reckoning heavy)
	{"kind": "deckhand", "rate": 3.0, "rate_growth": 0.3},  # TUNING (not in GDD): the boats' crews
	{"kind": "powder_runner", "rate": 0.6, "rate_growth": 0.1},  # TUNING (not in GDD): and their kegs
]
