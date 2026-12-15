## Turns the stage's existing scatter and feature-edge samples into 3D batches.
## One temporary builder per stage. Model and sprite modes share the exact same positions.
extends RefCounted

const D := preload("res://scripts/data/clutter_data.gd")
const Sites := preload("res://scripts/view/landmarks.gd")
## New detail meshes, with the second library providing the five shared designs.
const DETAIL := preload("res://assets/models/landmarks/clutter.glb")
## Optional light collector, shared across ordinary scatter and feature edges.
var lights: StageLights = null
## Script type for the view's light batches.
const StageLights := preload("res://scripts/view/stage_lights.gd")
## Named mesh resources. Gallery node transforms are for inspection only.
var meshes: Dictionary = {}
## Shared stage material list also updates the camera-to-player clearance uniforms.
var scenery: Sites
## All batches live under the same settings switch as the original graves and trees.
var container: Node3D
## Interactive positions in metres, cached only for the build.
var keep_clear := PackedVector2Array()
## Reuse the terrain vertices during stage construction. The grid is centered on the origin.
var heights: PackedFloat32Array
## Number of terrain vertices per row.
var stride: int


func _init(sim: Sim, props: Node3D, landmarks: Sites, grid: PackedFloat32Array) -> void:
	heights = grid
	stride = int(sqrt(heights.size()))
	container = props
	scenery = landmarks
	for library: PackedScene in [DETAIL, Sites.GALLERY]:
		var root: Node = library.instantiate()
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			meshes[String(node.name)] = (node as MeshInstance3D).mesh
		root.free()
	for obj: MapObject in sim.objects:
		keep_clear.append(Vector2(obj.pos.x, obj.pos.z))
	for p: Vector3 in sim.jars.pos:
		keep_clear.append(Vector2(p.x, p.z))


## Reserve space for the whole object on both sides of a ride line and at its landings.
## Low plants, scattered bones and shells keep the original density.
func fits(row: Array, p: Vector2, trails: Array[Dictionary]) -> bool:
	var item: Array = D.PIECES.get(String(row[0]).get_file().get_basename(), [])
	if item.is_empty() or item[3] == 0.0:
		return true
	var radius: float = item[3] * item[2] * float(row[2]) / item[1] * (1.0 + D.SCALE_JITTER)
	for run: Dictionary in trails:
		var rel: Vector2 = p - run.start
		var along: float = rel.dot(run.dir)
		if along >= -Sites.D.LANDING - radius and along <= run.length + Sites.D.LANDING + radius and absf(rel.cross(run.dir)) < run.width + radius + 1.0:
			return false
	for point: Vector2 in keep_clear:
		if p.distance_squared_to(point) < (D.INTERACT + radius) * (D.INTERACT + radius):
			return false
	return true


## Front faces toward the channel or basin, so timbers follow both sides of its rim.
## Side-on deck ornaments are laid across the edge instead.
static func facing(f: Dictionary, p: Vector2, sprite: String) -> float:
	var delta: Vector2 = f.top - p
	if f.kind not in ["bowl", "whirlpool"]:
		delta -= (f.dir as Vector2) * delta.dot(f.dir)
	var yaw: float = atan2(delta.x, delta.y)
	return yaw + PI * 0.5 if sprite.ends_with("tide_deck_cannon_l.png") else yaw


## Match the diagonal split in Main._build_terrain. At sharp crests the continuous
## hill can be over a metre away from the drawn surface. Return (slope X, height, slope Z).
func surface(point: Vector3) -> Vector3:
	var step: float = WorldData.MESH_QUAD
	var x: int = floori(point.x / step)
	var z: int = floori(point.z / step)
	var u: float = point.x / step - x
	var v: float = point.z / step - z
	var upper: bool = u + v > 1.0
	var center: int = stride >> 1
	var a: int = (z + center) * stride + x + center
	var base: float = heights[a + stride + 1] if upper else heights[a]
	var right: float = heights[a + 1]
	var down: float = heights[a + stride]
	if upper:
		return Vector3((base - down) / step, base + (down - base) * (1.0 - u) + (right - base) * (1.0 - v), (base - right) / step)
	return Vector3((right - base) / step, base + (right - base) * u + (down - base) * v, (down - base) / step)


