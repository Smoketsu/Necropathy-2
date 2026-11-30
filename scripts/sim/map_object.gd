## MapObject: the base of a thing on the map the necromancer interacts with (GDD §8
## points of interest: Soul Fonts, coffins, grave mounds, the Boss Gate, ...). Sim
## keeps every object in `objects` (never removed: a used-up object sets `alive`
## false), steps the live ones once a tick, and calls interact() on the nearest live
## object within its `radius` when the player presses Interact (E). The view draws
## each live object as a billboard of `sprite` at `pos` and shows prompt() while the
## necromancer is in range. Subclasses override step() for walk-in objects (a Font
## charging while you stand in it, a mound picked up by running over it) and
## interact() for press-to-use ones (a coffin, the gate).
class_name MapObject
extends RefCounted

## Feet position of the object on the ground, m.
var pos: Vector3 = Vector3.ZERO
## Distance (ground plane) within which the necromancer can use it, m.
var radius: float = 2.0
## Billboard sprite path ("" = not drawn).
var sprite: String = ""
## False once the object is used up (it stays in Sim.objects but is skipped and hidden).
var alive: bool = true


## One tick while alive (override).
func step(_sim: Sim, _dt: float) -> void:
	pass


## The player pressed Interact within `radius` (override).
func interact(_sim: Sim) -> void:
	pass


## Short HUD hint while the necromancer is in range ("" = none), e.g. "Open coffin (30 gold)".
func prompt(_sim: Sim) -> String:
	return ""


## Ground-plane distance from the necromancer's feet, m.
func distance_to_player(sim: Sim) -> float:
	return Vector2(sim.motor.pos.x - pos.x, sim.motor.pos.z - pos.z).length()
