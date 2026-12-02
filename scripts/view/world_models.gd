## WorldModels: draws the figures that are rigged 3D models instead of billboards (GDD §11,
## §15.0 "Rigged models for four figures"; which ones in ModelData). Two ways:
##   - "skinned": a real instance of the model with its Skeleton3D and AnimationPlayer (the
##     necromancer, Sir Alaric): the walk plays at a rate from the figure's ground speed.
##   - "baked" (crowds: Covenant Recruits, the Skeleton Warrior's ghosts): at first use the walk
##     is posed BAKE_FRAMES times and each pose skinned once on the CPU into a static ArrayMesh;
##     each pose is one MultiMesh, so a crowd of any size costs BAKE_FRAMES draw calls and no
##     skeletons. Each instance picks its frame from view time and a fixed per-slot phase, and
##     carries its own scale, tint and edge glow (the Shielded Footman elite shares the Footman's
##     crowd, bigger and gilded; the Death Knight shares the warriors', bigger and cold blue).
## A figure that stands does not freeze mid-stride: a skinned one finishes its step into the
## walk's feet-together pose and breathes (a centimetre of swell and lean, view time); a baked
## ghost that stands holds the feet-together frame.
## WorldSprites hands it every figure (put_player / put_enemy / put_ghost answer false for one
## that stays a billboard) between begin() and finish(). View only: it reads the Sim's data,
## never writes it, and uses no RNG (phases are a fixed hash of the slot index).
class_name WorldModels
extends Node3D

