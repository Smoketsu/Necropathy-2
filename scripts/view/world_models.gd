## WorldModels: draws the figures that are rigged 3D models instead of billboards (GDD §11,
## §15.0 "Rigged models for four figures"; which ones in ModelData). Three paths:
##   - "skinned": a real instance of the model with its Skeleton3D, driven by an AnimationTree (the
##     necromancer, Sir Alaric): idle when standing, the walk at a rate from the figure's ground
##     speed, cross-faded over ANIM_BLEND; the necromancer's cast (`attack`) plays as a one-shot on
##     his upper body only (a bone filter from UPPER_BODY_ROOT), so his legs keep walking, at most
##     once per CAST_MIN_GAP; Sir Alaric's hammer slam (`attack`, whole body) starts ATTACK_HIT
##     before his Hammerfall goes off, read from his kit's slam windup, so the hammer lands at the
##     sim's hit.
##   - SummonRig samples one skin per occupied host slot, including evolved forms.
##   - "baked" (enemy crowds): at first use the walk
##     is posed BAKE_FRAMES times and each pose skinned once on the CPU into a static ArrayMesh;
##     each pose is one MultiMesh, so a crowd of any size costs BAKE_FRAMES draw calls and no
##     skeletons. Each instance picks its frame from view time and a fixed per-slot phase, and
##     carries its own scale, tint and edge glow (the Shielded Footman elite shares the Footman's
##     crowd, bigger and gilded).
##     The attack (ATTACK_FRAMES) and the idle (IDLE_FRAMES) are baked the same way beside the walk
##     (a model without one of them skips that set). A ghost warrior plays its attack timed from its
##     own attack timer, so the authored hit frame lands on the sim's slash tick; a recruit or
##     footman touching the necromancer plays its attack over and over (JAB_PERIOD).
## Black Tide crews share one mesh per distance and a texture of joint poses.
## Other enemy crowds also bake a far level of detail of every pose (CrowdLod: about a third of the
## triangles) and draw an instance from it beyond LOD_DISTANCE of the camera.
## A figure that stands plays its authored idle (baked frames for the crowds).
## Reactions, all made from the sim's plain data between frames: an enemy model whose HP dropped
## flashes white (custom data on the crowd, emission on a skinned one); one whose slot emptied
## leaves a corpse that tips backward, sinks, shrinks and fades (pooled, CORPSE_CAP, drawn from
## the feet-together frame's mesh with the dithered crowd_corpse shader; Sir Alaric sinks slowly
## as his own instance); a crowd enemy touching the necromancer (the sim's contact reach) jabs at
## him (its attack clip); the necromancer flashes red when his damage taken rises.
## Props (GDD §15.0 "Props in the game"): map objects (Soul Font, coffin, grave mound, Boss Gate,
## Curse Skull), the Coin Jars and pickups (soul crystals bob and turn, gold coins spin on edge) are scripted prop models, one
## MultiMesh per model (prop_mesh() merges a prop's parts and keeps its vertex-colour and glow
## materials); the clutter props are built once by Clutter.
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
const FX := preload("res://scripts/data/fx_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const PD := preload("res://scripts/data/poi_data.gd")

## A baked crowd model, per model path: {"frames": Array of
## MultiMesh (one per pose), "used": Array of int (instances filled this frame per pose; an Array,
## not a packed one, so writes through a local variable reach the dictionary),
## "length": float (walk length, s), "stand": int (the walk's feet-together frame, 0..BAKE_FRAMES-1),
## "sets": {anim name: [first frame index, frame count, clip length s]} for the walk (frames 0..BAKE_FRAMES-1),
## the attack and the idle (a missing clip has no entry),
## "far": Array of MultiMesh (the far level of detail per pose), "far_used": Array
## of int (as "used", for "far"), enemy crowds only: "corpse": MultiMesh (the stand frame's mesh, CORPSE_CAP instances, the corpse
## shader) and "corpse_used": int (corpses filled this frame)}.
var crowds: Dictionary = {}
## Skinned enemy instances per model path: Array of {"root": Node3D, "anim": AnimationPlayer,
## "yaw": float rad, "prev": Vector3 m (last drawn position), "tree": AnimationTree, "loco": float
## (idle 0 .. walk 1 blend), "atk_end": float (view time its attack clip ends, s; the past = none),
## "mat": StandardMaterial3D (its own copy, for the hit flash)}.
var skinned: Dictionary = {}
## Instances of each skinned model drawn this frame, per model path.
var skinned_used: Dictionary = {}
## Feet-together times of each skinned model's walk, per model path: PackedFloat32Array of 2 times, s.
var stops: Dictionary = {}
## Enemy kind index -> its ModelData.ENEMY_MODELS row ([path, mode, scale, tint, rim]) or [] for a billboard kind.
var kind_model: Array = []
## The necromancer's skinned instance (made on the first frame).
var player: Node3D = null
## The necromancer model's drawn yaw, rad (0 faces -z).
var player_yaw: float = 0.0
## The necromancer's AnimationTree (idle / walk blend, the upper-body cast one-shot).
var player_tree: AnimationTree = null
## The necromancer's idle (0) .. walk (1) blend.
var player_loco: float = 0.0
## The necromancer's locomotion (0) .. slide pose (1) blend.
var player_slide: float = 0.0
## View time of the necromancer's latest cast animation, s.
var cast_at: float = -1e9
## The selected character for this run.
var hero_id: String = "gravecaller"
## Hero material instances. Bone Oracle uses several separate mesh nodes.
var hero_materials: Array[ShaderMaterial] = []
## Optional base Grave Mender cosmetic.
var warder: bool = false
## Live summon skin script. One slot per host index, null until first drawn.
const SummonRig := preload("res://scripts/view/summon_rig.gd")
## Occupied slots, at most HostData.ARMY_CAP.
var ghosts: Array[SummonRig] = []
## The sim's damage taken when last seen, HP (a rise means the necromancer was hurt).
var last_taken: float = 0.0
## View time of the necromancer's latest hurt flash, s.
var hurt_at: float = -1e9
## Generation of the model enemy drawn in each slot last frame (-1 = none; index = swarm slot).
var seen_gen: PackedInt32Array = PackedInt32Array()
## 1 for each slot drawn as a model enemy this frame (index = swarm slot).
var seen_now: PackedByteArray = PackedByteArray()
## HP of each slot's enemy when last drawn, HP (a drop is a hit).
var seen_hp: PackedFloat32Array = PackedFloat32Array()
## Where each slot's enemy was last drawn (feet), m.
var seen_pos: PackedVector3Array = PackedVector3Array()
## Kind of each slot's enemy when last drawn (index into EnemyData.KINDS).
var seen_kind: PackedInt32Array = PackedInt32Array()
## View time of each slot's latest hit flash, s.
var flash_at: PackedFloat32Array = PackedFloat32Array()
## View time each slot's jabbing began (its attack clip loops from here; < 0 = not jabbing), s.
var jab_start: PackedFloat32Array = PackedFloat32Array()
## Time of a timed crew strike in view seconds, so its recovery finishes after the warning clears.
var strike_at: PackedFloat32Array = PackedFloat32Array()
## Process frame of the last begin() (a gap means the models were switched off: forget the slots).
var last_frame: int = -10
## Crowd key of each pooled corpse ("" = a free slot; index = corpse slot, 0..CORPSE_CAP-1).
var c_key: PackedStringArray = PackedStringArray()
## Feet of each corpse when it died, m.
var c_pos: PackedVector3Array = PackedVector3Array()
## Yaw of each corpse, rad.
var c_yaw: PackedFloat32Array = PackedFloat32Array()
## Size of each corpse, × (its kind's scale).
var c_size: PackedFloat32Array = PackedFloat32Array()
## Tint of each corpse (its kind's).
var c_tint: PackedColorArray = PackedColorArray()
## Edge glow of each corpse, 0..2 (its kind's).
var c_rim: PackedFloat32Array = PackedFloat32Array()
## View time each corpse fell, s.
var c_born: PackedFloat32Array = PackedFloat32Array()
## Next corpse slot to fill (the oldest is replaced when all are taken).
var c_head: int = 0
## Prop MultiMeshes drawn per frame, per model path: {"mm": MultiMesh, "used": int}.
var props: Dictionary = {}
## Merged prop meshes, per model path (shared with Clutter's static props).
static var prop_meshes: Dictionary = {}
## Sir Alaric's sinking body, per skinned model path: {"root": Node3D, "mat": StandardMaterial3D,
## "born": float view time s, "pos": Vector3 m, "yaw": float rad, "size": float ×}.
var boss_corpse: Dictionary = {}
## Drawn yaw of each enemy slot, rad (index = swarm slot, 0..ALIVE_CAP-1).
var slot_yaw: PackedFloat32Array = PackedFloat32Array()
## Pool generation each slot's yaw belongs to (a new enemy in the slot snaps its yaw).
var slot_gen: PackedInt32Array = PackedInt32Array()
## Drawn yaw of each ghost, rad (index = ghost, 0..ARMY_CAP-1).
var ghost_yaw: PackedFloat32Array = PackedFloat32Array()
## The camera's position this frame, m (crowd instances beyond LOD_DISTANCE of it draw the far level).
var cam_pos: Vector3 = Vector3.ZERO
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
	ghosts.resize(H.ARMY_CAP)
	seen_gen.resize(C.ALIVE_CAP)
	seen_gen.fill(-1)
	seen_now.resize(C.ALIVE_CAP)
	seen_hp.resize(C.ALIVE_CAP)
	seen_pos.resize(C.ALIVE_CAP)
	seen_kind.resize(C.ALIVE_CAP)
	flash_at.resize(C.ALIVE_CAP)
	jab_start.resize(C.ALIVE_CAP)
	jab_start.fill(-1.0)
	strike_at.resize(C.ALIVE_CAP)
	c_key.resize(FX.CORPSE_CAP)
	c_pos.resize(FX.CORPSE_CAP)
	c_yaw.resize(FX.CORPSE_CAP)
	c_size.resize(FX.CORPSE_CAP)
	c_tint.resize(FX.CORPSE_CAP)
	c_rim.resize(FX.CORPSE_CAP)
	c_born.resize(FX.CORPSE_CAP)


## Desktop prewarms Act I. Act II batches are built on demand. Web uses _crowd's first-use cache so the single browser
## thread can display the world before baking units that may never appear in this run.
func _ready() -> void:
	if OS.has_feature("web"):
		return
	for km: Array in MD.ENEMY_MODELS.values():
		if km[1] == "baked" and not String(km[0]).begins_with(MD.TIDE) and not crowds.has(km[0]):
			crowds[km[0]] = _bake(km[0], C.ALIVE_CAP)


## Starts a frame: advances view time and empties the crowds.
func begin(delta: float) -> void:
	dt = delta
	view_t += delta
	turn_k = 1.0 - exp(-delta * MD.TURN_RATE)
	for key: String in crowds:
		(crowds[key]["used"] as Array).fill(0)
		(crowds[key]["far_used"] as Array).fill(0)
	for key: String in props:
		props[key]["used"] = 0
	skinned_used.clear()
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		cam_pos = cam.global_position
	var frame: int = Engine.get_process_frames()
	if frame != last_frame + 1:
		seen_gen.fill(-1)  # the models were off: what left meanwhile did not die in view
	last_frame = frame


## Ends a frame: every model enemy not drawn this frame died (its slot emptied) and leaves a
## corpse; draws the corpses; shows what was filled, hides the rest.
func finish() -> void:
	for ghost: SummonRig in ghosts:
		if ghost != null:
			ghost.visible = ghost.drawn  # hide vacated posts and powder wraiths between bursts
			ghost.drawn = false
	for i in C.ALIVE_CAP:
		if seen_gen[i] >= 0 and seen_now[i] == 0:
			_fall(i)
			seen_gen[i] = -1
	seen_now.fill(0)
	_corpses()
	for key: String in props:
		_show(props[key]["mm"], props[key]["used"])
	for key: String in crowds:
		var c: Dictionary = crowds[key]
		var used: Array = c["used"]
		var frames: Array = c["frames"]
		for f in frames.size():
			_show(frames[f], used[f])
		var far_used: Array = c["far_used"]
		var far: Array = c["far"]
		for f in far.size():
			_show(far[f], far_used[f])
	for path: String in skinned:
		var pool: Array = skinned[path]
		var n: int = int(skinned_used.get(path, 0))
		for j in pool.size():
			(pool[j]["root"] as Node3D).visible = j < n


## Draws the necromancer at p (its interpolated view position), facing its last motion: idle when
## standing, walking at a rate from its ground speed, holding the walk's pose in the air, its slide pose while sliding.
## `taken` is the sim's damage taken so far (HP): a rise flashes the model red (at most every
## HURT_REPEAT). `cast`: a spell fired since the last frame (the cast plays on his upper body).
func put_player(m: NecroMotor, p: Vector3, taken: float, cast: bool = false) -> bool:
	if player == null:
		if not MD.HEROES.has(hero_id):
			return false
		player = _instance(MD.HEROES[hero_id])
		player_tree = _tree(player, true)
		for mesh: MeshInstance3D in player.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				var src := mesh.get_active_material(i) as BaseMaterial3D
				var mat := ShaderMaterial.new()
				mat.shader = preload("res://shaders/hero.gdshader")
				mat.set_shader_parameter("tex", src.albedo_texture)
				mat.set_shader_parameter("glow", src.emission_texture)
				mat.set_shader_parameter("base", src.albedo_color)
				mesh.set_surface_override_material(i, mat)
				hero_materials.append(mat)
		player_yaw = _yaw_of(m.facing)
		last_taken = taken
	if taken > last_taken and view_t - hurt_at >= FX.HURT_REPEAT:
		hurt_at = view_t
	last_taken = taken
	for mat: ShaderMaterial in hero_materials:
		mat.set_shader_parameter("flash", FX.HURT_COLOR * _fade(hurt_at, FX.HURT_TIME))
	player_yaw = lerp_angle(player_yaw, _yaw_of(m.facing), turn_k)
	var hs: float = Vector2(m.vel.x, m.vel.z).length()
	var grounded: bool = m.on_ground and not m.sliding
	var standing: bool = grounded and hs <= MD.STAND_SPEED
	player_loco = move_toward(player_loco, 0.0 if standing else 1.0, dt / MD.ANIM_BLEND)
	player_tree.set("parameters/loco/blend_amount", player_loco)
	player_tree.set("parameters/walk_rate/scale", _rate(hs) if grounded else 0.0)  # mid-air or sliding: hold the pose
	player_slide = move_toward(player_slide, 1.0 if m.on_ground and m.sliding else 0.0, dt / MD.ANIM_BLEND)
	player_tree.set("parameters/slide_mix/blend_amount", player_slide)
	if cast and view_t - cast_at >= MD.CAST_MIN_GAP:
		cast_at = view_t
		player_tree.set("parameters/seek/seek_request", 0.0)
		player_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	player.transform = Transform3D(Basis(Vector3.UP, player_yaw + PI).scaled(Vector3.ONE * MD.MODEL_SCALE * MD.HERO_SCALE), p)
	return true


## Draws enemy slot i at p if its kind is a model (false: it stays a billboard). Crowds face the
## necromancer at `toward` (they always advance on it) and jab at it while touching it; a skinned
## one faces its own motion. A drop in the slot's HP since the last frame flashes it; a new
## enemy in a slot that held a model enemy means that one died (a corpse). `slam_in`: seconds
## until impact (-1 if there is no warning). A nonzero heading locks the crowd model to its shield or lane.
func put_enemy(sw: EnemySwarm, i: int, p: Vector3, toward: Vector3, slam_in: float = -1.0, heading: Vector2 = Vector2.ZERO) -> bool:
	var km: Array = kind_model[sw.kind[i]]
	if km.is_empty():
		return false
	if seen_gen[i] != sw.gen[i]:
		if seen_gen[i] >= 0:
			_fall(i)  # the slot's last enemy died and a new one took it within the frame
		seen_gen[i] = sw.gen[i]
		flash_at[i] = -1e9
		jab_start[i] = -1.0
		strike_at[i] = -1e9
	elif sw.hp[i] < seen_hp[i]:
		flash_at[i] = view_t
	seen_hp[i] = sw.hp[i]
	seen_pos[i] = p
	seen_kind[i] = sw.kind[i]
	seen_now[i] = 1
	var flash: float = FX.HIT_FLASH_STRENGTH * _fade(flash_at[i], FX.HIT_FLASH_TIME)
	var path: String = km[0]
	var to: Vector2 = Vector2(toward.x - p.x, toward.z - p.z)
	if km[1] == "skinned":
		if int(skinned_used.get(path, 0)) >= MD.SKINNED_CAP:
			return false
		slot_yaw[i] = _put_skinned(path, p, to, km[2], flash, slam_in)
		return true
	var want: float = _yaw_of(to) if to.length() > 0.01 else slot_yaw[i]
	if slot_gen[i] != sw.gen[i]:
		slot_gen[i] = sw.gen[i]
		slot_yaw[i] = want
	slot_yaw[i] = _yaw_of(heading) if not heading.is_zero_approx() else lerp_angle(slot_yaw[i], want, turn_k)
	# A jab while it touches the necromancer (the sim's contact test, with a little slack): its attack
	# clip, once every JAB_PERIOD from the moment it touched (so a crowd does not jab in step); a clip
	# under way when it lets go plays to its end.
	var reach: float = C.CONTACT_RANGE + sw.radius[i] - C.ENEMY_RADIUS + FX.JAB_SLACK
	var touching: bool = to.length_squared() <= reach * reach and toward.y - p.y <= C.CONTACT_HEIGHT
	var c: Dictionary = _crowd(path, C.ALIVE_CAP)
	var pose: int = -1
	if touching and jab_start[i] < 0.0:
		jab_start[i] = view_t
	if jab_start[i] >= 0.0 and c["sets"].has(MD.ATTACK_ANIM):
		var atk: Array = c["sets"][MD.ATTACK_ANIM]
		var t: float = fposmod(view_t - jab_start[i], FX.JAB_PERIOD)
		# The new swings exceed one jab period. Fit the full clip into the cycle.
		if float(atk[2]) >= FX.JAB_PERIOD:
			t = t * float(atk[2]) / FX.JAB_PERIOD if touching else float(atk[2])
		if t < float(atk[2]):
			pose = _clip_frame(atk, t, false)
		elif not touching:
			jab_start[i] = -1.0
	elif not touching:
		jab_start[i] = -1.0
	# A ranged or charged attack plays at its authored speed, independently of contact jabs.
	if c.has("atlas"):
		var clip: Array = c["sets"][MD.ATTACK_ANIM]
		var hit: float = float(clip[2]) * MD.CONTACT_PHASE
		if slam_in >= 0.0 and slam_in <= hit:
			strike_at[i] = view_t + slam_in
		var elapsed: float = view_t - strike_at[i] + hit
		if elapsed >= 0.0 and elapsed < float(clip[2]):
			pose = _clip_frame(clip, elapsed, false)
	if pose < 0 and sw.speed[i] <= MD.STAND_SPEED:
		pose = _idle_frame(c, i)  # stopped (a windup): the idle
	_put_crowd(path, C.ALIVE_CAP, p, Basis(Vector3.UP, slot_yaw[i]).scaled(Vector3.ONE * MD.MODEL_SCALE * float(km[2])),
			_rate(sw.speed[i]), i, km[3], Color(flash, float(km[4]), 1.0, 0.0), pose)
	return true


## Draws live map object `o` as its prop if its billboard has one (false: it stays a billboard).
## The Boss Gate's door turns toward the necromancer's start; the others take a yaw hashed from
## their position.
func put_object(o: MapObject) -> bool:
	var path: String = MD.OBJECT_MODELS.get(o.sprite, "")
	if path == "":
		return false
	var yaw: float = Clutter.hash01(int(floor(o.pos.x)), int(floor(o.pos.z)), 5) * TAU
	if path == MD.GATE_MODEL:
		yaw = _yaw_of(WorldData.START - Vector2(o.pos.x, o.pos.z))
	_put_prop(path, V.OBJECT_CAP, Transform3D(Basis(Vector3.UP, yaw), o.pos - Vector3(0.0, MD.PROP_SINK, 0.0)))
	return true


## Draws Coin Jar j standing at feet position p as its prop, turned by a fixed hash of its index
## (always true: the jar has a model).
func put_jar(j: int, p: Vector3) -> bool:
	var yaw: float = fposmod(float(j) * 0.618034, 1.0) * TAU
	_put_prop(PD.JAR_MODEL, PD.JAR_CAP, Transform3D(Basis(Vector3.UP, yaw), p - Vector3(0.0, MD.PROP_SINK, 0.0)))
	return true


## Draws pickup i of kind `kind` (Pickups.CRYSTAL / GOLD) at its sim position p: a crystal bobs
## and turns, a coin stands on edge, bobs and spins (view time, phase per slot).
func put_pickup(kind: int, i: int, p: Vector3) -> void:
	var phase: float = fposmod(float(i) * 0.618034, 1.0)
	var bob: float = 0.5 * MD.PICKUP_BOB * (1.0 + sin(TAU * (view_t / MD.PICKUP_BOB_PERIOD + phase)))
	var base: Vector3 = p - Vector3(0.0, MD.PICKUP_DROP - bob, 0.0)
	if kind == Pickups.GOLD:
		var r: float = prop_mesh(MD.COIN_MODEL).get_aabb().size.x * 0.5  # stood on edge, its centre is a radius up
		var b := Basis(Vector3.UP, view_t * MD.COIN_SPIN + phase * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
		_put_prop(MD.COIN_MODEL, R.PICKUP_POOL, Transform3D(b, base + Vector3(0.0, r, 0.0)))
	else:
		_put_prop(MD.CRYSTAL_MODEL, R.PICKUP_POOL, Transform3D(Basis(Vector3.UP, view_t * MD.CRYSTAL_SPIN + phase * TAU), base))


## One instance of prop `path` (a MultiMesh of `cap`, made on first use) at transform `xf`.
func _put_prop(path: String, cap: int, xf: Transform3D) -> void:
	var pr: Dictionary = props.get(path, {})
	if pr.is_empty():
		pr = {"mm": _multimesh(prop_mesh(path), cap, null), "used": 0}
		props[path] = pr
	var n: int = pr["used"]
	var mm: MultiMesh = pr["mm"]
	if n >= mm.instance_count:
		return
	mm.set_instance_transform(n, xf)
	mm.set_instance_color(n, Color.WHITE)  # the props' vertex colours are × the instance colour
	pr["used"] = n + 1


## A prop's parts merged into one mesh (one surface per part, each with a copy of its material:
## vertex-colour albedo, emissive glow parts toned down to GLOW_ENERGY, the coin given COIN_GLOW),
## cached per path. The parts sit at the scene root
## with identity transforms (tools/models), so their vertices are used as they are.
static func prop_mesh(path: String) -> ArrayMesh:
	if prop_meshes.has(path):
		return prop_meshes[path]
	var root: Node = (load(path) as PackedScene).instantiate()
	var mesh := ArrayMesh.new()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
			var mat := (mi.mesh.surface_get_material(s) as StandardMaterial3D).duplicate() as StandardMaterial3D
			if mat.emission_enabled:
				mat.emission_energy_multiplier = MD.GLOW_ENERGY  # at 1 a glow part is a flat blob in the game's light
			elif path == MD.COIN_MODEL:
				mat.emission_enabled = true  # gold reads as brown under the dim graveyard light without a little glow
				mat.emission = MD.COIN_GLOW
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	root.free()
	prop_meshes[path] = mesh
	return mesh


## Strength of a flash that began at view time `at` and lasts `life` s: 1 at once, falling to 0.
func _fade(at: float, life: float) -> float:
	return clampf(1.0 - (view_t - at) / life, 0.0, 1.0)


## Slot i's enemy (as last drawn) died: a corpse of its kind falls where it stood.
func _fall(i: int) -> void:
	var km: Array = kind_model[seen_kind[i]]
	var size: float = MD.MODEL_SCALE * float(km[2])
	if km[1] == "skinned":
		var bc: Dictionary = boss_corpse.get(km[0], {})
		if bc.is_empty():
			var root: Node3D = _instance(km[0])
			_anim(root).speed_scale = 0.0
			var mat: StandardMaterial3D = _glow_material(root)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # one instance: plain blending (alpha hash renders black in the Compatibility renderer)
			bc = {"root": root, "mat": mat}
			boss_corpse[km[0]] = bc
		_anim(bc["root"]).seek(float(stops[km[0]][0]), true)
		bc["born"] = view_t
		bc["pos"] = seen_pos[i]
		bc["yaw"] = slot_yaw[i]
		bc["size"] = size
		return
	var j: int = c_head
	c_head = (c_head + 1) % FX.CORPSE_CAP
	c_key[j] = km[0]
	c_pos[j] = seen_pos[i]
	c_yaw[j] = slot_yaw[i]
	c_size[j] = size
	c_tint[j] = km[3]
	c_rim[j] = km[4]
	c_born[j] = view_t


## Draws every falling corpse: it tips backward over the first CORPSE_FALL_SHARE of its time,
## sinks and shrinks throughout, flashes as it dies and fades out at the end.
func _corpses() -> void:
	for key: String in crowds:
		crowds[key]["corpse_used"] = 0
	for j in FX.CORPSE_CAP:
		if c_key[j] == "":
			continue
		var u: float = (view_t - c_born[j]) / FX.CORPSE_TIME
		if u >= 1.0:
			c_key[j] = ""
			continue
		var c: Dictionary = crowds[c_key[j]]
		var mm: MultiMesh = c["corpse"]
		var n: int = c["corpse_used"]
		var fall: float = 1.0 - pow(1.0 - minf(1.0, u / FX.CORPSE_FALL_SHARE), 2.0)  # fast, then settling
		var b := (Basis(Vector3.UP, c_yaw[j]) * Basis(Vector3.RIGHT, FX.CORPSE_FALL * fall)).scaled(Vector3.ONE * c_size[j] * (1.0 - FX.CORPSE_SHRINK * u))
		mm.set_instance_transform(n, Transform3D(b, c_pos[j] - Vector3(0.0, FX.CORPSE_SINK * u * u, 0.0)))
		mm.set_instance_color(n, c_tint[j])
		var alpha: float = 1.0 - smoothstep(FX.CORPSE_FADE_FROM, 1.0, u)
		mm.set_instance_custom_data(n, Color(FX.HIT_FLASH_STRENGTH * _fade(c_born[j], FX.HIT_FLASH_TIME), c_rim[j], alpha, 0.0))
		c["corpse_used"] = n + 1
	for key: String in crowds:
		var c2: Dictionary = crowds[key]
		if c2.has("corpse"):
			_show(c2["corpse"], c2["corpse_used"])
	for path: String in boss_corpse:
		var bc: Dictionary = boss_corpse[path]
		var root: Node3D = bc["root"]
		var u2: float = (view_t - float(bc["born"])) / FX.BOSS_CORPSE_TIME
		root.visible = u2 < 1.0
		if u2 >= 1.0:
			continue
		var b2 := (Basis(Vector3.UP, float(bc["yaw"])) * Basis(Vector3.RIGHT, FX.BOSS_CORPSE_FALL * u2)).scaled(Vector3.ONE * float(bc["size"]))
		root.transform = Transform3D(b2, (bc["pos"] as Vector3) - Vector3(0.0, FX.BOSS_CORPSE_SINK * u2 * u2, 0.0))
		var mat: StandardMaterial3D = bc["mat"]
		mat.albedo_color.a = 1.0 - smoothstep(FX.CORPSE_FADE_FROM, 1.0, u2)
		mat.emission = FX.HIT_FLASH_COLOR * FX.HIT_FLASH_STRENGTH * _fade(float(bc["born"]), FX.HIT_FLASH_TIME)


## Gives a model instance its own copy of its material with emission on (black: no glow), for a
## flash; returns the copy.
static func _glow_material(root: Node) -> StandardMaterial3D:
	var mi := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mat := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color.BLACK
	mi.material_override = mat
	return mat


## Draw the form belonging to this weapon and evolution at the sim's post.
## Timing is in seconds, except flight (fraction of a round trip, -1 at rest).
func put_ghost(weapon_id: String, k: int, p: Vector3, heading: Vector2, speed: float, evolved: bool,
		slash_age: float = 1e9, timer: float = 0.0, flight: float = -1.0) -> bool:
	var row: Array = MD.GHOST_MODELS.get(weapon_id, [])
	if row.is_empty():
		return false
	var id: String = row[int(evolved)]
	if warder and id == "grave_mender":
		id = MD.WARDER
	if ghosts[k] == null:
		ghosts[k] = SummonRig.new()
		add_child(ghosts[k])
		ghost_yaw[k] = _yaw_of(heading)
	var rig: SummonRig = ghosts[k]
	rig.equip(id, row[4] if evolved else V.GHOST_TINT, k)
	if player != null:
		rig.material.set_shader_parameter("hero_center", player.global_position + Vector3.UP)
	var rate: float = _rate(speed) if speed > MD.STAND_SPEED else 0.0
	var attacking: bool = rig.sample(dt, rate, slash_age, timer, flight)
	if heading.length() > 0.01:
		ghost_yaw[k] = _yaw_of(heading) if attacking else lerp_angle(ghost_yaw[k], _yaw_of(heading), turn_k)
	var size: float = MD.MODEL_SCALE * float(row[2 + int(evolved)])
	rig.transform = Transform3D(Basis(Vector3.UP, ghost_yaw[k] + PI).scaled(Vector3.ONE * size), p)
	return true


## Frame index (into a crowd's frames) of clip set `set` ([first, count, length]) at clip time t s:
## a loop wraps (frames evenly spaced over the loop), a one-shot clamps (its first and last frames
## are the clip's ends).
static func _clip_frame(set: Array, t: float, loop: bool) -> int:
	var n: int = set[1]
	var u: float = t / float(set[2])
	var f: int = int(fposmod(u, 1.0) * float(n)) % n if loop else clampi(roundi(clampf(u, 0.0, 1.0) * float(n - 1)), 0, n - 1)
	return int(set[0]) + f


## The idle frame for slot `slot` now (its own phase), or the walk's feet-together frame for a model with no idle.
func _idle_frame(c: Dictionary, slot: int) -> int:
	if not c["sets"].has(MD.IDLE_ANIM):
		return c["stand"]
	var idle: Array = c["sets"][MD.IDLE_ANIM]
	return _clip_frame(idle, view_t + fposmod(float(slot) * 0.618034, 1.0) * float(idle[2]), true)


## True if summon class `weapon_id`'s ghosts are drawn as a model.
static func has_ghost_model(weapon_id: String) -> bool:
	return MD.GHOST_MODELS.has(weapon_id)


## Walk rate for a ground speed, × the authored rate.
func _rate(speed: float) -> float:
	return minf(speed / MD.WALK_REF_SPEED, MD.WALK_MAX_RATE)


## Yaw that turns a model's -z front toward heading h (x, z), rad.
static func _yaw_of(h: Vector2) -> float:
	return atan2(-h.x, -h.y)


## A baked crowd (made on first use).
func _crowd(path: String, cap: int) -> Dictionary:
	var c: Dictionary = crowds.get(path, {})
	if c.is_empty():
		c = _bake(path, cap)
		crowds[path] = c
	return c


## One instance of a baked crowd model at p, posed by `b` (turn and size), on frame `pose` if it
## is >= 0 (an attack or idle frame), else on the walk frame for its slot (the feet-together frame
## when rate is 0), with instance colour `tint` and custom data `custom` (see crowd_model.gdshaderinc).
func _put_crowd(path: String, cap: int, p: Vector3, b: Basis, rate: float, slot: int, tint: Color, custom: Color, pose: int = -1) -> void:
	var c: Dictionary = _crowd(path, cap)
	var phase: float = fposmod(float(slot) * 0.618034, 1.0)  # golden-ratio spread, so neighbours step out of time
	var f: int = int(fposmod(view_t * rate / float(c["length"]) + phase, 1.0) * float(MD.BAKE_FRAMES)) % MD.BAKE_FRAMES
	if pose >= 0:
		f = pose
	elif rate <= 0.0:
		f = c["stand"]
	if c.has("atlas"):
		custom.a = float(f)
		f = 0
	var used: Array = c["used"]
	var mm: MultiMesh = c["frames"][f]
	if not (c["far"] as Array).is_empty() and p.distance_squared_to(cam_pos) > MD.LOD_DISTANCE * MD.LOD_DISTANCE:
		used = c["far_used"]
		mm = c["far"][f]
	if used[f] >= mm.instance_count:
		return
	mm.set_instance_transform(used[f], Transform3D(b, p))
	mm.set_instance_color(used[f], tint)
	mm.set_instance_custom_data(used[f], custom)
	used[f] += 1


## One skinned enemy at p, drawn `size` × big: faces its motion since the last frame (a charge
## runs past the necromancer), else `to`; walks at its measured ground speed, idles standing.
## `flash`: its hit flash, 0..2. `slam_in`: seconds until its slam goes off (-1 = none): once it is
## within the model's ATTACK_HIT the attack starts at the matching clip time, so the hammer lands
## on the sim's hit. Returns its yaw, rad.
func _put_skinned(path: String, p: Vector3, to: Vector2, size: float, flash: float, slam_in: float) -> float:
	var pool: Array = skinned.get(path, [])
	skinned[path] = pool
	var n: int = int(skinned_used.get(path, 0))
	if n >= pool.size():
		var root: Node3D = _instance(path)
		pool.append({"root": root, "tree": _tree(root, false), "yaw": _yaw_of(to), "prev": p, "loco": 0.0, "atk_end": -1e9, "mat": _glow_material(root)})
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
	var tree: AnimationTree = s["tree"]
	s["loco"] = move_toward(float(s["loco"]), 0.0 if spd <= MD.STAND_SPEED else 1.0, dt / MD.ANIM_BLEND)
	tree.set("parameters/loco/blend_amount", s["loco"])
	tree.set("parameters/walk_rate/scale", _rate(spd))
	var hit: float = float(MD.ATTACK_HIT.get(path, 0.0))
	if slam_in >= 0.0 and slam_in <= hit and view_t >= float(s["atk_end"]):
		var length: float = (tree.get_node(tree.anim_player) as AnimationPlayer).get_animation(MD.ATTACK_ANIM).length
		tree.set("parameters/seek/seek_request", hit - slam_in)
		tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		s["atk_end"] = view_t + length - (hit - slam_in)
	(s["root"] as Node3D).transform = Transform3D(Basis(Vector3.UP, float(s["yaw"])).scaled(Vector3.ONE * MD.MODEL_SCALE * size), p)
	(s["mat"] as StandardMaterial3D).emission = FX.HIT_FLASH_COLOR * flash
	return float(s["yaw"])


## An AnimationTree for a skinned model's scene (its AnimationPlayer stops; the tree drives the
## skeleton): idle and walk (through a time scale, "walk_rate") blended by "loco", under a one-shot
## "shot" of the attack (through a time seek, "seek", so it can start mid-clip), fading ATTACK_FADE.
## `upper`: the one-shot only moves UPPER_BODY_ROOT and the bones under it.
func _tree(root: Node3D, upper: bool) -> AnimationTree:
	var ap: AnimationPlayer = _anim(root)
	ap.stop()
	var bt := AnimationNodeBlendTree.new()
	var names: Array[StringName] = [MD.IDLE_ANIM, MD.WALK_ANIM, MD.ATTACK_ANIM]
	for a: StringName in names:
		var node := AnimationNodeAnimation.new()
		node.animation = a
		bt.add_node(String(a), node)
	bt.add_node("walk_rate", AnimationNodeTimeScale.new())
	bt.add_node("loco", AnimationNodeBlend2.new())
	bt.add_node("seek", AnimationNodeTimeSeek.new())
	var shot := AnimationNodeOneShot.new()
	shot.fadein_time = MD.ATTACK_FADE
	shot.fadeout_time = MD.ATTACK_FADE
	var skel := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	if upper:
		shot.filter_enabled = true
		var top: int = skel.find_bone(MD.UPPER_BODY_ROOT)
		for b in skel.get_bone_count():
			var up: int = b
			while up >= 0 and up != top:
				up = skel.get_bone_parent(up)
			if up == top:
				shot.set_filter_path(NodePath(String(root.get_path_to(skel)) + ":" + skel.get_bone_name(b)), true)
	bt.add_node("shot", shot)
	bt.connect_node("walk_rate", 0, String(MD.WALK_ANIM))
	bt.connect_node("loco", 0, String(MD.IDLE_ANIM))
	bt.connect_node("loco", 1, "walk_rate")
	bt.connect_node("seek", 0, String(MD.ATTACK_ANIM))
	if ap.has_animation(MD.SLIDE_ANIM):  # the necromancer: the slide pose blended over idle / walk
		var slide := AnimationNodeAnimation.new()
		slide.animation = MD.SLIDE_ANIM
		bt.add_node(String(MD.SLIDE_ANIM), slide)
		bt.add_node("slide_mix", AnimationNodeBlend2.new())
		bt.connect_node("slide_mix", 0, "loco")
		bt.connect_node("slide_mix", 1, String(MD.SLIDE_ANIM))
		bt.connect_node("shot", 0, "slide_mix")
	else:
		bt.connect_node("shot", 0, "loco")
	bt.connect_node("shot", 1, "seek")
	bt.connect_node("output", 0, "shot")
	var tree := AnimationTree.new()
	root.add_child(tree)
	tree.root_node = tree.get_path_to(root)
	tree.anim_player = tree.get_path_to(ap)
	tree.tree_root = bt
	tree.set("parameters/walk_rate/scale", 1.0)
	tree.active = true
	return tree


## A model's scene, added as a child, its walk looping and playing. The first time a model is
## made, its walk's two feet-together times are found (into `stops`).
func _instance(path: String) -> Node3D:
	var root := (load(path) as PackedScene).instantiate() as Node3D
	add_child(root)
	var ap: AnimationPlayer = _anim(root)
	ap.get_animation(MD.WALK_ANIM).loop_mode = Animation.LOOP_LINEAR  # imported as non-looping
	for looped: StringName in [MD.IDLE_ANIM, MD.SLIDE_ANIM]:
		if ap.has_animation(looped):
			ap.get_animation(looped).loop_mode = Animation.LOOP_LINEAR
	ap.play(MD.WALK_ANIM)
	if path.begins_with(MD.TIDE):
		stops[path] = PackedFloat32Array([0.0, ap.current_animation_length * 0.5])
	elif not stops.has(path) and not MD.HEROES.values().has(path):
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


## Bakes a model's walk into BAKE_FRAMES static meshes, then its attack (ATTACK_FRAMES, its first to
## its last pose) and idle (IDLE_FRAMES, one loop) where it has them, one MultiMesh (cap instances) each.
## The pose comes from the model's own AnimationPlayer and Skeleton3D; each vertex is skinned
## on the CPU (Σ weight × bone pose × bind pose), with its normal and tangent.
func _bake(path: String, cap: int) -> Dictionary:
	var root: Node3D = _instance(path)
	var ap: AnimationPlayer = _anim(root)
	var skel := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var mi := skel.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skin: Skin = mi.skin
	var to_root: Transform3D = root.global_transform.affine_inverse() * skel.global_transform
	if path.begins_with(MD.CAST):
		to_root = to_root.rotated(Vector3.UP, PI)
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
	var sets: Dictionary = {MD.WALK_ANIM: [0, MD.BAKE_FRAMES, length]}
	var poses: Array = []  # [animation, time s] of every frame, in frame order
	for f in MD.BAKE_FRAMES:
		poses.append([MD.WALK_ANIM, length * float(f) / float(MD.BAKE_FRAMES)])
	for extra: Array in [[MD.ATTACK_ANIM, MD.ATTACK_FRAMES, false], [MD.IDLE_ANIM, MD.IDLE_FRAMES, true]]:
		if not ap.has_animation(extra[0]):
			continue
		var al: float = ap.get_animation(extra[0]).length
		var cnt: int = extra[1]
		sets[extra[0]] = [poses.size(), cnt, al]
		for f in cnt:
			poses.append([extra[0], al * float(f) / float(cnt if extra[2] else cnt - 1)])
	if path.begins_with(MD.TIDE):
		return _tide_batch(root, mi, bind_bone, to_root, poses, sets, cap)
	var mat: Material = _crowd_material(mi.get_active_material(0) as StandardMaterial3D, "res://shaders/crowd_model.gdshader")
	var frames: Array = []
	# The same poses with fewer triangles for distant crowds.
	var far: Array = []
	var cluster: PackedInt32Array = CrowdLod.clusters(verts, MD.LOD_CELL)
	var far_tris: PackedInt32Array = CrowdLod.far_triangles(src[Mesh.ARRAY_INDEX], cluster)
	var far_map: PackedInt32Array = CrowdLod.remap(far_tris, verts.size())
	for pose: Array in poses:
		if ap.current_animation != pose[0]:
			ap.play(pose[0])
		ap.seek(float(pose[1]), true)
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
		frames.append(_multimesh(_mesh(arrays, mat), cap, null))
		if far_tris.size() > 0:
			far.append(_multimesh(_mesh(CrowdLod.far_arrays(arrays, far_tris, cluster, far_map), mat), cap, null))
	root.queue_free()
	var used: Array = []
	used.resize(frames.size())
	used.fill(0)
	var stand: int = roundi(float(stops[path][0]) / length * float(MD.BAKE_FRAMES)) % MD.BAKE_FRAMES
	var crowd: Dictionary = {"frames": frames, "used": used, "length": length, "stand": stand, "sets": sets, "far": far, "far_used": used.duplicate()}
	crowd["corpse"] = _multimesh((frames[stand] as MultiMesh).mesh, FX.CORPSE_CAP,
			_crowd_material(mi.get_active_material(0) as StandardMaterial3D, "res://shaders/crowd_corpse.gdshader"))
	crowd["corpse_used"] = 0
	return crowd


## Rigid Black Tide crews. Store just three affine rows per joint per pose.
## One near and one simplified batch per kind, irrespective of animation phase.
func _tide_batch(root: Node3D, mi: MeshInstance3D, bones: PackedInt32Array, to_root: Transform3D,
		poses: Array, sets: Dictionary, cap: int) -> Dictionary:
	var ap: AnimationPlayer = _anim(root)
	var skel := mi.get_node(mi.skeleton) as Skeleton3D
	var atlas := Image.create(bones.size() * 3, poses.size(), false, Image.FORMAT_RGBAF)
	for f in poses.size():
		var pose: Array = poses[f]
		if ap.current_animation != pose[0]:
			ap.play(pose[0])
		ap.seek(float(pose[1]), true)
		for j in bones.size():
			var t: Transform3D = to_root * skel.get_bone_global_pose(bones[j]) * mi.skin.get_bind_pose(j)
			for axis in 3:
				atlas.set_pixel(j * 3 + axis, f, Color(t.basis.x[axis], t.basis.y[axis], t.basis.z[axis], t.origin[axis]))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/tide.gdshader")
	mat.set_shader_parameter("poses", ImageTexture.create_from_image(atlas))
	mat.set_shader_parameter("albedo_tex", (mi.get_active_material(0) as StandardMaterial3D).albedo_texture)
	mat.set_shader_parameter("flash_color", FX.HIT_FLASH_COLOR)
	mat.set_shader_parameter("rim_color", MD.ELITE_RIM_COLOR)
	mat.set_shader_parameter("rim_power", MD.ELITE_RIM_POWER)
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var stride: int = joints.size() / tags.size()
	for i in tags.size():
		# Use Godot's imported bind order even if it differs from the original GLB.
		tags[i].x = float(joints[i * stride])
	arrays[Mesh.ARRAY_TEX_UV2] = tags
	arrays[Mesh.ARRAY_BONES] = null
	arrays[Mesh.ARRAY_WEIGHTS] = null
	arrays[Mesh.ARRAY_TANGENT] = null
	var near_mesh: ArrayMesh = _mesh(arrays, mat)
	# Fine trim is tagged per face. Leave the silhouette and articulated joints intact.
	var simple := PackedInt32Array()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in indices.size():
		if tags[indices[i]].y < 0.5:
			simple.append(indices[i])
	var far_mesh: ArrayMesh = near_mesh
	if simple.size() < indices.size():
		arrays[Mesh.ARRAY_INDEX] = simple
		far_mesh = _mesh(arrays, mat)
	root.queue_free()
	return {"atlas": true, "frames": [_multimesh(near_mesh, cap, null)], "used": [0],
			"far": [_multimesh(far_mesh, cap, null)], "far_used": [0], "sets": sets,
			"length": sets[MD.WALK_ANIM][2], "stand": 0,
			"corpse": _multimesh(far_mesh, FX.CORPSE_CAP, null), "corpse_used": 0}


## A static mesh of one surface from `arrays`, drawn with `mat`.
static func _mesh(arrays: Array, mat: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	return mesh


## Shows `n` instances of MultiMesh `mm` and hides its node while n is 0. Every baked model keeps dozens of
## MultiMeshes (one per pose, near and far) that are empty on most frames; left visible, a thousand-odd empty ones
## made the Web build draw the whole world in the fog colour once enough models were baked (Dec 8, 2026).
static func _show(mm: MultiMesh, n: int) -> void:
	mm.visible_instance_count = n
	(mm.get_meta("mmi") as MultiMeshInstance3D).visible = n > 0


## A MultiMesh of `cap` instances of `mesh` with per-instance colour and custom data, in its own
## MultiMeshInstance3D child (material `override` if not null), none shown yet.
func _multimesh(mesh: Mesh, cap: int, override: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true  # tint for gilded elites
	mm.use_custom_data = true  # hit flash, edge glow, opacity
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visible = false  # see _show(): an empty one stays out of the render list
	mm.set_meta("mmi", mmi)
	mmi.material_override = override
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-200, -100, -200), Vector3(400, 300, 400))  # instances roam the whole map
	add_child(mmi)
	return mm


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
