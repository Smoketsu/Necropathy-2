## AltarBeacons: the Evolution Altars' look (GDD §15.0 "Evolutions: Ready and Mastered"): a tall gold
## column of light over each altar, bright while a weapon is Ready and the altar can be used, faint
## otherwise; while a challenge runs, a gold ring wall at ALTAR_RING_RADIUS around it (the line not to
## cross) and a gold ring under every marked challenge enemy. All additive and unshaded (no screen read),
## rebuilt when the stage's altars change. View only: it reads the Sim and never writes it.
class_name AltarBeacons
extends Node3D

const U := preload("res://scripts/data/ui_data.gd")
const PD := preload("res://scripts/data/poi_data.gd")

## The altars the columns were built for (the stage's; rebuilt when they change).
var altars: Array[EvoAltar] = []
## One column per altar (parallel to `altars`).
var columns: Array[MeshInstance3D] = []
## The column's material while usable and while not (shared by every column).
var bright: StandardMaterial3D
## See bright.
var faint: StandardMaterial3D
## The running challenge's ring wall (one: one challenge at a time).
var ring: MeshInstance3D
## Rings under the marked enemies (a fixed pool of ALTAR_MARK_CAP, hidden when unused).
var marks: Array[MeshInstance3D] = []


func _ready() -> void:
	bright = _mat(U.ALTAR_BEAM_COLOR)
	faint = _mat(U.ALTAR_BEAM_IDLE_COLOR)
	ring = _part(PD.ALTAR_RING_RADIUS, U.ALTAR_RING_HEIGHT, _mat(U.ALTAR_RING_COLOR))
	ring.visible = false
	var mark_mat: StandardMaterial3D = _mat(U.ALTAR_MARK_COLOR)
	for i in PD.ALTAR_MARK_CAP:
		var m: MeshInstance3D = _part(U.ALTAR_MARK_RADIUS, U.ALTAR_MARK_HEIGHT, mark_mat)
		m.visible = false
		marks.append(m)


## Follows the sim's altars, their state and the running challenge's marked enemies.
func update(sim: Sim) -> void:
	var now: Array[EvoAltar] = []
	for o: MapObject in sim.objects:
		if o is EvoAltar:
			now.append(o)
	if now != altars:
		for c: MeshInstance3D in columns:
			c.queue_free()
		columns.clear()
		altars = now
		for a: EvoAltar in altars:
			columns.append(_part(U.ALTAR_BEAM_RADIUS, U.ALTAR_BEAM_HEIGHT, faint))
	var running: EvoAltar = null
	for i in altars.size():
		var a: EvoAltar = altars[i]
		columns[i].position = a.pos + Vector3(0.0, U.ALTAR_BEAM_HEIGHT * 0.5, 0.0)
		(columns[i].mesh as CylinderMesh).material = bright if a.active or a.can_start(sim) else faint
		if a.active:
			running = a
	ring.visible = running != null
	var used: int = 0
	if running != null:
		ring.position = running.pos + Vector3(0.0, U.ALTAR_RING_HEIGHT * 0.5 - 0.3, 0.0)
		var sw: EnemySwarm = sim.swarm
		for j in running.marked.size():
			var e: int = running.marked[j]
			if sw.alive[e] == 1 and sw.gen[e] == running.marked_gen[j] and used < marks.size():
				marks[used].position = Vector3(sw.xs[e], sw.ys[e] + U.ALTAR_MARK_HEIGHT * 0.5, sw.zs[e])
				marks[used].visible = true
				used += 1
	for k in range(used, marks.size()):
		marks[k].visible = false


## An additive, unshaded, double-sided material of colour c.
func _mat(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.disable_fog = true  # seen across the map through the stage fog, like the portal's beacon
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = c
	return mat


## One open cylinder of radius r and height h (its own mesh, so its material can change), material m.
func _part(r: float, h: float, m: StandardMaterial3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mesh.cap_top = false
	mesh.cap_bottom = false
	mesh.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	return mi