## Orient low debris to the ground, limiting tilt for upright structures.
static func frame(normal: Vector3, point: Vector3, yaw: float, scale: float, tilt: float) -> Transform3D:
	var axis: Vector3 = Vector3.UP.cross(normal)
	var rot := Basis(Vector3.UP, yaw)
	if axis.length_squared() > 0.000001:
		rot = Basis(axis.normalized(), minf(tilt, acos(clampf(normal.y, -1.0, 1.0)))) * rot
	return Transform3D(rot.scaled(Vector3.ONE * scale), point)


## Snap the shared spots before the caller builds the sprite layer.
## Keep the fallback active when a new sprite has no matching mesh.
func add(row: Array, spots: PackedVector3Array, picks: PackedVector2Array, edge: bool) -> bool:
	var id: String = String(row[0]).get_file().get_basename()
	var item: Array = D.PIECES.get(id, [])
	if lights != null and StageLights.D.GRAVES.has(id):
		for p: Vector3 in spots:
			lights.footprint(p, StageLights.D.GRAVES[id])
			if id == "grave_cross_s":
				lights.register(id, p, 1.0)
	if item.is_empty() or spots.is_empty() or not meshes.has(item[0]):
		return false
	var scale: float = item[2] * float(row[2]) / item[1]
	var mat := ShaderMaterial.new()
	mat.shader = Sites.SURFACE
	mat.set_shader_parameter("radius", item[3])
	mat.set_shader_parameter("far_range", item[5])
	scenery.materials.append(mat)
	var lit: bool = lights != null and StageLights.D.SOURCES.has(id)
	var chunks: Dictionary = {}
	for i in spots.size():
		var q: Vector3 = spots[i]
		var plane: Vector3 = surface(q)
		q.y = plane.y - (D.EDGE_SINK if edge else D.SCATTER_SINK)
		spots[i] = q
		var normal := Vector3(-plane.x, 1.0, -plane.z).normalized()
		var region := Vector2i((Vector2(q.x, q.z) / D.REGION).floor())
		if not chunks.has(region):
			chunks[region] = []
		var size: float = scale if edge else scale * lerpf(1.0 - D.SCALE_JITTER, 1.0 + D.SCALE_JITTER, picks[i].y)
		if lights != null and item[3] > 0.0:
			lights.footprint(q, size * float(item[3]))
		if lit:
			lights.register(id, q, size)
		chunks[region].append(frame(normal, q, picks[i].x, size, item[4]))
	for key: Vector2i in chunks:
		_batch(id, meshes[item[0]], chunks[key], mat, item[5], edge)
	return true


## One instanced surface per occupied region and kind. No per-object processing or collision.
func _batch(id: String, mesh: Mesh, frames: Array, mat: ShaderMaterial, distance: float, edge: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = frames.size()
	# Include the pivot because the fade measures distance to it, even for offset meshes.
	var local_bounds: AABB = mesh.get_aabb().expand(Vector3.ZERO)
	var bounds: AABB = frames[0] * local_bounds
	for i in frames.size():
		var placement: Transform3D = frames[i]
		mm.set_instance_transform(i, placement)
		bounds = bounds.merge(placement * local_bounds)
	var node := MultiMeshInstance3D.new()
	node.name = ("Edge_" if edge else "Scatter_") + id + "_" + str(container.get_child_count())
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Godot tests distance to the AABB centre. Retire this batch once the last
	# pivot has faded, even on hills or when only one corner of a region is used.
	node.custom_aabb = bounds
	var center: Vector3 = bounds.get_center()
	var extent_squared: float = 0.0
	for placement: Transform3D in frames:
		extent_squared = maxf(extent_squared, center.distance_squared_to(placement.origin))
	node.visibility_range_end = distance + sqrt(extent_squared)
	container.add_child(node)


## Both placement passes switch together, leaving any unmodelled fallback visible.
static func toggle(props: Node3D, swapped: Array[Node3D], enabled: bool) -> void:
	props.visible = enabled
	for layer: Node3D in swapped:
		layer.visible = not enabled
