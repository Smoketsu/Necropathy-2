## Run with godot --headless --script res://scripts/test/cast_check.gd.
## Exercise the live view's slot swaps and animation paths, including all 40 posts.
extends SceneTree

## Model bindings and clip names.
const MD := preload("res://scripts/data/model_data.gd")
## Expected form pairs in the original gallery.
const Catalog := preload("res://assets/models/atelier/catalog.gd")
## Failures collected across all figures.
var failures: int = 0


## Only bake enemies under test, as on Web.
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
	# Keep source meshes alive while the dummy renderer tears down instances.
	var sources: Array[PackedScene] = []
	for key: String in Catalog.PATHS:
		sources.append(load(MD.CAST + key + ".glb") as PackedScene)
	var ground := Ground.new()
	var motor := NecroMotor.new(ground, Vector3.ZERO)
	for row: Dictionary in CharacterData.ROWS:
		var view := Probe.new()
		root.add_child(view)
		view.hero_id = row["id"]
		view.begin(0.016)
		_check(view.put_player(motor, Vector3.ZERO, 0.0, true), view.hero_id)
		view.player_tree.advance(0.16)
		_check(view.player_tree.is_active() and not view.hero_materials.is_empty(), "hero tree")
		motor.sliding = true
		view.put_player(motor, Vector3.ZERO, 1.0)
		view.player_tree.advance(0.16)
		motor.sliding = false
		_check(view._anim(view.player).has_animation(MD.SLIDE_ANIM), "missing slide")
		view.finish()
		view.free()
	var models := Probe.new()
	root.add_child(models)
	var swarm := EnemySwarm.new()
	models.begin(0.016)
	var enemies: int = 0
	for k in EnemyData.KINDS.size():
		var id: String = EnemyData.KINDS[k]["id"]
		if id in ["footman", "elite_footman", "purifier", "elite_purifier", "templar"]:
			var i: int = swarm.spawn(k, 0, 0, 10, 1, 1, 0.5, 1.0, ground)
			_check(models.put_enemy(swarm, i, Vector3.ZERO, Vector3.FORWARD), id)
			var crowd: Dictionary = models.crowds[MD.ENEMY_MODELS[id][0]]
			_check(crowd["frames"].size() == MD.BAKE_FRAMES + MD.IDLE_FRAMES + MD.ATTACK_FRAMES, id + " poses")
			_check(not crowd["far"].is_empty() and crowd.has("corpse"), id + " LOD")
			enemies += 1
	_check(enemies == 5 and models.crowds.size() == 3, "elite reuse")
	var ids: Array = Catalog.EVOLUTIONS.keys()
	for id: String in ids:
		for evo: bool in [false, true]:
			_check(models.put_ghost(id, 0, Vector3.ZERO, Vector2.UP, 0, evo), id)
			var rig := models.ghosts[0]
			_check(rig.form == (Catalog.EVOLUTIONS[id] if evo else id), id + " form")
			_check(rig.animator.current_animation == MD.IDLE_ANIM, id + " idle")
			models.put_ghost(id, 0, Vector3.ZERO, Vector2.UP, 5, evo)
			_check(rig.animator.current_animation == MD.WALK_ANIM, id + " walk")
			models.put_ghost(id, 0, Vector3.ZERO, Vector2.UP, 5, evo, 0.0)
			_check(rig.animator.current_animation == MD.ATTACK_ANIM, id + " contact")
			_check(rig.get_child_count() == 1 and rig.transform.is_finite(), id + " swap")
	models.warder = true
	models.put_ghost("grave_mender", 0, Vector3.ZERO, Vector2.UP, 0, false)
	_check(models.ghosts[0].form == "crypt_warder", "alternate")
	models.put_ghost("grave_mender", 0, Vector3.ZERO, Vector2.UP, 0, true)
	_check(models.ghosts[0].form == "profane_bishop", "alternate evolution")
	models.finish()
	var started: int = Time.get_ticks_usec()
	for frame in 120:
		models.begin(1.0 / 60.0)
		for i in HostData.ARMY_CAP:
			models.put_ghost(ids[i % ids.size()], i, Vector3.ZERO, Vector2.UP, 5, i % 2 == 0)
		models.finish()
		if frame == 0:
			started = Time.get_ticks_usec()
	var ms: float = (Time.get_ticks_usec() - started) / 119000.0
	await process_frame
	models.begin(0.016)
	models.finish()
	for rig in models.ghosts:
		_check(not rig.visible, "vacated slot")
	models.free()
	print("cast: 4 heroes, %d pairs, 1 alternate, %d enemy rows, %d slots, %.3f ms/frame CPU (headless), %d failures" %
			[ids.size(), enemies, HostData.ARMY_CAP, ms, failures])
	quit(1 if failures else 0)
