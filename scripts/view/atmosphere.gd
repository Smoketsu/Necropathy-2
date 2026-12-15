## Atmosphere: each stage's air and light (GDD §15.0 "Atmosphere and a finished world"; owner
## Dec 4, 2026: "I want the map to look more finished?", "Some fog and effects would be nice as
## well"). It owns the WorldEnvironment (depth fog in the stage's fog colour, a sky shader, ambient
## light), the directional moon / sun, the ambient motes around the camera (one mesh, placed on the
## GPU), the mist sheets in the terrain's hollows (built with the terrain) and the stage arrival
## (a fade through the fog colour and a title card). Main hands it the stage and the Atmosphere
## setting; Low keeps the fog, sky and light and drops the motes, the mist and the shadows (the
## Web build has no shadow map even on Full: AtmosphereData.SHADOWS_WEB).
## View only: it never reads or writes the Sim's state beyond the stage row Main passes in, and its
## randomness (mote and mist phases) comes from its own RNG with a fixed seed. Numbers in AtmosphereData.
class_name Atmosphere
extends Node3D

## Stage-specific light and shade tints.
const L := preload("res://scripts/data/stage_light_data.gd")
const A := preload("res://scripts/data/atmosphere_data.gd")
const U := preload("res://scripts/data/ui_data.gd")
const MV := preload("res://scripts/data/movement_data.gd")

## The environment (fog, sky, ambient).
var env: Environment
## The sky's shader material.
var sky_mat: ShaderMaterial
## The moon / sun.
var sun: DirectionalLight3D
## The ambient motes (null until a Full stage needs them).
var motes: MeshInstance3D = null
## The motes' material.
var mote_mat: ShaderMaterial
## Active projection colours from the stage lighting table.
var look: Array = []
## The row in use.
var row: Dictionary = {}
## True: Full (motes, mist, shadows); false: Low (fog, sky and light only).
var full: bool = true
## The arrival overlay's layer, its fade rect and its title.
var arrival_layer: CanvasLayer
## See arrival_layer.
var arrival_rect: ColorRect
## See arrival_layer.
var arrival_label: Label
## Browser title time starts with the first drawn stage update, after synchronous loading.
## Use a monotonic clock so a slow WebGL frame cannot prolong the transition.
var arrival_started_ms: int = -1
## View time since the current stage's arrival began, s (large = done).
var arrival_age: float = 1e6
## The camera's position last frame, m (its velocity streaks the motes).
var last_cam: Vector3 = Vector3.ZERO
## The camera's smoothed velocity, m/s.
var cam_vel: Vector3 = Vector3.ZERO
## The mist sheets of the current terrain (made by build_mist; freed with the terrain).
var mist: MeshInstance3D = null
## View time since the stage's atmosphere was applied, s (drives the lightning's rhythm; never read by the Sim).
var view_t: float = 0.0


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32  # nothing reflects the sky; keep its cubemap tiny
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0  # the sky's horizon is the fog colour already
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	RenderingServer.directional_shadow_atlas_set_size(A.SHADOW_MAP_SIZE, true)
	sun = DirectionalLight3D.new()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = A.SHADOW_DISTANCE
	add_child(sun)
	mote_mat = ShaderMaterial.new()
	mote_mat.shader = load("res://shaders/motes.gdshader")
	arrival_layer = CanvasLayer.new()
	arrival_layer.layer = 5  # over the HUD (its layer is 1)
	add_child(arrival_layer)
	arrival_rect = ColorRect.new()
	arrival_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrival_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrival_layer.add_child(arrival_rect)
	arrival_label = Label.new()
	arrival_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrival_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrival_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrival_label.add_theme_font_override("font", load(U.FONT))
	arrival_label.add_theme_font_size_override("font_size", U.SIZE_HERO)
	arrival_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	arrival_label.add_theme_constant_override("outline_size", A.ARRIVAL_OUTLINE)
	arrival_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrival_layer.add_child(arrival_label)
	arrival_layer.visible = false


