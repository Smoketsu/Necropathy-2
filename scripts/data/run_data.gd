## RunData: the numbers of a run (GDD §2, §5, §8): the depth clock, XP and levels,
## level-up cards and their rarity, slots, the starting weapon, and the soul
## crystals and gold the enemies drop. Read by Sim, LevelUps, Pickups and the HUD.
## Data only, no logic.
class_name RunData
extends RefCounted

# --- The depth -----------------------------------------------------------------------

## Countdown of one depth, s (10:00). At 0:00 the Reckoning begins.
const DEPTH_TIME: float = 600.0  # GDD §8
## Enemy HP multiplier on depth 1 / 2 / 3, × (M1 plays depth 1 only).
const DEPTH_HP_MULT: Array[float] = [1.0, 2.5, 6.0]  # GDD §8
## Weapons the run starts with (the Gravecaller's Shadow Bolt; characters come in M3).
const START_WEAPONS: Array[String] = ["shadow_bolt"]  # GDD §9

# --- XP and levels -------------------------------------------------------------------

## XP needed to go from level 1 to level 2.
const XP_FIRST: float = 4.0  # TUNING (not in GDD)
## Extra XP each later level needs over the one before (linear growth), XP per level.
const XP_STEP: float = 3.0  # TUNING (not in GDD)
## Extra XP per level squared on top of the linear growth, XP per level² (0 = linear).
const XP_STEP_SQUARED: float = 0.15  # TUNING (not in GDD)

# --- Slots and cards -------------------------------------------------------------------

## Weapons (spells plus summon classes) a run can hold.
const WEAPON_SLOTS: int = 4  # GDD §5
## Tomes a run can hold.
const TOME_SLOTS: int = 4  # GDD §5
## Top level of a weapon (the level at which it could evolve, M2).
const WEAPON_MAX_LEVEL: int = 8  # GDD §5
## Top level of a tome.
const TOME_MAX_LEVEL: int = 5  # GDD §5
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
