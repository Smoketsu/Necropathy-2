## Portal: what the stage's boss leaves at the Boss Gate when he dies (owner Dec 4, 2026: "Killing
## the boss opens a portal"). Walking into it (within PORTAL_RADIUS) takes the run to the next stage,
## or ends it in victory after the last one (Sim._through_portal(), at the end of the tick); going
## through also escapes a running Reckoning. The view draws it as a tall beacon and the HUD marks it.
class_name Portal
extends MapObject

const SD := preload("res://scripts/data/stage_data.gd")


func _init(at: Vector3) -> void:
	pos = at
	radius = SD.PORTAL_RADIUS


func step(sim: Sim, _dt: float) -> void:
	if distance_to_player(sim) <= radius:
		sim.portal_entered = true


func prompt(sim: Sim) -> String:
	return "Into the portal" if sim.depth < sim.last_stage else "Into the portal: victory"
