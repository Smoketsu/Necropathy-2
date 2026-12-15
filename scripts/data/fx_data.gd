## FxData: numbers of the view's cheap combat effects (GDD §11, §15.0 "Skeleton Warrior
## rework" and "Cheap combat effects"): the Skeleton Warrior's slash arc and its procedural
## swing, impact bursts, shot trails, Shadow Blast rings, death puffs, cast flashes, their
## colours per weapon and the caps, the models' reactions (hit flash, corpses, jabs, the
## necromancer's hurt flash and the HUD's red edge) and the enemy shots' trails and bursts.
## Read by WorldFx, WorldSprites, WorldModels, HurtVignette and FxEvents (its cap).
## View only: nothing here changes the simulation, and effect timing runs on view or tick
## time, never the sim's RNG. Data only, no logic.
class_name FxData
extends RefCounted

# --- Skeleton Warrior slash (drawn from GhostHost.slash_tick / slash_yaw) ---------------

## Seconds a slash arc stays on screen after the hit.
const SLASH_TIME: float = 0.2  # TUNING (not in GDD), owner brief: ~0.15-0.25 s
## Share of SLASH_TIME the arc's leading edge takes to sweep from one side of the cone to the other, 0..1.
const SLASH_SWEEP_SHARE: float = 0.55  # TUNING (not in GDD)
## Height of the slash arc above the warrior's drawn feet, m (about its waist; the model is 1.85 m).
const SLASH_HEIGHT: float = 0.9  # TUNING (not in GDD)
## Inner edge of the crescent, share of the slash reach (0..1; the band runs from here to the reach).
const SLASH_INNER: float = 0.6  # TUNING (not in GDD)
## Slash arc colour (soul-teal, additive; alpha = peak strength).
const SLASH_COLOR: Color = Color(0.35, 1.0, 0.85, 0.9)  # GDD §11 (soul-teal), value TUNING
## Slash arc colour once evolved (Death Knight): a colder blue, and stronger.
const SLASH_COLOR_EVOLVED: Color = Color(0.5, 0.75, 1.0, 1.0)  # TUNING (not in GDD)
## Seconds a warrior billboard's swing lasts (its lunge; the model plays its attack clip instead).
const SWING_TIME: float = 0.25  # TUNING (not in GDD)
## How far a warrior billboard lunges toward its slash at the swing's peak, m (it recovers to its post).
const SWING_LUNGE: float = 0.35  # TUNING (not in GDD)
## Seconds the warrior keeps facing its latest slash before turning back to the necromancer's way.
const SLASH_HOLD: float = 0.6  # TUNING (not in GDD)

# --- Skeleton Archer shot and Bone Hounds pounce (GDD §15.0 "Skeleton Archer and Bone Hounds rework") ---

## How far an archer jumps along its shot at the kick's peak, m (negative = it recoils back
## from the target as the arrow leaves, then settles on its post over SWING_TIME).
const SHOT_KICK: float = -0.25  # TUNING (not in GDD)
## Height of a pouncing hound's leap above the straight line from its post to the landing, m.
const POUNCE_HEIGHT: float = 0.9  # TUNING (not in GDD)
## The same hump for the other classes that leave their posts (GDD §15.0 "Five more summon classes"), m by weapon
## id; a class missing here uses POUNCE_HEIGHT. The rogue's dash is flat, the gargoyle's dive a shallow climb first.
const POUNCE_HEIGHTS: Dictionary = {"corpse_abomination": 2.2, "grave_rogue": 0.0, "crypt_gargoyle": 0.6, "powder_wraith": 3.0}  # TUNING (not in GDD); the Powder Wraith's high bomber arc

# --- Colours per weapon -----------------------------------------------------------------

