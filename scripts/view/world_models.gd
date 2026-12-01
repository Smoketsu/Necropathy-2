## WorldModels: draws the figures that are rigged 3D models instead of billboards (GDD §11,
## §15.0 "Rigged models for four figures"; which ones in ModelData). Two ways:
##   - "skinned": a real instance of the model with its Skeleton3D and AnimationPlayer (the
##     necromancer, Sir Alaric): the walk plays at a rate from the figure's ground speed.
##   - "baked" (crowds: Covenant Recruits, the Skeleton Warrior's ghosts): at first use the walk
##     is posed BAKE_FRAMES times and each pose skinned once on the CPU into a static ArrayMesh;
##     each pose is one MultiMesh, so a crowd of any size costs BAKE_FRAMES draw calls and no
##     skeletons. Each instance picks its frame from view time and a fixed per-slot phase.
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
## "length": float (walk length, s)}.
var crowds: Dictionary = {}
## Skinned enemy instances per model path: Array of {"root": Node3D, "anim": AnimationPlayer,
## "yaw": float rad, "prev": Vector3 m (last drawn position)}.
var skinned: Dictionary = {}
## Instances of each skinned model drawn this frame, per model path.
var skinned_used: Dictionary = {}
## Enemy kind index -> [model path, mode] or [] for a billboard kind (from ModelData.ENEMY_MODELS).
var kind_model: Array = []
## The necromancer's skinned instance (made on the first frame).
var player: Node3D = null
## Its AnimationPlayer.
var player_anim: AnimationPlayer = null
## The necromancer model's drawn yaw, rad (0 faces -z).
var player_yaw: float = 0.0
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
		if km[1] == "baked":
			crowds[km[0]] = _bake(km[0], false, C.ALIVE_CAP)
	for path: String in MD.GHOST_MODELS.values():
		crowds[path + ":ghost"] = _bake(path, true, H.ARMY_CAP)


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
## at a rate from its ground speed; it holds its pose in the air, sliding or standing.
func put_player(m: NecroMotor, p: Vector3) -> bool:
	if player == null:
		player = _instance(MD.PLAYER_MODEL)
		player_anim = _anim(player)
		player_yaw = _yaw_of(m.facing)
	player_yaw = lerp_angle(player_yaw, _yaw_of(m.facing), turn_k)
	player.transform = Transform3D(Basis(Vector3.UP, player_yaw).scaled(Vector3.ONE * MD.MODEL_SCALE), p)
	var hs: float = Vector2(m.vel.x, m.vel.z).length()
	player_anim.speed_scale = _rate(hs) if m.on_ground and not m.sliding and hs > MD.STAND_SPEED else 0.0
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
		_put_skinned(path, p, to)
		return true
	var want: float = _yaw_of(to) if to.length() > 0.01 else slot_yaw[i]
	if slot_gen[i] != sw.gen[i]:
		slot_gen[i] = sw.gen[i]
		slot_yaw[i] = want
	slot_yaw[i] = lerp_angle(slot_yaw[i], want, turn_k)
	_put_crowd(path, false, C.ALIVE_CAP, p, slot_yaw[i], _rate(sw.speed[i]), i)
	return true


## Draws ghost k of the summon class `weapon_id` at p facing `heading` (x, z), walking at a rate
## from `speed` (m/s; the walk plays only while the necromancer moves, so standing ghosts do not
## moonwalk), if that class is a model (false: it stays a billboard). `twist` (rad) > -1e8 means
## the ghost is mid-swing: it snaps to `heading` (an attack turns at once) and is drawn turned
## by `twist` on top.
func put_ghost(weapon_id: String, k: int, p: Vector3, heading: Vector2, speed: float, twist: float = -1e9) -> bool:
	var path: String = MD.GHOST_MODELS.get(weapon_id, "")
	if path == "":
		return false
	var swinging: bool = twist > -1e8
	if heading.length() > 0.01:
		ghost_yaw[k] = _yaw_of(heading) if swinging else lerp_angle(ghost_yaw[k], _yaw_of(heading), turn_k)
	var yaw: float = ghost_yaw[k] + (twist if swinging else 0.0)
	_put_crowd(path, true, H.ARMY_CAP, p, yaw, _rate(speed) if speed > MD.STAND_SPEED else 0.0, k)
	return true


## Walk rate for a ground speed, × the authored rate.
func _rate(speed: float) -> float:
	return minf(speed / MD.WALK_REF_SPEED, MD.WALK_MAX_RATE)


## Yaw that turns a model's -z front toward heading h (x, z), rad.
static func _yaw_of(h: Vector2) -> float:
	return atan2(-h.x, -h.y)


## One instance of a baked crowd model at p, turned to yaw, on the walk frame for its slot.
func _put_crowd(path: String, ghost: bool, cap: int, p: Vector3, yaw: float, rate: float, slot: int) -> void:
	var key: String = path + (":ghost" if ghost else "")
	var c: Dictionary = crowds.get(key, {})
	if c.is_empty():
		c = _bake(path, ghost, cap)
		crowds[key] = c
	var phase: float = fposmod(float(slot) * 0.618034, 1.0)  # golden-ratio spread, so neighbours step out of time
	var f: int = int(fposmod(view_t * rate / float(c["length"]) + phase, 1.0) * float(MD.BAKE_FRAMES)) % MD.BAKE_FRAMES
	var used: Array = c["used"]
	var mm: MultiMesh = c["frames"][f]
	if used[f] >= mm.instance_count:
		return
	mm.set_instance_transform(used[f], Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * MD.MODEL_SCALE), p))
	used[f] += 1


## One skinned enemy at p: faces its motion since the last frame (a charge runs past the
## necromancer), else `to`; walks at its measured ground speed.
func _put_skinned(path: String, p: Vector3, to: Vector2) -> void:
	var pool: Array = skinned.get(path, [])
	skinned[path] = pool
	var n: int = int(skinned_used.get(path, 0))
	if n >= MD.SKINNED_CAP:
		return
	if n >= pool.size():
		var root: Node3D = _instance(path)
		pool.append({"root": root, "anim": _anim(root), "yaw": _yaw_of(to), "prev": p})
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
	(s["anim"] as AnimationPlayer).speed_scale = _rate(spd) if spd > MD.STAND_SPEED else 0.0
	(s["root"] as Node3D).transform = Transform3D(Basis(Vector3.UP, float(s["yaw"])).scaled(Vector3.ONE * MD.MODEL_SCALE * MD.BOSS_SCALE), p)


## A model's scene, added as a child, its walk looping and playing.
func _instance(path: String) -> Node3D:
	var root := (load(path) as PackedScene).instantiate() as Node3D
	add_child(root)
	var ap: AnimationPlayer = _anim(root)
	ap.get_animation(MD.WALK_ANIM).loop_mode = Animation.LOOP_LINEAR  # imported as non-looping
	ap.play(MD.WALK_ANIM)
	return root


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
	return {"frames": frames, "used": used, "length": length}
