## StageData: one row per stage of a run (GDD §8; owner Dec 4, 2026: Act I of the first game, its
## three stages played one after another in one run). A row says what MapGen builds (the disc and
## its rim, how many of each terrain feature, size overrides, how much of the hills is kept), how much
## harder the stage is (one path: HP and spawn rate in Spawner, damage in Sim.damage_player(), the kind
## mix by reading the spawn timeline further on, its boss), and the look hooks the view reads (ground,
## feature colours, the clutter set; the fog, sky and light are AtmosphereData rows keyed by the id).
## MapGen, Ground, Spawner, Sim, the view and the bot read the row the Sim is on. Data only, no logic.
##   id            String  stage id;
##   name          String  shown name;
##   boss          String  the EnemyData kind id the Boss Gate brings (its kit must be a BossKit);
##   (hp_mult, damage_mult, spawn_mult, timeline_shift: written once per stage position in ActData.POSITIONS,
##    times the act's own multipliers; Sim.stage_row() fills them into the row the Sim plays, so sim.stage
##    has them: enemy and boss HP ×, damage to the necromancer ×, stream rates ×, the timeline read s further on);
##   miniboss      String  optional: the EnemyData kind id a timeline wave of kind "@miniboss" brings (Spawner);
##   start         Vector2 optional: where the necromancer starts, m (default WorldData.START; Ground.start);
##   gate_at       Vector2 optional: where the Boss Gate stands, m (default: a seeded spot GATE_MIN_DISTANCE away);
##   lip_props     Array   optional, view: rows [feature kind, sprite, spacing m, scale] of billboards set along
##                          the lips of every feature of that kind (FeatureProps: a hull's ribs, a crater's rim);
##   rim_start     float   radius where the outer rim begins to curve up, m (the flat floor inside it);
##   rim_height    float   height of the rim's top above the floor, m;
##   rim_curve     float   radius of the rim's curved foot (a transition, as on a skate bowl), m;
##   rim_grade     float   steepest grade of the rim above the curve (rise per m), unitless;
##   hill_scale    float   share of the WorldData hills' height kept, × (0..1; a paved floor is flatter);
##   features      Dictionary  feature kind (MapData.FEATURE_ORDER) -> how many to place, count;
##   shapes        Dictionary  feature kind -> keys of MapData.SHAPES to override for this stage;
##   ground_color  Color   ground colour of the floor (view);
##   feature_color Color   ground colour where a feature raises or digs the ground (view);
##   clutter       Array   the clutter kinds, rows as ViewData.CLUTTER_KINDS ([sprite, chance per cell, scale]).
class_name StageData
extends RefCounted

const V := preload("res://scripts/data/view_data.gd")

## Share of max HP the necromancer heals when a portal takes him to the next stage, 0..1.
const PORTAL_HEAL: float = 0.25  # TUNING (not in GDD)
## Radius of a portal: stepping within it takes the run on, m.
const PORTAL_RADIUS: float = 3.5  # TUNING (not in GDD)

