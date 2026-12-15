## Headless check of route geometry, feature alignment, atlas marks and map cache boundaries.
extends SceneTree

## Stage dressing code under test.
const Trails := preload("res://scripts/view/trail_art.gd")
## Styles keyed by stage ID.
const D := preload("res://scripts/data/trail_data.gd")
## Failure count for the process exit status.
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	var count: int = 0
	var chart := FullMap.new()
	root.add_child(chart)
	for seed_value: int in [37, 1, 731]:
		for depth in range(1, 4):
			for act in 2:
				var sim := Sim.new(seed_value, depth, {}, act)
				var g: Ground = sim.ground
				var stage: String = sim.stage["id"]
				var state: int = sim.map_rng.state
				var original: Array[Dictionary] = g.features.duplicate(true)
				var runs: Array[Dictionary] = Trails.routes(g)
				var exits: int = 0
				_check(D.STYLES.has(stage), stage + " has no style")
				_check(not runs.is_empty(), stage + " has no routes")
				for run: Dictionary in runs:
					var start: Vector2 = run.start
					var dir: Vector2 = run.dir
					var length: float = run.length
					var end: Vector2 = start + dir * length
					_check(dir.is_normalized() and length > 0 and float(run.width) > 0, stage + " invalid bounds")
					_check(maxf(start.length(), end.length()) < g.rim_start, stage + " route leaves floor")
					_check(Trails.occupied(start.lerp(end, 0.5), runs), stage + " missing clutter clearance")
					if run.kind == "whirlpool":
						exits += 1
						var whirl: Dictionary = g.features[0]
						var phase: float = (dir.angle() - float(whirl.heading)) * float(whirl.lanes)
						_check(cos(phase) > 0.9999 and start.length() < end.length(), "Exit outside clear lane")
					elif run.kind == "gap":
						var found: bool = false
						for feature: Dictionary in g.features:
							if feature.kind == "gap" and feature.top == start:
								found = is_equal_approx(length, float(feature.kick_len))
						_check(found, "Gap extends past take-off")
				_check(exits == (3 if stage == "maelstrom" else 0), stage + " wrong exit count")
				var parent := Node3D.new()
				Trails.build(parent, g, runs, D.STYLES[stage])
				var mesh: MeshInstance3D = parent.get_node("TrailMarkers")
				_check(parent.get_child_count() == 1 and mesh.mesh.get_surface_count() == 1, stage + " marker batching")
				_check(mesh.get_aabb().is_finite() and mesh.get_aabb().has_volume(), stage + " bad marker bounds")
				parent.free()
				if seed_value == 37:
					var previous: ImageTexture = chart.terrain
					chart.update(sim, true)
					_check(chart.terrain != previous, "Map did not refresh across acts or stages")
					var held: ImageTexture = chart.terrain
					chart.update(sim, true)
					_check(held == chart.terrain, "Map regenerated on a held key")
				_check(original == g.features and sim.map_rng.state == state, stage + " changed simulation")
				count += runs.size()
	chart.free()
	print("trail check: stages=6 seeds=3 routes=", count, " failures=", failures)
	quit(1 if failures else 0)
