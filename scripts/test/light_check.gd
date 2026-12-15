## Verify per-stage lighting, transitions, quality toggling and contact batches.
## Run with godot --headless --script res://scripts/test/light_check.gd.
extends SceneTree

## Projected lighting and shared parameters.
const Lights := preload("res://scripts/view/stage_lights.gd")
## Stage definitions and simulation caps.
const Stages := preload("res://scripts/data/stage_data.gd")
## Maximum active enemies.
const C := preload("res://scripts/data/combat_data.gd")
## Flight behaviour data.
const E := preload("res://scripts/data/enemy_data.gd")
## Count failed checks independent of release assertions.
var failures: int = 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var air := Atmosphere.new()
	root.add_child(air)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/terrain.gdshader")
	var g := Ground.new()
	var swarm := EnemySwarm.new()
	var flyer: int = -1
	for i in E.KINDS.size():
		if E.KINDS[i].has("fly"):
			flyer = i
	# Include one flier and one enemy outside contact range.
	for i in C.ALIVE_CAP:
		swarm.spawn(flyer if i == 0 else 0, 100.0 if i == 1 else 4.0, 2.0, 10, 1, 1, 0.5, 1.0, g)
	var grid := PackedFloat32Array()
	grid.resize(41 * 41)
	var cpu_us: int = 0
	# Keep source meshes alive through deferred deletion in Godot 4.3's dummy renderer.
	var retained: Array[Mesh] = []
	for row: Dictionary in Stages.STAGES:
		var id: String = row.id
		_check(Lights.D.LOOK.has(id), id + " lighting")
		air.apply(row, true, false)
		retained.append(air.motes.mesh)
		air.terrain_params(material, 210.0)
		_check(air.env.fog_depth_begin > 20.0 and air.env.fog_depth_end > air.env.fog_depth_begin, id + " fog")
		_check(air.env.fog_enabled and air.sun.light_energy > 0.0, id + " key light")
		_check(material.get_shader_parameter("shade_amount") > 0.0, id + " full light")
		var lights := Lights.new()
		root.add_child(lights)
		lights.setup(grid, 2.0, air.sun.transform.basis.z, Lights.D.LOOK[id][2])
		lights.terrain = material
		lights.footprint(Vector3.ZERO, 1.25)
		lights.register("unknown", Vector3.ZERO, 1.0)
		_check(lights.sources.is_empty(), "unknown lamp")
		lights.register("Campfire", Vector3.ZERO, 1.0)
		lights.enable(false)
		_check(lights.get_child_count() == 0, "Low allocates no batches")
		lights.enable(true)
		var batch: MultiMesh = lights.shadows
		_check(material.get_shader_parameter("shade_map") != null, id + " scenery shade")
		for child: MultiMeshInstance3D in lights.get_children():
			retained.append(child.multimesh.mesh)
		_check(lights.get_child_count() == 3 and lights.cast_dir.is_normalized(), id + " light setup")
		_check(batch.mesh.surface_get_array_index_len(0) == 96, "shadow patch topology")
		var start: int = Time.get_ticks_usec()
		for frame in 60:
			lights.follow(Vector3.ZERO, Vector3.ZERO, swarm)
		cpu_us += Time.get_ticks_usec() - start
		_check(batch.visible_instance_count == C.ALIVE_CAP - 1, id + " contacts")
		lights.follow(Vector3.ZERO, Vector3(250, 20, 100), swarm)
		_check(batch.visible_instance_count == 1, "empty batch retains only hero")
		air.apply(row, false, false)
		air.terrain_params(material, 210.0)
		lights.enable(false)
		_check(not lights.visible and is_zero_approx(material.get_shader_parameter("shade_amount")), "low light")
		lights.enable(true)
		_check(lights.shadows == batch and lights.get_child_count() == 3, "reuse")
		_check(grid.size() == 1681, "preserve source heights")
		lights.free()
		await process_frame
	air.free()
	print("Lighting: %d stages, %d enemies, %.3f ms per shadow update, %d failures" % [
			Stages.STAGES.size(), C.ALIVE_CAP, cpu_us / (60000.0 * Stages.STAGES.size()), failures])
	quit(1 if failures else 0)
