## TrailArt: derive view geometry and map marks from the same seeded feature rows.
## One static marker mesh per stage. No physics, screen texture or random draws.
extends RefCounted

## Art direction and presentation dimensions.
const D := preload("res://scripts/data/trail_data.gd")


## Each entry stores an origin, unit forward vector, length, painted half-width and feature kind.
## The line ends at the kicker. A gap marks only its take-off, never the pit or an invented landing.
static func routes(g: Ground) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for f: Dictionary in g.features:
		var kind: String = f["kind"]
		if not D.SCALE.has(kind):
			continue
		var start: Vector2 = f["top"]
		var dir: Vector2 = f["dir"]
		if kind == "whirlpool":
			# Same azimuths as Features._whirlpool's clear lanes. No stripe across the boss arena.
			for j in int(f["lanes"]):
				var axis := dir.rotated(TAU * j / float(f["lanes"]))
				var inner: float = float(f["floor"]) + float(f["ridge_in"])
				result.append({"start": start + axis * inner, "dir": axis, "length": float(f["radius"]) - inner,
						"width": D.EXIT_WIDTH, "kind": kind})
			continue
		var width: float = float(f["width"]) * 0.5 - float(f["edge"])
		if kind == "halfpipe":
			width = float(f["floor"])
		var distance: float = float(f.get("length", 0.0)) + float(f.get("kick_gap", 0.0)) + float(f.get("kick_len", 0.0))
		result.append({"start": start, "dir": dir, "length": distance,
				"width": clampf(width * 0.82, D.WIDTH_LIMIT.x, D.WIDTH_LIMIT.y), "kind": kind})
	return result


## Reserve the painted strip and both marker feet for visibility. Applies solely to
## cosmetic scatter and lip sprites, never to the sim's points of interest.
static func occupied(p: Vector2, runs: Array[Dictionary]) -> bool:
	for run: Dictionary in runs:
		var delta: Vector2 = p - run.start
		var dir: Vector2 = run.dir
		var across: float = absf(dir.cross(delta))
		var w: float = run.width
		if across > w + 3.6:
			continue
		var v: float = dir.dot(delta)
		var length: float = run.length
		if v < -minf(D.APPROACH, length * 0.5) - 1.0 or v > length + 1.0:
			continue
		if across < w + 0.75 or absf(v) < 1.6 or (run.kind in ["line", "whirlpool"] and absf(length - 2.0 - v) < 1.6):
			return true
	return false


## Fill the existing terrain grid only within the bounds of each run. UV = lateral and
## longitudinal metres. UV2 = half-width and coverage. Extra border samples prevent UV seams.
static func paint(arrays: Array, runs: Array[Dictionary], n: int, lo: float, q: float) -> void:
	var uv := PackedVector2Array()
	var blend := PackedVector2Array()
	uv.resize((n + 1) * (n + 1))
	blend.resize(uv.size())
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for run: Dictionary in runs:
		var a: Vector2 = run.start
		var dir: Vector2 = run.dir
		var b: Vector2 = a + dir * float(run.length)
		var w: float = run.width
		var approach: float = minf(D.APPROACH, float(run.length) * 0.5)
		var pad: float = w + D.BLEND + q * 2.0 + approach
		var low := Vector2i(((a.min(b) - Vector2.ONE * (pad + lo)) / q).floor()).max(Vector2i.ZERO)
		var high := Vector2i(((a.max(b) + Vector2.ONE * (pad - lo)) / q).ceil()).min(Vector2i(n, n))
		for z in range(low.y, high.y + 1):
			for x in range(low.x, high.x + 1):
				var delta := Vector2(lo + x * q, lo + z * q) - a
				var u: float = dir.cross(delta)
				var v: float = dir.dot(delta)
				# Bake contact shading into the terrain even on Low, where shadows are off.
				var size: float = D.SCALE[run.kind]
				var nearest: float = absf(v)
				if run.kind in ["line", "whirlpool"]:
					nearest = minf(nearest, absf(v - float(run.length) + 2.0))
				var distance: float = Vector2(absf(u) - w - 1.65 * size, nearest).length()
				if distance < 3.0 * size:
					var pixel: int = z * (n + 1) + x
					colors[pixel] = colors[pixel].darkened(0.46 * (1.0 - smoothstep(0.0, 3.0 * size, distance)))
				var margin: float = maxf(absf(u) - w, maxf(-v - approach, v - float(run.length)))
				if margin > D.BLEND + q * 1.5:
					continue
				var k: int = z * (n + 1) + x
				var amount: float = 1.0 - smoothstep(0.0, D.BLEND, margin)
				if amount >= blend[k].y:
					uv[k] = Vector2(u, v)
					blend[k] = Vector2(w, amount)
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = blend