## Applies stage `stage_row`'s atmosphere at the Atmosphere setting `is_full` (`no_fog`: the
## screenshot tool's whole-map view). Cheap: call it on every new stage and settings change.
func apply(stage_row: Dictionary, is_full: bool, no_fog: bool) -> void:
	row = A.ROWS.get(stage_row["id"], A.ROWS["graveyard"])
	full = is_full
	look = L.LOOK.get(stage_row["id"], L.LOOK["graveyard"])
	var fog: Color = row["fog_color"]
	env.fog_enabled = not no_fog
	env.fog_light_color = fog
	env.fog_density = row["fog_max"]
	env.fog_depth_begin = row["fog_begin"]
	env.fog_depth_end = row["fog_end"]
	env.fog_depth_curve = row["fog_curve"]
	env.ambient_light_color = row["ambient_color"]
	env.ambient_light_energy = row["ambient_energy"]
	sky_mat.set_shader_parameter("horizon_color", fog)
	sky_mat.set_shader_parameter("mid_color", row["sky_mid"])
	sky_mat.set_shader_parameter("zenith_color", row["sky_zenith"])
	sky_mat.set_shader_parameter("body_color", row["body_color"])
	sky_mat.set_shader_parameter("glow_color", row["body_glow"])
	sky_mat.set_shader_parameter("body_dir", _dir(row["body_dir"]))
	sky_mat.set_shader_parameter("body_size", row["body_size"])
	sky_mat.set_shader_parameter("stars", row["stars"])
	sky_mat.set_shader_parameter("cloud_color", row["cloud_color"])
	sky_mat.set_shader_parameter("cloud_height", row["cloud_height"])
	sky_mat.set_shader_parameter("shafts", row["shafts"])
	sky_mat.set_shader_parameter("vortex", row.get("vortex", 0.0))
	sky_mat.set_shader_parameter("flash", 0.0)
	sun.light_color = row["light_color"]
	sun.light_energy = row["light_energy"]
	var d: Vector3 = _dir(row["light_dir"])
	sun.look_at_from_position(Vector3.ZERO, -d, Vector3.UP)  # the light shines from the disc's side
	sun.shadow_enabled = full and (A.SHADOWS_WEB if OS.has_feature("web") else A.SHADOWS)
	_build_motes()
	if mist != null:
		mist.visible = full


## Unit direction for (yaw from -z toward +x, elevation), degrees.
static func _dir(yaw_elev: Vector2) -> Vector3:
	var yw: float = deg_to_rad(yaw_elev.x)
	var el: float = deg_to_rad(yaw_elev.y)
	return Vector3(sin(yw) * cos(el), sin(el), -cos(yw) * cos(el))


## Sets the terrain material's atmosphere uniforms from the current row (call after apply()).
func terrain_params(mat: ShaderMaterial, rim_start: float) -> void:
	mat.set_shader_parameter("light_tint", look[0])
	mat.set_shader_parameter("shade_tint", look[1])
	mat.set_shader_parameter("shade_amount", look[3] if full else 0.0)
	mat.set_shader_parameter("wall_color", row["wall_color"])
	mat.set_shader_parameter("face_tint", Vector3(row["face_tint"].r, row["face_tint"].g, row["face_tint"].b))
	mat.set_shader_parameter("rim_color", row["rim_color"])
	mat.set_shader_parameter("rim_start", rim_start)
	mat.set_shader_parameter("tint_color", row["tint_color"])
	mat.set_shader_parameter("tint_amount", row["tint_amount"])
	mat.set_shader_parameter("noise_amount", row["noise_amount"])
	mat.set_shader_parameter("checker_dark", row["checker_dark"])
	mat.set_shader_parameter("checker_patch", row["checker_patch"])
	mat.set_shader_parameter("noise_scale", A.NOISE_SCALE)
	mat.set_shader_parameter("noise_steps", A.NOISE_STEPS)
	mat.set_shader_parameter("hollow_dark", row["hollow_dark"])
	mat.set_shader_parameter("mist_color", row["mist_color"] if full else Color(0.0, 0.0, 0.0, 0.0))
	mat.set_shader_parameter("mist_glow", A.MIST_GLOW)
	mat.set_shader_parameter("glitter", row.get("glitter", 0.0))
	mat.set_shader_parameter("wall_ny_start", 1.0 / sqrt(1.0 + A.WALL_TONE_GRADE * A.WALL_TONE_GRADE))
	mat.set_shader_parameter("wall_ny_full", 1.0 / sqrt(1.0 + MV.WALL_GRADE_HI * MV.WALL_GRADE_HI))


