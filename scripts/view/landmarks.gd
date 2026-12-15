## Groups stage-specific scenery around a few recognizable silhouettes.
## Built once per stage from ground samples and a separate deterministic sequence.
## No collisions, gameplay RNG, camera-dependent placement or reads from the frame buffer.
extends RefCounted

const D := preload("res://scripts/data/landmark_data.gd")
const Trail := preload("res://scripts/data/trail_data.gd")
## Single gallery, one mesh node per named prop. Its display translations are ignored.
const GALLERY := preload("res://assets/models/landmarks/stages.glb")
## Opaque colour material that clears the view between the camera and the player.
const SURFACE := preload("res://shaders/landmark.gdshader")
## Entries have mesh slot, footprint centre, scaled radius in m and world transform.
var sites: Array[Dictionary] = []
## Index for the much denser billboard pass. Each touched cell lists circular footprints.
var cells: Dictionary = {}
## Only three material parameters change each frame, independent of the number of props.
var materials: Array[ShaderMaterial] = []
## Stage's mesh names and dimensions from LandmarkData.
var kit: Array = []


## Group smaller objects around the large landmarks. Additional pairs occupy open areas.
func plan(sim: Sim, trails: Array[Dictionary]) -> void:
	sites.clear()
	cells.clear()
	kit = D.KITS.get(sim.stage.id, [])
	if kit.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([sim.run_seed, sim.act, sim.depth, "scenery"])
	var g: Ground = sim.ground
	var primary: Array[Dictionary] = []
	for i in int(kit[2]):
		for attempt in D.TRIES:
			var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(g.rim_start * 0.33, g.rim_start * 0.89)
			var yaw: float = atan2(-p.x, -p.y) + rng.randf_range(-0.46, 0.46)
			if sim.stage.id == "maelstrom" and p.length() < 158.0 and attempt < D.TRIES / 2:
				continue
			if _place(sim, trails, 0, p, yaw, rng.randf_range(0.89, 1.1)):
				primary.append(sites.back())
				break
	for site: Dictionary in primary:
		var frame: Transform3D = site.frame
		var angle: float = frame.basis.get_euler().y
		for side: int in [-1, 1]:
			var count: int = 4 if sim.stage.id in ["graveyard", "maelstrom"] else 2
			for j in count:
				var slot: int = 1 + ((j + int(side > 0)) % 2)
				if sim.stage.id in ["fleet", "cove", "crimson_march"] and j == 1 and side < 0:
					continue
				var local := Vector3(side * (float(site.radius) + 1.6), 0, 3.6 + j * 4.6)
				if sim.stage.id == "graveyard":
					local = Vector3(side * (2.3 + (j % 2) * 2.6), 0, 6.4 + floorf(j / 2.0) * 3.1)
				elif sim.stage.id == "maelstrom":
					local = Vector3(side * (4.7 - 0.35 * j), 0, -5.5 - 3.65 * j)
					slot = 1
				var at: Vector3 = frame * local
				var turn: float = PI if side > 0 and sim.stage.id == "maelstrom" else 0.0
				_place(sim, trails, slot, Vector2(at.x, at.z), angle + turn + rng.randf_range(-0.18, 0.18), rng.randf_range(0.86, 1.09))
	for i in int(kit[3]):
		for attempt in 36:
			var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * g.rim_start
			var angle: float = rng.randf() * TAU
			var slot: int = 1 + i % 2
			if _place(sim, trails, slot, p, angle, rng.randf_range(0.77, 1.05)):
				var other: int = 3 - slot
				var shift: float = kit[1][slot] + kit[1][other] + 1.18
				_place(sim, trails, other, p + Vector2.from_angle(-angle) * shift, angle + 0.23, 0.9)
				break


## Expand route clearance by the prop's full radius. Protect jumps beyond the painted strip.
static func clear(sim: Sim, trails: Array[Dictionary], p: Vector2, r: float) -> bool:
	var g: Ground = sim.ground
	if p.length() + r + D.CLEAR >= g.rim_start:
		return false
	for a: Vector3 in g.arenas:
		if p.distance_to(Vector2(a.x, a.y)) < a.z + r + D.CLEAR:
			return false
	for run: Dictionary in trails:
		var d: Vector2 = p - run.start
		var s: float = d.dot(run.dir)
		if absf(d.cross(run.dir)) < run.width + r + D.CLEAR and s > -Trail.APPROACH - r - D.CLEAR and s < run.length + r + D.LANDING:
			return false
	for f: Dictionary in g.features:
		if f.kind != "whirlpool" and p.distance_to(Geometry2D.get_closest_point_to_segment(p, f.a, f.b)) < f.r + r:
			return false
		if f.kind == "whirlpool" and p.length() < f.radius + r:
			return false
	for obj: MapObject in sim.objects:
		if p.distance_to(Vector2(obj.pos.x, obj.pos.z)) < D.CLEAR + r:
			return false
	for jar: Vector3 in sim.jars.pos:
		if p.distance_to(Vector2(jar.x, jar.z)) < r + 1.5:
			return false
	return true


