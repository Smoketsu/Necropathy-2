## ModelData: the rigged 3D models that replace four billboards in the view (GDD §11,
## §15.0 "Rigged models for four figures"): which figure uses which model, how it is
## drawn (a real skinned instance or a baked crowd), its scale, walk rate, turn rate and
## the ghost look. View only: nothing here touches the simulation. Data only, no logic.
class_name ModelData
extends RefCounted

## The necromancer's model (a real skinned instance with its AnimationPlayer).
const PLAYER_MODEL: String = "res://assets/models/necromancer_rigged.glb"  # GDD §11, value TUNING

## Enemy kinds drawn as a model, by kind id: [model path, mode, scale ×, tint, rim]. Mode
## "baked" = a crowd of MultiMesh instances over pre-posed walk frames (fodder: hundreds can be
## alive); "skinned" = real skinned instances with their AnimationPlayer (a boss: one at a time).
## Scale: drawn size × on top of MODEL_SCALE (view only; hit radii stay the sim's). Tint: the
## model's colour × this (white = as authored; baked only). Rim: strength of the ELITE_RIM_COLOR
## edge glow, 0..2 (0 = none; baked only). Every other kind stays a billboard.
const ENEMY_MODELS: Dictionary = {
	"recruit": ["res://assets/models/covenant_recruit_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD)
	"footman": ["res://assets/models/footman_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), added Dec 1, 2026 (1.8 m, 1,487 tris)
	# The Shielded Footman elite: the Footman's model, bigger and gilded (the billboard had a gold
	# outline, GDD §7); it shares the Footman's baked crowd.
	"elite_footman": ["res://assets/models/footman_rigged.glb", "baked", 1.2, Color(1.0, 0.88, 0.55), 1.0],  # GDD §7 gold outline, values TUNING
	# 1.333 × Sir Alaric's 3.0 m model = 4.0 m, twice the necromancer's 2.0 m (owner request Dec 1,
	# 2026: "a much exaggerated scale, maybe 2x what the necromancer is"; was BOSS_SCALE).
	"alaric": ["res://assets/models/sir_alaric_rigged.glb", "skinned", 1.333, Color.WHITE, 0.0],  # TUNING (not in GDD)
}
## Summon classes whose ghosts are drawn as a model, by weapon id (the evolved form keeps the
## id): [model path, evolved scale ×, evolved ghost colour]. The evolved form (the Death Knight)
## is the same model drawn bigger and in its own colour instead of ViewData.GHOST_TINT's
## soul-teal. Always baked (up to ARMY_CAP ghosts).
const GHOST_MODELS: Dictionary = {
	"skeleton_warrior": ["res://assets/models/skeleton_warrior_rigged.glb", 1.25, Color(0.45, 0.62, 1.0)],  # TUNING (not in GDD); Death Knight cold blue, like its slash
}

## Size of every model against its true height in metres, × (the models are authored to scale:
## necromancer 2.0 m, warrior 1.85 m, recruit 2.0 m, Sir Alaric 3.0 m).
const MODEL_SCALE: float = 1.0  # TUNING (not in GDD)
## Colour of an elite's edge glow (gold, GDD §7 "gold outline"; added to the lit colour).
const ELITE_RIM_COLOR: Color = Color(1.0, 0.75, 0.25)  # GDD §7 gold, value TUNING
## Sharpness of an elite's edge glow, exponent (higher = thinner rim).
const ELITE_RIM_POWER: float = 2.5  # TUNING (not in GDD)
## Name of the one walk action in every model.
const WALK_ANIM: StringName = &"walk"  # TUNING (not in GDD)
## Walk-cycle frames baked for a crowd model, count (one MultiMesh, so one draw call, per frame).
const BAKE_FRAMES: int = 12  # TUNING (not in GDD)
## Cube size of the far level of detail's vertex clustering, m (CrowdLod): 0.04 m keeps 29% of the
## Footman's triangles and 32% of the Recruit's, and is under a pixel at LOD_DISTANCE at 1280×720.
const LOD_CELL: float = 0.04  # TUNING (not in GDD), owner brief: about 25-35% of the triangles
## Distance from the camera beyond which a crowd enemy draws its far level of detail, m (a 1.8 m
## footman is about 37 px tall there at 1280×720 and 70° FOV).
const LOD_DISTANCE: float = 25.0  # TUNING (not in GDD)
## Most instances of a skinned enemy model drawn at once (Sir Alaric is alone; a spare for safety).
const SKINNED_CAP: int = 2  # TUNING (not in GDD)

## Ground speed at which the walk plays at its authored rate, m/s (a stride of the 2.333 s cycle).
const WALK_REF_SPEED: float = 4.5  # TUNING (not in GDD), the recruit's walking speed
## Fastest the walk plays, × its authored rate (sprints and dashes would otherwise flail).
const WALK_MAX_RATE: float = 2.5  # TUNING (not in GDD)
## Below this ground speed a figure stands (the walk settles into its feet-together pose), m/s.
const STAND_SPEED: float = 0.4  # TUNING (not in GDD)
## The two foot bones of every rig; the walk's "standing" pose is where they are closest.
const FOOT_BONES: PackedStringArray = ["L_Foot", "R_Foot"]  # TUNING (not in GDD), Tripo's biped rig
## Walk-cycle samples searched for the feet-together pose of a skinned model, count.
const STAND_SAMPLES: int = 24  # TUNING (not in GDD)
## How fast a skinned figure that stops finishes its step into the standing pose, × the walk's authored rate.
const STAND_SETTLE_RATE: float = 1.5  # TUNING (not in GDD)
## How fast the breathing fades in once a figure stands (and out when it walks), 1/s (exponential).
const STAND_BLEND_RATE: float = 4.0  # TUNING (not in GDD)
## One breath of a standing skinned figure, s.
const BREATH_PERIOD: float = 3.2  # TUNING (not in GDD)
## Height swell at the top of a breath, share of the figure's height (0.008 of 2 m = 1.6 cm).
const BREATH_SCALE: float = 0.008  # TUNING (not in GDD), owner brief: a centimetre or two
## Forward lean at the top of a breath, rad (0.006 rad leans a 2 m figure's head about 1.2 cm).
const BREATH_LEAN: float = 0.006  # TUNING (not in GDD)
## How fast a model turns toward its heading, 1/s (exponential: ~95% of the turn in 3 / rate s).
const TURN_RATE: float = 12.0  # TUNING (not in GDD)

## Ghost model look (soul-teal, additive, GDD §11): the colour and strength come from
## ViewData.GHOST_TINT, as for the billboards.
## Glow everywhere on the ghost before its texture's brightness is added, share (0..1).
const GHOST_BASE: float = 0.25  # TUNING (not in GDD)
## Extra glow at the ghost's silhouette edge, share (0..2).
const GHOST_RIM: float = 1.1  # TUNING (not in GDD)
## Sharpness of the edge glow, exponent (higher = thinner rim).
const GHOST_RIM_POWER: float = 2.0  # TUNING (not in GDD)
