## Headless standalone asset and preview validation. Exit nonzero if a model cannot be displayed.
extends SceneTree

## Catalog and comparison scene to check in isolation.
const Catalog := preload("res://assets/models/atelier/catalog.gd")
## Preview uses only these assets, no game state.
const Gallery := preload("res://assets/models/atelier/atelier.tscn")


func _initialize() -> void:
	call_deferred("_check")


func _check() -> void:
	var failed: int = 0
	var seen: Dictionary = {}
	var gallery: Node = Gallery.instantiate()
	root.add_child(gallery)
	for index: int in range(Catalog.PAGES.size()):
		gallery.call("_show_page", index)
		var pivots: Array = gallery.get("pivots")
		var ids: Array = Catalog.PAGES[index]
		if pivots.size() != ids.size():
			failed += 1
			continue
		for slot: int in range(ids.size()):
			var id: String = ids[slot]
			var pivot: Node3D = pivots[slot]
			var meshes: Array[Node] = pivot.find_children("*", "MeshInstance3D", true, false)
			var triangles: int = 0
			if meshes.is_empty() or seen.has(id):
				failed += 1
			seen[id] = true
			for child: Node in meshes:
				var body := child as MeshInstance3D
				var bounds: AABB = body.get_aabb()
				if not bounds.is_finite() or bounds.size.length() <= 0.0:
					failed += 1
				for surface: int in range(body.mesh.get_surface_count()):
					var arrays: Array = body.mesh.surface_get_arrays(surface)
					var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
					triangles += int(indices.size() / 3.0)
					if not body.get_active_material(surface) is ShaderMaterial:
						failed += 1
			if triangles < 1:
				failed += 1
			print(id, " meshes=", meshes.size(), " triangles=", triangles)
	for id: String in Catalog.EVOLUTIONS:
		var alt: Node3D = Catalog.make(id, true)
		if alt == null or alt.scene_file_path != Catalog.PATHS[Catalog.EVOLUTIONS[id]]:
			failed += 1
		if alt != null:
			alt.free()
	if seen.size() != Catalog.PATHS.size() or Catalog.make("missing") != null:
		failed += 1
	gallery.free()
	print("atelier pages=", Catalog.PAGES.size(), " models=", seen.size(), " pairs=", Catalog.EVOLUTIONS.size(), " failed=", failed)
	quit(1 if failed > 0 else 0)
