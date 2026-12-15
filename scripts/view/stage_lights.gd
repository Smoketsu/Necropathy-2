## StageLights: projects soft shadows and pools of light onto the actual triangles of
## the riding surface. One shared height texture, three batches at most. Full only.
## The scene owns these resources and retires them when its terrain is replaced.
extends Node3D

## Light colours, dimensions and view distances.
const D := preload("res://scripts/data/stage_light_data.gd")
## Enemy cap and behaviour flags. Fliers already have a gameplay shadow.
const C := preload("res://scripts/data/combat_data.gd")
## Flight flag prevents doubling the hazard mark.
const E := preload("res://scripts/data/enemy_data.gd")
## Positions of the emissive points, radius of each pool and halo in metres.
var sources := PackedVector3Array()
## Per-source pool and halo radii in metres.
var sizes := PackedVector2Array()
## Ground samples retained until Full is first used, including changes from Settings.
var heights := PackedFloat32Array()
## Width of one ground quad in metres.
var step: float
## Direction on the ground away from the stage's sun or moon.
var cast_dir: Vector2
## Tint of the stage's lamps.
var glow: Color
## Static prop centres and brush indices, released after baking.
var footprints := PackedVector3Array()
## Material owned by the current terrain, supplied by Main before the first Full frame.
var terrain: ShaderMaterial
## Character footprints reuse a single dynamic instance buffer.
var shadows: MultiMesh


## Register a source while its matching mesh and billboard positions are available.
func register(id: String, pos: Vector3, size: float) -> void:
	var info: Array = D.SOURCES.get(id, [])
	if info.is_empty():
		return
	# Sparse grave lights mark only a few of the crosses. No random state is consumed.
	if id == "grave_cross_s" and posmod(hash(pos), D.SOUL_SPACING) != 0:
		return
	sources.append(pos + Vector3.UP * float(info[0]) * size)
	sizes.append(Vector2(info[1], info[2]) * size)


## Collect footprints during existing placement. No second walk over the scenery.
func footprint(point: Vector3, radius: float) -> void:
	if radius <= 0.0:
		return
	var index: int = 0 if radius < 0.7 else (1 if radius < 1.2 else 2)
	footprints.append(Vector3(point.x, point.z, index))


## A footprint and a short cast away from the sky light. Precompute three brushes
## per stage, then let the engine composite them once. No draw calls per prop.
func _brush(radius: float) -> Image:
	var extent: int = ceili(radius * D.TEXELS_PER_M * 2.4)
	var side: int = 2 * extent + 1
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for z in side:
		for x in side:
			var p := Vector2(x - extent, z - extent) / (D.TEXELS_PER_M * radius)
			var contact: float = 0.48 * (1.0 - smoothstep(0.1, 1.15, p.length_squared()))
			var tail := Vector2(p.dot(cast_dir) - 0.87, p.cross(cast_dir))
			var penumbra: float = 0.29 * (1.0 - smoothstep(0.0, 1.0, tail.x * tail.x * 0.47 + tail.y * tail.y * 1.73))
			image.set_pixel(x, z, Color(0, 0, 0, contact + penumbra))
	return image


## Sample at world XZ / span + 0.5 in the terrain shader. The final texture
## has just one channel. Low and Lite incur no texture allocation of their own.
func _bake_shade(span: float) -> void:
	if terrain == null or footprints.is_empty():
		return
	var side: int = ceili(span * D.TEXELS_PER_M)
	var atlas := Image.create(side, side, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.WHITE)
	var brushes: Array[Image] = []
	for radius: float in D.PRINT_RADII:
		brushes.append(_brush(radius))
	for mark: Vector3 in footprints:
		var brush: Image = brushes[int(mark.z)]
		var p := Vector2(mark.x, mark.y) * D.TEXELS_PER_M + Vector2.ONE * (0.5 * side)
		var origin := Vector2i(p.floor()) - Vector2i(brush.get_size() * 0.5)
		atlas.blend_rect(brush, Rect2i(Vector2i.ZERO, brush.get_size()), origin)
	atlas.convert(Image.FORMAT_R8)
	atlas.generate_mipmaps()
	terrain.set_shader_parameter("shade_map", ImageTexture.create_from_image(atlas))
	terrain.set_shader_parameter("shade_span", span)
	footprints = PackedVector3Array()


