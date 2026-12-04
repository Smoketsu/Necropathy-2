## RunData: the numbers of a run (GDD §2, §5, §8): the depth clock, XP and levels,
## level-up cards and their rarity, slots, the starting weapon, and the soul
## crystals and gold the enemies drop. Read by Sim, LevelUps, Pickups and the HUD.
## Data only, no logic.
class_name RunData
extends RefCounted

# --- The depth -----------------------------------------------------------------------

## Countdown of one depth, s (10:00). At 0:00 the Reckoning begins.
const DEPTH_TIME: float = 600.0  # GDD §8
## Weapons the run starts with (the Gravecaller's Shadow Bolt; characters come in M3).
const START_WEAPONS: Array[String] = ["shadow_bolt"]  # GDD §9

# --- XP and levels -------------------------------------------------------------------

## XP needed to go from level 1 to level 2.
const XP_FIRST: float = 4.0  # TUNING (not in GDD)
## Extra XP each later level needs over the one before (linear growth), XP per level.
const XP_STEP: float = 3.0  # TUNING (not in GDD)
## Extra XP per level squared on top of the linear growth, XP per level² (0 = linear).
## Changed Dec 2, 2026 (GDD §15.0 "Evolutions within reach"): was 0.15; levels 28 -> 30 took about three
## minutes, so evolutions sat one or two cards short at 10:00. Revert: 0.15.
const XP_STEP_SQUARED: float = 0.05  # TUNING (not in GDD)

# --- Slots and cards -------------------------------------------------------------------

## Evolution pacing (GDD §15.0 "Evolutions within reach"): once a held weapon is at this level or
## higher, the card for its paired tome (new, or +1) goes into the offer's draw PAIR_TOME_COPIES times
## instead of once, so a committed pairing completes. The boost stops once the weapon has evolved or
## is Mastered (EVO_MASTERED_*; changed Dec 4, 2026 with the 50 / 99 caps, GDD §15.0 "Evolutions: Ready
## and Mastered": it would otherwise crowd every offer for the rest of the run). Revert: copies 1.
const PAIR_TOME_FROM_LEVEL: int = 5  # TUNING (not in GDD), added Dec 2, 2026: evolutions were rarely reached
## Times a boosted paired-tome card is entered in the draw (1 = no boost; the old game exactly), count.
const PAIR_TOME_COPIES: int = 4  # TUNING (not in GDD), added Dec 2, 2026: evolutions were rarely reached

## True: a weapon at PAIR_TOME_FROM_LEVEL or higher also has its own +1 card entered PAIR_TOME_COPIES
## times (the pairing in progress is offered more; false = only its tome card is boosted).
const PAIR_BOOSTS_WEAPON: bool = true  # TUNING (not in GDD), added Dec 2, 2026: evolutions were rarely reached

## Weapons (spells plus summon classes) a run can hold.
const WEAPON_SLOTS: int = 4  # GDD §5
## Tomes a run can hold.
const TOME_SLOTS: int = 4  # GDD §5
## Top level of a weapon, level. Changed Dec 4, 2026 (owner: "Make it so the items and tomes can keep
## leveling up to 50 for weapons and 99 for tomes"; GDD §15.0 "Levels to 50 and 99"): was 8.
const WEAPON_MAX_LEVEL: int = 50  # GDD §15.0
## Top level of a tome (a TomeData row may stop sooner with "max_level"), level. Changed Dec 4, 2026
## (same decision): was 5.
const TOME_MAX_LEVEL: int = 99  # GDD §15.0
## Last weapon level with a hand-written gain (WeaponData "levels"); past it the row's "beyond" cycle, level.
const WEAPON_TABLE_LEVEL: int = 8  # GDD §5 (the old top level)
## Last tome level that gives the row's full step; past it the row's "beyond" share of it, level.
const TOME_TABLE_LEVEL: int = 5  # GDD §5 (the old top level)

# --- Evolutions (owner Dec 4, 2026: "Let's find a new way to do evolutions"; "Lets go with a mix of A
# and C. Maybe a free coffin on miniboss and boss kills?"; GDD §15.0 "Evolutions: Ready and Mastered")

## Weapon level at which a weapon is Ready (with its paired tome at EVO_READY_TOME): an Evolution
## Altar's challenge or a coffin (bought or free) evolves it, level.
const EVO_READY_WEAPON: int = 8  # GDD §5 (the old recipe, unchanged)
## Paired tome level for Ready, level.
const EVO_READY_TOME: int = 5  # GDD §5 (the old recipe, unchanged)
## Weapon level at which a weapon is Mastered (with its paired tome at EVO_MASTERED_TOME): a gold
## Evolve card is guaranteed in every level-up offer until it is taken, level.
const EVO_MASTERED_WEAPON: int = 15  # GDD §15.0 (lead's proposal, owner-approved route A)
## Paired tome level for Mastered, level.
const EVO_MASTERED_TOME: int = 10  # GDD §15.0 (lead's proposal, owner-approved route A)
## Cards shown on a level-up.
const CARDS_PER_LEVEL: int = 3  # GDD §5
## Rarity names, common to legendary.
const RARITY_NAMES: Array[String] = ["Common", "Rare", "Epic", "Legendary"]  # GDD §5
## Stat gain multiplier of a common / rare / epic / legendary upgrade, ×.
const RARITY_MULT: Array[float] = [1.0, 1.5, 2.0, 3.0]  # GDD §5
## Base weight of each rarity before Luck, % (sums to 100).
const RARITY_ODDS: Array[float] = [70.0, 22.0, 7.0, 1.0]  # GDD §5
## How Luck shifts the odds: every non-common weight is multiplied by (1 + LUCK_RARITY_SCALE × Luck), × per Luck point.
const LUCK_RARITY_SCALE: float = 1.0  # TUNING (not in GDD)
## Gold given by the fallback card shown when nothing else can be offered, gold.
const FALLBACK_GOLD: int = 25  # TUNING (not in GDD)
## HP healed by the fallback card, HP.
const FALLBACK_HEAL: float = 30.0  # TUNING (not in GDD)

# --- Drops and pickup ------------------------------------------------------------------

## Most soul crystals and gold coins lying on the map at once (past it, new drops merge into old ones).
const PICKUP_POOL: int = 900  # TUNING (not in GDD)
## Speed at which a pickup starts flying to the necromancer, m/s.
const PICKUP_FLY_SPEED: float = 6.0  # TUNING (not in GDD)
## Acceleration of a flying pickup, m/s² (it always outruns the necromancer in the end).
const PICKUP_FLY_ACCEL: float = 60.0  # TUNING (not in GDD)
## A flying pickup within this distance of the necromancer's body centre is collected, m.
const PICKUP_COLLECT_RADIUS: float = 0.8  # TUNING (not in GDD)
## Height of a lying pickup's centre above the ground, m (it sits low, under the shots).
const PICKUP_HEIGHT: float = 0.35  # TUNING (not in GDD)
