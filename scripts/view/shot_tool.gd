## ShotTool: a screenshot helper for documentation (testing only, never in a normal run). With
## `-- --shot=FILE.png` the view saves one frame to FILE.png after `--shot-after=S` real seconds
## (default 2) and quits. `--shot-cam=x,y,z,tx,ty,tz` puts a free camera at (x, y, z) looking at
## (tx, ty, tz) instead of the chase camera; `--shot-nofog` turns the fog off (a whole-map view);
## `--shot-ride=x,z,heading,speed` starts the necromancer at (x, z) sliding along `heading` (rad,
## 0 = +x) at `speed` m/s with slide held and no other input (no bot), to catch a ride on a
## feature with the chase camera. `--shot-every=S` (with `--shot=FILE.png`) instead saves a frame every S
## real seconds while the stage's boss lives, named FILE_<stage s>_<newest strike tag>_<warn|burn>.png (or _none), and quits
## after `--shot-after` seconds (boss documentation shots); `--shot-boss-hp=F` drops the boss to F of its
## HP when it arrives (to see a later phase) and `--shot-god` keeps the necromancer alive. View only: the sim is stepped as in any run.
class_name ShotTool
extends RefCounted

## Where the frame is saved ("" = no shot).
var path: String = ""
## Real seconds after the run starts at which the frame is saved, s.
var after: float = 2.0
## Free camera position and look-at point (used when has_cam).
var cam_pos: Vector3 = Vector3.ZERO
## See cam_pos.
var cam_at: Vector3 = Vector3.ZERO
## True when --shot-cam was given.
var has_cam: bool = false
## True when --shot-nofog was given.
var no_fog: bool = false
## True when --shot-ride was given.
var ride: bool = false
## The ride's start (x, z), heading (rad) and speed (m/s).
var ride_row: PackedFloat32Array = PackedFloat32Array()
## Real seconds since the run started, s.
var age: float = 0.0
## `--shot-every`: real seconds between boss frames (0 = one frame at `after`), s.
var every: float = 0.0
## Real seconds until the next boss frame may be saved, s.
var every_left: float = 0.0
## `--shot-boss-hp`: share of its HP the boss is dropped to when it arrives, 0..1 (-1 = untouched).
var boss_hp: float = -1.0
## True once boss_hp has been applied.
var boss_hp_done: bool = false
## `--shot-god`: the necromancer takes no damage (Sim.god) during the shot.
var god: bool = false


## Reads the --shot options from the command line (path stays "" without --shot).
static func from_args(args: PackedStringArray) -> ShotTool:
	var s := ShotTool.new()
	for a: String in args:
		if a.begins_with("--shot="):
			s.path = a.get_slice("=", 1)
		elif a.begins_with("--shot-after="):
			s.after = float(a.get_slice("=", 1))
		elif a.begins_with("--shot-cam="):
			var v: PackedFloat64Array = a.get_slice("=", 1).split_floats(",")
			s.cam_pos = Vector3(v[0], v[1], v[2])
			s.cam_at = Vector3(v[3], v[4], v[5])
			s.has_cam = true
		elif a.begins_with("--shot-ride="):
			s.ride_row = PackedFloat32Array(Array(a.get_slice("=", 1).split_floats(",")))
			s.ride = true
		elif a.begins_with("--shot-every="):
			s.every = float(a.get_slice("=", 1))
		elif a.begins_with("--shot-boss-hp="):
			s.boss_hp = float(a.get_slice("=", 1))
		elif a == "--shot-god":
			s.god = true
		elif a == "--shot-nofog":
			s.no_fog = true
	return s


## Puts the necromancer on its ride (call once, after the sim is made).
func start(sim: Sim) -> void:
	sim.god = god
	if not ride:
		return
	var m: NecroMotor = sim.motor
	m.pos = Vector3(ride_row[0], sim.ground.height(ride_row[0], ride_row[1]), ride_row[1])
	m.vel = Vector3(cos(ride_row[2]), 0.0, sin(ride_row[2])) * ride_row[3]


## The input of a ride tick: slide held, facing the velocity.
func ride_input(sim: Sim, inp: PlayerInput) -> PlayerInput:
	var v := Vector2(sim.motor.vel.x, sim.motor.vel.z)
	inp.slide_held = true
	inp.jump_held = false
	inp.move = Vector2.ZERO
	if v.length() > 0.1:
		inp.yaw = atan2(-v.x, -v.y)
	return inp


## Per frame: moves the free camera if any; saves the frame and quits when it is time.
func update(main: Node3D, cam: Camera3D, delta: float) -> void:
	if has_cam:
		cam.global_position = cam_pos
		cam.look_at(cam_at, Vector3.UP)
		cam.far = 2000.0
	age += delta
	if every > 0.0 and age < after:
		every_left -= delta
		var sim: Sim = main.get("sim")
		var boss: BossKit = sim.stage_boss()
		if boss_hp >= 0.0 and not boss_hp_done and boss != null and boss.boss_slot(sim) >= 0:
			boss_hp_done = true
			sim.swarm.hp[boss.slot] = sim.swarm.hp_max[boss.slot] * boss_hp
		if every_left <= 0.0 and boss != null and boss.boss_slot(sim) >= 0:
			every_left = every
			var tag: String = "none"
			if not boss.strikes.is_empty():
				var s: Dictionary = boss.strikes[-1]
				tag = "%s_%s" % [s["tag"], "burn" if s["landed"] else "warn"]
			var f: String = "%s_%05.1f_%s.png" % [path.get_basename(), sim.stage_t(), tag]
			main.get_viewport().get_texture().get_image().save_png(f)
		return
	if age >= after:
		var img: Image = main.get_viewport().get_texture().get_image()
		if every <= 0.0:
			img.save_png(path)
			print("shot: saved %s" % path)
		path = ""
		main.get_tree().quit()
