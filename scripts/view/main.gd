## Main: the entry point. With `-- --autotest [--seed=N] [--seconds=S]` or
## `-- --selfcheck` it runs that headless and quits with its exit code. With
## `-- --bot` (or `?bot` on the Web) the bot plays in the 3D view. Otherwise
## it builds the 3D view of the M0 toy: the terrain mesh from Ground, the hashed
## clutter, the orbit camera with its speed effects (FOV, pull-back, lag, roll,
## landing dip, edge streaks), the billboards (MultiMesh per sprite sheet) and the
## HUD, and steps the
## Sim at the fixed 60 Hz physics tick. The view only reads the Sim and hands it
## one PlayerInput per tick (GDD §13: simulation separate from view).
extends Node3D

const V := preload("res://scripts/data/view_data.gd")

## The simulation being shown.
var sim: Sim
## The input handed to the sim each tick (reused).
var inp: PlayerInput = PlayerInput.new()
## When set (`-- --bot`, or `?bot` in the Web page's URL), the autotest bot plays and the camera follows it.
var bot: Bot = null
## Camera yaw, rad (also the movement frame); 0 looks toward -z.
var yaw: float = 0.0
## Camera pitch, rad (negative looks down).
var pitch: float = V.CAM_PITCH_START
## Necromancer position the ghost ring is drawn around: lags the real one by GHOST_FOLLOW_LAG (view only), m.
var ring_pos: Vector3 = Vector3.ZERO
## Necromancer facing the ghost ring is drawn with, smoothed like ring_pos (unit, x z).
var ring_facing: Vector2 = Vector2(0.0, -1.0)
## Last mirror sign of the necromancer sprite (+1 or -1).
var player_flip: float = 1.0
## Camera look-at point, trailing the real one by CAM_FOLLOW_LAG (view only), m.
var cam_pivot: Vector3 = Vector3.ZERO
## Smoothed speed-effect strength, 0..1 (from horizontal speed between SPEED_FX_START and SPEED_FX_FULL, shaped by SPEED_FX_CURVE).
var speed_fx: float = 0.0
## Smoothed streak strength, 0..1.
var streak_fx: float = 0.0
## Smoothed Grave Step kick, 0..1 (1 while dashing).
var step_fx: float = 0.0
## Current camera roll, rad.
var roll: float = 0.0
## Current landing dip of the camera, m (decays to 0).
var dip: float = 0.0
## The necromancer was in the air on the previous frame (for the landing dip).
var was_airborne: bool = false
## Vertical speed seen on the previous frame, m/s (the fall speed at landing).
var prev_vy: float = 0.0