## Effect colour by weapon id: [base form, evolved form] (additive; alpha = peak strength).
## A weapon missing here uses DEFAULT_COLOR. Evolutions read clearly different (GDD §5, §11).
const WEAPON_COLORS: Dictionary = {
	"shadow_bolt": [Color(0.72, 0.4, 1.0, 0.9), Color(0.95, 0.35, 1.0, 1.0)],  # TUNING (not in GDD); Void Barrage hotter magenta
	"bone_spear": [Color(1.0, 0.95, 0.82, 0.8), Color(1.0, 0.8, 0.45, 1.0)],  # TUNING (not in GDD); Ossuary Lance gold
	"shadow_blast": [Color(0.62, 0.35, 1.0, 0.85), Color(0.9, 0.25, 0.85, 1.0)],  # TUNING (not in GDD); Abyssal Detonation magenta
	"skeleton_archer": [Color(0.6, 1.0, 0.9, 0.7), Color(0.65, 0.5, 1.0, 0.9)],  # TUNING (not in GDD); Gravebow violet
	"skeleton_warrior": [Color(0.35, 1.0, 0.85, 0.8), Color(0.7, 0.85, 1.0, 1.0)],  # GDD §11 soul-teal, value TUNING; Death Knight pale blue
	"bone_hounds": [Color(0.35, 1.0, 0.85, 0.6), Color(1.0, 0.5, 0.15, 0.9)],  # TUNING (not in GDD); Hellhound fire
	"orb_shield": [Color(0.75, 0.45, 1.0, 0.85), Color(0.4, 1.0, 0.8, 1.0)],  # TUNING (not in GDD); Eclipse Ward the eclipse orb's teal rim
	"soul_chains": [Color(0.75, 0.6, 1.0, 1.0), Color(0.4, 1.0, 0.55, 1.0)],  # TUNING (not in GDD); Chains of the Damned grave green
	"flaming_sword": [Color(1.0, 0.55, 0.15, 0.95), Color(1.0, 0.85, 0.4, 1.0)],  # TUNING (not in GDD); Sword at the Gate white-gold fire
	"death_ray": [Color(0.85, 0.3, 1.0, 0.95), Color(0.3, 0.9, 1.0, 1.0)],  # TUNING (not in GDD); Event Horizon cold cyan
	"meteor_call": [Color(1.0, 0.45, 0.1, 0.95), Color(1.0, 0.2, 0.35, 1.0)],  # TUNING (not in GDD); Extinction Event crimson
	"plague_cloud": [Color(0.55, 0.95, 0.2, 0.75), Color(0.85, 1.0, 0.15, 0.85)],  # TUNING (not in GDD); Pestilence sickly yellow
	"wither": [Color(0.55, 0.75, 0.3, 0.6), Color(0.35, 1.0, 0.55, 0.75)],  # TUNING (not in GDD); Necrotic Blight grave green
	"soul_siphon": [Color(1.0, 0.25, 0.4, 0.9), Color(1.0, 0.5, 0.85, 1.0)],  # TUNING (not in GDD); Soul Rapture rose
	"holy_ground": [Color(1.0, 0.78, 0.3, 0.9), Color(1.0, 0.78, 0.3, 0.9)],  # GDD §10 gold (the Covenant's holy light): a Radiant Inquisitor's ground igniting
	"banner_bearer": [Color(1.0, 0.35, 0.2, 0.5), Color(1.0, 0.35, 0.2, 0.5)],  # GDD §10 crimson = danger: a Banner Bearer's pulse
	"relic_step_shroud": [Color(0.6, 0.4, 1.0, 0.8), Color(0.6, 0.4, 1.0, 0.8)],  # TUNING (not in GDD)
	"relic_leapers_skull": [Color(0.72, 0.4, 1.0, 0.9), Color(0.72, 0.4, 1.0, 0.9)],  # TUNING (not in GDD), Shadow Bolt's violet
	"relic_sled_ribs": [Color(1.0, 0.95, 0.82, 0.8), Color(1.0, 0.95, 0.82, 0.8)],  # TUNING (not in GDD), bone
	"coin_jar": [Color(0.95, 0.6, 0.3, 0.8), Color(0.95, 0.6, 0.3, 0.8)],  # TUNING (not in GDD), fired clay: a Coin Jar's shard burst
	"curse_skull": [Color(1.0, 0.2, 0.15, 0.9), Color(1.0, 0.2, 0.15, 0.9)],  # GDD §10 crimson = danger / penalty: a Curse Skull's pulse
	"vael_volley": [Color(1.0, 0.45, 0.25, 0.8), Color(1.0, 0.45, 0.25, 0.8)],  # TUNING (not in GDD): Marshal Vael's arrows landing
	"vael_phalanx": [Color(0.95, 0.75, 0.35, 0.6), Color(0.95, 0.75, 0.35, 0.6)],  # TUNING (not in GDD): his shield line forming
	"vael_rally": [Color(1.0, 0.35, 0.2, 0.6), Color(1.0, 0.35, 0.2, 0.6)],  # GDD §10 crimson: his Holy Standard's pulse
	"seraphine_beam": [Color(1.0, 0.9, 0.5, 0.9), Color(1.0, 0.9, 0.5, 0.9)],  # GDD §10 gold: a Lance of Dawn igniting
	"seraphine_judgment": [Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.85, 0.4, 1.0)],  # GDD §10 gold: a Judgment falling
	"seraphine_blink": [Color(1.0, 0.95, 0.75, 0.9), Color(1.0, 0.95, 0.75, 0.9)],  # TUNING (not in GDD): Seraphine appearing
	"skeleton_mage": [Color(0.55, 0.85, 1.0, 0.9), Color(0.55, 1.0, 0.45, 1.0)],  # TUNING (not in GDD); the Lich's grave green
	"corpse_abomination": [Color(0.75, 0.95, 0.6, 0.75), Color(1.0, 0.92, 0.75, 0.95)],  # TUNING (not in GDD); the Bone Colossus bone white
	"grave_rogue": [Color(0.5, 1.0, 0.85, 0.85), Color(0.7, 0.3, 1.0, 1.0)],  # TUNING (not in GDD); the Shadow Reaper violet
	"crypt_gargoyle": [Color(0.7, 0.85, 0.95, 0.8), Color(1.0, 0.75, 0.4, 1.0)],  # TUNING (not in GDD); the Cathedral Horror's stained-glass amber
	"frost_wraith": [Color(0.6, 0.85, 1.0, 0.85), Color(0.85, 0.95, 1.0, 1.0)],  # TUNING (not in GDD); the Winter Revenant whiter
	"soul_bell": [Color(0.4, 1.0, 0.9, 0.9), Color(0.4, 1.0, 0.9, 0.9)],  # GDD §10 soul-teal: a Soul Bell's toll (added Dec 7, 2026)
	"challenge_cairn": [Color(1.0, 0.25, 0.2, 0.9), Color(1.0, 0.8, 0.35, 1.0)],  # GDD §10 crimson as its pack wakes, gold when it pays (added Dec 7, 2026)
	"ferryman": [Color(0.7, 0.45, 1.0, 0.8), Color(0.7, 0.45, 1.0, 0.8)],  # GDD §10 violet: the Ferryman's lantern (added Dec 7, 2026)
	"relic_gravel_heel": [Color(0.85, 0.75, 0.6, 0.8), Color(0.85, 0.75, 0.6, 0.8)],  # TUNING (not in GDD), dust (added Dec 7, 2026)
	"relic_drummers_femur": [Color(0.5, 1.0, 0.85, 0.75), Color(0.5, 1.0, 0.85, 0.75)],  # TUNING (not in GDD), soul-teal (added Dec 7, 2026)
	"relic_ouroboros": [Color(0.95, 0.85, 0.55, 0.9), Color(0.95, 0.85, 0.55, 0.9)],  # TUNING (not in GDD), old bone gold (added Dec 7, 2026)
	"corpse_explosion": [Color(0.75, 0.9, 0.35, 0.9), Color(1.0, 0.4, 0.2, 1.0)],  # TUNING (not in GDD): bile green; Grave Eruption ember red
	"undertow": [Color(0.3, 0.6, 1.0, 0.85), Color(0.35, 1.0, 0.9, 1.0)],  # TUNING (not in GDD): deep blue; Maelstrom sea-teal
	"bone_mines": [Color(1.0, 0.9, 0.7, 0.85), Color(1.0, 0.55, 0.25, 1.0)],  # TUNING (not in GDD): bone; Killing Ground powder orange
	"wheel_of_eyes": [Color(0.45, 0.7, 1.0, 0.9), Color(1.0, 0.9, 0.5, 1.0)],  # TUNING (not in GDD): the Ophan's blue fire; Ophanim gold
	"bone_wall": [Color(0.95, 0.9, 0.8, 0.7), Color(0.85, 0.3, 0.3, 0.9)],  # TUNING (not in GDD): bone; Charnel Bastion blood red
	"heros_fist": [Color(1.0, 0.8, 0.3, 0.9), Color(1.0, 0.3, 0.6, 1.0)],  # TUNING (not in GDD): heroic gold; Doomsday star magenta
	"frost_wraith_shatter": [Color(0.85, 0.95, 1.0, 1.0), Color(0.85, 0.95, 1.0, 1.0)],  # TUNING (not in GDD): a frozen enemy shattering
	"banshee": [Color(0.75, 0.9, 1.0, 0.7), Color(0.85, 0.55, 1.0, 0.9)],  # TUNING (not in GDD); the Keening Lady's mourning violet
	"spawn_of_the_deep": [Color(0.2, 0.85, 0.7, 0.85), Color(0.25, 0.5, 1.0, 1.0)],  # TUNING (not in GDD), abyssal teal; the Leviathan deep blue
	"powder_wraith": [Color(1.0, 0.6, 0.2, 0.95), Color(1.0, 0.3, 0.15, 1.0)],  # TUNING (not in GDD), powder fire; the Magazine Lord red
	"bound_succubus": [Color(1.0, 0.4, 0.75, 0.9), Color(1.0, 0.25, 0.5, 1.0)],  # TUNING (not in GDD), charm pink; the Lilim Matriarch deeper rose
	"grave_mender": [Color(0.55, 1.0, 0.6, 0.8), Color(0.95, 0.8, 0.35, 1.0)],  # TUNING (not in GDD), mending green; the Profane Bishop's tarnished gold
	"crow_leap": [Color(0.85, 0.85, 0.95, 0.9), Color(0.85, 0.85, 0.95, 0.9)],  # TUNING (not in GDD): Captain Crow landing (gull grey)
	"crow_barrel": [Color(1.0, 0.55, 0.2, 0.95), Color(1.0, 0.55, 0.2, 0.95)],  # TUNING (not in GDD): a powder barrel going off
	"crow_fire": [Color(1.0, 0.4, 0.1, 0.95), Color(1.0, 0.4, 0.1, 0.95)],  # TUNING (not in GDD): the Fire Ship's line igniting
	"marrec_broadside": [Color(1.0, 0.75, 0.4, 0.9), Color(1.0, 0.75, 0.4, 0.9)],  # TUNING (not in GDD): a cannon lane firing (muzzle flash)
	"marrec_mortar": [Color(0.95, 0.5, 0.25, 0.9), Color(0.95, 0.5, 0.25, 0.9)],  # TUNING (not in GDD): a mortar shell landing
	"marrec_chain": [Color(0.75, 0.75, 0.8, 0.9), Color(0.75, 0.75, 0.8, 0.9)],  # TUNING (not in GDD): iron chain shot
	"vandermere_heave": [Color(0.35, 0.85, 0.85, 0.85), Color(0.35, 0.85, 0.85, 0.85)],  # TUNING (not in GDD): the Heave's wave rising (sea-teal)
	"vandermere_anchor": [Color(0.5, 0.95, 0.8, 0.9), Color(0.5, 0.95, 0.8, 0.9)],  # TUNING (not in GDD): a spectral anchor falling
}
## Effect colour of a source not in WEAPON_COLORS (relics, the Banner nova, ...).
const DEFAULT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)  # TUNING (not in GDD)
## Size of an evolved weapon's bursts, flashes, trails and rings against the base form's, ×.
const EVOLVED_SCALE: float = 1.5  # TUNING (not in GDD)

