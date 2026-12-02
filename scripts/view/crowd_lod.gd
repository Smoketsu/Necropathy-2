## CrowdLod: builds the far level of detail of a baked crowd model (GDD §15.0 "Crowd level of
## detail") by vertex clustering. Every vertex falls in a cube of the grid (ModelData.LOD_CELL m,
## from its rest position); a triangle with two corners in the same cube is dropped, and a
## triangle whose three cubes repeat another's is dropped too (it would z-fight). Each kept
## vertex keeps its own UV, normal and tangent, so texture seams stay sharp; its position becomes
## the centroid of its cube's vertices in the pose being baked, so the simplified surface closes
## up. Godot 4.3's own simplifiers keep every open edge of these meshes (Tripo's meshes are made
## of many open patches), so they barely reduce them; clustering ignores topology. Pure functions
## on arrays, no state. Used by WorldModels at bake time only.
class_name CrowdLod
extends RefCounted


## Cube index of every vertex for rest positions `verts` and cube size `cell` (m): ids 0..n-1,
## in order of first appearance (no dictionary order reaches the output).
static func clusters(verts: PackedVector3Array, cell: float) -> PackedInt32Array:
	var ids: Dictionary = {}
	var out := PackedInt32Array()
	out.resize(verts.size())
	for v in verts.size():
		var key := Vector3i((verts[v] / cell).floor())
		if not ids.has(key):
			ids[key] = ids.size()
		out[v] = ids[key]
	return out


## The triangles of index list `idx` that survive clustering by `cluster` (see the header).
static func far_triangles(idx: PackedInt32Array, cluster: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var seen: Dictionary = {}
	for t in idx.size() / 3:
		var a: int = cluster[idx[t * 3]]
		var b: int = cluster[idx[t * 3 + 1]]
		var c: int = cluster[idx[t * 3 + 2]]
		if a == b or b == c or a == c:
			continue
		var lo: int = mini(a, mini(b, c))
		var hi: int = maxi(a, maxi(b, c))
		var key := Vector3i(lo, a + b + c - lo - hi, hi)
		if seen.has(key):
			continue
		seen[key] = true
		out.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
	return out


## Old vertex index -> new for the vertices `tris` uses (-1 = unused), and the new count as the
## last element. New indices follow first use in `tris`.
static func remap(tris: PackedInt32Array, vertex_count: int) -> PackedInt32Array:
	var map := PackedInt32Array()
	map.resize(vertex_count + 1)
	map.fill(-1)
	var n: int = 0
	for i in tris:
		if map[i] < 0:
			map[i] = n
			n += 1
	map[vertex_count] = n
	return map


## Mesh arrays (a posed copy of the source) cut down to the far triangles: positions moved to
## their cube's centroid in this pose, every per-vertex array compacted through `map`.
static func far_arrays(arrays: Array, tris: PackedInt32Array, cluster: PackedInt32Array, map: PackedInt32Array) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var count: int = verts.size()
	var n: int = map[count]
	var groups: int = 0
	for c in cluster:
		groups = maxi(groups, c + 1)
	var sum := PackedVector3Array()
	sum.resize(groups)
	var members := PackedInt32Array()
	members.resize(groups)
	for v in count:
		sum[cluster[v]] += verts[v]
		members[cluster[v]] += 1
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		var src = arrays[k]
		if src == null or k == Mesh.ARRAY_INDEX:
			continue
		var per: int = src.size() / count  # components per vertex (3 for a Vector3 array of positions, 4 floats per tangent, ...)
		var dst = src.duplicate()
		dst.resize(n * per)
		for v in count:
			var to: int = map[v]
			if to < 0:
				continue
			for j in per:
				dst[to * per + j] = src[v * per + j]
		out[k] = dst
	var fv: PackedVector3Array = out[Mesh.ARRAY_VERTEX]
	for v in count:
		if map[v] >= 0:
			fv[map[v]] = sum[cluster[v]] / float(members[cluster[v]])
	out[Mesh.ARRAY_VERTEX] = fv
	var fi := PackedInt32Array()
	fi.resize(tris.size())
	for i in tris.size():
		fi[i] = map[tris[i]]
	out[Mesh.ARRAY_INDEX] = fi
	return out
