## HostileData: the numbers of the enemies' side of combat (GDD §7): the hostile shot
## pool, the necromancer's body as hostile hits see it (standing and sliding), and the
## telegraph look the view draws. Read by HostileShots, CovenantKit and HazardMarks.
## Per-kind attack numbers live in the kinds' rows (enemy_data.gd), the boss's own in
## boss_data.gd. Data only, no logic.
class_name HostileData
extends RefCounted

# --- Hostile shots ---------------------------------------------------------------

## Hostile shot pool size, the most enemy shots in flight at once.
const SHOT_POOL: int = 200  # TUNING (not in GDD)
## Sprite of a hostile bolt (N1's enemy arrow at 2×, so it reads at speed).
const BOLT_SPRITE: String = "res://assets/sprites/hostile_bolt.png"  # TUNING (not in GDD)
## Height the view lowers a bolt's sprite by so the sprite's middle sits on the shot, m.
const BOLT_SPRITE_DROP: float = 0.18  # TUNING (not in GDD), half the sprite's height

# --- The necromancer's body as hostile hits see it --------------------------------

## Radius of the necromancer's body on the ground plane, m (a shot or blade within this plus its own radius hits).
const BODY_RADIUS: float = 0.4  # TUNING (not in GDD)
## Height of the bottom of the necromancer's hittable body above its feet, m.
const BODY_BOTTOM: float = 0.2  # TUNING (not in GDD)
## Height of the top of the body while standing, running or in the air, m.
const STAND_TOP: float = 1.8  # TUNING (not in GDD)
## Height of the top of the body while sliding, m (a chest-high bolt passes over a slide, GDD §7).
const SLIDE_TOP: float = 0.8  # TUNING (not in GDD)

# --- Telegraphs (view only) --------------------------------------------------------

## Colour of a telegraph (charge lane, slam warning) while it fills, RGBA.
const WARN_COLOR: Color = Color(0.86, 0.18, 0.22, 0.30)  # GDD §10 crimson = danger
## Colour of the part of a telegraph already filled (the moment it fires is when it is full), RGBA.
const WARN_FILL: Color = Color(0.86, 0.18, 0.22, 0.60)  # GDD §10 crimson = danger
## Colour of a travelling shockwave ring, RGBA.
const RING_COLOR: Color = Color(0.95, 0.78, 0.30, 0.75)  # GDD §10 gold, the Covenant's holy light
## Colour of a ranged enemy's aim line while it winds up, RGBA.
const AIM_COLOR: Color = Color(0.95, 0.40, 0.30, 0.45)  # TUNING (not in GDD)
## Width of an aim line, m.
const AIM_WIDTH: float = 0.095  # TUNING (not in GDD)
## Height above the ground at which ground telegraphs are drawn, m (above the terrain, under the feet).
const MARK_LIFT: float = 0.08  # TUNING (not in GDD)
## Segments in a drawn ring or disc.
const MARK_SEGMENTS: int = 48  # TUNING (not in GDD)
## Colour of the rim of a Radiant Inquisitor's burning holy ground, RGBA.
const ZONE_RING: Color = Color(1.0, 0.8, 0.35, 0.8)  # GDD §10 gold (the Covenant's holy light), value TUNING
## Colour of the inside of that ground, RGBA (it burns grounded feet: reads as danger, but gold, not a telegraph's crimson).
const ZONE_FILL: Color = Color(1.0, 0.62, 0.2, 0.2)  # TUNING (not in GDD)
## Width of the holy ground's rim, m.
const ZONE_RING_WIDTH: float = 0.25  # TUNING (not in GDD)
## The holy ground fades out over its last 1 / this share of its life, × (4 = the last quarter).
const ZONE_FADE: float = 4.0  # TUNING (not in GDD)
## Colour of a Banner Bearer's aura circle (dashed, so it never reads as a shockwave ring), RGBA.
const AURA_COLOR: Color = Color(0.95, 0.4, 0.25, 0.55)  # TUNING (not in GDD)
## Colour of the faint tint inside a Banner Bearer's aura, RGBA.
const AURA_FILL: Color = Color(0.95, 0.35, 0.2, 0.07)  # TUNING (not in GDD)
## Width of the aura circle's dashes, m.
const AURA_WIDTH: float = 0.2  # TUNING (not in GDD)
## How far ahead a turning beam's outline shows during its warning, on the side it will turn toward, rad.
const BEAM_PREVIEW_TURN: float = 0.35  # TUNING (not in GDD)
## Colour of a burning beam (Seraphine's Lance of Dawn), RGBA.
const BEAM_COLOR: Color = Color(1.0, 0.85, 0.4, 0.75)  # GDD §10 gold (the Covenant's holy light), value TUNING
## Colour of a burning beam's bright core, RGBA (drawn at BEAM_CORE of its width).
const BEAM_CORE_COLOR: Color = Color(1.0, 0.97, 0.8, 0.9)  # TUNING (not in GDD)
## Share of a beam's width its bright core takes, 0..1.
const BEAM_CORE: float = 0.35  # TUNING (not in GDD)
## Colour of a safe disc inside a Judgment, RGBA.
const SAFE_FILL: Color = Color(0.3, 1.0, 0.85, 0.35)  # GDD §10 soul-teal = safe / affordable, value TUNING
## Colour of a safe disc's rim, RGBA.
const SAFE_RING: Color = Color(0.4, 1.0, 0.9, 0.9)  # GDD §10 soul-teal, value TUNING
## Width of a safe disc's rim and of the judged ground's edge, m.
const SAFE_RING_WIDTH: float = 0.35  # TUNING (not in GDD)
## Colour of the Last Light's closing ring of holy fire (its inner edge band), RGBA.
const WALL_COLOR: Color = Color(1.0, 0.7, 0.25, 0.7)  # GDD §10 gold, value TUNING
## Colour of the burning ground beyond the closing ring, RGBA.
const WALL_FILL: Color = Color(1.0, 0.55, 0.15, 0.18)  # TUNING (not in GDD)
## Width of the closing ring's bright edge band, m.
const WALL_EDGE: float = 1.2  # TUNING (not in GDD)
## How far past its edge the burning ground beyond the closing ring is drawn, m.
const WALL_DEPTH: float = 14.0  # TUNING (not in GDD)
## Colour of a flier's shadow on the ground (the Censer Angel; GDD §7), RGBA.
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.45)  # TUNING (not in GDD)
## Colour of a Shieldbearer's front arc on the ground, RGBA.
const SHIELD_COLOR: Color = Color(0.9, 0.2, 0.15, 0.6)  # GDD §10 crimson = danger, value TUNING
## Width of that arc's band, m.
const SHIELD_WIDTH: float = 0.25  # TUNING (not in GDD)