## The grid is centered at world zero. Its winding matches Main._build_terrain.
static func patch(cells: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	var side: int = cells * 2 + 1
	for z in side:
		for x in side:
			verts.append(Vector3(x - cells, 0, z - cells))
			if z < side - 1 and x < side - 1:
				var a: int = z * side + x
				indices.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Keep the original samples without copying them. Lite never builds GPU resources.
func setup(grid: PackedFloat32Array, spacing: float, light: Vector3, color: Color) -> void:
	heights = grid
	step = spacing
	cast_dir = -Vector2(light.x, light.z).normalized()
	glow = color


## Change quality without rebuilding the stage or reallocating on every toggle.
func enable(on: bool) -> void:
	visible = on
	if not on or shadows != null:
		return
	var width: int = roundi(sqrt(heights.size()))
	_bake_shade((width - 1) * step)
	var image := Image.create_from_data(width, width, false, Image.FORMAT_RF, heights.to_byte_array())
	var field := ImageTexture.create_from_image(image)
	heights = PackedFloat32Array()
	shadows = _batch(patch(D.CONTACT_CELLS), preload("res://shaders/contact.gdshader"), C.ALIVE_CAP + 1, field)
	shadows.visible_instance_count = 0
	if sources.is_empty():
		return
	var pools := _batch(patch(D.POOL_CELLS), preload("res://shaders/light_pool.gdshader"), sources.size(), field)
	var halos := _batch(QuadMesh.new(), preload("res://shaders/lamp.gdshader"), sources.size(), null)
	for i in sources.size():
		var at := Transform3D(Basis.IDENTITY, sources[i])
		for mm: MultiMesh in [pools, halos]:
			mm.set_instance_transform(i, at)
			mm.set_instance_custom_data(i, Color(sizes[i].x, sizes[i].y, 0.0, 0.0))


## All materials are unlit, depth tested, and drawn beneath combat markers.
func _batch(mesh: Mesh, shader: Shader, count: int, field: Texture2D) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = -8
	if field != null:
		mat.set_shader_parameter("heights", field)
		mat.set_shader_parameter("grid_step", step)
	if shader == preload("res://shaders/contact.gdshader"):
		mat.set_shader_parameter("cast_dir", cast_dir)
		mat.set_shader_parameter("reach", D.SHADOW_RANGE)
	else:
		mat.set_shader_parameter("glow", glow)
		mat.set_shader_parameter("reach", D.LAMP_RANGE)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = mat
	node.extra_cull_margin = step * (D.POOL_CELLS + 1)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return batch


## Follow interpolated feet. Keep aerial gameplay marks clear and leave ghosts weightless.
func follow(hero: Vector3, camera: Vector3, swarm: EnemySwarm) -> void:
	if not visible or shadows == null:
		return
	shadows.set_instance_transform(0, Transform3D(Basis.IDENTITY, hero))
	shadows.set_instance_custom_data(0, Color(D.RIDER_RADIUS, 1.0, 0.0, 0.0))
	var used: int = 1
	for i in C.ALIVE_CAP:
		if swarm.alive[i] == 0:
			continue
		var p := Vector3(swarm.xs[i], swarm.ys[i], swarm.zs[i])
		if p.distance_squared_to(camera) >= D.SHADOW_RANGE * D.SHADOW_RANGE or E.KINDS[swarm.kind[i]].has("fly"):
			continue
		shadows.set_instance_transform(used, Transform3D(Basis.IDENTITY, p))
		shadows.set_instance_custom_data(used, Color(swarm.radius[i] + D.BOOT_MARGIN, 0.0, 0.0, 0.0))
		used += 1
	shadows.visible_instance_count = used
