## BossGate: the depth's Boss Gate (GDD §8). It stands on the map from the start;
## pressing Interact opens it, which sets Sim.boss_requested (the boss system spawns
## the depth's boss when it sees that). It stays standing after it opens.
class_name BossGate
extends MapObject

const MD := preload("res://scripts/data/map_data.gd")

## Sim time the gate was opened, s (-1 = still shut).
var opened_at: float = -1.0


func _init(at: Vector3) -> void:
	pos = at
	radius = MD.GATE_RADIUS
	sprite = MD.GATE_SPRITE


func interact(sim: Sim) -> void:
	if opened_at >= 0.0:
		return
	opened_at = sim.t
	sim.boss_requested = true


func prompt(_sim: Sim) -> String:
	return "[E] Open the Boss Gate" if opened_at < 0.0 else ""
