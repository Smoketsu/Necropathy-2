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
	var clips: int = 0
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
			var bones: Array[Node] = pivot.find_children("*", "Skeleton3D", true, false)
			var players: Array[Node] = pivot.find_children("*", "AnimationPlayer", true, false)
			if bones.size() != 1 or players.size() != 1:
				push_error(id + " needs a skeleton and an animation player")
				failed += 1
				continue
			var rig := bones[0] as Skeleton3D
			var player := players[0] as AnimationPlayer
			for key: String in ["Hips", "Waist", "L_Foot", "R_Foot", "Head"]:
				if rig.find_bone(key) < 0:
					push_error(id + " missing " + key)
					failed += 1
			var expected: Array[StringName] = [&"idle", &"walk", &"attack"]
			if "/heroes/" in Catalog.PATHS[id]:
				expected.append(&"slide")
			for clip: StringName in expected:
				if not _sample(player, rig, clip):
					push_error(id + " invalid motion " + String(clip))
					failed += 1
				else:
					clips += 1
			for child: Node in meshes:
				var body := child as MeshInstance3D
				if body.skin == null or body.get_node_or_null(body.skeleton) != rig:
					push_error(id + " has an unbound mesh")
					failed += 1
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
	print("atelier pages=", Catalog.PAGES.size(), " models=", seen.size(), " pairs=", Catalog.EVOLUTIONS.size(), " clips=", clips, " failed=", failed)
	quit(1 if failed > 0 else 0)

## Sample imported playback and reject frozen or nonfinite poses.
func _sample(player: AnimationPlayer, rig: Skeleton3D, clip: StringName) -> bool:
	if not player.has_animation(clip):
		return false
	var length: float = player.get_animation(clip).length
	if length <= 0.0:
		return false
	player.play(clip, 0.0)
	var first: Array[Transform3D] = []
	var moved: bool = false
	for fraction: float in [0.0, 0.23, 0.47, 0.72, 0.93]:
		player.seek(fraction * length, true)
		for bone: int in range(rig.get_bone_count()):
			var pose: Transform3D = rig.get_bone_pose(bone)
			if not pose.is_finite():
				return false
			if fraction == 0.0:
				first.append(pose)
			elif not pose.is_equal_approx(first[bone]):
				moved = true
	return moved