## The orbit camera.
var cam: Camera3D
## Billboards: necromancer (1 instance).
var mm_player: MultiMesh
## Billboards: Warrior ghosts.
var mm_ghosts: MultiMesh
## Billboards: fodder enemies (ALIVE_CAP instances, dead ones hidden).
var mm_enemies: MultiMesh
## Billboards: Shadow Bolts.
var mm_bolts: MultiMesh
## The HUD text.
var hud: Label
## The edge speed streaks.
var streaks: SpeedStreaks


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var seed_value: int = 1
	var seconds: float = Autotest.RUN_SECONDS
	for a: String in args:
		if a.begins_with("--seed="):
			seed_value = int(a.get_slice("=", 1))
		elif a.begins_with("--seconds="):
			seconds = float(a.get_slice("=", 1))
	if args.has("--selfcheck"):
		get_tree().quit(SelfCheck.run())
		return
	if args.has("--autotest"):
		get_tree().quit(Autotest.run(seed_value, seconds))
		return
	InputSetup.ensure()
	sim = Sim.new(seed_value)
	var web_bot: bool = OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("bot")
	if args.has("--bot") or web_bot:
		bot = Bot.new()
	ring_pos = sim.motor.pos
	cam_pivot = sim.motor.pos
	_build_world()
	_build_sprites()
	_build_hud()
	if args.has("--capture-mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		yaw -= mm.relative.x * V.MOUSE_SENSITIVITY
		pitch = clampf(pitch - mm.relative.y * V.MOUSE_SENSITIVITY, V.CAM_PITCH_MIN, V.CAM_PITCH_MAX)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if sim == null:
		return
	if bot != null:
		var b: PlayerInput = bot.think(sim)
		sim.step(b)
		yaw = lerp_angle(yaw, b.yaw, 0.08)  # the camera eases after the bot's aim
		return
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= look.x * V.STICK_LOOK_SPEED * delta
	pitch = clampf(pitch - look.y * V.STICK_LOOK_SPEED * delta, V.CAM_PITCH_MIN, V.CAM_PITCH_MAX)
	inp.move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	inp.yaw = yaw
	inp.jump_held = Input.is_action_pressed("jump")
	inp.jump_pressed = Input.is_action_just_pressed("jump")
	inp.slide_held = Input.is_action_pressed("slide")
	inp.step_pressed = Input.is_action_just_pressed("grave_step")
	sim.step(inp)


func _process(delta: float) -> void:
	if sim == null:
		return
	var m: NecroMotor = sim.motor
	var cam_right := Vector3(cos(yaw), 0.0, -sin(yaw))
	_camera(m, cam_right, delta)

	# Necromancer, mirrored by its screen-space motion.
	var side: float = m.vel.dot(cam_right)
	if absf(side) > 0.3:
		player_flip = signf(side)
	_place(mm_player, 0, m.pos, player_flip)

	# Ghosts: posts around a lagged necromancer (drawing only), strikes fly to the target.
	var k: float = 1.0 - exp(-delta / HostData.GHOST_FOLLOW_LAG)
	ring_pos = ring_pos.lerp(m.pos, k)
	if ring_pos.distance_to(m.pos) > 30.0:
		ring_pos = m.pos  # a run reset teleports; do not stream across the map
	ring_facing = ring_facing.lerp(m.facing, k).normalized() if ring_facing.lerp(m.facing, k).length() > 0.01 else m.facing
	var host: GhostHost = sim.host
	for g in host.size():
		var p: Vector3 = host.post_pos(g, ring_pos, ring_facing)
		p.y = maxf(p.y, sim.ground.height(p.x, p.z) + 0.1)  # drawing only: keep posts out of hillsides
		var flip: float = player_flip
		if host.strike_t[g] >= 0.0 and host.target[g] >= 0:
			var e: Vector3 = sim.swarm.centre(host.target[g]) - Vector3(0.0, 0.6, 0.0)
			p = p.lerp(e, clampf(host.strike_t[g] / HostData.STRIKE_TRAVEL_TIME, 0.0, 1.0))
			flip = signf((e - m.pos).dot(cam_right)) if absf((e - m.pos).dot(cam_right)) > 0.01 else flip
		_place(mm_ghosts, g, p, flip)

	# Enemies: alive ones placed, dead ones parked out of sight.
	var sw: EnemySwarm = sim.swarm
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -1000.0, 0.0))
	for i in CombatData.ALIVE_CAP:
		if sw.alive[i] == 0:
			mm_enemies.set_instance_transform(i, hidden)
			continue
		var ep := Vector3(sw.xs[i], sw.ys[i], sw.zs[i])
		_place(mm_enemies, i, ep, 1.0 if (m.pos - ep).dot(cam_right) >= 0.0 else -1.0)
	var bolts: ShadowBolt = sim.bolts
	for b in CombatData.BOLT_POOL:
		if bolts.life[b] <= 0.0:
			mm_bolts.set_instance_transform(b, hidden)
		else:
			var d: float = bolts.dir[b].dot(cam_right)
			_place(mm_bolts, b, bolts.pos[b] - Vector3(0.0, 0.08, 0.0), 1.0 if d >= 0.0 else -1.0)

	hud.text = "%.1f m/s   HP %d   Kills %d (ghosts %d, bolt %d)   Hop chain %d   Grave Step %s   Deaths %d\n%s" % [
		m.speed(), int(ceil(sim.hp)), sim.kills_ghost + sim.kills_bolt, sim.kills_ghost, sim.kills_bolt, m.chain,
		"ready" if m.step_cooldown <= 0.0 else "%.1fs" % m.step_cooldown, sim.deaths,
		"WASD move · mouse look (click to capture, Esc frees) · Space jump, hold to bunny-hop · in the air, strafe while turning to gain speed\nCtrl or C slide (gains speed downhill) · Shift Grave Step; hold slide as it ends to keep its speed, then jump to carry it into a hop chain"]


