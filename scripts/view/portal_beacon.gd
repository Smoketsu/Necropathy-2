## PortalBeacon: the open portal's look (owner Dec 4, 2026: "make it obvious"): a tall soul-teal
## column of light over it that can be seen across the map, a wider glowing ring at its foot, both
## additive and unshaded (no screen read), pulsing on view time. Shown only while Sim.portal stands.
## View only: it reads the Sim and never writes it.
class_name PortalBeacon
extends Node3D

const U := preload("res://scripts/data/ui_data.gd")

## The tall column.
var column: MeshInstance3D
## The ring at its foot.
var ring: MeshInstance3D
## View time, s (the pulse).
var age: float = 0.0


func _ready() -> void:
	column = _part(U.PORTAL_BEAM_RADIUS, U.PORTAL_BEAM_HEIGHT, U.PORTAL_BEAM_COLOR)
	ring = _part(U.PORTAL_RING_RADIUS, U.PORTAL_RING_HEIGHT, U.PORTAL_RING_COLOR)
	visible = false


## Follows the sim's portal (hidden while there is none).
func update(sim: Sim, delta: float) -> void:
	visible = sim.portal != null
	if not visible:
		return
	age += delta
	position = sim.portal.pos
	var pulse: float = 1.0 + U.PORTAL_PULSE * sin(age * TAU / U.PORTAL_PULSE_TIME)
	column.scale = Vector3(pulse, 1.0, pulse)
	ring.scale = Vector3(2.0 - pulse, 1.0, 2.0 - pulse)


## One open additive cylinder of radius r and height h standing on the origin, colour c.
func _part(r: float, h: float, c: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mesh.cap_top = false
	mesh.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true  # the beacon is seen across the map, through the stage fog
	mat.albedo_color = c
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(0.0, h * 0.5, 0.0)
	add_child(mi)
	return mi
