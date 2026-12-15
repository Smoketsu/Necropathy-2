## ModelData: the rigged 3D models that replace billboards in the view (GDD §11,
## §15.0 "Rigged models for four figures"): which figure uses which model, how it is
## drawn (a real skinned instance or a baked crowd), its scale, walk rate, turn rate and
## the ghost look. View only: nothing here touches the simulation. Data only, no logic.
class_name ModelData
extends RefCounted

## Reduced rigs, authored looking toward +Z. The view turns them toward -Z.
const CAST: String = "res://assets/models/cast/"  # GDD §11
## Rigid Black Tide rigs facing -Z. UV2 marks removable detail.
const TIDE: String = "res://assets/models/tide/"  # GDD §11
## Character ID to gameplay model. Unknown future heroes use their own billboard.
const HEROES: Dictionary = {
	"gravecaller": CAST + "gravecaller.glb",
	"houndmaster": CAST + "houndmaster.glb",
	"bone_oracle": CAST + "bone_oracle.glb",
	"wither_witch": CAST + "wither_witch.glb",
}
## Scale from the atelier's ~2.45 m figures to the original ~2 m player.
const HERO_SCALE: float = 0.82  # TUNING (not in GDD)

## Enemy kinds drawn as a model, by kind id: [model path, mode, scale ×, tint, rim]. Mode
## "baked" = a crowd of MultiMesh instances over pre-posed walk frames (fodder: hundreds can be
## alive); "skinned" = real skinned instances with their AnimationPlayer (a boss: one at a time).
## Scale: drawn size × on top of MODEL_SCALE (view only; hit radii stay the sim's). Tint: the
## model's colour × this (white = as authored; baked only). Rim: strength of the ELITE_RIM_COLOR
## edge glow, 0..2 (0 = none; baked only). Every other kind stays a billboard.
const ENEMY_MODELS: Dictionary = {
	"recruit": ["res://assets/models/covenant_recruit_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD)
	"footman": [CAST + "crimson_footman.glb", "baked", 0.78, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.8 m
	# The Shielded Footman elite: the Footman's model, bigger and gilded (the billboard had a gold
	# outline, GDD §7); it shares the Footman's baked crowd.
	"elite_footman": [CAST + "crimson_footman.glb", "baked", 0.936, Color(1.0, 0.88, 0.55), 1.0],  # GDD §7 gold outline, values TUNING
	# Dec 2026 batch (Tripo concept -> free self-rig; GDD §15.0 "Models for the rest of the Act I roster"; sizes from tools/models/batch_units.py).
	"purifier": [CAST + "purifier.glb", "baked", 0.76, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.75 m
	"elite_purifier": [CAST + "purifier.glb", "baked", 0.912, Color(1.0, 0.88, 0.55), 1.0],  # GDD §7 gold outline, values TUNING (the Splitting Purifier: bigger and gilded)
	"crossbowman": ["res://assets/models/crossbowman_rigged.glb", "baked", 1.0, Color.WHITE, 0.0],  # TUNING (not in GDD), 1.8 m
	"templar": [CAST + "templar_knight.glb", "baked", 0.96, Color.WHITE, 0.0],  # TUNING (not in GDD), 2.6 m with the spear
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
	# Act II crews, elites and bosses. Sizes and gold tint are TUNING (not in GDD).
	"deckhand": [TIDE + "deckhand.glb", "baked", 0.8, Color.WHITE, 0.0],
	"musketeer": [TIDE + "musketeer.glb", "baked", 0.78, Color.WHITE, 0.0],
	"gunnery_mate": [TIDE + "gunnery_mate.glb", "baked", 0.86, Color.WHITE, 0.0],
	"powder_runner": [TIDE + "powder_runner.glb", "baked", 0.83, Color.WHITE, 0.0],
	"boarding_bruiser": [TIDE + "boarding_bruiser.glb", "baked", 1.1, Color.WHITE, 0.0],
	"boatswain": [TIDE + "boatswain.glb", "baked", 0.9, Color.WHITE, 0.0],
	"swashbuckler": [TIDE + "swashbuckler.glb", "baked", 0.91, Color.WHITE, 0.0],
	"voodoo_navigator": [TIDE + "voodoo_navigator.glb", "baked", 0.94, Color.WHITE, 0.0],
	"elite_bruiser": [TIDE + "elite_bruiser.glb", "baked", 1.2, Color(1.0, 0.88, 0.55), 1.0],
	"elite_runner": [TIDE + "elite_runner.glb", "baked", 1.0, Color(1.0, 0.88, 0.55), 1.0],
	"hull_crab": [TIDE + "hull_crab.glb", "baked", 1.0, Color.WHITE, 0.0],
	"reef_shark": [TIDE + "reef_shark.glb", "baked", 1.0, Color.WHITE, 0.0],
	"ghost_longboat": [TIDE + "ghost_longboat.glb", "baked", 1.0, Color.WHITE, 0.0],
	"crow": [TIDE + "crow.glb", "skinned", 1.75, Color.WHITE, 0.0],
	"marrec": [TIDE + "marrec.glb", "skinned", 1.85, Color.WHITE, 0.0],
	"vandermere": [TIDE + "vandermere.glb", "skinned", 1.95, Color.WHITE, 0.0],
	"gorran": [TIDE + "gorran.glb", "skinned", 1.26, Color.WHITE, 0.0],
	"ghost_bosun": [TIDE + "ghost_bosun.glb", "skinned", 1.18, Color.WHITE, 0.0],
	"hollow_eye": [TIDE + "hollow_eye.glb", "skinned", 1.14, Color.WHITE, 0.0],
}
## Weapon ID to [base mesh ID, evolution mesh ID, base scale, evolved scale, evolved rim].
## Scales multiply the authored dimensions, including the hover gap. TUNING (not in GDD).
const GHOST_MODELS: Dictionary = {
	"skeleton_warrior": ["skeleton_warrior", "death_knight", 0.82, 0.96, Color("739eff")],
	"skeleton_archer": ["skeleton_archer", "gravebow", 0.79, 0.90, Color("b880ff")],
	"skeleton_mage": ["skeleton_mage", "lich", 0.77, 0.86, Color("c773ff")],
	"grave_mender": ["grave_mender", "profane_bishop", 0.73, 0.81, Color("ffd173")],
	"bone_hounds": ["bone_hounds", "hellhound", 0.58, 0.72, Color("ff894e")],
	"grave_rogue": ["grave_rogue", "shadow_reaper", 0.76, 0.86, Color("9e59f2")],
	"corpse_abomination": ["corpse_abomination", "bone_colossus", 0.84, 0.98, Color("f2e699")],
	"crypt_gargoyle": ["crypt_gargoyle", "cathedral_horror", 0.75, 0.87, Color("99ffbf")],
	"frost_wraith": ["frost_wraith", "winter_revenant", 0.75, 0.85, Color("bfe6ff")],
	"banshee": ["banshee", "keening_lady", 0.73, 0.82, Color("d9b3ff")],
	"spawn_of_the_deep": ["spawn_of_the_deep", "leviathan", 0.77, 0.83, Color("61caff")],
	"powder_wraith": ["powder_wraith", "magazine_lord", 0.64, 0.70, Color("ffb359")],
	"bound_succubus": ["bound_succubus", "lilim_matriarch", 0.70, 0.79, Color("ff79bf")],
}
## Optional cosmetic on the base Grave Mender, selected in Settings.
const WARDER: String = "crypt_warder"  # GDD §15.0
## Contact phase of the attack clip, fraction of duration.
const CONTACT_PHASE: float = 0.5  # TUNING (not in GDD)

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
## Boss contact time within the slam animation, seconds.
const ATTACK_HIT: Dictionary = {  # TUNING (not in GDD)
	"res://assets/models/sir_alaric_rigged.glb": 0.708,
	"res://assets/models/cathedral_guardian_rigged.glb": 0.2,
	"res://assets/models/vael_rigged.glb": 0.2,
	"res://assets/models/seraphine_rigged.glb": 0.2,
	TIDE + "crow.glb": 0.5,
	TIDE + "marrec.glb": 0.5,
	TIDE + "vandermere.glb": 0.5,
	TIDE + "gorran.glb": 0.5,
	TIDE + "ghost_bosun.glb": 0.5,
	TIDE + "hollow_eye.glb": 0.5,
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
## Skinned instances per kind, allocated on demand. Roster previews stage three minibosses.
const SKINNED_CAP: int = 3  # TUNING (not in GDD)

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
