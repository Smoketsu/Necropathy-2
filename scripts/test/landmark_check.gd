## Headless scenery checks for all acts. Run with -- --extended for the full terrain seed set.
extends SceneTree

const L := preload("res://scripts/view/landmarks.gd")
const T := preload("res://scripts/view/trail_art.gd")
## Total placement and mesh failures.
var failures: int = 0
## Number of placed scenery instances checked.
var count: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	var seeds: Array[int] = [37, 1, 731]
	if "--extended" in OS.get_cmdline_user_args():
		seeds.append_array(range(2, 16))
	for seed_value: int in seeds:
		for j in 6:
			var sim := Sim.new(seed_value, 1 + j % 3, {}, int(j / 3.0))
			var label: String = "%s seed %d" % [sim.stage.id, seed_value]
			var state: Array = [sim.rng.state, sim.map_rng.state, sim.ground.features.duplicate(true)]
			var trails: Array[Dictionary] = T.routes(sim.ground)
			var layout := L.new()
			layout.plan(sim, trails)
			var again := L.new()
			again.plan(sim, trails)
			_check(layout.sites == again.sites, label + " changed on rebuild")
			_check(state == [sim.rng.state, sim.map_rng.state, sim.ground.features], label + " changed the simulation")
			var totals: Array[int] = [0, 0, 0]
			for i in layout.sites.size():
				var site: Dictionary = layout.sites[i]
				totals[site.slot] += 1
				count += 1
				_check(L.clear(sim, trails, site.p, site.radius), label + " inside exclusion")
				_check(layout.occupied(site.p), label + " missing clutter exclusion")
				var tr: Transform3D = site.frame
				_check(tr.is_finite() and tr.basis.determinant() > 0.0, label + " invalid transform")
				_check(absf(tr.origin.y - sim.ground.height(tr.origin.x, tr.origin.z)) < 0.8, label + " foundation")
				for k in i:
					var other: Dictionary = layout.sites[k]
					_check(site.p.distance_to(other.p) >= site.radius + other.radius, label + " overlapping sites")
			_check(totals.min() > 0, label + " missing a mesh " + str(totals))
			if seed_value == 37:
				var holder := Node3D.new()
				layout.build(holder)
				_check(holder.get_child_count() == 3, label + " unexpected batch count")
				for i in holder.get_child_count():
					var node := holder.get_child(i) as MultiMeshInstance3D
					var batch: MultiMesh = node.multimesh
					_check(batch.instance_count == totals[i] and batch.mesh.get_surface_count() == 1, label + " bad batch")
					var arrays: Array = batch.mesh.surface_get_arrays(0)
					_check(arrays[Mesh.ARRAY_COLOR].size() == arrays[Mesh.ARRAY_VERTEX].size(), label + " vertex colours")
					for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
						_check(Vector2(v.x, v.z).length() < layout.kit[1][i], label + " footprint " + str(node.name))
				holder.free()
				print(label, " counts ", totals)
	print("landmarks: stages=", seeds.size() * 6, " instances=", count, " failures=", failures)
	quit(1 if failures else 0)
