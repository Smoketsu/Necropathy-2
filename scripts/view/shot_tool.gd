## ShotTool: a screenshot helper for documentation (testing only, never in a normal run). With
## `-- --shot=FILE.png` the view saves one frame to FILE.png after `--shot-after=S` real seconds
## (default 2) and quits. `--shot-cam=x,y,z,tx,ty,tz` puts a free camera at (x, y, z) looking at
## (tx, ty, tz) instead of the chase camera; `--shot-nofog` turns the fog off (a whole-map view);
## `--shot-ride=x,z,heading,speed` starts the necromancer at (x, z) sliding along `heading` (rad,
## 0 = +x) at `speed` m/s with slide held and no other input (no bot), to catch a ride on a
## feature with the chase camera. `--shot-every=S` (with `--shot=FILE.png`) instead saves a frame every S
## real seconds while the stage's boss lives, named FILE_<stage s>_<newest strike tag>_<warn|burn>.png (or _none), and quits
## after `--shot-after` seconds (boss documentation shots); `--shot-boss-hp=F` drops the boss to F of its
## HP when it arrives (to see a later phase) and `--shot-god` keeps the necromancer alive. `--shot-evo=card` stages a Mastered Shadow Bolt (and a Lv 30 Bone Spear,
## two-digit levels on the HUD) with a level-up owed, so the gold Evolve card shows; `--shot-evo=altar`
## stages a Ready Shadow Bolt and starts the nearest Evolution Altar's challenge with the necromancer at it
## (the stand-in levels go through DebugCheats, so the HUD shows DEBUG; no XP is gained in the altar scene).
## `--shot-spell=ID` (or `ID:evo`) stages weapon ID at Lv 8 (evolved with `:evo`), no XP, and a ring of tough
## footmen around the necromancer (the M2 spell shots; Bone Mines gets a trail of armed mines, Corpse Explosion a few
## ordinary footmen to kill).
## `--shot-kinds=a,b` stages three of each enemy kind a, b (one for a boss) tough, nearly still and pulled in
## to a few metres, spawns off, XP off, the necromancer unhurt (documentation shots of the models).
## `--shot-class=a,b` stages summon classes a, b at Lv 8 (`--shot-class-evo` evolves them), turns the spawn
## timeline off and XP off, keeps the necromancer alive and puts a ring of Crimson Footmen around him every
## CLASS_WAVE_EVERY s (documentation shots of the later classes and their synergies). `--shot-world=` stages the
## world content of Dec 7, 2026 (see `world`). View only otherwise: the sim is
## stepped as in any run.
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
## `--shot-evo=` staging: "card", "altar" or "" (none).
var evo: String = ""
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
## `--shot-spell=`: the weapon id to stage at Lv 8 ("" = none), and whether to evolve it.
var spell: String = ""
## `--shot-kinds=`: enemy kind ids staged around the necromancer (empty = none).
var kinds: PackedStringArray = PackedStringArray()
## Share of its spawn distance a staged `--shot-kinds` enemy is pulled in to, 0..1 (testing only).
const KINDS_PULL: float = 0.3
## See spell.
var spell_evo: bool = false
## `--shot-class=`: summon class ids staged at Lv 8 (empty = none).
var classes: PackedStringArray = PackedStringArray()
## `--shot-class-evo`: the staged classes are evolved.
var classes_evo: bool = false
## Real seconds until the next staged footman ring, s.
var wave_left: float = 0.0
## Real seconds between two staged footman rings, s (testing only).
const CLASS_WAVE_EVERY: float = 3.0  # TUNING (not in GDD), test only
## `--shot-world=`: the world-content scene to stage ("" = none): an enemy kind id (six of it 9 m ahead, tough and
## slowed), "cairn" (beside a Challenge Cairn, its pack woken), "bell" (beside a Soul Bell, rung over a field of
## crystals BELL_LEAD s before the frame), "ferryman" (his shop open), "ferry_view" / "cairn_view" (standing by him / it) or "map" (the full map held open). The necromancer cannot be hurt.
var world: String = ""
## `--shot-world=bell`: the bell is rung this long before the frame, so its crystals are caught in flight, s (test only).
const BELL_LEAD: float = 0.35  # TUNING (not in GDD), test only
## Footmen in one staged ring, count (testing only).
const CLASS_WAVE_SIZE: int = 14  # TUNING (not in GDD), test only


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
		elif a.begins_with("--shot-spell="):
			var v2: String = a.get_slice("=", 1)
			s.spell = v2.get_slice(":", 0)
			s.spell_evo = v2.ends_with(":evo")
		elif a.begins_with("--shot-evo="):
			s.evo = a.get_slice("=", 1)
		elif a.begins_with("--shot-class="):
			s.classes = a.get_slice("=", 1).split(",")
		elif a.begins_with("--shot-kinds="):
			s.kinds = a.get_slice("=", 1).split(",")
		elif a.begins_with("--shot-world="):
			s.world = a.get_slice("=", 1)
		elif a == "--shot-class-evo":
			s.classes_evo = true
		elif a == "--shot-nofog":
			s.no_fog = true
	return s