# --- Impact bursts (FxEvents HIT) ---------------------------------------------------------

## Seconds an impact burst lasts.
const HIT_TIME: float = 0.15  # TUNING (not in GDD), owner brief ~0.15 s
## Impact burst radius when it appears, m.
const HIT_SIZE_START: float = 0.35  # TUNING (not in GDD)
## Impact burst radius when it fades out, m.
const HIT_SIZE_END: float = 0.85  # TUNING (not in GDD)
## Impact burst strength against the weapon colour's alpha, × (dense fights pile bursts up: kept below 1).
const HIT_ALPHA: float = 0.7  # TUNING (not in GDD)

# --- Death puffs (FxEvents DEATH) ---------------------------------------------------------

## Seconds a death puff lasts.
const DEATH_TIME: float = 0.35  # TUNING (not in GDD)
## Death puff radius at the start and the end, × the enemy's body radius.
const DEATH_SIZE_START: float = 1.0  # TUNING (not in GDD)
## See DEATH_SIZE_START.
const DEATH_SIZE_END: float = 2.0  # TUNING (not in GDD)
## Death puff colour (a pale soul wisp; alpha = peak strength).
const DEATH_COLOR: Color = Color(0.7, 0.85, 0.9, 0.35)  # TUNING (not in GDD)
## Height the puff rises over its life, m.
const DEATH_RISE: float = 0.6  # TUNING (not in GDD)