## Hollow depth of every vertex of the terrain grid (`hs`: heights of an (n+1)² grid), 0..1: how far
## a vertex sits below the average of the heights HOLLOW_REACH quads away in four directions.
static func hollows(hs: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(hs.size())
	var k: int = A.HOLLOW_REACH
	var w: int = n + 1
	for zi in range(k, n + 1 - k):
		for xi in range(k, n + 1 - k):
			var i: int = zi * w + xi
			var avg: float = (hs[i - k] + hs[i + k] + hs[i - k * w] + hs[i + k * w]) * 0.25
			out[i] = clampf((avg - hs[i]) / A.HOLLOW_FULL, 0.0, 1.0)
	return out


## Builds the mist sheets over the deepest hollows of the terrain grid (`hs` heights, `hol` hollow
## depths of an (n+1)² grid starting at `lo` with quads of `q` m) under `parent`; only inside
## `inner` m of the centre (the rim's foot is a hollow too, but not a place mist pools). A
## fixed-seed RNG of its own gives each sheet its phase and turn (view only).
func build_mist(parent: Node3D, hs: PackedFloat32Array, hol: PackedFloat32Array, n: int, lo: float, q: float, inner: float) -> void:
	var step: int = maxi(1, int(round(A.MIST_SPACING / q)))
	var w: int = n + 1
	var spots: Array[Vector2] = []  # (hollow depth, grid index), deepest first after the sort
	for zi in range(0, n + 1, step):
		for xi in range(0, n + 1, step):
			var i: int = zi * w + xi
			if hol[i] >= A.MIST_MIN_HOLLOW and Vector2(lo + q * float(xi), lo + q * float(zi)).length() < inner:
				spots.append(Vector2(hol[i], float(i)))
	spots.sort_custom(func(p: Vector2, r: Vector2) -> bool: return p.x > r.x or (p.x == r.x and p.y < r.y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var count: int = 0
	var rad: float = A.MIST_RADIUS
	for sp: Vector2 in spots:
		var i: int = int(sp.y)
		var c := Vector3(lo + q * float(i % w), hs[i], lo + q * float(i / w))
		for h: float in A.MIST_LAYERS:
			if count >= A.MIST_CAP:
				break
			var b: int = verts.size()
			var ph: float = rng.randf()
			var ang: float = rng.randf() * TAU  # each sheet turned, so the stack does not repeat
			var ax := Vector3(cos(ang), 0.0, sin(ang)) * rad
			var az := Vector3(-sin(ang), 0.0, cos(ang)) * rad
			var y := Vector3(0.0, h, 0.0)
			verts.append_array([c + y - ax - az, c + y + ax - az, c + y + ax + az, c + y - ax + az])
			uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
			for _j in 4:
				cols.append(Color(ph, 0.0, 0.0, 1.0))
			idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
			count += 1
	if count == 0:
		mist = null
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/mist.gdshader")
	var mc: Color = row["mist_color"]
	mc.a = row["mist_sheet"]
	mat.set_shader_parameter("mist_color", mc)
	mist = MeshInstance3D.new()
	mist.mesh = mesh
	mist.material_override = mat
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.visible = full
	parent.add_child(mist)


## (Re)builds the motes for the current row (none on Low).
func _build_motes() -> void:
	if motes != null:
		motes.queue_free()
		motes = null
	if not full:
		return
	var count: int = row["mote_count"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in count:
		var c := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		var b: int = i * 4
		verts.append_array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])  # placed by the shader
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		cols.append_array([c, c, c, c])
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))  # placed on the GPU: never culled
	mote_mat.set_shader_parameter("box", A.MOTE_BOX)
	mote_mat.set_shader_parameter("near_fade", A.MOTE_NEAR_FADE)
	mote_mat.set_shader_parameter("streak_time", A.MOTE_STREAK_TIME)
	mote_mat.set_shader_parameter("streak_max", A.MOTE_STREAK_MAX)
	mote_mat.set_shader_parameter("wind", row["mote_wind"])
	mote_mat.set_shader_parameter("wind_streak", row.get("mote_rain", 0.0))
	mote_mat.set_shader_parameter("wobble", row["mote_wobble"])
	mote_mat.set_shader_parameter("size", row["mote_size"])
	mote_mat.set_shader_parameter("color_a", row["mote_color_a"])
	mote_mat.set_shader_parameter("color_b", row["mote_color_b"])
	motes = MeshInstance3D.new()
	motes.mesh = mesh
	motes.material_override = mote_mat
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)