## Stamp paired landmarks outside the riding strip. The Maelstrom has an additional pair at each exit.
static func build(parent: Node3D, g: Ground, runs: Array[Dictionary], style: Array) -> void:
	if runs.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for run: Dictionary in runs:
		var dir: Vector2 = run.dir
		var right := Vector2(-dir.y, dir.x)
		var size: float = D.SCALE[run.kind]
		var positions: Array[float] = [0.0]
		if run.kind == "whirlpool" or run.kind == "line":
			positions.append(float(run.length) - 2.0)
		for along: float in positions:
			for side: float in [-1.0, 1.0]:
				var p: Vector2 = run.start + along * dir + side * right * (float(run.width) + size * 1.65)
				var at := Vector3(p.x, g.height(p.x, p.y), p.y)
				var basis := Basis(Vector3(right.x, 0, right.y) * side, Vector3.UP, Vector3(dir.x, 0, dir.y))
				_marker(st, Transform3D(basis.scaled(Vector3.ONE * size), at), style)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.name = "TrailMarkers"
	node.mesh = st.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


## A tapered four-sided section between two heights. Offsets allow split pennants and curved ribs.
static func _piece(st: SurfaceTool, tr: Transform3D, col: Color, bottom: float, top: float,
		base: float, upper: float, depth: float, x0: float = 0.0, x1: float = 0.0) -> void:
	var corners := PackedVector3Array()
	for y: int in 2:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				corners.append(tr * Vector3(x0 + x * base if y == 0 else x1 + x * upper,
						bottom if y == 0 else top, z * depth))
	var faces: Array = [[0, 2, 6, 4], [3, 1, 5, 7], [1, 0, 4, 5], [2, 3, 7, 6], [4, 6, 7, 5], [1, 3, 2, 0]]
	for i in faces.size():
		st.set_color(col.darkened([0.0, 0.08, 0.22, 0.33, 0.0, 0.42][i]))
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(corners[faces[i][k]])


