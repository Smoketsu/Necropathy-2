## MapData: the numbers of a generated depth (GDD §8 "Maps, Depths and the Run Clock",
## "Points of interest"): how MapGen shapes the ground from the run seed (hill phases,
## the terrain features) and where it puts the points of interest, plus
## each point of interest's own numbers (Soul Font charge, coffin price, grave mound
## ghost, Boss Gate). Read by MapGen and the map objects. Data only, no logic.
class_name MapData
extends RefCounted

const S := preload("res://scripts/data/stat_data.gd")

# --- Ground shape ----------------------------------------------------------------------

## Steepest grade (rise per m) MapGen gives any face meant to be ridden up or walked up (ramp and
## line backs, kickers, hills, landings, the bowl's exit lane): about MovementData.WALL_GRADE_LO
## (0.8) with the hills' own grade on top (~0.1 typically, ~0.28 where every wave lines up), so the
## upper pipe and quarter walls, ramp sides and the rim are walls and the rest is ground.
const RIDE_GRADE: float = 0.55  # TUNING (not in GDD), owner Dec 4, 2026: walls are not ground
## Landmark kinds placed first, anywhere on the floor (everything else keeps clear of them; the long
## slide lines go first, or the scattered flow chains leave them no straight run).
## A whirlpool is the first landmark and stands on the Boss Gate (its centre), not anywhere (MapGen._landmarks()).
const LANDMARKS: Array[String] = ["whirlpool", "line", "hill"]  # TUNING (not in GDD), "whirlpool" added for Act II (none in Act I: no draw)
## Flow kinds, placed in chains: each one's entry lies FLOW_GAP past the last one's exit, turned by
## up to FLOW_TURN, so a run through the park leads from feature to feature.
## Listed largest first (MapGen takes them round-robin in this order, so the big ones find room).
const FLOW_KINDS: Array[String] = ["halfpipe", "rollers", "ramp", "gap", "bowl", "quarter", "trench"]  # TUNING (not in GDD), "trench" added last for Act II (none in Act I: same order)
## Every kind MapGen knows, in the order the autotest prints them (the kinds after the first eight print only where placed).
const FEATURE_ORDER: Array[String] = ["hill", "line", "halfpipe", "quarter", "bowl", "rollers", "gap", "ramp", "trench", "whirlpool"]  # TUNING (not in GDD)
## Distance from one flow feature's exit to the next one's entry, m (min, max).
const FLOW_GAP: Vector2 = Vector2(14.0, 34.0)  # TUNING (not in GDD)
## Most a flow chain turns from one feature to the next, rad.
const FLOW_TURN: float = 0.7  # TUNING (not in GDD)
## Tries to continue a chain before the next feature starts a new chain at a random spot, count.
const FLOW_TRIES: int = 60  # TUNING (not in GDD)
## Most an "inward" landmark (a line down from the cliffs) turns away from heading straight at the centre, rad.
const INWARD_TURN: float = 0.35  # TUNING (not in GDD)
## Flat arena around the start where no feature stands and the hills are flattened, m (radius).
const START_ARENA: float = 34.0  # TUNING (not in GDD)
## Flat arena around the Boss Gate, m (radius).
const GATE_ARENA: float = 28.0  # TUNING (not in GDD)
## Pipe walls fade in and out over this length at a channel's ends, m.
const PIPE_WALL_END: float = 10.0  # TUNING (not in GDD)

