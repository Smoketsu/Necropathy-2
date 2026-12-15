## Black Tide rendering regression and CPU submission benchmark. Run with
## godot --headless --script res://scripts/test/tide_check.gd
extends SceneTree

## Roster, model bindings and simultaneous enemy limit.
const E := preload("res://scripts/data/enemy_data.gd")
const MD := preload("res://scripts/data/model_data.gd")
const C := preload("res://scripts/data/combat_data.gd")
## Total failed expectations, reported on exit.
var failures: int = 0


## Use the Web first-use path even on desktop.
class Probe extends WorldModels:
	func _ready() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var sources: Array[PackedScene] = []
	var models := Probe.new()
	root.add_child(models)
	var swarm := EnemySwarm.new()
	var ground := Ground.new()
	var crew: Array[int] = []
	var slots: Array[int] = []
	var crab: int = -1
	var gorran: int = -1
	for k in E.KINDS.size():
		var row: Dictionary = E.KINDS[k]
		if row.get("act", "") != "black_tide":
			continue
		var binding: Array = models.kind_model[k]
		_check(not binding.is_empty(), row.id)
		if binding.is_empty():
			continue
		_check(binding[0] == MD.TIDE + row.id + ".glb", row.id)
		var boss: bool = row.get("boss", false) or row.get("miniboss", false)
		_check(binding[1] == ("skinned" if boss else "baked"), row.id + " mode")
		if not boss:
			crew.append(k)
		sources.append(load(binding[0]) as PackedScene)
		var node: Node = sources.back().instantiate()
		var player := node.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for clip: StringName in [MD.WALK_ANIM, MD.ATTACK_ANIM, MD.IDLE_ANIM]:
			_check(player.has_animation(clip), row.id + " " + String(clip))
		node.free()
		slots.append(swarm.spawn(k, 0, 0, 10, 1, 1, 0.5, 1.0, ground))
		if row.id == "hull_crab":
			crab = slots.back()
		if row.id == "gorran":
			gorran = k
	_check(slots.size() == 19 and crew.size() == 13, "roster")
	# The Web roster preview places three copies of each miniboss around the player.
	for extra in 2:
		slots.append(swarm.spawn(gorran, 0, 0, 10, 1, 1, 0.5, 1.0, ground))
	var gun := CovenantKit.new()
	gun.mode[0] = CovenantKit.AIM
	gun.timer[0] = 0.2
	_check(is_equal_approx(WorldSprites.strike_time(gun, 0), 0.2), "aim warning")
	while slots.size() < C.ALIVE_CAP:
		slots.append(swarm.spawn(crew[slots.size() % crew.size()], 0, 0, 10, 1, 1, 0.5, 1.0, ground))
	var started: int = Time.get_ticks_usec()
	for frame in 121:
		models.begin(1.0 / 60.0)
		for i: int in slots:
			var pos := Vector3(float(i % 8), 0, 4 if i % 2 == 0 else MD.LOD_DISTANCE + 10)
			var shown: bool = models.put_enemy(swarm, i, pos, Vector3.ZERO, 0.2 if frame == 0 else -1.0, Vector2.RIGHT if i == crab else Vector2.ZERO)
			_check(shown, "missing enemy")
		models.finish()
		if frame == 0:
			_check(is_equal_approx(models.slot_yaw[crab], -PI / 2), "shell facing")
			_check(models.skinned_used[MD.TIDE + "gorran.glb"] == 3, "three visible minibosses")
			_check(models.strike_at[crab] > models.view_t, "timed strike")
			print("First submission including 19 rigs: %.2f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
			await process_frame
			started = Time.get_ticks_usec()
	var ms: float = (Time.get_ticks_usec() - started) / 120000.0
	_check(models.crowds.size() == 13 and models.skinned.size() == 6, "rig counts")
	var full: int = 0
	var reduced: int = 0
	var total: int = 0
	for path: String in models.crowds:
		var batch: Dictionary = models.crowds[path]
		_check(batch.frames.size() == 1 and batch.far.size() == 1, path + " batches")
		var close: MultiMesh = batch.frames[0]
		var far: MultiMesh = batch.far[0]
		_check(close.visible_instance_count > 0 and far.visible_instance_count > 0, path + " LOD")
		_check(close.get_instance_transform(0).is_finite(), path + " transform")
		full += close.mesh.surface_get_array_index_len(0) / 3
		reduced += far.mesh.surface_get_array_index_len(0) / 3
		total += close.visible_instance_count + far.visible_instance_count
	_check(reduced < full and total == C.ALIVE_CAP - 8, "distance and crowd counts")
	for path: String in models.skinned:
		var state: Dictionary = models.skinned[path][0]
		_check(state.root.visible and state.root.transform.is_finite() and state.atk_end > 0.0, path + " attack")
	await process_frame
	models.begin(0.016)
	models.finish()
	var fallen: int = 0
	for batch: Dictionary in models.crowds.values():
		fallen += int(batch.corpse_used)
	_check(fallen > 0, "crowd corpses")
	models.free()
	print("Black Tide: %d bodies, %.3f ms/frame headless CPU, %d near / %d far triangles across 13 kinds, %d failures" %
			[slots.size(), ms, full, reduced, failures])
	quit(1 if failures else 0)