# --- Shadow Blast (FxEvents BLAST) --------------------------------------------------------

## Seconds the blast's ground ring lasts (it reaches the real radius at RING_GROW_SHARE of it).
const RING_TIME: float = 0.45  # TUNING (not in GDD)
## Share of RING_TIME the ring takes to grow from nothing to the blast radius, 0..1.
const RING_GROW_SHARE: float = 0.6  # TUNING (not in GDD), = the sim's cosmetic shard ring (0.25 s)
## Ring band width, share of the ring's radius (0..1).
const RING_WIDTH: float = 0.18  # TUNING (not in GDD)
## Height of the ring above the highest ground under it, m (keeps it out of the terrain).
const RING_LIFT: float = 0.12  # TUNING (not in GDD)
## Points around the blast's rim where the ground is sampled; the ring is laid at the highest, count.
const RING_SAMPLES: int = 8  # TUNING (not in GDD)
## Seconds the blast's centre flash lasts.
const FLASH_TIME: float = 0.15  # TUNING (not in GDD)
## Centre flash radius, share of the blast radius (0..1).
const FLASH_SHARE: float = 0.25  # TUNING (not in GDD)

# --- Shot trails (read from Shots each frame) -------------------------------------------

## Camera-facing core radii, m. Visible before the trail grows and on incoming shots.
const SHOT_CORE: float = 0.24  # TUNING (not in GDD)
## Falling Meteor Call core radius, m.
const METEOR_CORE: float = 0.65  # TUNING (not in GDD)
## Enemy bolt core radius, m.
const HOSTILE_CORE: float = 0.36  # TUNING (not in GDD)
## Moving Weapon.props() entries drawn in full by Weapon.marks() with effects enabled.
const MOVING_PROPS: Array[String] = ["wheel_of_eyes", "undertow", "heros_fist"]

