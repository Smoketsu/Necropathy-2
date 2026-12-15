## Clutter: decoration only. Scatters upright billboards (grass tufts, bones,
## gravestones, a few dead trees) over the disc (not on steep faces; props not on features) so the ground has detail
## that streams past at speed. Each CLUTTER_CELL square holds at most one item,
## chosen by a pure hash of the cell's integer coordinates, so the layout is the
## same every run and needs no saved data. One MultiMesh per sprite, built once at
## startup. No collision; the simulation never reads it.
## ClutterModels handles stage sets. Kinds with a prop in ModelData.CLUTTER_MODELS (gravestones, standing stones, dead trees) are
## also built as 3D props at the same spots (GDD §15.0 "Props in the game"): one MultiMesh per
## model under `props`, the model and a yaw picked by the same cell hash (never the sim RNG),
## set on the lowest ground under the footprint. Their billboard layers are returned so the
## view can show one or the other (the debug menu's models switch).
class_name Clutter
extends RefCounted

## Model batches shared by both scatter paths.
const Detail := preload("res://scripts/view/clutter_models.gd")
## Reserved locations of the themed props.
const Scenery := preload("res://scripts/view/landmarks.gd")

## Shared clearance test for the stage's marked riding routes.
const Trails := preload("res://scripts/view/trail_art.gd")

const V := preload("res://scripts/data/view_data.gd")
const MD := preload("res://scripts/data/model_data.gd")


## Builds the clutter layers of `table` (rows as ViewData.CLUTTER_KINDS; the stage row's "clutter") as
## children of parent, standing on ground, and the props of the kinds that have one as children of
## `props`; returns the billboard layers those props replace.
static func build(parent: Node3D, ground: Ground, shader: Shader, props: Node3D, table: Array, trails: Array[Dictionary] = [], scenery: Scenery = null, detail: Detail = null) -> Array[Node3D]:
	var kinds: int = table.size()
	var spots: Array[PackedVector3Array] = []
	var picks: Array[PackedVector2Array] = []  # per kind and spot: (yaw rad, model pick 0..1)
	for k in kinds:
		spots.append(PackedVector3Array())
		picks.append(PackedVector2Array())
	var cells: int = int(floor((ground.edge_radius - WorldData.EDGE_MARGIN) * 2.0 / V.CLUTTER_CELL))
	var origin: float = -float(cells) * V.CLUTTER_CELL * 0.5
	for iz in cells:
		for ix in cells:
			var roll: float = hash01(ix, iz, 0)
			var k: int = 0
			var acc: float = 0.0
			while k < kinds:
				acc += float(table[k][1])
				if roll < acc:
					break
				k += 1
			if k >= kinds:
				continue
			var x: float = origin + (float(ix) + hash01(ix, iz, 1)) * V.CLUTTER_CELL
			var z: float = origin + (float(iz) + hash01(ix, iz, 2)) * V.CLUTTER_CELL
			if Vector2(x, z).distance_to(ground.start) < V.CLUTTER_CLEAR_START or Vector2(x, z).length() > ground.edge_radius - WorldData.EDGE_MARGIN:
				continue
			if Trails.occupied(Vector2(x, z), trails) or (scenery != null and scenery.occupied(Vector2(x, z))):
				continue
			if detail != null and not detail.fits(table[k], Vector2(x, z), trails):
				continue
			if ground.gradient(x, z).length() > V.CLUTTER_MAX_GRADE:
				continue
			if MD.CLUTTER_MODELS.has(String(table[k][0])) and absf(ground.feature_height(x, z, true)) > V.CLUTTER_PROP_MAX_FEATURE:
				continue
			spots[k].append(Vector3(x, ground.height(x, z) - 0.03, z))  # sunk a hair so it sits in the grass
			picks[k].append(Vector2(hash01(ix, iz, 3) * TAU, hash01(ix, iz, 4)))
	var swapped: Array[Node3D] = []
	for k in kinds:
		var replaced: bool = detail != null and detail.add(table[k], spots[k], picks[k], false)
		var layer: Node3D = _layer(parent, table[k], spots[k], shader)
		if replaced:
			swapped.append(layer)
			continue
		var models: Array = MD.CLUTTER_MODELS.get(String(table[k][0]), [])
		if models.is_empty() or layer == null:
			continue
		swapped.append(layer)
		# One MultiMesh per model and per PROP_CHUNK square of the map, so the camera culls the
		# chunks out of view and beyond PROP_RANGE (a single map-wide MultiMesh drew every prop every frame).
		var chunks: Dictionary = {}  # Vector3i(model, chunk x, chunk z) -> Array[Transform3D]
		var order: Array[Vector3i] = []  # chunk keys in first-use order (no dictionary order reaches the build)
		for i in spots[k].size():
			var m: int = mini(int(picks[k][i].y * float(models.size())), models.size() - 1)
			var q: Vector3 = spots[k][i]
			var low: float = ground.height(q.x, q.z)
			for j in 4:  # the lowest ground under the footprint, so no edge floats on a slope
				var a: float = TAU * float(j) / 4.0
				low = minf(low, ground.height(q.x + cos(a) * MD.PROP_FOOT, q.z + sin(a) * MD.PROP_FOOT))
			var key := Vector3i(m, int(floor(q.x / MD.PROP_CHUNK)), int(floor(q.z / MD.PROP_CHUNK)))
			if not chunks.has(key):
				chunks[key] = []
				order.append(key)
			(chunks[key] as Array).append(Transform3D(Basis(Vector3.UP, picks[k][i].x), Vector3(q.x, low - MD.PROP_SINK, q.z)))
		for key: Vector3i in order:
			var xf: Array = chunks[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = WorldModels.prop_mesh(models[key.x])
			mm.instance_count = xf.size()
			for i in xf.size():
				mm.set_instance_transform(i, xf[i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.visibility_range_end = MD.PROP_RANGE  # far squares are fog and a few pixels: not drawn
			props.add_child(mi)
	return swapped


## A stable 0..1 value for integer cell (ix, iz) and a salt (a different salt gives an unrelated value).
static func hash01(ix: int, iz: int, salt: int) -> float:
	var h: int = (ix * 73856093) ^ (iz * 19349663) ^ (salt * 83492791)
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0


## One billboard layer of a clutter kind at `spots` (null if there are none).
static func _layer(parent: Node3D, kind: Array, spots: PackedVector3Array, shader: Shader) -> Node3D:
	if spots.is_empty():
		return null
	var tex: Texture2D = load(String(kind[0]))
	var quad := QuadMesh.new()
	quad.size = tex.get_size() * V.PIXEL_SIZE * float(kind[2])
	quad.center_offset = Vector3(0.0, quad.size.y * 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tex", tex)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
		var flip: float = 1.0 if (i & 1) == 0 else -1.0  # half of them mirrored, for variety
		mm.set_instance_custom_data(i, Color(flip, 0.0, 0.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # a map-wide layer would redraw every quad into the shadow map, and a camera-facing quad's shadow turns with the camera
	parent.add_child(mi)
	return mi
