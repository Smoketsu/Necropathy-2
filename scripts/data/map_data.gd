## MapData: the numbers of a generated depth (GDD §8 "Maps, Depths and the Run Clock",
## "Points of interest"): how MapGen shapes the ground from the run seed (hill phases,
## ordinary ramps, long slide lines) and where it puts the points of interest, plus
## each point of interest's own numbers (Soul Font charge, coffin price, grave mound
## ghost, Boss Gate). Read by MapGen and the map objects. Data only, no logic.
class_name MapData
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")

# --- Ground shape ----------------------------------------------------------------------

## Feature kinds in the order MapGen places them (how many of each: the stage row's "features").
const FEATURE_ORDER: Array[String] = ["line", "ramp"]  # TUNING (not in GDD)
## Height of an ordinary ramp's top above the hills, m (min, max).
const RAMP_HEIGHT: Vector2 = Vector2(14.0, 20.0)  # TUNING (not in GDD), the M0 range
## The first ordinary ramp's top lies this far from the start, m (min, max): a slide close to where
## the run begins, as on the M0 map (far ramps pulled the bot away from its kills).
const FIRST_RAMP_DISTANCE: Vector2 = Vector2(35.0, 60.0)  # TUNING (not in GDD)
## Length of an ordinary ramp's downslope, m (min, max).
const RAMP_LENGTH: Vector2 = Vector2(50.0, 85.0)  # TUNING (not in GDD), the M0 range
## Length of an ordinary ramp's climb behind its top, m (min, max).
const RAMP_BACK: Vector2 = Vector2(16.0, 25.0)  # TUNING (not in GDD), the M0 range
## Full width of an ordinary ramp, m (min, max).
const RAMP_WIDTH: Vector2 = Vector2(20.0, 30.0)  # TUNING (not in GDD), the M0 range

## Long slide lines (the "line" count of a stage): tall, long descents where speeds past ~40 m/s are
## reachable (GDD §8 "ramps placed so slide lines exist"; the M0 ramps topped out ~37 m/s).
## Height of a line's top above the hills, m (min, max).
const LINE_HEIGHT: Vector2 = Vector2(52.0, 64.0)  # TUNING (not in GDD)
## Length of a line's downslope, m (min, max); steepest grade = 1.5 × height / length (~0.45-0.65, 24-33°), mean ~0.35 (19°).
const LINE_LENGTH: Vector2 = Vector2(145.0, 175.0)  # TUNING (not in GDD)
## Length of a line's climb behind its top, m (min, max).
const LINE_BACK: Vector2 = Vector2(60.0, 80.0)  # TUNING (not in GDD)
## Full width of a line, m (min, max).
const LINE_WIDTH: Vector2 = Vector2(30.0, 38.0)  # TUNING (not in GDD)

## Every feature's footprint stays this far inside the rim's foot, m.
const RAMP_EDGE_CLEARANCE: float = 8.0  # TUNING (not in GDD)
## Ramp centre lines keep at least this gap beyond their half-widths from each other, m (0+).
const RAMP_GAP: float = 4.0  # TUNING (not in GDD)
## Ramp centre lines stay this far beyond their half-width from the start point, m.
const START_CLEARANCE: float = 12.0  # TUNING (not in GDD)
## Tries per ramp before the generator gives up on that ramp (the depth then has fewer), count.
const PLACE_TRIES: int = 800  # TUNING (not in GDD)
## Each hill wave's phase is drawn in 0..TAU from the seed; the amplitudes and frequencies stay WorldData.HILLS.
const HILL_PHASE_RANDOM: bool = true  # TUNING (not in GDD)

# --- Points of interest: placement ---------------------------------------------------------

## Soul Fonts generated on a depth, count.
## GDD §8 said 8 on the 300 m square; ×1.5 on the disc (its gentle floor is ~1.5× the old map's
## area once the rim and the features are taken out), so the density stays about the same.
const FONTS_PER_DEPTH: int = 12  # TUNING (GDD §8 said 8), owner Dec 4, 2026: a larger map
## Coffins generated on a depth, count (not all affordable). GDD §8 said 12; ×1.5 as the fonts.
const COFFINS_PER_DEPTH: int = 18  # TUNING (GDD §8 said 12), owner Dec 4, 2026: a larger map
## Grave mounds generated on a depth, count (was 10; ×1.5 as the fonts).
const MOUNDS_PER_DEPTH: int = 15  # TUNING (not in GDD)
## Points of interest keep this far from each other, m.
const POI_SPACING: float = 18.0  # TUNING (not in GDD)
## Points of interest (but the gate) keep this far from the start, m.
const POI_START_CLEARANCE: float = 20.0  # TUNING (not in GDD)
## The Boss Gate stands at least this far from the start, m.
const GATE_MIN_DISTANCE: float = 140.0  # TUNING (not in GDD), was 95 on the 300 m square
## Points of interest stand only where the slope is gentler than this grade (dh per m).
const POI_MAX_GRADE: float = 0.25  # TUNING (not in GDD)
## Points of interest stand only where ramps add less than this height, m (not on a ramp or line).
const POI_MAX_RAMP_HEIGHT: float = 0.5  # TUNING (not in GDD)
## Points of interest stay this far inside the rim's foot, m.
const POI_EDGE_CLEARANCE: float = 10.0  # TUNING (not in GDD)
## Tries per point of interest before the rules are dropped (it then stands at the last try), count.
const POI_TRIES: int = 300  # TUNING (not in GDD)

