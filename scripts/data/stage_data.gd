## StageData: one row per stage (map) of a run (GDD §8 "Version 1 maps"): what MapGen builds for
## it (the disc's size and its rim, how many of each terrain feature) and the hooks the view reads
## for its look (ground colours). MapGen, Ground and the view read the row the Sim was made with;
## nothing hard-codes the graveyard. Data only, no logic.
##   id            String  stage id;
##   name          String  shown name;
##   rim_start     float   radius where the outer rim begins to curve up, m (the flat floor inside it);
##   rim_height    float   height of the rim's top above the floor, m;
##   rim_curve     float   radius of the rim's curved foot (a transition, as on a skate bowl), m;
##   rim_grade     float   steepest grade of the rim above the curve (rise per m), unitless;
##   features      Dictionary  feature kind (MapData.FEATURE_ORDER) -> how many to place, count;
##   ground_color  Color   ground colour of the floor (view);
##   feature_color Color   ground colour where a feature raises or digs the ground (view).
class_name StageData
extends RefCounted

## The stages, in run order (the run plays STAGES[0] today).
const STAGES: Array[Dictionary] = [
	{
		"id": "graveyard",  # TUNING (not in GDD)
		"name": "The Desecrated Graveyard",  # GDD §8
		# Owner Dec 4, 2026: "a bit larger ... a circular map": the old 300 m square (90,000 m²) is now a
		# disc ~500 m across at the rim's top (~196,000 m², ~2.2x); the floor inside the rim is 436 m across.
		"rim_start": 218.0,  # TUNING (not in GDD)
		"rim_height": 40.0,  # TUNING (not in GDD)
		"rim_curve": 30.0,  # TUNING (not in GDD)
		"rim_grade": 4.0,  # TUNING (not in GDD)
		"features": {"hill": 1, "line": 2, "halfpipe": 2, "quarter": 3, "bowl": 2, "rollers": 2, "gap": 3, "ramp": 4},  # TUNING (not in GDD)
		"ground_color": Color(0.42, 0.45, 0.43),  # TUNING (not in GDD), was ViewData.GROUND_COLOR
		"feature_color": Color(0.55, 0.47, 0.36),  # TUNING (not in GDD), was ViewData.RAMP_COLOR
	},
]