## The lightning's brightness at view time `t`, 0..1: two rhythms of FLASH_PERIODS s, each a double flash that
## dies away in a fraction of a second (a fixed pattern, no RNG).
static func lightning(t: float) -> float:
	var f: float = 0.0
	for p: float in A.FLASH_PERIODS:
		var k: float = fmod(t + p * 0.37, p)  # seconds since this rhythm's last strike
		f = maxf(f, exp(-k * A.FLASH_DECAY) + 0.7 * exp(-absf(k - A.FLASH_SECOND) * A.FLASH_DECAY * 1.5) * float(k > A.FLASH_SECOND * 0.5))
	return clampf(f, 0.0, 1.0)


## Builds the stage's wall of standing water on the rim (row "water_wall"; none without it) under `parent`: an open
## cylinder WATER_WALL_INSET m outside the rim's foot, from below the floor to WATER_WALL_TOP m above the rim.
func build_water_wall(parent: Node3D, g: Ground) -> void:
	if not row.has("water_wall"):
		return
	var r: float = g.rim_start + A.WATER_WALL_INSET
	var top: float = g.rim_height + A.WATER_WALL_TOP
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = A.WATER_WALL_SEGMENTS
	for i in n + 1:
		var a: float = TAU * float(i) / float(n)
		var c := Vector3(cos(a) * r, 0.0, sin(a) * r)
		verts.append_array([c + Vector3(0.0, top, 0.0), c + Vector3(0.0, -5.0, 0.0)])
		uvs.append_array([Vector2(float(i) / float(n), 0.0), Vector2(float(i) / float(n), 1.0)])
		if i < n:
			var b: int = i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water_wall.gdshader")
	mat.set_shader_parameter("water_color", row["water_wall"])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Starts the arrival of a stage named `title`: a fade from the fog colour and its title card.
func arrive(title: String) -> void:
	arrival_started_ms = -1
	arrival_age = 0.0
	# Never cover the world with a solid panel while WebGL compiles its first shaders.
	arrival_rect.visible = not OS.has_feature("web")
	arrival_label.text = title
	arrival_layer.visible = true
	_arrival_step(0.0)


## Per frame: the camera's velocity for the motes' streaks, and the arrival's fade.
func update(cam: Camera3D, delta: float) -> void:
	var p: Vector3 = cam.global_position
	if delta > 0.0:
		var v: Vector3 = (p - last_cam) / delta
		if v.length() > A.MOTE_TELEPORT_SPEED:
			v = Vector3.ZERO  # a teleport (a new stage) is not motion
		cam_vel = cam_vel.lerp(v, 1.0 - exp(-delta / A.MOTE_VEL_SMOOTH))
	last_cam = p
	mote_mat.set_shader_parameter("cam_vel", cam_vel)
	view_t += delta
	var strength: float = row.get("lightning", 0.0)
	if strength > 0.0:
		var f: float = strength * lightning(view_t)
		sky_mat.set_shader_parameter("flash", f)
		env.ambient_light_energy = float(row["ambient_energy"]) + f * A.FLASH_AMBIENT
		sun.light_energy = float(row["light_energy"]) + f * A.FLASH_LIGHT
	if arrival_layer.visible:
		if OS.has_feature("web"):
			var now: int = Time.get_ticks_msec()
			if arrival_started_ms < 0:
				arrival_started_ms = now
			arrival_age = (now - arrival_started_ms) / 1000.0
			_arrival_step(0.0)
		else:
			_arrival_step(delta)


## Advances the arrival overlay by `delta` s and hides it when done.
func _arrival_step(delta: float) -> void:
	arrival_age += delta
	var fog: Color = row.get("fog_color", Color.BLACK)
	fog.a = 1.0 - clampf(arrival_age / A.ARRIVAL_FADE, 0.0, 1.0)
	arrival_rect.color = fog
	var t: float = arrival_age / A.ARRIVAL_TITLE
	var a: float = clampf(arrival_age / A.ARRIVAL_TITLE_IN, 0.0, 1.0) * (1.0 - smoothstep(0.66, 1.0, t))
	arrival_label.modulate = Color(U.GOLD.r, U.GOLD.g, U.GOLD.b, a)
	if arrival_age >= maxf(A.ARRIVAL_FADE, A.ARRIVAL_TITLE):
		arrival_layer.visible = false