# --- Points of interest: behaviour -----------------------------------------------------------

## Time the necromancer must stand in a Soul Font's circle to claim it, s (pauses while outside).
const FONT_CHARGE_TIME: float = 8.0  # GDD §8
## Radius of a Soul Font's circle (and its Interact range), m.
const FONT_RADIUS: float = 4.0  # TUNING (not in GDD)
## Cards in a Soul Font's offer, count.
const FONT_CARDS: int = 3  # GDD §8 "pick 1 of 3"
## Billboard of a Soul Font (N1's tide font, ×2).
const FONT_SPRITE: String = "res://assets/sprites/objects/soul_font.png"  # TUNING (not in GDD)
## Width of the soul-teal ring HazardMarks draws on the ground at a Soul Font's FONT_RADIUS, m (view only).
const FONT_RING_WIDTH: float = 0.25  # TUNING (not in GDD)
## Colour of that ring (soul-teal, GDD §10 colour meaning).
const FONT_RING_COLOR: Color = Color(0.35, 1.0, 0.85, 0.75)  # TUNING (not in GDD)
## Colour of the disc that fills the circle as a woken font charges (0 → FONT_RADIUS).
const FONT_FILL_COLOR: Color = Color(0.35, 1.0, 0.85, 0.22)  # TUNING (not in GDD)
## The small permanent boosts a Soul Font offers (before the card's rarity): stat (a StatData.Stat), flat gain (stat's unit), pct gain (0.05 = +5%), name.
const FONT_BOOSTS: Array[Dictionary] = [
	{"stat": S.Stat.DAMAGE, "flat": 0.0, "pct": 0.05, "name": "Font of Ruin"},  # TUNING (not in GDD)
	{"stat": S.Stat.ATTACK_SPEED, "flat": 0.0, "pct": 0.04, "name": "Font of Haste"},  # TUNING (not in GDD)
	{"stat": S.Stat.AREA, "flat": 0.0, "pct": 0.06, "name": "Font of Reach"},  # TUNING (not in GDD)
	{"stat": S.Stat.MAX_HP, "flat": 10.0, "pct": 0.0, "name": "Font of Flesh"},  # TUNING (not in GDD)
	{"stat": S.Stat.MOVE_SPEED, "flat": 0.0, "pct": 0.03, "name": "Font of the Shade"},  # TUNING (not in GDD)
	{"stat": S.Stat.PICKUP_RADIUS, "flat": 0.5, "pct": 0.0, "name": "Font of Hunger"},  # TUNING (not in GDD)
	{"stat": S.Stat.LUCK, "flat": 0.08, "pct": 0.0, "name": "Font of Fate"},  # TUNING (not in GDD)
	{"stat": S.Stat.XP_GAIN, "flat": 0.0, "pct": 0.06, "name": "Font of Insight"},  # TUNING (not in GDD)
	{"stat": S.Stat.STRIKE_RANGE, "flat": 0.0, "pct": 0.06, "name": "Font of Command"},  # TUNING (not in GDD)
]
## Icon on a Soul Font card.
const FONT_ICON: String = "res://assets/icons/forbidden_knowledge.png"  # TUNING (not in GDD)

## Price of the first coffin in a run, gold.
const COFFIN_BASE_COST: int = 30  # GDD §6
## Price multiplier after each coffin opened, × per coffin.
const COFFIN_COST_GROWTH: float = 1.25  # GDD §6
## Interact range of a coffin, m.
const COFFIN_RADIUS: float = 2.5  # TUNING (not in GDD)
## Billboard of a coffin (N1's court coffin).
const COFFIN_SPRITE: String = "res://assets/sprites/objects/coffin.png"  # TUNING (not in GDD)

## Pick-up range of a grave mound (run over it), m.
const MOUND_RADIUS: float = 1.8  # TUNING (not in GDD)
## Ghost Count a grave mound adds while it lasts, ghosts (one more ghost per summon class).
const MOUND_GHOSTS: float = 1.0  # GDD §8 "a free temporary ghost"
## How long a grave mound's ghost lasts, s (× Duration).
const MOUND_TIME: float = 45.0  # TUNING (not in GDD)
## Billboard of a grave mound (N1's empowered grave).
const MOUND_SPRITE: String = "res://assets/sprites/objects/grave_mound.png"  # TUNING (not in GDD)

## Interact range of the Boss Gate, m.
const GATE_RADIUS: float = 4.0  # TUNING (not in GDD)
## Billboard of the Boss Gate (N1's crypt door, ×2).
const GATE_SPRITE: String = "res://assets/sprites/objects/boss_gate.png"  # TUNING (not in GDD)