const MD := preload("res://scripts/data/model_data.gd")
const V := preload("res://scripts/data/view_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const C := preload("res://scripts/data/combat_data.gd")
const H := preload("res://scripts/data/host_data.gd")

## A baked crowd model, per model path (+ ":ghost" for the ghost look): {"frames": Array of
## MultiMesh (one per pose), "used": Array of int (instances filled this frame per pose; an Array,
## not a packed one, so writes through a local variable reach the dictionary),
## "length": float (walk length, s), "stand": int (the feet-together frame, 0..BAKE_FRAMES-1)}.
var crowds: Dictionary = {}
## Skinned enemy instances per model path: Array of {"root": Node3D, "anim": AnimationPlayer,
## "yaw": float rad, "prev": Vector3 m (last drawn position), "stand": float (breathing weight, 0..1)}.
var skinned: Dictionary = {}
## Instances of each skinned model drawn this frame, per model path.
var skinned_used: Dictionary = {}
## Feet-together times of each skinned model's walk, per model path: PackedFloat32Array of 2 times, s.
var stops: Dictionary = {}
## Enemy kind index -> its ModelData.ENEMY_MODELS row ([path, mode, scale, tint, rim]) or [] for a billboard kind.
var kind_model: Array = []
## The necromancer's skinned instance (made on the first frame).
var player: Node3D = null
## Its AnimationPlayer.
var player_anim: AnimationPlayer = null
## The necromancer model's drawn yaw, rad (0 faces -z).
var player_yaw: float = 0.0
## The necromancer's breathing weight, 0..1 (1 = standing still for a moment).
var player_stand: float = 0.0
## Drawn yaw of each enemy slot, rad (index = swarm slot, 0..ALIVE_CAP-1).
var slot_yaw: PackedFloat32Array = PackedFloat32Array()
## Pool generation each slot's yaw belongs to (a new enemy in the slot snaps its yaw).
var slot_gen: PackedInt32Array = PackedInt32Array()
## Drawn yaw of each ghost, rad (index = ghost, 0..ARMY_CAP-1).
var ghost_yaw: PackedFloat32Array = PackedFloat32Array()
## View time, s (drives the crowds' walk frames; never read by the Sim).
var view_t: float = 0.0
## This frame's length, s.
var dt: float = 0.0
## Share of the way to turn toward a heading this frame, 0..1 (from TURN_RATE).
var turn_k: float = 1.0


func _init() -> void:
	for row: Dictionary in E.KINDS:
		kind_model.append(MD.ENEMY_MODELS.get(row["id"], []))
	slot_yaw.resize(C.ALIVE_CAP)
	slot_gen.resize(C.ALIVE_CAP)
	slot_gen.fill(-1)
	ghost_yaw.resize(H.ARMY_CAP)


## Bakes every crowd model up front, so the first recruit or ghost on screen does not hitch.
func _ready() -> void:
	for km: Array in MD.ENEMY_MODELS.values():
		if km[1] == "baked" and not crowds.has(km[0]):
			crowds[km[0]] = _bake(km[0], false, C.ALIVE_CAP)
	for gm: Array in MD.GHOST_MODELS.values():
		crowds[gm[0] + ":ghost"] = _bake(gm[0], true, H.ARMY_CAP)


## Starts a frame: advances view time and empties the crowds.
func begin(delta: float) -> void:
	dt = delta
	view_t += delta
	turn_k = 1.0 - exp(-delta * MD.TURN_RATE)
	for key: String in crowds:
		(crowds[key]["used"] as Array).fill(0)
	skinned_used.clear()


## Ends a frame: shows what was filled, hides the rest.
func finish() -> void:
	for key: String in crowds:
		var c: Dictionary = crowds[key]
		var used: Array = c["used"]
		var frames: Array = c["frames"]
		for f in frames.size():
			(frames[f] as MultiMesh).visible_instance_count = used[f]
	for path: String in skinned:
		var pool: Array = skinned[path]
		var n: int = int(skinned_used.get(path, 0))
		for j in pool.size():
			(pool[j]["root"] as Node3D).visible = j < n


## Draws the necromancer at p (its interpolated view position), facing its last motion, walking
## at a rate from its ground speed; it holds its pose in the air or sliding, and standing it
## settles into the feet-together pose and breathes.
func put_player(m: NecroMotor, p: Vector3) -> bool:
	if player == null:
		player = _instance(MD.PLAYER_MODEL)
		player_anim = _anim(player)
		player_yaw = _yaw_of(m.facing)
	player_yaw = lerp_angle(player_yaw, _yaw_of(m.facing), turn_k)
	var hs: float = Vector2(m.vel.x, m.vel.z).length()
	var standing: bool = m.on_ground and not m.sliding and hs <= MD.STAND_SPEED
	if m.on_ground and not m.sliding:
		_settle(player_anim, MD.PLAYER_MODEL, standing, _rate(hs))
	else:
		player_anim.speed_scale = 0.0  # mid-air or sliding: hold the pose
	player_stand = move_toward(player_stand, 1.0 if standing else 0.0, dt * MD.STAND_BLEND_RATE)
	player.transform = Transform3D(_basis(player_yaw, MD.MODEL_SCALE, player_stand, 0.0), p)
	return true


## Draws enemy slot i at p if its kind is a model (false: it stays a billboard). Crowds face the
## necromancer at `toward` (they always advance on it); a skinned one faces its own motion.
func put_enemy(sw: EnemySwarm, i: int, p: Vector3, toward: Vector3) -> bool:
	var km: Array = kind_model[sw.kind[i]]
	if km.is_empty():
		return false
	var path: String = km[0]
	var to: Vector2 = Vector2(toward.x - p.x, toward.z - p.z)
	if km[1] == "skinned":
		_put_skinned(path, p, to, km[2])
		return true
	var want: float = _yaw_of(to) if to.length() > 0.01 else slot_yaw[i]
	if slot_gen[i] != sw.gen[i]:
		slot_gen[i] = sw.gen[i]
		slot_yaw[i] = want
	slot_yaw[i] = lerp_angle(slot_yaw[i], want, turn_k)
	_put_crowd(path, false, C.ALIVE_CAP, p, Basis(Vector3.UP, slot_yaw[i]).scaled(Vector3.ONE * MD.MODEL_SCALE * float(km[2])),
			_rate(sw.speed[i]), i, km[3], Color(0.0, float(km[4]), 1.0, 0.0))
	return true


## Draws ghost k of the summon class `weapon_id` at p facing `heading` (x, z), walking at a rate
## from `speed` (m/s; the walk plays only while the necromancer moves, so standing ghosts do not
## moonwalk: they hold the feet-together frame), if that class is a model (false: it stays a
## billboard). `evolved`: drawn as the evolved form (bigger, its own colour). `twist` (rad) > -1e8
## means the ghost is mid-swing: it snaps to `heading` (an attack turns at once) and is drawn
## turned by `twist` on top.
func put_ghost(weapon_id: String, k: int, p: Vector3, heading: Vector2, speed: float, evolved: bool, twist: float = -1e9) -> bool:
	var gm: Array = MD.GHOST_MODELS.get(weapon_id, [])
	if gm.is_empty():
		return false
	var swinging: bool = twist > -1e8
	if heading.length() > 0.01:
		ghost_yaw[k] = _yaw_of(heading) if swinging else lerp_angle(ghost_yaw[k], _yaw_of(heading), turn_k)
	var yaw: float = ghost_yaw[k] + (twist if swinging else 0.0)
	var size: float = MD.MODEL_SCALE * (float(gm[1]) if evolved else 1.0)
	_put_crowd(gm[0], true, H.ARMY_CAP, p, Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size),
			_rate(speed) if speed > MD.STAND_SPEED else 0.0, k, gm[2] if evolved else V.GHOST_TINT, Color(0.0, 0.0, 1.0, 0.0))
	return true


