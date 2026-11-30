## Clutter: decoration only. Scatters upright billboards (grass tufts, bones,
## gravestones, a few dead trees) over the whole world so the ground has detail
## that streams past at speed. Each CLUTTER_CELL square holds at most one item,
## chosen by a pure hash of the cell's integer coordinates, so the layout is the
## same every run and needs no saved data. One MultiMesh per sprite, built once at
## startup. No collision; the simulation never reads it.
class_name Clutter
extends RefCounted

const V := preload("res://scripts/data/view_data.gd")


## Builds the clutter layers as children of parent, standing on ground.
static func build(parent: Node3D, ground: Ground, shader: Shader) -> void:
	var kinds: int = V.CLUTTER_KINDS.size()
	var spots: Array[PackedVector3Array] = []
	for k in kinds:
		spots.append(PackedVector3Array())
	var cells: int = int(floor((WorldData.HALF_SIZE - WorldData.EDGE_MARGIN) * 2.0 / V.CLUTTER_CELL))
	var origin: float = -float(cells) * V.CLUTTER_CELL * 0.5
	for iz in cells:
		for ix in cells:
			var roll: float = hash01(ix, iz, 0)
			var k: int = 0
			var acc: float = 0.0
			while k < kinds:
				acc += float(V.CLUTTER_KINDS[k][1])
				if roll < acc:
					break
				k += 1
			if k >= kinds:
				continue
			var x: float = origin + (float(ix) + hash01(ix, iz, 1)) * V.CLUTTER_CELL
			var z: float = origin + (float(iz) + hash01(ix, iz, 2)) * V.CLUTTER_CELL
			if Vector2(x, z).distance_to(WorldData.START) < V.CLUTTER_CLEAR_START:
				continue
			spots[k].append(Vector3(x, ground.height(x, z) - 0.03, z))  # sunk a hair so it sits in the grass
	for k in kinds:
		_layer(parent, V.CLUTTER_KINDS[k], spots[k], shader)


## A stable 0..1 value for integer cell (ix, iz) and a salt (a different salt gives an unrelated value).
static func hash01(ix: int, iz: int, salt: int) -> float:
	var h: int = (ix * 73856093) ^ (iz * 19349663) ^ (salt * 83492791)
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777216.0


static func _layer(parent: Node3D, kind: Array, spots: PackedVector3Array, shader: Shader) -> void:
	if spots.is_empty():
		return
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
	parent.add_child(mi)