## Puts the necromancer on its ride, or stages the --shot-evo scene (call once, after the sim is made).
func start(sim: Sim) -> void:
	sim.god = god
	const R := preload("res://scripts/data/run_data.gd")
	if evo == "card" or evo == "altar":
		var card: bool = evo == "card"
		DebugCheats.weapon_up(sim, "shadow_bolt", (R.EVO_MASTERED_WEAPON if card else R.EVO_READY_WEAPON) - 1)
		DebugCheats.tome_up(sim, "attack_speed", R.EVO_MASTERED_TOME if card else R.EVO_READY_TOME)
		DebugCheats.weapon_up(sim, "bone_spear")
		DebugCheats.weapon_up(sim, "bone_spear", 29)
		if card:
			sim.level_ups.pending += 1
		else:
			sim.stats.add(StatData.Stat.XP_GAIN, 0.0, -1.0)  # no XP while staged: no level-up screen covers the challenge
			for o: MapObject in sim.objects:
				if o is EvoAltar:
					sim.motor.pos = o.pos + Vector3(4.0, 0.0, 0.0)
					sim.motor.pos.y = sim.ground.height(sim.motor.pos.x, sim.motor.pos.z)
					(o as EvoAltar).start(sim)
					break
	if spell != "":
		DebugCheats.weapon_up(sim, spell)
		DebugCheats.weapon_up(sim, spell, R.EVO_READY_WEAPON - 1)
		if spell_evo:
			DebugCheats.force_evolve(sim, spell)
		sim.stats.add(StatData.Stat.XP_GAIN, 0.0, -1.0)  # no level-up screen covers the shot
		DebugCheats.spawn(sim, "footman", 36)
		for i in sim.swarm.hp.size():
			if sim.swarm.alive[i] == 1:
				sim.swarm.hp[i] *= 30.0  # tough, so they live to be seen
				sim.swarm.speed[i] *= 0.05  # and nearly still, so they stay spread around him
				if spell in ["flaming_sword", "heros_fist"]:  # a short reach: pull the ring in to 3-5 m
					var m0: Vector3 = sim.motor.pos
					sim.swarm.xs[i] = m0.x + (sim.swarm.xs[i] - m0.x) * 0.5
					sim.swarm.zs[i] = m0.z + (sim.swarm.zs[i] - m0.z) * 0.5
		_stage_last_six(sim)
	for id: String in classes:
		DebugCheats.weapon_up(sim, id)
		DebugCheats.weapon_up(sim, id, R.EVO_READY_WEAPON - 1)
		if classes_evo:
			DebugCheats.force_evolve(sim, id)
	if not classes.is_empty():
		sim.god = true
		DebugCheats.set_spawns_off(sim, true)
		sim.stats.add(StatData.Stat.XP_GAIN, 0.0, -1.0)  # no XP while staged: no level-up screen covers the shot
	if not kinds.is_empty():
		sim.god = true
		DebugCheats.set_spawns_off(sim, true)
		sim.stats.add(StatData.Stat.XP_GAIN, 0.0, -1.0)
		for id2: String in kinds:
			DebugCheats.spawn(sim, id2, 3)
		var m1: Vector3 = sim.motor.pos
		for i in sim.swarm.hp.size():
			if sim.swarm.alive[i] == 1:
				sim.swarm.hp[i] *= 30.0
				sim.swarm.speed[i] *= 0.03
				sim.swarm.xs[i] = m1.x + (sim.swarm.xs[i] - m1.x) * KINDS_PULL
				sim.swarm.zs[i] = m1.z + (sim.swarm.zs[i] - m1.z) * KINDS_PULL
	if world != "":
		_stage_world(sim)
	if not ride:
		return
	var m: NecroMotor = sim.motor
	m.pos = Vector3(ride_row[0], sim.ground.height(ride_row[0], ride_row[1]), ride_row[1])
	m.vel = Vector3(cos(ride_row[2]), 0.0, sin(ride_row[2])) * ride_row[3]