## The stages; ActData lists which belong to which act, in run order (a row's place here means nothing).
const STAGES: Array[Dictionary] = [
	{
		"id": "graveyard",  # TUNING (not in GDD)
		"name": "The Desecrated Graveyard",  # GDD §8
		"boss": "alaric",  # GDD §7
		# Owner Dec 4, 2026: "a bit larger ... a circular map": the old 300 m square (90,000 m²) is now a
		# disc ~500 m across at the rim's top (~196,000 m², ~2.2x); the floor inside the rim is 436 m across.
		"rim_start": 218.0,  # TUNING (not in GDD)
		"rim_height": 40.0,  # TUNING (not in GDD)
		"rim_curve": 30.0,  # TUNING (not in GDD)
		"rim_grade": 4.0,  # TUNING (not in GDD)
		"hill_scale": 1.0,  # TUNING (not in GDD)
		"features": {"hill": 1, "line": 2, "halfpipe": 2, "quarter": 3, "bowl": 2, "rollers": 2, "gap": 3, "ramp": 4},  # TUNING (not in GDD)
		"shapes": {},  # TUNING (not in GDD)
		"ground_color": Color(0.42, 0.45, 0.43),  # TUNING (not in GDD), was ViewData.GROUND_COLOR
		"feature_color": Color(0.55, 0.47, 0.36),  # TUNING (not in GDD), was ViewData.RAMP_COLOR
		"clutter": V.CLUTTER_KINDS,  # TUNING (not in GDD)
	},
	{
		"id": "crimson_march",  # TUNING (not in GDD)
		"name": "The Crimson March",  # GDD §8
		"boss": "vael",  # GDD §7 Marshal Vael
		# A war road: long downhill lines, trenches (half-pipes), earthworks (ramps, quarter-pipes), no bowls.
		"rim_start": 218.0,  # TUNING (not in GDD)
		"rim_height": 40.0,  # TUNING (not in GDD)
		"rim_curve": 30.0,  # TUNING (not in GDD)
		"rim_grade": 4.0,  # TUNING (not in GDD)
		"hill_scale": 1.0,  # TUNING (not in GDD)
		"features": {"line": 3, "halfpipe": 3, "rollers": 2, "ramp": 4, "quarter": 2, "gap": 2},  # TUNING (not in GDD)
		"shapes": {
			"line": {"length": Vector2(120.0, 140.0)},  # TUNING (not in GDD): longer runs down the road
			"halfpipe": {"length": Vector2(80.0, 100.0), "wall": Vector2(4.0, 5.5)},  # TUNING (not in GDD): long, shallower trenches
		},
		"ground_color": Color(0.46, 0.40, 0.34),  # TUNING (not in GDD): trampled earth
		"feature_color": Color(0.52, 0.30, 0.26),  # TUNING (not in GDD): crimson clay earthworks
		"clutter": [
			["res://assets/sprites/clutter/grass_1.png", 0.08, 1.6],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/grass_3.png", 0.06, 1.6],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/bones.png", 0.03, 1.2],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/skull.png", 0.015, 1.2],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/march_stakes.png", 0.012, 1.4],  # TUNING (not in GDD), N1's stakes
			["res://assets/sprites/clutter/march_banner.png", 0.006, 1.6],  # TUNING (not in GDD), N1's crimson standard
			["res://assets/sprites/clutter/march_barricade.png", 0.005, 1.3],  # TUNING (not in GDD), N1's barricade
			["res://assets/sprites/clutter/march_brazier.png", 0.003, 1.2],  # TUNING (not in GDD), N1's iron brazier
			["res://assets/sprites/clutter/dead_tree.png", 0.004, 1.3],  # TUNING (not in GDD)
		],
	},
	{
		"id": "sanctum",  # TUNING (not in GDD)
		"name": "The Sanctum of Judgment",  # N1's stage 3
		"boss": "seraphine",  # GDD §7 Grand Inquisitor Seraphine
		# Paved and geometric: flat floors (hills at a fifth), wide ramps as stairs and terraces, a great
		# bowl, quarter-pipes and gaps; no hills or rollers.
		"rim_start": 218.0,  # TUNING (not in GDD)
		"rim_height": 40.0,  # TUNING (not in GDD)
		"rim_curve": 30.0,  # TUNING (not in GDD)
		"rim_grade": 4.0,  # TUNING (not in GDD)
		"hill_scale": 0.2,  # TUNING (not in GDD)
		"features": {"bowl": 1, "line": 1, "ramp": 6, "quarter": 4, "gap": 3, "halfpipe": 1},  # TUNING (not in GDD)
		"shapes": {
			"bowl": {"floor": Vector2(22.0, 26.0), "depth": Vector2(7.0, 8.0), "curve": 9.0},  # TUNING (not in GDD): the great bowl
			"ramp": {"width": Vector2(34.0, 44.0), "edge": 3.0},  # TUNING (not in GDD): wide stair-ramps with crisp sides
			"quarter": {"width": Vector2(34.0, 40.0), "edge": 3.0},  # TUNING (not in GDD)
		},
		"ground_color": Color(0.70, 0.68, 0.62),  # TUNING (not in GDD): pale stone
		"feature_color": Color(0.80, 0.70, 0.45),  # TUNING (not in GDD): gilded stone
		"clutter": [
			["res://assets/sprites/clutter/grass_2.png", 0.03, 1.4],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/skull.png", 0.01, 1.2],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/sanctum_candles.png", 0.012, 1.4],  # TUNING (not in GDD), N1's bronze brazier
			["res://assets/sprites/clutter/sanctum_pillar.png", 0.004, 1.3],  # TUNING (not in GDD), N1's crypt pillar
			["res://assets/sprites/clutter/sanctum_gargoyle.png", 0.003, 1.3],  # TUNING (not in GDD), N1's gargoyle
		],
	},
	# --- Act II, the Black Tide (ActData; GDD §15.0 "Acts: Act II, the Black Tide"): N1's three ship-deck stages
	# reimagined as open places to ride. Bosses and minibosses are placeholders until their kits land (EnemyData).
	{
		"id": "cove",  # TUNING (not in GDD)
		"name": "The Smugglers' Cove",  # N1's Smuggler's Cutter, reimagined
		"boss": "crow",  # N1's Captain Crow
		"miniboss": "gorran",  # N1's Bosun Gorran
		# Dusk on a beach inside a ring of sea cliffs: a taller rim (the cliffs), soft dunes (rollers, low hills),
		# a beached hull (a half-pipe, its ribs along the lips), tide channels (shallow trenches) and two long slide
		# lines coming down off the cliffs ("inward").
		"rim_start": 218.0,  # TUNING (not in GDD)
		"rim_height": 55.0,  # TUNING (not in GDD): the sea cliffs
		"rim_curve": 26.0,  # TUNING (not in GDD)
		"rim_grade": 4.5,  # TUNING (not in GDD)
		"hill_scale": 0.55,  # TUNING (not in GDD): a beach, gentler than the Graveyard
		"features": {"line": 2, "hill": 2, "rollers": 4, "halfpipe": 1, "trench": 3, "ramp": 3, "quarter": 1, "gap": 1},  # TUNING (not in GDD)
		"shapes": {
			"line": {"length": Vector2(120.0, 140.0), "inward": true},  # TUNING (not in GDD): long runs down off the cliffs
			"hill": {"height": Vector2(8.0, 11.0), "length": Vector2(35.0, 50.0), "width": Vector2(50.0, 70.0)},  # TUNING (not in GDD): big dunes
			"rollers": {"bump": Vector2(1.4, 1.9), "width": Vector2(22.0, 30.0)},  # TUNING (not in GDD): dune rollers, wide
			"halfpipe": {"length": Vector2(55.0, 65.0), "wall": Vector2(6.5, 7.5), "floor": Vector2(3.0, 3.5), "height": Vector2(5.0, 7.0)},  # TUNING (not in GDD): the beached hull, deep and short
			"trench": {"depth": Vector2(2.2, 3.0), "length": Vector2(70.0, 100.0), "floor": Vector2(3.0, 4.5)},  # TUNING (not in GDD): tide channels
		},
		"ground_color": Color(0.58, 0.55, 0.48),  # TUNING (not in GDD): wet sand at dusk
		"feature_color": Color(0.45, 0.43, 0.38),  # TUNING (not in GDD): darker, wetter sand where it is shaped
		"clutter": [
			["res://assets/sprites/clutter/grass_3.png", 0.035, 1.5],  # TUNING (not in GDD): dune grass
			["res://assets/sprites/clutter/tide_harbour_mudflats_shells.png", 0.03, 2.4],  # TUNING (not in GDD), N1's shells
			["res://assets/sprites/clutter/tide_harbour_mudflats_kelp.png", 0.03, 2.4],  # TUNING (not in GDD), N1's kelp
			["res://assets/sprites/clutter/tide_deck_barrels_s.png", 0.003, 1.4],  # TUNING (not in GDD), N1's lashed barrels
			["res://assets/sprites/clutter/tide_crates_s.png", 0.0025, 1.3],  # TUNING (not in GDD), N1's crates
			["res://assets/sprites/clutter/tide_net_pile_s.png", 0.002, 1.4],  # TUNING (not in GDD), N1's net pile
			["res://assets/sprites/clutter/tide_stone_lantern_lit.png", 0.0015, 1.4],  # TUNING (not in GDD), N1's lit stone lantern
			["res://assets/sprites/clutter/tide_anchor_monument_s.png", 0.0015, 1.4],  # TUNING (not in GDD), N1's anchor
		],
		"lip_props": [
			["halfpipe", "res://assets/sprites/clutter/tide_wreck_ribs_l.png", 6.0, 2.6],  # TUNING (not in GDD): the hull's ribs along its lips
			["trench", "res://assets/sprites/clutter/tide_harbour_mudflats_kelp.png", 5.0, 2.6],  # TUNING (not in GDD): kelp left along the channels
		],
	},
	{
		"id": "fleet",  # TUNING (not in GDD)
		"name": "The Wrecked Fleet",  # N1's Treasure Galleon, reimagined
		"boss": "marrec",  # N1's Admiral Marrec
		"miniboss": "hollow_eye",  # N1's Old Hollow-Eye
		# A storm-dark shore of broken galleons: great tilted decks (wide, crisp-sided ramps and quarter-pipes), a split
		# hull (one long, deep trench), cannon craters (small deep bowls), a slide line off a stranded stern.
		"rim_start": 218.0,  # TUNING (not in GDD)
		"rim_height": 40.0,  # TUNING (not in GDD)
		"rim_curve": 30.0,  # TUNING (not in GDD)
		"rim_grade": 4.0,  # TUNING (not in GDD)
		"hill_scale": 0.6,  # TUNING (not in GDD)
		"features": {"line": 1, "ramp": 5, "quarter": 4, "trench": 1, "bowl": 4, "gap": 2, "rollers": 1},  # TUNING (not in GDD)
		"shapes": {
			"ramp": {"width": Vector2(28.0, 36.0), "edge": 3.0, "height": Vector2(11.0, 15.0)},  # TUNING (not in GDD): tilted decks, crisp sides
			"quarter": {"width": Vector2(32.0, 40.0), "edge": 3.0},  # TUNING (not in GDD): a deck heeled over into a wall
			"trench": {"depth": Vector2(4.0, 4.8), "length": Vector2(120.0, 150.0), "floor": Vector2(4.5, 5.5), "curve": 10.0},  # TUNING (not in GDD): the split hull
			"bowl": {"floor": Vector2(5.0, 7.0), "depth": Vector2(3.5, 4.5), "curve": 6.0, "berm": 2.0},  # TUNING (not in GDD): cannon craters
		},
		"ground_color": Color(0.50, 0.42, 0.32),  # TUNING (not in GDD): storm-dark wet sand
		"feature_color": Color(0.46, 0.33, 0.22),  # TUNING (not in GDD): tarred deck planks
		"clutter": [
			["res://assets/sprites/clutter/grass_2.png", 0.02, 1.4],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/tide_harbour_mudflats_shells.png", 0.02, 2.4],  # TUNING (not in GDD), N1's shells
			["res://assets/sprites/clutter/tide_wreck_plate_s.png", 0.006, 1.5],  # TUNING (not in GDD), N1's hull plate
			["res://assets/sprites/clutter/tide_deck_barrels_s.png", 0.006, 1.4],  # TUNING (not in GDD), N1's lashed barrels
			["res://assets/sprites/clutter/tide_crate_stack_s.png", 0.005, 1.4],  # TUNING (not in GDD), N1's crate stack
			["res://assets/sprites/clutter/tide_deck_cannon_l.png", 0.003, 1.5],  # TUNING (not in GDD), N1's deck cannon
			["res://assets/sprites/clutter/tide_smuggler_cache.png", 0.002, 1.4],  # TUNING (not in GDD), N1's treasure cache
			["res://assets/sprites/clutter/tide_anchor_monument_s.png", 0.0012, 1.4],  # TUNING (not in GDD), N1's anchor
		],
		"lip_props": [
			["trench", "res://assets/sprites/clutter/tide_wreck_ribs_l.png", 6.0, 2.8],  # TUNING (not in GDD): the split hull's ribs
			["quarter", "res://assets/sprites/clutter/tide_wreck_plate_s.png", 5.0, 2.2],  # TUNING (not in GDD): hull plating along the heeled decks
			["ramp", "res://assets/sprites/clutter/tide_deck_cannon_l.png", 9.0, 1.8],  # TUNING (not in GDD): the decks' guns along their sides
			["bowl", "res://assets/sprites/clutter/tide_crater_rim_s.png", 5.0, 1.6],  # TUNING (not in GDD): crater lips
		],
	},
	{
		"id": "maelstrom",  # TUNING (not in GDD)
		"name": "The Maelstrom",  # N1's Maelstrom, the act's finale
		"boss": "vandermere",  # N1's Captain Vandermere
		"miniboss": "ghost_bosun",  # N1's Ghost Bosun
		# The sea floor laid bare around a great whirlpool: one vast basin with spiral banks to ride round and down and
		# three clear lanes straight up its sides; the Boss Gate stands at its centre, the necromancer starts on the
		# outer ring; a taller, steeper rim (the wall of standing water, drawn by the view).
		"rim_start": 218.0,  # TUNING (not in GDD)
		"rim_height": 60.0,  # TUNING (not in GDD)
		"rim_curve": 26.0,  # TUNING (not in GDD)
		"rim_grade": 4.5,  # TUNING (not in GDD)
		"hill_scale": 0.35,  # TUNING (not in GDD): a smoothed sea floor
		"start": Vector2(0.0, 182.0),  # TUNING (not in GDD): on the outer ring, 182 m south of the vortex
		"gate_at": Vector2(0.0, 0.0),  # TUNING (not in GDD): the Boss Gate at the whirlpool's heart
		"features": {"whirlpool": 1, "quarter": 3, "ramp": 3, "rollers": 2, "gap": 2, "trench": 1},  # TUNING (not in GDD)
		"shapes": {
			"rollers": {"length": Vector2(45.0, 60.0), "width": Vector2(16.0, 20.0)},  # TUNING (not in GDD): fit the outer ring
			"ramp": {"length": Vector2(35.0, 50.0), "width": Vector2(18.0, 24.0)},  # TUNING (not in GDD)
			"trench": {"length": Vector2(50.0, 70.0)},  # TUNING (not in GDD)
		},
		"ground_color": Color(0.30, 0.37, 0.35),  # TUNING (not in GDD): bare sea floor, silt and weed
		"feature_color": Color(0.22, 0.32, 0.34),  # TUNING (not in GDD): scoured blue-grey where the water cut it
		"clutter": [
			["res://assets/sprites/clutter/tide_harbour_mudflats_kelp.png", 0.05, 2.6],  # TUNING (not in GDD), N1's kelp
			["res://assets/sprites/clutter/bones.png", 0.02, 1.2],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/skull.png", 0.008, 1.2],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/tide_sea_rock_l.png", 0.004, 1.6],  # TUNING (not in GDD), N1's sea rock
			["res://assets/sprites/clutter/tide_coral_pillar_s.png", 0.0015, 1.8],  # TUNING (not in GDD), N1's coral pillar
			["res://assets/sprites/clutter/tide_barnacle_pillar_s.png", 0.003, 1.6],  # TUNING (not in GDD), N1's barnacle pillar
			["res://assets/sprites/clutter/tide_wreck_ribs_s.png", 0.002, 2.2],  # TUNING (not in GDD), N1's wreck ribs
			["res://assets/sprites/clutter/tide_drowned_idol_s.png", 0.0012, 1.5],  # TUNING (not in GDD), N1's drowned idol
			["res://assets/sprites/clutter/tide_anchor_monument_s.png", 0.001, 1.5],  # TUNING (not in GDD), N1's anchor
		],
		"lip_props": [
			["whirlpool", "res://assets/sprites/clutter/tide_skull_pillar_s.png", 10.0, 1.8],  # TUNING (not in GDD): bone spires round the basin's lip and along its spiral crests
		],
	},
]