## Seconds of flight a trail covers behind a shot (its length = speed × this, m).
const TRAIL_TIME: float = 0.08  # TUNING (not in GDD)
## Trail half-width, m.
const TRAIL_WIDTH: float = 0.16  # TUNING (not in GDD)
## Trail strength against the weapon colour's alpha, ×.
const TRAIL_ALPHA: float = 0.8  # TUNING (not in GDD)

# --- Cast flash (FxEvents CAST) -----------------------------------------------------------

## Seconds a cast flash lasts.
const CAST_TIME: float = 0.08  # TUNING (not in GDD)
## Cast flash radius, m.
const CAST_SIZE: float = 0.6  # TUNING (not in GDD)
## Where the flash sits from the necromancer's body centre: ahead along his facing, m.
const CAST_AHEAD: float = 0.45  # TUNING (not in GDD)
## ... and up, m (about the staff's head).
const CAST_UP: float = 0.5  # TUNING (not in GDD)

# --- Reactions on the models (WorldModels, HurtVignette; drawn from the sim's data) ---------

## Seconds an enemy model flashes after it takes damage (seen as its HP dropping between frames).
const HIT_FLASH_TIME: float = 0.09  # TUNING (not in GDD), owner brief ~0.08-0.1 s
## Colour of an enemy's hit flash at its peak (added as emission, so it brightens the lit model).
const HIT_FLASH_COLOR: Color = Color(1.0, 1.0, 1.0)  # TUNING (not in GDD)
## Strength of the hit flash at its peak, × HIT_FLASH_COLOR (0..2).
const HIT_FLASH_STRENGTH: float = 0.7  # TUNING (not in GDD)
## Seconds a model enemy's corpse takes to fall over, sink and fade.
const CORPSE_TIME: float = 0.45  # TUNING (not in GDD), owner brief ~0.4-0.5 s
## How far a corpse tips backward (away from the necromancer it faced), rad (~80°).
const CORPSE_FALL: float = 1.4  # TUNING (not in GDD)
## Share of the corpse's time it takes to fall over, 0..1 (it falls fast, then sinks).
const CORPSE_FALL_SHARE: float = 0.55  # TUNING (not in GDD)
## How far a corpse sinks into the ground by the end, m.
const CORPSE_SINK: float = 0.5  # TUNING (not in GDD)
## How much a corpse shrinks by the end, share of its size (0..1).
const CORPSE_SHRINK: float = 0.25  # TUNING (not in GDD)
## Share of the corpse's time after which it starts to fade out, 0..1.
const CORPSE_FADE_FROM: float = 0.4  # TUNING (not in GDD)
## Most baked corpses falling at once, count (a new one replaces the oldest).
const CORPSE_CAP: int = 64  # TUNING (not in GDD)
## Seconds Sir Alaric's body takes to sink and fade (slower than fodder: he is the boss).
const BOSS_CORPSE_TIME: float = 1.6  # TUNING (not in GDD)
## How far Sir Alaric tips back as he sinks, rad.
const BOSS_CORPSE_FALL: float = 0.35  # TUNING (not in GDD)
## How far Sir Alaric sinks by the end, m (his model is 4 m tall).
const BOSS_CORPSE_SINK: float = 2.5  # TUNING (not in GDD)
## Seconds of one jab of a recruit or footman touching the necromancer (its 0.5 s attack clip, then a beat; it repeats while in contact).
const JAB_PERIOD: float = 0.55  # TUNING (not in GDD)
## Extra distance beyond the sim's contact reach at which the jab still shows, m (enemies jostle at the edge).
const JAB_SLACK: float = 0.15  # TUNING (not in GDD)
## Seconds the necromancer's red flash (and the HUD's red edge) lasts after he is hurt.
const HURT_TIME: float = 0.18  # TUNING (not in GDD)
## Least time between two hurt flashes, s (contact damage lands every tick: this makes it pulse).
const HURT_REPEAT: float = 0.35  # TUNING (not in GDD)
## Colour of the necromancer's hurt flash at its peak (added as emission).
const HURT_COLOR: Color = Color(1.0, 0.12, 0.08)  # GDD §10 crimson = danger, value TUNING
## Colour of the HUD's red edge at its peak (alpha = its strength at the screen's rim).
const HURT_VIGNETTE_COLOR: Color = Color(0.85, 0.05, 0.05, 0.32)  # GDD §10 crimson = danger, value TUNING
## Where the HUD's red edge starts, share of the way from the screen's centre to its corner (0..1).
const HURT_VIGNETTE_INNER: float = 0.68  # TUNING (not in GDD)

