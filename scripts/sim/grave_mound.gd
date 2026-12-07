## GraveMound: a point of interest run over, not pressed (GDD §8 "a free temporary
## ghost"). Touching it adds MOUND_GHOSTS Ghost Count through RunStats for MOUND_TIME
## (× Duration), then takes it back the same way. While its ghost lasts the mound
## stays in Sim.objects (stepping its timer) but is hidden and cannot be touched again.
class_name GraveMound
extends MapObject

const MD := preload("res://scripts/data/map_data.gd")
const S := preload("res://scripts/data/stat_data.gd")

## True once the necromancer ran over it.
var taken: bool = false
## Seconds left of its ghost (counts down after it is taken; 0 = gone).
var left: float = 0.0


func _init(at: Vector3) -> void:
	pos = at
	radius = MD.MOUND_RADIUS
	sprite = MD.MOUND_SPRITE


func step(sim: Sim, dt: float) -> void:
	if not taken:
		if distance_to_player(sim) <= radius:
			taken = true
			sprite = ""
			radius = 0.0  # no longer touchable (nor takes an Interact press from a neighbour)
			left = MD.MOUND_TIME * sim.stats.value(S.Stat.DURATION) * sim.relics.mound_mult()  # Barrow Dirt
			sim.stats.add(S.Stat.GHOST_COUNT, MD.MOUND_GHOSTS)
		return
	left -= dt
	if left <= 0.0:
		sim.stats.add(S.Stat.GHOST_COUNT, -MD.MOUND_GHOSTS)
		alive = false


func prompt(_sim: Sim) -> String:
	return "" if taken else "Grave mound: run over it for a ghost"
