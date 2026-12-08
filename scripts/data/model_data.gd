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
	# Dec 2026 batch (Tripo concept -> free self-rig; GDD §15.0 "Models for the rest of the Act I roster"; sizes from tools/models/batch_units.py).
	"purifier": ["res://assets/models/purifier_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.75 m
	"elite_purifier": ["res://assets/models/purifier_rigged.glb", "baked", 1.2, Color(1.0, 0.88, 0.55), 1.0],  # GDD §7 gold outline, values TUNING (the Splitting Purifier: bigger and gilded)
	"crossbowman": ["res://assets/models/crossbowman_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.8 m
	"templar": ["res://assets/models/templar_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 2.6 m with the spear
	"zealot": ["res://assets/models/zealot_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.8 m
	"acolyte": ["res://assets/models/acolyte_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.7 m
	"shieldbearer": ["res://assets/models/shieldbearer_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 2.0 m
	"banner_bearer": ["res://assets/models/banner_bearer_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 3.0 m with the pole
	"radiant_inquisitor": ["res://assets/models/inquisitor_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), the Inquisitor's model reused (its own generation came out broken and was not paid for twice)
	"executioner": ["res://assets/models/inquisitor_rigged.glb", "baked", 1.15, Color.WHITE, 0.0],  # TUNING (not in GDD), the Inquisitor of the End: 2.2 m x 1.15
	"censer_angel": ["res://assets/models/censer_angel_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.8 m (it flies 4.5 m up: the sim lifts its feet)
	"cathedral_guardian": ["res://assets/models/cathedral_guardian_rigged.glb", "skinned", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), the miniboss: one at a time, 3.8 m
	"vael": ["res://assets/models/vael_rigged.glb", "skinned", 1.4, Color.WHITE, 0.0],  # TUNING (not in GDD), 3.0 m x 1.4 = 4.2 m (his billboard was 4.3 m)
	"seraphine": ["res://assets/models/seraphine_rigged.glb", "skinned", 1.4, Color.WHITE, 0.0],  # TUNING (not in GDD), 3.4 m x 1.4 = 4.8 m (her billboard was 4.7 m)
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
	"skeleton_archer": ["res://assets/models/archer_rigged.glb", 1.25, Color(0.72, 0.5, 1.0)],  # TUNING (not in GDD), the Gravebow: violet
	"skeleton_mage": ["res://assets/models/mage_rigged.glb", 1.25, Color(0.78, 0.45, 1.0)],  # TUNING (not in GDD), the Lich: purple
	"grave_mender": ["res://assets/models/mender_rigged.glb", 1.2, Color(1.0, 0.82, 0.45)],  # TUNING (not in GDD), the Profane Bishop: gold
	"grave_rogue": ["res://assets/models/rogue_rigged.glb", 1.15, Color(0.62, 0.35, 0.95)],  # TUNING (not in GDD), the Shadow Reaper: dark violet
	"corpse_abomination": ["res://assets/models/abomination_rigged.glb", 1.3, Color(0.95, 0.9, 0.6)],  # TUNING (not in GDD), the Bone Colossus: bone white (reuse, no own generation)
	"crypt_gargoyle": ["res://assets/models/gargoyle_rigged.glb", 1.2, Color(0.6, 1.0, 0.75)],  # TUNING (not in GDD), the Cathedral Horror: green (reuse)
	"frost_wraith": ["res://assets/models/frost_wraith_rigged.glb", 1.2, Color(0.75, 0.9, 1.0)],  # TUNING (not in GDD), the Winter Revenant: ice white
	"banshee": ["res://assets/models/banshee_rigged.glb", 1.2, Color(0.85, 0.7, 1.0)],  # TUNING (not in GDD), the Keening Lady
	"powder_wraith": ["res://assets/models/powder_wraith_rigged.glb", 1.2, Color(1.0, 0.7, 0.35)],  # TUNING (not in GDD), the Magazine Lord: ember orange
}

## Scripted props (GDD §15.0 "Props in the game"; `assets/models/props/`, authored at the billboards'
## true size: origin at the ground centre, facing -Z, vertex colours, emissive glow parts).
## Clutter kinds drawn as props, by their ViewData.CLUTTER_KINDS sprite path: the model paths a
## hash of the clutter cell picks between (one MultiMesh per model, built once at startup).
const CLUTTER_MODELS: Dictionary = {
	"res://assets/sprites/clutter/gravestone_s.png": ["res://assets/models/props/gravestone_round.glb", "res://assets/models/props/gravestone_broken.glb"],  # TUNING (not in GDD)
	"res://assets/sprites/clutter/grave_cross_s.png": ["res://assets/models/props/gravestone_cross.glb"],  # TUNING (not in GDD)
	"res://assets/sprites/clutter/standing_stone_s.png": ["res://assets/models/props/standing_stone.glb"],  # TUNING (not in GDD)
	"res://assets/sprites/clutter/dead_tree.png": ["res://assets/models/props/dead_tree_a.glb", "res://assets/models/props/dead_tree_b.glb"],  # TUNING (not in GDD)
}
## Map objects drawn as props, by their billboard sprite path (MapData.*_SPRITE): model path.
const OBJECT_MODELS: Dictionary = {
	"res://assets/sprites/objects/soul_font.png": "res://assets/models/props/soul_font.glb",  # TUNING (not in GDD)
	"res://assets/sprites/objects/coffin.png": "res://assets/models/props/coffin.glb",  # TUNING (not in GDD)
	"res://assets/sprites/objects/grave_mound.png": "res://assets/models/props/grave_mound.glb",  # TUNING (not in GDD)
	"res://assets/sprites/objects/boss_gate.png": "res://assets/models/props/boss_gate.glb",  # TUNING (not in GDD)
	"res://assets/sprites/objects/curse_skull.png": "res://assets/models/props/curse_skull.glb",  # TUNING (not in GDD)
	"res://assets/sprites/objects/curse_skull_lit.png": "res://assets/models/props/curse_skull_lit.glb",  # TUNING (not in GDD)
}
## The map object whose door turns toward the necromancer's start (the others take a hashed yaw).
const GATE_MODEL: String = "res://assets/models/props/boss_gate.glb"  # TUNING (not in GDD)
## The soul crystal pickup's model (0.69 m tall, as its billboard).
const CRYSTAL_MODEL: String = "res://assets/models/props/soul_crystal.glb"  # TUNING (not in GDD)
## The gold pickup's model (a 0.51 m coin, as its billboard; it stands on edge).
const COIN_MODEL: String = "res://assets/models/props/gold_coin.glb"  # TUNING (not in GDD)
## Strength of the props' glow parts (font water, gate runes, crystals), × their authored emission
## (at 1.0 the soul crystal rendered as a flat teal blob with no facets).
const GLOW_ENERGY: float = 0.35  # TUNING (not in GDD)
## Glow added to the gold coin so it reads as gold, not brown, in the graveyard's dim light.
const COIN_GLOW: Color = Color(0.35, 0.24, 0.04)  # TUNING (not in GDD)
## How far below the lowest ground under a prop's footprint it is set, m (no gap on a slope).
const PROP_SINK: float = 0.03  # TUNING (not in GDD)
## Side of the map squares the clutter props are grouped in, m (one MultiMesh per model and square,
## so squares out of view are culled; smaller = fewer triangles drawn, more draw calls).
const PROP_CHUNK: float = 50.0  # TUNING (not in GDD)
## Distance from the camera to a square's centre beyond which its props are not drawn, m (fog
## ExpFog 0.012 leaves ~30% at 100 m; a 1 m gravestone is a few pixels there).
const PROP_RANGE: float = 100.0  # TUNING (not in GDD)
## Radius of a clutter prop's footprint sampled for the lowest ground, m.
const PROP_FOOT: float = 0.45  # TUNING (not in GDD)
## Height of a pickup's bob, m (peak to peak).
const PICKUP_BOB: float = 0.12  # TUNING (not in GDD)
## One bob of a pickup, s.
const PICKUP_BOB_PERIOD: float = 1.6  # TUNING (not in GDD)
## How fast a soul crystal turns, rad/s.
const CRYSTAL_SPIN: float = 1.2  # TUNING (not in GDD)
## How fast a gold coin spins on edge, rad/s.
const COIN_SPIN: float = 3.5  # TUNING (not in GDD)
## How far a pickup's base sits below its sim position, m (the billboard's foot was 0.2 m below).
const PICKUP_DROP: float = 0.2  # TUNING (not in GDD), = the billboards' offset in WorldSprites

## Size of every model against its true height in metres, × (the models are authored to scale:
## necromancer 2.0 m, warrior 1.85 m, recruit 2.0 m, Sir Alaric 3.0 m).
const MODEL_SCALE: float = 1.0  # TUNING (not in GDD)
## Colour of an elite's edge glow (gold, GDD §7 "gold outline"; added to the lit colour).
const ELITE_RIM_COLOR: Color = Color(1.0, 0.75, 0.25)  # GDD §7 gold, value TUNING
## Sharpness of an elite's edge glow, exponent (higher = thinner rim).
const ELITE_RIM_POWER: float = 2.5  # TUNING (not in GDD)
## Names of the three actions every rigged character has (walk, a looping idle, one attack that
## starts and ends on the idle's first pose; tools/models/author_char_anims.py).
const WALK_ANIM: StringName = &"walk"  # TUNING (not in GDD)
## See WALK_ANIM.
const IDLE_ANIM: StringName = &"idle"  # TUNING (not in GDD)
## See WALK_ANIM.
const ATTACK_ANIM: StringName = &"attack"  # TUNING (not in GDD)
## The necromancer's looping slide pose (owner, Dec 3, 2026: "We'll need a slide as well"); a model
## without this action (every other one) keeps its idle / walk blend alone.
const SLIDE_ANIM: StringName = &"slide"  # TUNING (not in GDD)
## Walk-cycle frames baked for a crowd model, count (one MultiMesh, so one draw call, per frame).
const BAKE_FRAMES: int = 12  # TUNING (not in GDD)
## Attack frames baked for a crowd model, count (sampled from its first to its last pose, ends included).
const ATTACK_FRAMES: int = 8  # TUNING (not in GDD), coordinator brief: about 6-8
## Idle frames baked for a crowd model, count (one loop, evenly spaced).
const IDLE_FRAMES: int = 4  # TUNING (not in GDD), coordinator brief: 3-4 is enough
## Moment of each model's attack that is the hit, s from the clip's start (the authored contact:
## the warrior's slash, the recruit's thrust, the footman's stab, Sir Alaric's hammer landing, the
## necromancer's cast release). The view starts a clip this long before the sim's hit where it can.
const ATTACK_HIT: Dictionary = {  # TUNING (not in GDD), from the authored clips (commit f3a8b53)
	"res://assets/models/necromancer_rigged.glb": 0.167,
	"res://assets/models/skeleton_warrior_rigged.glb": 0.208,
	"res://assets/models/covenant_recruit_rigged.glb": 0.208,
	"res://assets/models/footman_rigged.glb": 0.208,
	"res://assets/models/sir_alaric_rigged.glb": 0.708,
	"res://assets/models/purifier_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py): swing keys at 0.25-0.65 of 0.42 s
	"res://assets/models/crossbowman_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/templar_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/zealot_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/acolyte_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/shieldbearer_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/banner_bearer_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/inquisitor_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/censer_angel_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/cathedral_guardian_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/vael_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/seraphine_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/archer_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/mage_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/mender_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/rogue_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/abomination_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/gargoyle_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/frost_wraith_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/banshee_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
	"res://assets/models/powder_wraith_rigged.glb": 0.2,  # the self-rigged attack (selfrig_anims.py), hit mid-swing
}
## Cross-fade between a skinned figure's idle and walk, s.
const ANIM_BLEND: float = 0.12  # TUNING (not in GDD), coordinator brief: about 0.1-0.15 s
## Fade in and out of a skinned figure's attack over its idle or walk, s.
const ATTACK_FADE: float = 0.06  # TUNING (not in GDD)
## Least time between two of the necromancer's cast animations, s (casts in between are not
## shown: with several spells he would otherwise twitch constantly).
const CAST_MIN_GAP: float = 0.45  # TUNING (not in GDD), coordinator brief: about 0.4 s
## First bone of the necromancer's upper body: the cast plays on it and every bone under it, so
## his legs keep walking (AnimationTree one-shot with a bone filter).
const UPPER_BODY_ROOT: String = "Waist"  # TUNING (not in GDD), Tripo's biped rig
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
## Below this ground speed a figure stands (it plays its idle), m/s.
const STAND_SPEED: float = 0.4  # TUNING (not in GDD)
## The two foot bones of every rig; the walk's "standing" pose is where they are closest (the
## pose a corpse falls from).
const FOOT_BONES: PackedStringArray = ["L_Foot", "R_Foot"]  # TUNING (not in GDD), Tripo's biped rig
## Walk-cycle samples searched for the feet-together pose of a skinned model, count.
const STAND_SAMPLES: int = 24  # TUNING (not in GDD)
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