## Keep the foundation on a single patch of land. Sample its perimeter to reject cliffs.
func _place(sim: Sim, trails: Array[Dictionary], slot: int, p: Vector2, angle: float, scale: float) -> bool:
	var g: Ground = sim.ground
	var r: float = kit[1][slot] * scale
	for s: Dictionary in sites:
		var gap: float = D.BETWEEN if slot == 0 else float(s.radius) + r + 0.3
		if p.distance_squared_to(s.p) < gap * gap:
			return false
	if not clear(sim, trails, p, r):
		return false
	if g.gradient(p.x, p.y).length() > (D.GRADE.x if slot == 0 else D.GRADE.y):
		return false
	var h: float = g.height(p.x, p.y)
	var low: float = h
	var high: float = h
	for i in 8:
		var q: Vector2 = p + Vector2.from_angle(i * TAU / 8.0) * r
		var v: float = g.height(q.x, q.y)
		low = minf(low, v)
		high = maxf(high, v)
	if high - low > (D.SILL * 1.55 if slot == 0 else minf(0.8, r * 0.54)):
		return false
	var y: float = minf(h, low + (0.54 if slot == 0 else 0.12) * scale)
	var frame := Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * scale), Vector3(p.x, y, p.y))
	sites.append({"p": p, "frame": frame, "radius": r, "slot": slot})
	var margin: float = r + (6.0 if slot == 0 else 1.0)
	var lo := Vector2i(((p - Vector2.ONE * margin) / D.CELL).floor())
	var hi := Vector2i(((p + Vector2.ONE * margin) / D.CELL).floor())
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var key := Vector2i(x, z)
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Vector3(p.x, p.y, margin * margin))
	return true


## Suppress ordinary clutter where a site already provides detail.
func occupied(p: Vector2) -> bool:
	var key := Vector2i((p / D.CELL).floor())
	if cells.has(key):
		for disk: Vector3 in cells[key]:
			if p.distance_squared_to(Vector2(disk.x, disk.y)) < disk.z:
				return true
	return false


## Soft contact shade on the existing terrain vertices. Preserve hollow depth in alpha.
func shade(colors: PackedColorArray, n: int, lo: float, step: float) -> void:
	for site: Dictionary in sites:
		var p: Vector2 = site.p
		var r: float = site.radius * 1.16 + step * 0.84
		var a := Vector2i(((p - Vector2.ONE * (lo + r)) / step).floor()).max(Vector2i.ZERO)
		var b := Vector2i(((p - Vector2.ONE * (lo - r)) / step).ceil()).min(Vector2i(n, n))
		for zi in range(a.y, b.y + 1):
			for xi in range(a.x, b.x + 1):
				var dist: float = p.distance_to(Vector2(lo + step * xi, lo + step * zi))
				var i: int = zi * (n + 1) + xi
				colors[i] = colors[i].darkened(0.52 * (1.0 - smoothstep(0.23 * r, r, dist)))


## Batch by mesh, never per grave or barrel. The gallery itself is never put in the scene.
func build(parent: Node3D) -> void:
	materials.clear()
	if sites.is_empty():
		return
	var library: Node = GALLERY.instantiate()
	for slot in 3:
		var frames: Array[Transform3D] = []
		for site: Dictionary in sites:
			if site.slot == slot:
				frames.append(site.frame)
		if frames.is_empty():
			continue
		var source := library.find_child(kit[0][slot], true, false) as MeshInstance3D
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = source.mesh
		batch.instance_count = frames.size()
		for i in frames.size():
			batch.set_instance_transform(i, frames[i])
		var mat := ShaderMaterial.new()
		mat.shader = SURFACE
		mat.set_shader_parameter("radius", kit[1][slot])
		materials.append(mat)
		var node := MultiMeshInstance3D.new()
		node.name = kit[0][slot]
		node.multimesh = batch
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	library.free()


## The shader fades each instance against the segment from the active camera to the rider.
func follow(p: Vector3) -> void:
	for mat: ShaderMaterial in materials:
		mat.set_shader_parameter("player_xz", Vector2(p.x, p.z))
