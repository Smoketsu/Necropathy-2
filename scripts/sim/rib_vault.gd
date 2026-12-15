## A bank of ribs leading to a gap launch. Ground owns the ramp. Only forward
## crossings near its lip count for the Codex. There is no interact key or impulse.
class_name RibVault
extends MapObject

## Appearance and scoring dimensions.
const PD := preload("res://scripts/data/poi_data.gd")

## From the start of the kicker toward the landing, unit length.
var axis: Vector2
## Length to the lip and usable half-width, m.
var length: float
var width: float
## Last sample along the run relative to the lip, m.
var previous: float = INF
## True once the player rode this ramp this stage.
var ridden: bool = false


func _init(g: Ground, f: Dictionary) -> void:
	axis = f.dir
	length = f.kick_len
	width = float(f.width) * 0.5 - float(f.edge)
	var tip: Vector2 = f.top + axis * length
	pos = Vector3(tip.x, g.height(tip.x, tip.y), tip.y)
	sprite = PD.RIB_ICON
	radius = 0.0


func step(sim: Sim, _dt: float) -> void:
	if ridden:
		return
	var d: Vector3 = sim.motor.pos - pos
	var offset := Vector2(d.x, d.z)
	var along: float = axis.dot(offset)
	if previous < 0 and along >= 0 and absf(axis.cross(offset)) <= width and absf(d.y) <= PD.LIP_CLEARANCE:
		ridden = true
		sim.vaults += 1
	previous = along


func prompt(sim: Sim) -> String:
	var d: Vector3 = sim.motor.pos - pos
	var offset := Vector2(d.x, d.z)
	var along: float = axis.dot(offset)
	if along < 0 and along > -PD.RIB_HINT and absf(axis.cross(offset)) <= width:
		return "Rib Vault   ·   Slide up the bones to clear the gap"
	return ""