## Orbit camera behind the necromancer with the speed effects (all view only):
## FOV widening and pull-back with speed, a follow lag, a Grave Step kick, a roll
## when moving across the view, a dip on hard landings, and the edge streaks.
func _camera(m: NecroMotor, cam_right: Vector3, delta: float) -> void:
	var spd: float = m.speed()
	var k_fx: float = 1.0 - exp(-delta / V.SPEED_FX_SMOOTH)
	speed_fx = lerpf(speed_fx, pow(clampf((spd - V.SPEED_FX_START) / (V.SPEED_FX_FULL - V.SPEED_FX_START), 0.0, 1.0), V.SPEED_FX_CURVE), k_fx)
	streak_fx = lerpf(streak_fx, pow(clampf((spd - V.STREAK_START) / (V.SPEED_FX_FULL - V.STREAK_START), 0.0, 1.0), V.SPEED_FX_CURVE), k_fx)
	step_fx = lerpf(step_fx, 1.0 if m.step_left > 0.0 else 0.0, 1.0 - exp(-delta / (V.SPEED_FX_SMOOTH * 0.5)))

	# Landing dip: only hard falls (a ramp jump), never ordinary hops.
	if was_airborne and m.on_ground:
		dip = maxf(dip, clampf((-prev_vy - V.LAND_DIP_MIN_FALL) * V.LAND_DIP_PER_MPS, 0.0, V.LAND_DIP_MAX))
	was_airborne = not m.on_ground
	prev_vy = m.vel.y
	dip *= exp(-delta / V.LAND_DIP_RECOVER)

	var target: Vector3 = m.pos + Vector3(0.0, V.CAM_PIVOT_HEIGHT - dip, 0.0)
	cam_pivot = cam_pivot.lerp(target, 1.0 - exp(-delta / V.CAM_FOLLOW_LAG))
	if cam_pivot.distance_to(target) > 30.0:
		cam_pivot = target  # a run reset teleports
	var back := Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch))
	var cp: Vector3 = cam_pivot + back * (V.CAM_DISTANCE + V.CAM_PULLBACK * speed_fx)
	cp.y = maxf(cp.y, sim.ground.height(cp.x, cp.z) + V.CAM_GROUND_CLEARANCE)
	cam.global_position = cp
	cam.look_at(cam_pivot, Vector3.UP)
	var side: float = clampf(m.vel.dot(cam_right) / V.CAM_ROLL_REF, -1.0, 1.0)
	roll = lerpf(roll, -side * V.CAM_ROLL_MAX, 1.0 - exp(-delta / V.CAM_ROLL_SMOOTH))
	cam.rotate_object_local(Vector3(0.0, 0.0, 1.0), roll)
	cam.fov = lerpf(V.CAM_FOV, V.CAM_FOV_FAST, speed_fx) + V.CAM_FOV_STEP_KICK * step_fx

	# Streaks fly out from where the motion is heading on screen (screen centre if behind).
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aim: Vector3 = m.pos + Vector3(m.vel.x, 0.0, m.vel.z).normalized() * V.STREAK_AIM_DISTANCE + Vector3(0.0, V.CAM_PIVOT_HEIGHT, 0.0)
	var focus: Vector2 = size * 0.5
	if spd > 0.5 and not cam.is_position_behind(aim):
		focus = focus.lerp(cam.unproject_position(aim).clamp(Vector2.ZERO, size), 0.6)
	streaks.focus = streaks.focus.lerp(focus, k_fx) if streaks.strength > 0.01 else focus
	streaks.strength = maxf(streak_fx, step_fx)
	streaks.advance(delta)