# --- Enemy shots (read from HostileShots each frame) ---------------------------------------

## Trail colour behind an enemy bolt (crimson to gold: the Covenant's side, not the necromancer's).
const HOSTILE_TRAIL_COLOR: Color = Color(1.0, 0.3, 0.12, 1.0)  # GDD §10 crimson = danger, value TUNING
## Seconds of flight a hostile trail covers (length = bolt speed × this, m; bolts are slow, so longer than TRAIL_TIME).
const HOSTILE_TRAIL_TIME: float = 0.2  # TUNING (not in GDD)
## Hostile trail half-width, m.
const HOSTILE_TRAIL_WIDTH: float = 0.2  # TUNING (not in GDD)
## Colour of the burst where an enemy bolt ends (it hit, struck the ground or ran out).
const HOSTILE_HIT_COLOR: Color = Color(1.0, 0.7, 0.25, 0.9)  # GDD §10 gold (the Covenant's holy light), value TUNING
## Hostile burst radius at its start and its end, m.
const HOSTILE_HIT_SIZE_START: float = 0.3  # TUNING (not in GDD)
## See HOSTILE_HIT_SIZE_START.
const HOSTILE_HIT_SIZE_END: float = 0.9  # TUNING (not in GDD)
## Seconds a hostile burst lasts.
const HOSTILE_HIT_TIME: float = 0.2  # TUNING (not in GDD)

# --- Soul Chains lightning (FxEvents ARC) and Orb Shield orbs (WorldSprites.body_at) ------

## Seconds one lightning link stays on screen (it re-jags once halfway).
const ARC_TIME: float = 0.18  # TUNING (not in GDD), one clear flash like the warriors' slash
## Half-width of a lightning link's quad, m (the jags swing up to 0.6 of it; the bright core ~0.05 m).
const ARC_WIDTH: float = 0.45  # TUNING (not in GDD)
## Radius of the glow on an orb, m (the orb sprite is ~0.65 m across).
const ORB_GLOW_SIZE: float = 0.5  # TUNING (not in GDD)
## Strength of the orb glow against the weapon colour's alpha, ×.
const ORB_GLOW_ALPHA: float = 1.0  # TUNING (not in GDD)
## Length of the streak trailing an orb along its orbit, m.
const ORB_TRAIL_LENGTH: float = 1.1  # TUNING (not in GDD)
## Half-width of the orb trail, m.
const ORB_TRAIL_WIDTH: float = 0.16  # TUNING (not in GDD)
## Strength of the orb trail against the weapon colour's alpha, ×.
const ORB_TRAIL_ALPHA: float = 0.7  # TUNING (not in GDD)

# --- Caps (view cost) -------------------------------------------------------------------

## Most slash arcs drawn at once (one per warrior ghost at most), count.
const ARC_CAP: int = 40  # TUNING (not in GDD), = HostData.ARMY_CAP
## Most pooled effects (bursts, puffs, rings, flashes) alive at once; a new one replaces the oldest.
const POOL_CAP: int = 320  # TUNING (not in GDD)
## One camera-facing core and at most one trail per player or hostile shot.
const FX_PER_SHOT: int = 2  # TUNING (not in GDD)
## Most orb glows and trails drawn at once (two per weapon body), count.
const BODY_FX_CAP: int = 32  # TUNING (not in GDD), = 2 × ViewData.BODY_CAP
## Most weapon shapes (Weapon.marks(): the M2 spells' swings, beams, telegraphs, clouds, auras, tethers) drawn at once, count.
const SPELL_FX_CAP: int = 160  # TUNING (not in GDD)
## Inner edge of a spell's crescent (Flaming Sword), share of its reach, 0..1 (wider band than a warrior's slash).
const SPELL_ARC_INNER: float = 0.35  # TUNING (not in GDD)