## Walk rate for a ground speed, × the authored rate.
func _rate(speed: float) -> float:
	return minf(speed / MD.WALK_REF_SPEED, MD.WALK_MAX_RATE)


## Yaw that turns a model's -z front toward heading h (x, z), rad.
static func _yaw_of(h: Vector2) -> float:
	return atan2(-h.x, -h.y)


## Turn, size and breathing of a skinned figure: yaw (rad), size ×, breathing weight 0..1 and a
## breath phase offset (s), on view time.
func _basis(yaw: float, size: float, stand: float, phase: float) -> Basis:
	var breath: float = stand * sin(TAU * (view_t + phase) / MD.BREATH_PERIOD)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -MD.BREATH_LEAN * maxf(breath, 0.0))
	return b.scaled(Vector3(size, size * (1.0 + MD.BREATH_SCALE * breath), size))


## Plays a skinned figure's walk at `rate`, or, standing, finishes the step it is in: plays on
## to the nearer of the walk's two feet-together poses and holds there.
func _settle(ap: AnimationPlayer, path: String, standing: bool, rate: float) -> void:
	if not standing:
		ap.speed_scale = rate
		return
	ap.speed_scale = 0.0
	var length: float = ap.current_animation_length
	var at: float = ap.current_animation_position
	var ahead: float = length
	for s: float in stops[path]:
		ahead = minf(ahead, fposmod(s - at, length))
	if ahead > 0.001:
		ap.seek(fposmod(at + minf(ahead, dt * MD.STAND_SETTLE_RATE), length), true)


## One instance of a baked crowd model at p, posed by `b` (turn and size), on the walk frame for
## its slot (the feet-together frame when rate is 0), with instance colour `tint` and custom data
## `custom` (see crowd_model.gdshaderinc).
func _put_crowd(path: String, ghost: bool, cap: int, p: Vector3, b: Basis, rate: float, slot: int, tint: Color, custom: Color) -> void:
	var key: String = path + (":ghost" if ghost else "")
	var c: Dictionary = crowds.get(key, {})
	if c.is_empty():
		c = _bake(path, ghost, cap)
		crowds[key] = c
	var phase: float = fposmod(float(slot) * 0.618034, 1.0)  # golden-ratio spread, so neighbours step out of time
	var f: int = int(fposmod(view_t * rate / float(c["length"]) + phase, 1.0) * float(MD.BAKE_FRAMES)) % MD.BAKE_FRAMES
	if rate <= 0.0:
		f = c["stand"]
	var used: Array = c["used"]
	var mm: MultiMesh = c["frames"][f]
	if used[f] >= mm.instance_count:
		return
	mm.set_instance_transform(used[f], Transform3D(b, p))
	mm.set_instance_color(used[f], tint)
	mm.set_instance_custom_data(used[f], custom)
	used[f] += 1