func _place(mmesh: MultiMesh, i: int, p: Vector3, flip: float) -> void:
	mmesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	mmesh.set_instance_custom_data(i, Color(flip, 0.0, 0.0, 0.0))


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = V.SKY_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.68)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = V.SKY_COLOR
	env.fog_density = V.FOG_DENSITY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(35.0), 0.0)
	sun.light_energy = 1.1
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = V.CAM_FOV
	cam.far = 400.0
	add_child(cam)

	# Terrain: a grid mesh sampled from the same Ground function the sim uses.
	var n: int = WorldData.MESH_QUADS
	var size: float = WorldData.HALF_SIZE * 2.0
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var g: Ground = sim.ground
	for zi in n + 1:
		for xi in n + 1:
			var x: float = -WorldData.HALF_SIZE + size * float(xi) / float(n)
			var z: float = -WorldData.HALF_SIZE + size * float(zi) / float(n)
			verts.append(Vector3(x, g.height(x, z), z))
			normals.append(g.normal(x, z))
			var ramp_h: float = 0.0
			for r: Dictionary in WorldData.RAMPS:
				ramp_h += Ground._ramp(r, x, z)
			colors.append(V.GROUND_COLOR.lerp(V.RAMP_COLOR, clampf(ramp_h / 2.0, 0.0, 1.0)))
	for zi in n:
		for xi in n:
			var a: int = zi * (n + 1) + xi
			idx.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("checker_size", V.CHECKER_SIZE)
	mat.set_shader_parameter("checker_dark", V.CHECKER_DARK)
	mat.set_shader_parameter("fine_size", V.FINE_SIZE)
	mat.set_shader_parameter("fine_contrast", V.FINE_CONTRAST)
	mat.set_shader_parameter("fine_fade_near", V.FINE_FADE_NEAR)
	mat.set_shader_parameter("fine_fade_far", V.FINE_FADE_FAR)
	var terrain := MeshInstance3D.new()
	terrain.mesh = mesh
	terrain.material_override = mat
	add_child(terrain)
	Clutter.build(self, g, load("res://shaders/billboard.gdshader"))


func _build_sprites() -> void:
	var sprite_shader: Shader = load("res://shaders/billboard.gdshader")
	var ghost_shader: Shader = load("res://shaders/ghost.gdshader")
	mm_player = _sprite_layer("res://assets/sprites/necromancer.png", sprite_shader, 1)
	mm_ghosts = _sprite_layer("res://assets/sprites/warrior.png", ghost_shader, sim.host.size())
	mm_enemies = _sprite_layer("res://assets/sprites/recruit.png", sprite_shader, CombatData.ALIVE_CAP)
	mm_bolts = _sprite_layer("res://assets/sprites/shadow_bolt.png", sprite_shader, CombatData.BOLT_POOL)


## One MultiMesh of upright billboards for one sprite sheet, origin at the sprite's feet.
func _sprite_layer(path: String, shader: Shader, count: int) -> MultiMesh:
	var tex: Texture2D = load(path)
	var quad := QuadMesh.new()
	quad.size = tex.get_size() * V.PIXEL_SIZE
	quad.center_offset = Vector3(0.0, quad.size.y * 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tex", tex)
	if shader.resource_path.ends_with("ghost.gdshader"):
		mat.set_shader_parameter("tint", V.GHOST_TINT)
	quad.material = mat
	var mmesh := MultiMesh.new()
	mmesh.transform_format = MultiMesh.TRANSFORM_3D
	mmesh.use_custom_data = true
	mmesh.mesh = quad
	mmesh.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mmesh
	mi.custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # instances roam the whole map
	add_child(mi)
	return mmesh


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(hud)
	streaks = SpeedStreaks.new()
	layer.add_child(streaks)
	layer.move_child(streaks, 0)  # under the HUD text