## Stages the --shot-world scene (testing only; through DebugCheats and the objects' own methods).
func _stage_world(sim: Sim) -> void:
	sim.god = true
	DebugCheats.set_spawns_off(sim, true)
	sim.stats.add(StatData.Stat.XP_GAIN, 0.0, -1.0)  # no level-up screen covers the shot
	var m: NecroMotor = sim.motor
	var f := Vector3(m.facing.x, 0.0, m.facing.y)
	var k: int = sim.spawner.kind_index(world)
	if k >= 0:
		for j in 6:
			var side := Vector3(-f.z, 0.0, f.x) * (float(j) - 2.5) * 1.8
			var q: Vector3 = m.pos + f * 9.0 + side
			var i: int = sim.spawner.spawn_at(sim, k, Vector2(q.x, q.z))
			if i >= 0:
				sim.swarm.hp[i] *= 50.0
				sim.swarm.speed[i] *= 0.1
				var kit := sim.spawner.behaviours[k] as CovenantKit
				if kit != null:
					kit.base_speed[i] *= 0.1  # its walk after an attack, slowed too
		return
	var want: String = {"pact": "PactAltar", "vault": "RibVault", "cairn": "ChallengeCairn", "bell": "SoulBell", "ferryman": "Ferryman", "ferry_view": "Ferryman", "cairn_view": "ChallengeCairn"}.get(world, "")
	for o: MapObject in sim.objects:
		if o.get_script().get_global_name() != want:
			continue
		m.pos = o.pos - f * 6.0
		if o is RibVault:
			m.facing = (o as RibVault).axis
			m.pos = o.pos - Vector3(m.facing.x, 0, m.facing.y) * 14.5
		m.pos.y = sim.ground.height(m.pos.x, m.pos.z)
		if o is ChallengeCairn and world == "cairn":
			(o as ChallengeCairn).start(sim)
			for i in sim.swarm.hp.size():
				sim.swarm.hp[i] *= 50.0
		elif o is SoulBell:
			for n in 200:
				var a: float = float(n) * 2.39996
				var r: float = 4.0 + 0.9 * sqrt(float(n)) * 3.0
				sim.pickups.drop(Pickups.CRYSTAL, Vector3(m.pos.x + cos(a) * r, 0.0, m.pos.z + sin(a) * r), 1.0)
			sim.gold = 0
		elif o is Ferryman and world == "ferryman":
			sim.gold = 160
			o.interact(sim)
		return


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
	if world == "map":
		main.get("hud").force_map = true
	if world == "bell" and age > after - BELL_LEAD:
		var sim0: Sim = main.get("sim")
		for o: MapObject in sim0.objects:
			if o is SoulBell and not (o as SoulBell).rung:
				o.interact(sim0)  # rung late, so the frame catches the crystals streaming in
				break
	if not classes.is_empty():
		wave_left -= delta
		if wave_left <= 0.0:
			wave_left = CLASS_WAVE_EVERY
			DebugCheats.spawn(main.get("sim"), "footman", CLASS_WAVE_SIZE)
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


## The last six spells' staging (testing only), after the tough ring: a trail of armed mines behind him for Bone
## Mines (he stands still in the shot, and a mine is laid per metre travelled), and a few ordinary footmen among the
## tough ring for Corpse Explosion (it needs kills near him).
func _stage_last_six(sim: Sim) -> void:
	if spell == "bone_mines":
		var bm := sim.arsenal.weapon("bone_mines") as BoneMinesSpell
		var m0: Vector3 = sim.motor.pos
		var n: int = int(bm.stats["mines"])
		for j in n:  # a winding trail behind him, inside the ring of footmen
			var a: float = PI * 0.6 + PI * 0.8 * float(j) / float(maxi(1, n - 1))
			var r: float = 2.5 + 1.5 * float(j % 2)
			bm._drop(sim, m0 + Vector3(cos(a) * r, 0.0, sin(a) * r))
			bm.age[bm.age.size() - 1] = 1.0  # armed
	elif spell == "corpse_explosion":
		sim.god = true  # the ordinary footmen walk in and hit him
		DebugCheats.spawn(sim, "footman", 24)
		for i in sim.swarm.hp.size():  # the new ones (the tough ring holds 30× its spawn HP): one bolt kills each
			if sim.swarm.alive[i] == 1 and sim.swarm.hp[i] <= sim.swarm.hp_max[i]:
				sim.swarm.hp[i] = 1.0