## Most events the sim records before the view drains them (newest dropped beyond it).
const EVENT_CAP: int = 512  # TUNING (not in GDD)

# --- The later summon classes (WorldFx._classes(); GDD §15.0 "Five more summon classes") ----------

## Most instances the later classes' moments draw at once: an orb or chill ring, a mark and a streak per ghost,
## and the ice on frozen enemies, count.
const CLASS_FX_CAP: int = 240  # TUNING (not in GDD), 3 × HostData.ARMY_CAP + 120 frozen
## Height of a Skeleton Mage's orb arc above the straight line to its burst point, m.
const LOB_HEIGHT: float = 2.5  # TUNING (not in GDD)
## Where the orb leaves a mage: this far above its drawn feet, m (its raised hands).
const LOB_FROM_UP: float = 1.4  # TUNING (not in GDD)
## Radius of the orb's coloured glow, m.
const LOB_GLOW: float = 0.7  # TUNING (not in GDD)
## Strength of that glow against the weapon colour's alpha, ×.
const LOB_GLOW_ALPHA: float = 0.8  # TUNING (not in GDD)
## Radius of the orb's bright core, m.
const LOB_CORE: float = 0.28  # TUNING (not in GDD)
## Colour of the orb's core (additive near-white).
const LOB_CORE_COLOR: Color = Color(0.9, 1.0, 1.0, 0.9)  # TUNING (not in GDD)
## Weapon id -> the number key whose radius (× Area) the mark under its leap or dive closes to.
const SORTIE_MARKS: Dictionary = {"corpse_abomination": "stomp_radius", "crypt_gargoyle": "dive_radius", "powder_wraith": "blast_radius"}  # TUNING (not in GDD)
## The mark's radius when the leap or dive starts, × the real radius (it closes to 1 at the landing).
const MARK_START: float = 1.6  # TUNING (not in GDD)
## Strength of the mark against the weapon colour's alpha, ×.
const MARK_ALPHA: float = 0.75  # TUNING (not in GDD)
## Band width of the mark, share of its radius (0..1).
const MARK_WIDTH: float = 0.1  # TUNING (not in GDD)
## Half-width of a Grave Rogue's dash streak, m.
const DASH_WIDTH: float = 0.3  # TUNING (not in GDD)
## Strength of the dash streak at the dash's start against the weapon colour's alpha, × (it fades over the dash).
const DASH_ALPHA: float = 0.9  # TUNING (not in GDD)
## Strength of a Frost Wraith's chill ring against the weapon colour's alpha, × (faint: it is always on).
const AURA_ALPHA: float = 0.22  # TUNING (not in GDD)
## Band width of the chill ring, share of its radius (0..1).
const AURA_WIDTH: float = 0.06  # TUNING (not in GDD)
## Radius of the ice glint on a frozen enemy, × its body radius.
const ICE_SIZE: float = 1.3  # TUNING (not in GDD)
## Colour of the ice glint (pale blue, additive).
const ICE_COLOR: Color = Color(0.3, 0.6, 1.0, 0.3)  # TUNING (not in GDD)
## Colour of the ice glint once evolved (Winter Revenant: whiter).
const ICE_COLOR_EVOLVED: Color = Color(0.5, 0.8, 1.0, 0.4)  # TUNING (not in GDD)
## Largest SlowList factor still drawn as ice (a boss slowed to 0.65 of its speed is not frozen), 0..1.
const ICE_MAX_FACTOR: float = 0.2  # TUNING (not in GDD)

# --- The last five summon classes (their Weapon.marks(); GDD §15.0 "The last five summon classes") ------

