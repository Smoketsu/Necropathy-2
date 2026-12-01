## ModelData: the rigged 3D models that replace four billboards in the view (GDD §11,
## §15.0 "Rigged models for four figures"): which figure uses which model, how it is
## drawn (a real skinned instance or a baked crowd), its scale, walk rate, turn rate and
## the ghost look. View only: nothing here touches the simulation. Data only, no logic.
class_name ModelData
extends RefCounted

## The necromancer's model (a real skinned instance with its AnimationPlayer).
const PLAYER_MODEL: String = "res://assets/models/necromancer_rigged.glb"  # GDD §11, value TUNING

## Enemy kinds drawn as a model, by kind id: [model path, mode]. Mode "baked" = a crowd of
## MultiMesh instances over pre-posed walk frames (fodder: hundreds can be alive); "skinned" =
## real skinned instances with their AnimationPlayer (a boss: one at a time). Every other kind
## stays a billboard.
const ENEMY_MODELS: Dictionary = {
	"recruit": ["res://assets/models/covenant_recruit_rigged.glb", "baked"],  # TUNING (not in GDD)
	"footman": ["res://assets/models/footman_rigged.glb", "baked"],  # TUNING (not in GDD), added Dec 1, 2026 (1.8 m, 1,487 tris)
	"alaric": ["res://assets/models/sir_alaric_rigged.glb", "skinned"],  # TUNING (not in GDD)
}
## Summon classes whose ghosts are drawn as a model, by weapon id (the evolved form keeps the
## id, so the Death Knight uses the same model): model path. Always baked (up to ARMY_CAP ghosts).
const GHOST_MODELS: Dictionary = {
	"skeleton_warrior": "res://assets/models/skeleton_warrior_rigged.glb",  # TUNING (not in GDD)
}

## Size of every model against its true height in metres, × (the models are authored to scale:
## necromancer 2.0 m, warrior 1.85 m, recruit 2.0 m, Sir Alaric 3.0 m).
const MODEL_SCALE: float = 1.0  # TUNING (not in GDD)
## Extra size of a skinned enemy model (Sir Alaric, the only one), × on top of MODEL_SCALE:
## 1.333 × his 3.0 m model = 4.0 m, twice the necromancer's 2.0 m (owner request Dec 1, 2026:
## "a much exaggerated scale, maybe 2x what the necromancer is"). View only: his hit radius is the sim's.
const BOSS_SCALE: float = 1.333  # TUNING (not in GDD)
## Name of the one walk action in every model.
const WALK_ANIM: StringName = &"walk"  # TUNING (not in GDD)
## Walk-cycle frames baked for a crowd model, count (one MultiMesh, so one draw call, per frame).
const BAKE_FRAMES: int = 12  # TUNING (not in GDD)
## Most instances of a skinned enemy model drawn at once (Sir Alaric is alone; a spare for safety).
const SKINNED_CAP: int = 2  # TUNING (not in GDD)

## Ground speed at which the walk plays at its authored rate, m/s (a stride of the 2.333 s cycle).
const WALK_REF_SPEED: float = 4.5  # TUNING (not in GDD), the recruit's walking speed
## Fastest the walk plays, × its authored rate (sprints and dashes would otherwise flail).
const WALK_MAX_RATE: float = 2.5  # TUNING (not in GDD)
## Below this ground speed the necromancer stands (the walk pauses), m/s.
const STAND_SPEED: float = 0.4  # TUNING (not in GDD)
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
