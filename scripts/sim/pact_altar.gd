## A one-use offer of multiple curse stacks. Walking past it never signs the pact.
class_name PactAltar
extends MapObject

## Shared curse and end-of-run reward rates.
const PD := preload("res://scripts/data/poi_data.gd")
const MD := preload("res://scripts/data/meta_data.gd")

## Accepted for this stage. The altar stays visible after use.
var used: bool = false


func _init(at: Vector3) -> void:
	pos = at
	radius = PD.PACT_RADIUS
	sprite = PD.PACT_ICON


func prompt(_sim: Sim) -> String:
	if used:
		return ""
	var k: int = 100 * PD.PACT_STACKS
	return "[E] Profane Pact   ·   +%d curses for this run\n+%d%% enemy HP   +%d%% contact damage   +%d%% spawns\n+%d%% XP and gold   +%d%% Soul Ash" % [
		PD.PACT_STACKS, roundi(k * PD.CURSE_HP_STEP), roundi(k * PD.CURSE_DAMAGE_STEP),
		roundi(k * PD.CURSE_SPAWN_STEP), roundi(k * PD.CURSE_REWARD_STEP), roundi(k * MD.ASH_PER_CURSE)]


func interact(sim: Sim) -> void:
	if used:
		return
	used = true
	radius = 0.0
	sim.pacts += 1
	sim.curses += PD.PACT_STACKS
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, pos + Vector3.UP, PD.CURSE_PULSE_RADIUS, "curse_skull")