## Most weakened enemies a Banshee marks with a glint at once, count.
const WEAK_MARKS: int = 24  # TUNING (not in GDD), inside SPELL_FX_CAP
## Height of a weakened enemy's glint above its body centre, × its centre height.
const WEAK_UP: float = 0.6  # TUNING (not in GDD)
## Radius of that glint, × its body radius.
const WEAK_SIZE: float = 0.8  # TUNING (not in GDD)
## Strength of that glint against the weapon colour's alpha, ×.
const WEAK_ALPHA: float = 0.45  # TUNING (not in GDD)
## Tentacles drawn round a Spawn of the Deep's grab, count.
const TENTACLES: int = 6  # TUNING (not in GDD)
## Where a tentacle rises, share of the grab radius out from its centre, 0..1.
const TENTACLE_OUT: float = 0.8  # TUNING (not in GDD)
## How far a tentacle's tip leans in toward the grab's centre, share of the way, 0..1.
const TENTACLE_LEAN: float = 0.35  # TUNING (not in GDD)
## Height of a tentacle's tip above the ground at full rise, m.
const TENTACLE_HEIGHT: float = 1.9  # TUNING (not in GDD)
## Half-width of a tentacle, m.
const TENTACLE_WIDTH: float = 0.22  # TUNING (not in GDD)
## Seconds a tentacle takes to rise (and to sink at the end of the hold).
const TENTACLE_RISE: float = 0.2  # TUNING (not in GDD)
## Band width of the grab's ground ring, share of its radius (0..1).
const TENTACLE_RING_WIDTH: float = 0.12  # TUNING (not in GDD)
## Strength of that ring against the weapon colour's alpha, ×.
const TENTACLE_ALPHA: float = 0.7  # TUNING (not in GDD)
## Seconds before a Powder Wraith re-forms over which a glow gathers at its post.
const REFORM_GLOW_TIME: float = 0.5  # TUNING (not in GDD)
## Height of that glow above the post, m.
const REFORM_GLOW_UP: float = 0.5  # TUNING (not in GDD)
## Radius of that glow when the wraith re-forms, m.
const REFORM_GLOW_SIZE: float = 0.8  # TUNING (not in GDD)
## Height of a charmed enemy's heart-glow above its body centre, × its centre height.
const CHARM_UP: float = 1.3  # TUNING (not in GDD)
## Radius of the heart-glow, m.
const CHARM_HEART: float = 0.4  # TUNING (not in GDD)
## Radius of the ring at a charmed enemy's feet (and of the charm's BLAST), × its body radius.
const CHARM_RING: float = 1.5  # TUNING (not in GDD)
## Band width of that ring, share of its radius (0..1).
const CHARM_RING_WIDTH: float = 0.18  # TUNING (not in GDD)
## Half-width of the faint line from a charmed enemy to its victim, m.
const CHARM_LINE_WIDTH: float = 0.12  # TUNING (not in GDD)
## Strength of that line against the weapon colour's alpha, ×.
const CHARM_LINE_ALPHA: float = 0.5  # TUNING (not in GDD)
## Seconds the beam from a Grave Mender to the necromancer shows after its pulse.
const MEND_BEAM_TIME: float = 0.35  # TUNING (not in GDD)
## Half-width of that beam, m.
const MEND_BEAM_WIDTH: float = 0.15  # TUNING (not in GDD)
## Radius of the ring round the necromancer while the Profane Bishop's ward holds, m.
const WARD_RING: float = 1.1  # TUNING (not in GDD)
## Band width of that ring, share of its radius (0..1).
const WARD_RING_WIDTH: float = 0.15  # TUNING (not in GDD)
## Strength of that ring against the weapon colour's alpha, ×.
const WARD_ALPHA: float = 0.6  # TUNING (not in GDD)



## Spell motif IDs shared with fx.gdshader. Zero keeps the common shapes for other sources.
## Add one for the evolved motif. These are visual IDs, independent of arsenal order.
const SPELL_MOTIFS: Dictionary = {
	"shadow_bolt": 1,  # void_barrage
	"bone_spear": 3,  # ossuary_lance
	"shadow_blast": 5,  # abyssal_detonation
	"orb_shield": 7,  # eclipse_ward
	"soul_chains": 9,  # chains_of_the_damned
	"flaming_sword": 11,  # sword_at_the_gate
	"death_ray": 13,  # event_horizon
	"meteor_call": 15,  # extinction_event
	"plague_cloud": 17,  # pestilence
	"wither": 19,  # necrotic_blight
	"soul_siphon": 21,  # soul_rapture
	"corpse_explosion": 23,  # grave_eruption
	"undertow": 25,  # maelstrom
	"bone_mines": 27,  # killing_ground
	"wheel_of_eyes": 29,  # ophanim
	"bone_wall": 31,  # charnel_bastion
	"heros_fist": 33,  # doomsday
}

## Minimum brightness factor of a wheel hub. Its three trailing glows are 0.50 or below.
const WHEEL_HUB_STRENGTH: float = 0.55  # TUNING (not in GDD), WheelOfEyes.marks()

## Start softening allied glows at this many active quads.
const SOFT_START: float = 18.0  # TUNING (not in GDD)
## Full attenuation above this draw count. Enemy projectiles always stay bright.
const SOFT_FULL: float = 70.0  # TUNING (not in GDD)