## Short, recognisable silhouettes. Each pair frames the view and leaves the middle open.
static func _marker(st: SurfaceTool, tr: Transform3D, style: Array) -> void:
	var body: Color = style[1]
	var trim: Color = style[2]
	var light: Color = style[3]
	_piece(st, tr, body, -1.4, 0.42, 0.78, 0.53, 0.51)
	_piece(st, tr, body.darkened(0.28), 0.04, 0.17, 0.72, 0.69, 0.63)
	_piece(st, tr, trim, 0.42, 0.58, 0.57, 0.57, 0.55)
	match int(style[0]):
		0: # Hooded grave lights with a cross finial.
			_piece(st, tr, body, 0.58, 2.7, 0.46, 0.3, 0.32)
			_piece(st, tr, trim.darkened(0.32), 0.77, 2.45, 0.12, 0.07, 0.33)
			for side: float in [-1.0, 1.0]:
				_piece(st, tr, body, 2.87, 3.7, 0.043, 0.043, 0.26, side * 0.23, side * 0.23)
			_piece(st, tr, trim, 2.7, 2.9, 0.37, 0.48, 0.43)
			_piece(st, tr, light, 2.9, 3.66, 0.24, 0.24, 0.24)
			_piece(st, tr, body, 3.66, 4.1, 0.56, 0.1, 0.42)
			_piece(st, tr, trim, 4.1, 5.0, 0.08, 0.08, 0.08)
			_piece(st, tr, trim, 4.49, 4.65, 0.36, 0.36, 0.1)
		1, 4: # Processional standards or broken spars with torn canvas.
			var fleet: bool = style[0] == 4
			var reach: float = 2.55 if fleet else 1.42
			_piece(st, tr, body, 0.58, 6.45, 0.21, 0.09, 0.15)
			_piece(st, tr, body, 5.33, 5.53, reach * 0.65, reach * 0.65, 0.13, reach * 0.5, reach * 0.5)
			_piece(st, tr, light, 5.88, 6.85, 0.21, 0.02, 0.12)
			for y: float in [0.93, 1.17, 4.91, 5.55]:
				_piece(st, tr, light.darkened(0.4), y, y + 0.1, 0.22, 0.22, 0.19)
			var cloth: Color = Color("b89d78") if fleet else trim
			_piece(st, tr, cloth, 3.05, 5.33, reach * 0.42, reach * 0.42, 0.05, reach * 0.57, reach * 0.57)
			_piece(st, tr, light.darkened(0.21), 5.04, 5.15, reach * 0.42, reach * 0.42, 0.059, reach * 0.57, reach * 0.57)
			_piece(st, tr, cloth.darkened(0.27), 3.06, 5.31, reach * 0.045, reach * 0.045, 0.058, reach * 0.21, reach * 0.21)
			for k in 3:
				var x: float = reach * (0.29 + k * 0.28)
				_piece(st, tr, cloth, 1.65 + (k % 2) * (1.1 if fleet else 0.54), 3.05, 0.02, reach * 0.14, 0.05, x + (0.48 if fleet else 0.0), x)
			_piece(st, tr, trim if fleet else light, 3.48, 4.9, 0.09, 0.09, 0.06, reach * 0.57, reach * 0.57)
			_piece(st, tr, trim if fleet else light, 4.24, 4.4, reach * 0.27, reach * 0.27, 0.065, reach * 0.57, reach * 0.57)
		2: # Gilded stone and an open diamond.
			_piece(st, tr, body, 0.58, 3.6, 0.47, 0.22, 0.38)
			_piece(st, tr, trim, 0.7, 3.64, 0.07, 0.07, 0.39)
			_piece(st, tr, light, 3.6, 3.94, 0.23, 0.47, 0.45)
			_piece(st, tr, trim, 3.26, 3.6, 0.34, 0.47, 0.46)
			for side: float in [-1.0, 1.0]:
				_piece(st, tr, trim, 3.94, 5.12, 0.1, 0.12, 0.13, 0.0, side * 0.73)
				_piece(st, tr, trim, 5.12, 6.36, 0.12, 0.1, 0.13, side * 0.73, 0.0)
			_piece(st, tr, light, 4.7, 5.56, 0.16, 0.06, 0.14)
		3: # Dockside lanterns with copper caps.
			_piece(st, tr, body, 0.58, 3.0, 0.27, 0.19, 0.23)
			for y: float in [0.93, 1.15, 2.52]:
				_piece(st, tr, trim.lightened(0.21), y, y + 0.12, 0.29, 0.29, 0.26)
			for side: float in [-1.0, 1.0]:
				_piece(st, tr, body, 3.0, 4.08, 0.046, 0.055, 0.42, 0.32 * side, 0.44 * side)
			_piece(st, tr, trim, 2.8, 3.0, 0.34, 0.57, 0.51)
			_piece(st, tr, light, 3.0, 4.08, 0.32, 0.44, 0.39)
			_piece(st, tr, body, 3.36, 3.44, 0.4, 0.4, 0.41)
			_piece(st, tr, trim, 4.08, 4.73, 0.68, 0.06, 0.55)
		5: # Curved ribs capped by a luminous shard.
			_piece(st, tr, body, 0.58, 2.6, 0.53, 0.37, 0.42, 0.0, 0.74)
			_piece(st, tr, trim, 2.6, 4.2, 0.37, 0.25, 0.31, 0.74, 0.45)
			_piece(st, tr, light, 2.52, 2.66, 0.39, 0.39, 0.43, 0.72, 0.72)
			_piece(st, tr, light, 4.2, 5.8, 0.25, 0.012, 0.23, 0.45, -0.6)
			_piece(st, tr, light, 1.24, 2.5, 0.24, 0.025, 0.21, 0.0, -0.61)
