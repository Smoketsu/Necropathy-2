## CurseSkull: a small skull on a short plinth (GDD §8 points of interest, §15.0 "Curse Skulls";
## owner: "Little skulls you can activate to increase difficulty/curse"). Pressing Interact in
## range adds one curse stack to the run (Sim.curses, for the rest of the run): every enemy
## spawned after it has more HP and contact damage, the spawn timeline runs faster, and XP and
## gold collected are worth more (the steps in PoiData; read by Spawner and Sim.collect(), the
## one place each). Enemies already alive keep their stats. A used skull stays on the map with
## its eyes lit (its sprite switches to SKULL_LIT_SPRITE) and can no longer be used.
class_name CurseSkull
extends MapObject

const PD := preload("res://scripts/data/poi_data.gd")

## True once this skull's curse was taken.
var used: bool = false


func _init(at: Vector3) -> void:
	pos = at
	radius = PD.SKULL_RADIUS
	sprite = PD.SKULL_SPRITE


func interact(sim: Sim) -> void:
	if used:
		return
	used = true
	sprite = PD.SKULL_LIT_SPRITE
	radius = 0.0  # no prompt and no Interact press any more (it stays drawn: alive is kept true)
	sim.curses += 1
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, pos + Vector3(0.0, 0.6, 0.0), PD.CURSE_PULSE_RADIUS, "curse_skull")


func prompt(_sim: Sim) -> String:
	return "" if used else "[E] Curse: enemies +%d%% HP, +%d%% damage, +%d%% spawns / +%d%% XP and gold" % [
		roundi(PD.CURSE_HP_STEP * 100.0), roundi(PD.CURSE_DAMAGE_STEP * 100.0), roundi(PD.CURSE_SPAWN_STEP * 100.0),
		roundi(PD.CURSE_REWARD_STEP * 100.0)]


## Enemy HP factor for a run with `curses` stacks (1 = none).
static func hp_mult(curses: int) -> float:
	return 1.0 + PD.CURSE_HP_STEP * float(curses)


## Enemy contact damage factor for `curses` stacks.
static func damage_mult(curses: int) -> float:
	return 1.0 + PD.CURSE_DAMAGE_STEP * float(curses)


## Spawn-rate share added by `curses` stacks (added to 1 + the Curse stat).
static func spawn_add(curses: int) -> float:
	return PD.CURSE_SPAWN_STEP * float(curses)


## XP and gold factor for `curses` stacks.
static func reward_mult(curses: int) -> float:
	return 1.0 + PD.CURSE_REWARD_STEP * float(curses)