## Sizes of each feature kind (Features rows): key -> a Vector2 (min, max) drawn from the seed, or a
## float. Keys as in Features.Kind's comment. MapGen then lengthens a back so its grade stays under
## RIDE_GRADE (1.5 × height / back), lowers a hill to the same, and sizes a pipe's width from its walls.
const SHAPES: Dictionary = {
	# A landmark hill or ridge, readable from anywhere: up to ~20 m, 80-120 m long.
	"hill": {"height": Vector2(14.0, 20.0), "length": Vector2(40.0, 60.0), "width": Vector2(70.0, 90.0)},  # TUNING (not in GDD)
	# A slide line: the M1 lines (52-64 m tall, 145-175 m long) lowered to 26-30 m and 95-115 m, as their backs now must be rideable
	# (taller lines added only ~1 m/s, GDD §15.0 "M1 map generation"), ending in a kicker.
	"line": {"height": Vector2(26.0, 30.0), "length": Vector2(95.0, 115.0), "back": Vector2(70.0, 82.0), "width": Vector2(30.0, 36.0), "edge": 7.0,
		"kick": Vector2(2.0, 2.4), "kick_len": 9.0, "kick_gap": 6.0, "kick_drop": 5.0},  # TUNING (not in GDD)
	# A half-pipe running down a gentle descent (so carving keeps speed), ending in a kicker.
	"halfpipe": {"height": Vector2(8.0, 12.0), "length": Vector2(60.0, 80.0), "back": Vector2(20.0, 30.0), "edge": 8.0,
		"wall": Vector2(5.0, 7.0), "floor": Vector2(3.5, 5.0), "curve": 7.0, "grade": 2.2, "deck": 2.5,
		"kick": Vector2(1.5, 1.8), "kick_len": 6.5, "kick_gap": 4.0, "kick_drop": 4.0},  # TUNING (not in GDD)
	# A quarter-pipe: ride into its curve, up its lip and back out (or over the deck and down its back).
	# 9.5-11 m tall: measured on a 10.1 m one, 13-15 m/s rides up its wall and back out, 16-20 m/s
	# tops it and lands on the deck, 25+ m/s leaves the lip and comes down its back.
	"quarter": {"height": Vector2(9.5, 11.0), "curve": 8.0, "grade": 2.4, "deck": 3.0, "back": Vector2(14.0, 20.0),
		"width": Vector2(22.0, 30.0), "edge": 6.0},  # TUNING (not in GDD)
	# A dug bowl with a berm and an exit lane toward the next feature.
	"bowl": {"depth": Vector2(4.5, 6.0), "berm": 1.5, "floor": Vector2(8.0, 12.0), "curve": 7.0, "grade": 2.2, "deck": 3.0,
		"outer": 4.0, "notch": 0.45, "notch_blend": 0.4, "exit": 13.0},  # TUNING (not in GDD)
	# A roller line: pump bumps on a descent steep enough to keep a slide's speed (the motor has no
	# pumping; a shallower 4-6 m descent lost speed), so the crests pop small airs from ~12 m/s.
	"rollers": {"height": Vector2(8.0, 11.0), "length": Vector2(60.0, 80.0), "back": Vector2(17.0, 23.0), "width": Vector2(16.0, 22.0), "edge": 5.0,
		"bump": Vector2(1.2, 1.6), "bumps": Vector2(4.0, 5.0)},  # TUNING (not in GDD)
	# A gap: kicker, pit, landing (cleared from ~18 m/s; coming up short lands on the knuckle).
	"gap": {"kick": Vector2(2.0, 2.4), "kick_len": 8.5, "gap": Vector2(13.0, 16.0), "pit": 0.8, "land": Vector2(2.0, 2.4),
		"land_len": Vector2(14.0, 20.0), "width": Vector2(16.0, 22.0), "edge": 5.0},  # TUNING (not in GDD)
	# An ordinary ramp: under the M0 range (14-20 m tall, 50-85 m long), its back now at least
	# 1.5 × height / RIDE_GRADE long (was 16-25 m).
	"ramp": {"height": Vector2(10.0, 15.0), "length": Vector2(45.0, 70.0), "back": Vector2(28.0, 40.0), "width": Vector2(20.0, 30.0), "edge": 7.0},  # TUNING (not in GDD)
	# A trench dug into the floor (Act II: tide channels, a split hull): a wide curve (radius 12 m) so a 2.5-3.5 m deep
	# channel's walls stay near riding grade at the lip (~0.8 at 3.5 m), ends ramped at RIDE_GRADE or gentler.
	"trench": {"depth": Vector2(2.5, 3.5), "length": Vector2(60.0, 90.0), "floor": Vector2(3.0, 5.0), "curve": 12.0, "grade": 2.2, "ramp": 14.0},  # TUNING (not in GDD)
	# The Maelstrom's basin (one, on the Boss Gate): 17 m deep over ~110 m (the basin's own grade at most ~0.23), two
	# spiral ridges 1.5 m high winding three times (their radial grade ~0.26, 3 m crest to trough: the troughs hold
	# mist and read as a spiral; ridden round they are banked turns down), three exit lanes.
	"whirlpool": {"radius": 135.0, "depth": 17.0, "floor": 24.0, "arms": 2.0, "ridge": 1.5, "turns": 3.0, "ridge_in": 14.0, "ridge_out": 18.0,
		"lanes": 3.0, "lane_width": 0.32},  # TUNING (not in GDD)
}
## The first ordinary ramp's top lies this far from the start, m (min, max): a slide close to where
## the run begins, as on the M0 map (far ramps pulled the bot away from its kills).
const FIRST_RAMP_DISTANCE: Vector2 = Vector2(45.0, 75.0)  # TUNING (not in GDD), was 35-60 (now outside the start arena)

## Every feature's footprint stays this far inside the rim's foot, m.
const RAMP_EDGE_CLEARANCE: float = 8.0  # TUNING (not in GDD)
## Feature footprints keep at least this gap beyond their half-widths from each other, m (0+).
const RAMP_GAP: float = 2.0  # TUNING (not in GDD), was 4 (the side falloffs already part them)
## Tries per landmark (or chain restart) before the generator gives up on it (the depth then has fewer), count.
const PLACE_TRIES: int = 800  # TUNING (not in GDD)
## Each hill wave's phase is drawn in 0..TAU from the seed; the amplitudes and frequencies stay WorldData.HILLS.
const HILL_PHASE_RANDOM: bool = true  # TUNING (not in GDD)

# --- Points of interest: placement ---------------------------------------------------------

## Map-object counts were set for the 300 m square; the disc's gentle floor is about this many times
## its area once the rim and the features are taken out, so every count is multiplied by it to keep
## the density (any new map object should scale its count the same way), ×.
const POI_DENSITY_SCALE: float = 1.5  # TUNING (not in GDD), owner Dec 4, 2026: a larger map
## Soul Fonts generated on a depth, count: GDD §8's 8 × POI_DENSITY_SCALE (12).
const FONTS_PER_DEPTH: int = int(8 * POI_DENSITY_SCALE)  # TUNING (GDD §8 said 8)
## Coffins generated on a depth, count (not all affordable): GDD §8's 12 × POI_DENSITY_SCALE (18).
const COFFINS_PER_DEPTH: int = int(12 * POI_DENSITY_SCALE)  # TUNING (GDD §8 said 12)
## Grave mounds generated on a depth, count: 10 × POI_DENSITY_SCALE (15).
const MOUNDS_PER_DEPTH: int = int(10 * POI_DENSITY_SCALE)  # TUNING (not in GDD)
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
