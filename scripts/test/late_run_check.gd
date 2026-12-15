## Headless late-run replay. Time only the hot simulation and view submissions,
## excluding cold rig loads. This measures CPU work, not device frame rate.
extends SceneTree

## Capacity and fixed timestep for this fixture.
const C := preload("res://scripts/data/combat_data.gd")
const H := preload("res://scripts/data/host_data.gd")
const DT := preload("res://scripts/data/movement_data.gd").TICK
## Warm frames per loadout.
const FRAMES := 180
## Failed expectations across both test cases.
var failures: int = 0


## Exercise the on-demand bake path used on the Web.
class Probe extends WorldModels:
	func _ready() -> void:
		pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Keep imported sources alive while the dummy renderer releases the instances.
	var keep: Array[PackedScene] = []
	for folder: String in ["res://assets/models/props/", "res://assets/models/cast/"]:
		for path: String in DirAccess.get_files_at(folder):
			if path.ends_with(".glb"):
				keep.append(load(folder + path))
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	_fight(camera, ["skeleton_warrior", "skeleton_mage", "skeleton_archer", "bone_hounds"])
	_fight(camera, ["shadow_bolt", "soul_chains", "orb_shield", "shadow_blast"])
	print("late_run: %d failures" % failures)
	quit(int(failures != 0))


func _fight(camera: Camera3D, ids: Array) -> void:
	var sim := Sim.new(19, 3, {"weapons": ids}, 1)
	sim.god = true
	sim.fx = FxEvents.new()
	sim.stats.add(StatData.Stat.GHOST_COUNT, 8, 0)
	for id: String in ids:
		DebugCheats.weapon_up(sim, id, 19)
		if not DebugCheats.force_evolve(sim, id):
			failures += 1
	var hero := sim.motor.pos
	camera.position = hero + Vector3(0, 5, 9)
	camera.look_at(hero)
	var sprites := WorldSprites.new()
	var models := Probe.new()
	var fx := WorldFx.new()
	var cues := preload("res://scripts/view/combat_cues.gd").new()
	var marks := HazardMarks.new()
	for node: Node in [sprites, models, fx, cues, marks]:
		root.add_child(node)
	sprites.models = models
	sprites.player_pos = hero
	sprites.ring_pos = hero
	# Same terrain triangles as the view over the test radius.
	var hs := PackedFloat32Array()
	var q: float = WorldData.MESH_QUAD
	var n: int = 64
	var lo: float = -0.5 * n * q
	for zi in n + 1:
		for xi in n + 1:
			hs.append(sim.ground.height(lo + xi*q, lo + zi*q))
	marks.bind_surface(sim.ground, hs, n, lo, q)
	var input := PlayerInput.new()
	var kind: int = sim.spawner.kind_index("hull_crab")
	for i in C.ALIVE_CAP:
		var at := Vector2(hero.x, hero.z) + Vector2.from_angle(i * 2.4) * (3.0 + i % 30)
		sim.spawner.spawn_at(sim, kind, at, 10000)
	var costs: Array[int] = []
	var peak: int = 0
	var tells: int = 0
	for frame in FRAMES + 1:
		var start: int = Time.get_ticks_usec()
		sim.step(input)
		sprites.update(sim, DT, Vector3.RIGHT, 1, true)
		fx.update(sim, sprites, DT)
		marks.update(sim)
		cues.update(sim, camera, hero)
		if frame > 0:
			costs.append(Time.get_ticks_usec() - start)
		peak = maxi(peak, fx.drawn)
		tells = maxi(tells, cues.slots.size())
	costs.sort()
	print("%s: enemies=%d ghosts=%d evolved=%d effects_peak=%d cues_peak=%d CPU median=%.2f ms p95=%.2f ms" % [
		ids[0], sim.swarm.count, sim.host.size(), ids.size(), peak, tells,
		costs[FRAMES / 2] / 1000.0, costs[int(FRAMES * 0.95)] / 1000.0])
	if sim.swarm.count != C.ALIVE_CAP or sim.nan_ticks or peak == 0 or tells > UiData.CUE_LIMIT:
		failures += 1
	if ids.has("skeleton_warrior") and sim.host.size() != H.ARMY_CAP:
		failures += 1
	for node: Node in [sprites, models, fx, cues, marks]:
		node.free()
