## Verify both placement paths and the model switch on every stage.
extends SceneTree

const T := preload("res://scripts/view/trail_art.gd")
const L := preload("res://scripts/view/landmarks.gd")
const Detail := preload("res://scripts/view/clutter_models.gd")
## Count failures even in builds with assertions disabled.
var failures: int = 0


## Inspect frames before the headless rendering backend discards the transforms.
class Probe extends "res://scripts/view/clutter_models.gd":
	## Terrain and routes for the stage under test.
	var ground: Ground
	var routes: Array[Dictionary]
	## Distinct sprite IDs found on the ground and on feature edges.
	var found: Dictionary = {}
	## Invalid transforms or placements.
	var errors: int = 0

	func _batch(id: String, mesh: Mesh, frames: Array, mat: ShaderMaterial, distance: float, edge: bool) -> void:
		if not found.has(id):
			var a: Array = mesh.surface_get_arrays(0)
			if mesh.get_surface_count() != 1 or a[Mesh.ARRAY_COLOR].size() != a[Mesh.ARRAY_VERTEX].size():
				errors += 1
		found[id] = true
		for tr: Transform3D in frames:
			var p := Vector2(tr.origin.x, tr.origin.z)
			var sink: float = D.EDGE_SINK if edge else D.SCATTER_SINK
			var q: float = WorldData.MESH_QUAD
			var a: Vector2 = (p / q).floor() * q
			var uv: Vector2 = (p - a) / q
			var base: float = ground.height(a.x, a.y)
			var weight: float = 1.0 - uv.x - uv.y
			if weight < 0.0:
				base = ground.height(a.x + q, a.y + q)
				uv = Vector2(1.0 - uv.y, 1.0 - uv.x)
			var h: float = base * absf(weight) + uv.x * ground.height(a.x + q, a.y) + uv.y * ground.height(a.x, a.y + q)
			if not tr.is_finite() or tr.basis.determinant() <= 0.0 or absf(tr.origin.y + sink - h) > 0.001:
				errors += 1
			if scenery.occupied(p) or T.occupied(p, routes):
				errors += 1
		super._batch(id, mesh, frames, mat, distance, edge)
		var node := container.get_child(-1) as MultiMeshInstance3D
		var center: Vector3 = node.custom_aabb.get_center()
		var last_fade: float = 0.0
		for tr: Transform3D in frames:
			last_fade = maxf(last_fade, center.distance_to(tr.origin) + distance)
			if not node.custom_aabb.grow(0.001).encloses(tr * mesh.get_aabb()):
				errors += 1
		if not is_equal_approx(last_fade, node.visibility_range_end):
			errors += 1


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	var used: Dictionary = {}
	var instances: int = 0
	for seed_value: int in [37, 1, 731]:
		for j in 6:
			var sim := Sim.new(seed_value, 1 + j % 3, {}, int(j / 3.0))
			var label: String = "%s seed %d" % [sim.stage.id, seed_value]
			var state: Array = [sim.rng.state, sim.map_rng.state]
			var g: Ground = sim.ground
			var trails: Array[Dictionary] = T.routes(g)
			var sites := L.new()
			sites.plan(sim, trails)
			var parent := Node3D.new()
			var props := Node3D.new()
			parent.add_child(props)
			var radius: int = ceili((g.edge_radius + WorldData.MESH_SKIRT) / WorldData.MESH_QUAD) + 1
			var grid := PackedFloat32Array()
			for z in range(-radius, radius + 1):
				for x in range(-radius, radius + 1):
					grid.append(g.height(x * WorldData.MESH_QUAD, z * WorldData.MESH_QUAD))
			var detail := Probe.new(sim, props, sites, grid)
			detail.ground = g
			detail.routes = trails
			var shader := preload("res://shaders/billboard.gdshader")
			var swapped := Clutter.build(parent, g, shader, props, sim.stage.clutter, trails, sites, detail)
			var lips: Array = sim.stage.get("lip_props", [])
			swapped.append_array(FeatureProps.build(parent, g, shader, lips, trails, sites, detail))
			used.merge(detail.found)
			_check(detail.errors == 0, label + " bad placements or meshes " + str(detail.errors))
			_check(state == [sim.rng.state, sim.map_rng.state], label + " altered random state")
			_check(swapped.size() == sim.stage.clutter.size() + lips.size(), label + " layer missing")
			var models: int = 0
			var sprites: int = 0
			for node: MultiMeshInstance3D in props.get_children():
				models += node.multimesh.instance_count
			for layer: MultiMeshInstance3D in swapped:
				sprites += layer.multimesh.instance_count
			_check(models == sprites and models > 0, label + " model count differs from sprite count")
			for enabled: bool in [true, false, true]:
				Detail.toggle(props, swapped, enabled)
				_check(props.visible == enabled, label + " prop switch")
				for layer: Node3D in swapped:
					_check(layer.visible != enabled, label + " sprite switch")
			instances += models
			print(label, " instances ", models, " layers ", swapped.size())
			parent.free()
	_check(used.size() == Detail.D.PIECES.size(), "Unused clutter entries")
	print("Clutter checks ", instances, " instances, ", used.size(), " replacement kinds, ", failures, " failures")
	quit(1 if failures else 0)