## One skinned enemy at p, drawn `size` × big: faces its motion since the last frame (a charge
## runs past the necromancer), else `to`; walks at its measured ground speed, and standing it
## settles and breathes like the necromancer.
func _put_skinned(path: String, p: Vector3, to: Vector2, size: float) -> void:
	var pool: Array = skinned.get(path, [])
	skinned[path] = pool
	var n: int = int(skinned_used.get(path, 0))
	if n >= MD.SKINNED_CAP:
		return
	if n >= pool.size():
		var root: Node3D = _instance(path)
		pool.append({"root": root, "anim": _anim(root), "yaw": _yaw_of(to), "prev": p, "stand": 0.0})
	skinned_used[path] = n + 1
	var s: Dictionary = pool[n]
	var moved := Vector2(p.x - (s["prev"] as Vector3).x, p.z - (s["prev"] as Vector3).z)
	if moved.length() > V.CAM_TELEPORT_DISTANCE:
		moved = Vector2.ZERO  # a new arrival: do not read the jump as speed
	var spd: float = moved.length() / maxf(dt, 0.001)
	var head: Vector2 = moved if spd > MD.STAND_SPEED else to
	if head.length() > 0.0001:
		s["yaw"] = lerp_angle(float(s["yaw"]), _yaw_of(head), turn_k)
	s["prev"] = p
	var standing: bool = spd <= MD.STAND_SPEED
	_settle(s["anim"], path, standing, _rate(spd))
	s["stand"] = move_toward(float(s["stand"]), 1.0 if standing else 0.0, dt * MD.STAND_BLEND_RATE)
	(s["root"] as Node3D).transform = Transform3D(_basis(float(s["yaw"]), MD.MODEL_SCALE * size, float(s["stand"]), 1.1), p)


## A model's scene, added as a child, its walk looping and playing. The first time a model is
## made, its walk's two feet-together times are found (into `stops`).
func _instance(path: String) -> Node3D:
	var root := (load(path) as PackedScene).instantiate() as Node3D
	add_child(root)
	var ap: AnimationPlayer = _anim(root)
	ap.get_animation(MD.WALK_ANIM).loop_mode = Animation.LOOP_LINEAR  # imported as non-looping
	ap.play(MD.WALK_ANIM)
	if not stops.has(path):
		var skel := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var length: float = ap.current_animation_length
		var gaps := PackedFloat32Array()
		for j in MD.STAND_SAMPLES:
			ap.seek(length * float(j) / float(MD.STAND_SAMPLES), true)
			gaps.append(_feet_gap(skel))
		ap.seek(0.0, true)
		var a: int = 0
		for j in MD.STAND_SAMPLES:
			a = j if gaps[j] < gaps[a] else a
		var b: int = (a + MD.STAND_SAMPLES / 2) % MD.STAND_SAMPLES  # the other step: the best a quarter cycle or more away
		for j in MD.STAND_SAMPLES:
			var apart: int = absi(j - a)
			if mini(apart, MD.STAND_SAMPLES - apart) >= MD.STAND_SAMPLES / 4 and gaps[j] < gaps[b]:
				b = j
		stops[path] = PackedFloat32Array([length * float(a) / float(MD.STAND_SAMPLES), length * float(b) / float(MD.STAND_SAMPLES)])
	return root


## Horizontal distance between a rig's two foot bones in its current pose, m.
static func _feet_gap(skel: Skeleton3D) -> float:
	var l: Vector3 = skel.get_bone_global_pose(skel.find_bone(MD.FOOT_BONES[0])).origin
	var r: Vector3 = skel.get_bone_global_pose(skel.find_bone(MD.FOOT_BONES[1])).origin
	return Vector2(l.x - r.x, l.z - r.z).length()


## The AnimationPlayer of a model's scene.
static func _anim(root: Node) -> AnimationPlayer:
	return root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer


## Bakes a model's walk into BAKE_FRAMES static meshes, one MultiMesh (cap instances) each.
## The pose comes from the model's own AnimationPlayer and Skeleton3D; each vertex is skinned
## on the CPU (Σ weight × bone pose × bind pose), with its normal and tangent.
func _bake(path: String, ghost: bool, cap: int) -> Dictionary:
	var root: Node3D = _instance(path)
	var ap: AnimationPlayer = _anim(root)
	var skel := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mi := skel.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skin: Skin = mi.skin
	var to_root: Transform3D = root.global_transform.affine_inverse() * skel.global_transform
	var src: Array = mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = src[Mesh.ARRAY_TANGENT] if src[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var bones: PackedInt32Array = src[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / verts.size()  # influences per vertex (4 or 8)
	var bind_bone := PackedInt32Array()
	for b in skin.get_bind_count():
		var bone: int = skin.get_bind_bone(b)
		bind_bone.append(bone if bone >= 0 else skel.find_bone(skin.get_bind_name(b)))
	var length: float = ap.get_animation(MD.WALK_ANIM).length
	var mat: Material = mi.get_active_material(0)
	if ghost:
		var gm := ShaderMaterial.new()
		gm.shader = load("res://shaders/ghost_model.gdshader")
		gm.set_shader_parameter("tex", (mat as BaseMaterial3D).albedo_texture if mat is BaseMaterial3D else null)
		gm.set_shader_parameter("tint", V.GHOST_TINT)
		gm.set_shader_parameter("base", MD.GHOST_BASE)
		gm.set_shader_parameter("rim", MD.GHOST_RIM)
		gm.set_shader_parameter("rim_power", MD.GHOST_RIM_POWER)
		mat = gm
	else:
		mat = _crowd_material(mat as StandardMaterial3D, "res://shaders/crowd_model.gdshader")
	var frames: Array = []
	for f in MD.BAKE_FRAMES:
		ap.seek(length * float(f) / float(MD.BAKE_FRAMES), true)
		var xf: Array[Transform3D] = []
		for b in bind_bone.size():
			xf.append(to_root * skel.get_bone_global_pose(bind_bone[b]) * skin.get_bind_pose(b))
		var pv := PackedVector3Array()
		pv.resize(verts.size())
		var pn := PackedVector3Array()
		pn.resize(verts.size())
		var pt := PackedFloat32Array()
		pt.resize(tangents.size())
		for v in verts.size():
			var pos := Vector3.ZERO
			var nrm := Vector3.ZERO
			var tan := Vector3.ZERO
			var t0 := Vector3(tangents[v * 4], tangents[v * 4 + 1], tangents[v * 4 + 2]) if tangents.size() > 0 else Vector3.ZERO
			for j in per:
				var w: float = weights[v * per + j]
				if w <= 0.0:
					continue
				var x: Transform3D = xf[bones[v * per + j]]
				pos += x * verts[v] * w
				nrm += x.basis * normals[v] * w
				tan += x.basis * t0 * w
			pv[v] = pos
			pn[v] = nrm.normalized()
			if tangents.size() > 0:
				tan = tan.normalized()
				pt[v * 4] = tan.x
				pt[v * 4 + 1] = tan.y
				pt[v * 4 + 2] = tan.z
				pt[v * 4 + 3] = tangents[v * 4 + 3]
		var arrays: Array = src.duplicate()
		arrays[Mesh.ARRAY_VERTEX] = pv
		arrays[Mesh.ARRAY_NORMAL] = pn
		arrays[Mesh.ARRAY_TANGENT] = pt if tangents.size() > 0 else null
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, mat)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true  # tint (a gilded elite, the Death Knight's blue)
		mm.use_custom_data = true  # hit flash, edge glow, opacity
		mm.mesh = mesh
		mm.instance_count = cap
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # instances roam the whole map
		add_child(mmi)
		frames.append(mm)
	root.queue_free()
	var used: Array = []
	used.resize(MD.BAKE_FRAMES)
	used.fill(0)
	var stand: int = roundi(float(stops[path][0]) / length * float(MD.BAKE_FRAMES)) % MD.BAKE_FRAMES
	return {"frames": frames, "used": used, "length": length, "stand": stand}


## A crowd material (`shader`: crowd_model or crowd_corpse) with the textures and factors of
## the model's imported material.
static func _crowd_material(src: StandardMaterial3D, shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("normal_tex", src.normal_texture if src.normal_enabled else null)
	m.set_shader_parameter("orm_tex", src.roughness_texture)
	m.set_shader_parameter("roughness", src.roughness)
	m.set_shader_parameter("metallic", src.metallic)
	m.set_shader_parameter("specular", src.metallic_specular)
	m.set_shader_parameter("rim_color", MD.ELITE_RIM_COLOR)
	m.set_shader_parameter("rim_power", MD.ELITE_RIM_POWER)
	return m
