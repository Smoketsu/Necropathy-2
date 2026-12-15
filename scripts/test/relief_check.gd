## Ride the actual seeded maps with NecroMotor, starting at normal run speed with only slide held.
extends SceneTree

const M := preload("res://scripts/data/movement_data.gd")
const MD := preload("res://scripts/data/map_data.gd")
## Number of failed checks, reported as a nonzero process exit.
var failures: int = 0
## Number of uninterrupted downhill rides tested.
var rides: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


## Follow a single straight descent to the foot before any kicker. No dash, hops or steering.
func _ride(g: Ground, start: Vector2, dir: Vector2, distance: float, label: String) -> float:
	var motor := NecroMotor.new(g, Vector3(start.x, 0.0, start.y))
	motor.vel = Vector3(dir.x, 0.0, dir.y) * M.RUN_SPEED
	var input := PlayerInput.new()
	input.slide_held = true
	input.yaw = atan2(-dir.x, -dir.y)
	var travelled: float = 0.0
	var drift: float = 0.0
	var steepest: float = 0.0
	for tick in int(30.0 / M.TICK):
		var xy := Vector2(motor.pos.x, motor.pos.z)
		steepest = maxf(steepest, g.gradient(xy.x, xy.y).length())
		motor.step(input)
		var delta := Vector2(motor.pos.x, motor.pos.z) - start
		travelled = delta.dot(dir)
		drift = maxf(drift, absf(dir.cross(delta)))
		if travelled >= distance or motor.speed() < M.SLIDE_MIN_SPEED:
			break
	rides += 1
	_check(travelled >= distance and motor.speed() > M.RUN_SPEED and drift < 3.0 and steepest <= MD.RIDE_GRADE + 0.01,
			"%s at %.1f/%.1f m, %.2f m/s, drift %.2f, grade %.3f" % [label, travelled, distance, motor.speed(), drift, steepest])
	return motor.speed()


func _run() -> void:
	var seeds: Array[int] = [37, 1, 731]
	if "--extended" in OS.get_cmdline_user_args():
		seeds.append_array(range(2, 16))
	for seed_value: int in seeds:
		for j in 6:
			var sim := Sim.new(seed_value, 1 + j % 3, {}, int(j / 3.0))
			var g: Ground = sim.ground
			var label: String = "%d %s" % [seed_value, sim.stage.id]
			var speeds := PackedFloat32Array()
			for f: Dictionary in g.features:
				if f.kind in ["line", "ramp", "halfpipe"]:
					speeds.append(_ride(g, f.top, f.dir, f.length, label + " " + f.kind))
				elif f.kind == "whirlpool":
					for k in int(f.lanes):
						var axis: Vector2 = f.dir.rotated(TAU * k / float(f.lanes))
						speeds.append(_ride(g, f.top + axis * float(f.radius), -axis, float(f.radius) - float(f.floor), label + " lane"))
			_check(not speeds.is_empty(), label + " lacks a descent")
			for a: Vector3 in g.arenas:
				for k in 16:
					var p := Vector2(a.x, a.y) + Vector2.from_angle(k * TAU / 16.0) * a.z
					_check(absf(g.hill_height(p.x, p.y)) < 0.015, label + " area encroachment")
			for o: MapObject in sim.objects:
				_check(absf(o.pos.y - g.height(o.pos.x, o.pos.z)) < 0.001, label + " misplaced object")
			speeds.sort()
			print("%s: %d rides, %.2f to %.2f m/s at the foot" % [label, speeds.size(), speeds[0], speeds[-1]])
	print("relief check: rides=", rides, " failures=", failures)
	quit(1 if failures else 0)
