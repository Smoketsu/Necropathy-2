## StageData: one row per stage of a run (GDD §8; owner Dec 4, 2026: Act I of the first game, its
## three stages played one after another in one run). A row says what MapGen builds (the disc and
## its rim, how many of each terrain feature, size overrides, how much of the hills is kept), how much
## harder the stage is (one path: HP and spawn rate in Spawner, damage in Sim.damage_player(), the kind
## mix by reading the spawn timeline further on, its boss), and the look hooks the view reads (ground,
## feature and sky / fog colours, the clutter set; a later atmosphere pass builds on these).
## MapGen, Ground, Spawner, Sim, the view and the bot read the row the Sim is on. Data only, no logic.
##   id            String  stage id;
##   name          String  shown name;
##   boss          String  the EnemyData kind id the Boss Gate brings (its kit must be an AlaricKit);
##   hp_mult       float   enemy and boss HP ×;
##   damage_mult   float   all damage to the necromancer × (Sim.damage_player());
##   spawn_mult    float   spawn timeline stream rates × (the Curse stat stacks on top through its own path);
##   timeline_shift float  the spawn timeline is read this many seconds further on, s (a harder mix and
##                          earlier elites and miniboss; the last rates then hold to 0:00; waves before it skipped);
##   rim_start     float   radius where the outer rim begins to curve up, m (the flat floor inside it);
##   rim_height    float   height of the rim's top above the floor, m;
##   rim_curve     float   radius of the rim's curved foot (a transition, as on a skate bowl), m;
##   rim_grade     float   steepest grade of the rim above the curve (rise per m), unitless;
##   hill_scale    float   share of the WorldData hills' height kept, × (0..1; a paved floor is flatter);
##   features      Dictionary  feature kind (MapData.FEATURE_ORDER) -> how many to place, count;
##   shapes        Dictionary  feature kind -> keys of MapData.SHAPES to override for this stage;
##   ground_color  Color   ground colour of the floor (view);
##   feature_color Color   ground colour where a feature raises or digs the ground (view);
##   sky_color     Color   sky and fog colour (view; the hook for the atmosphere pass);
##   clutter       Array   the clutter kinds, rows as ViewData.CLUTTER_KINDS ([sprite, chance per cell, scale]).
class_name StageData
extends RefCounted

const V := preload("res://scripts/data/view_data.gd")

## Share of max HP the necromancer heals when a portal takes him to the next stage, 0..1.
const PORTAL_HEAL: float = 0.25  # TUNING (not in GDD)
## Radius of a portal: stepping within it takes the run on, m.
const PORTAL_RADIUS: float = 3.5  # TUNING (not in GDD)

## The stages, in run order.
const STAGES: Array[Dictionary] = [
	{
		"id": "graveyard",  # TUNING (not in GDD)
		"name": "The Desecrated Graveyard",  # GDD §8
		"boss": "alaric",  # GDD §7
		"hp_mult": 1.0,  # GDD §8 DEPTH_HP_MULT[0]
		"damage_mult": 1.0,  # TUNING (not in GDD)
		"spawn_mult": 1.0,  # TUNING (not in GDD)
		"timeline_shift": 0.0,  # TUNING (not in GDD)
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
		"sky_color": V.SKY_COLOR,  # TUNING (not in GDD)
		"clutter": V.CLUTTER_KINDS,  # TUNING (not in GDD)
	},
	{
		"id": "crimson_march",  # TUNING (not in GDD)
		"name": "The Crimson March",  # GDD §8
		"boss": "vael",  # placeholder until Marshal Vael is built (Sir Alaric's kit)
		"hp_mult": 2.5,  # GDD §8 DEPTH_HP_MULT[1]
		"damage_mult": 1.3,  # TUNING (not in GDD)
		"spawn_mult": 1.15,  # TUNING (not in GDD)
		"timeline_shift": 120.0,  # TUNING (not in GDD): the 2:00 mix from the start, elites and the miniboss 2:00 sooner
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
		"sky_color": Color(0.28, 0.18, 0.20),  # TUNING (not in GDD): smoke and dusk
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
		"boss": "seraphine",  # placeholder until Grand Inquisitor Seraphine is built (Sir Alaric's kit)
		"hp_mult": 6.0,  # GDD §8 DEPTH_HP_MULT[2]
		"damage_mult": 1.6,  # TUNING (not in GDD)
		"spawn_mult": 1.3,  # TUNING (not in GDD)
		"timeline_shift": 210.0,  # TUNING (not in GDD): the 3:30 mix from the start, the miniboss at 0:30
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
		"sky_color": Color(0.30, 0.28, 0.24),  # TUNING (not in GDD): candle-lit gloom
		"clutter": [
			["res://assets/sprites/clutter/grass_2.png", 0.03, 1.4],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/skull.png", 0.01, 1.2],  # TUNING (not in GDD)
			["res://assets/sprites/clutter/sanctum_candles.png", 0.012, 1.4],  # TUNING (not in GDD), N1's bronze brazier
			["res://assets/sprites/clutter/sanctum_pillar.png", 0.004, 1.3],  # TUNING (not in GDD), N1's crypt pillar
			["res://assets/sprites/clutter/sanctum_gargoyle.png", 0.003, 1.3],  # TUNING (not in GDD), N1's gargoyle
		],
	},
]
