## CovenantKit: the one EnemyBehavior of every Covenant kind that does more than walk
## (GDD §7), driven by the optional keys of its EnemyData row:
##   "shot"   a ranged kind (Crossbowman, the Reckoning's Inquisitors): within range it
##            shows an aim line for `windup` s (still advancing, slower), then fires a
##            volley of hostile bolts at where the necromancer is now (with a "gap", a burst:
##            the bolts one after another, each aimed afresh; the Acolyte);
##   "charge" a heavy (Templar, the miniboss, Sir Alaric; the Censer Angel's swoop): it stops, shows its lane for
##            `telegraph` s, then charges straight down it, hitting the necromancer once;
##   "slam"   it stops and winds up, then a shockwave ring runs out along the ground,
##            hitting a necromancer whose feet are on the ground as it passes (jump it);
##   "split"  on death it bursts into smaller enemies (the splitting elite).
## Between attacks it walks at the necromancer like everything else (enemies always
## advance). Attack damage scales like the slot's contact damage (run time, the
## Reckoning). Per-slot state lives in arrays over the swarm's slots, reset on spawn.
## marks() hands the view its telegraphs; bar() names a miniboss for the HUD.
## Hits go through Sim.damage_player() (_hurt), kills through Sim.damage_enemy().
class_name CovenantKit
extends EnemyBehavior

const C := preload("res://scripts/data/combat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const HD := preload("res://scripts/data/hostile_data.gd")

## Slot mode: walking at the necromancer (attacks count down).
const WALK: int = 0
## Slot mode: aiming a volley (the aim line shows).
const AIM: int = 1
## Slot mode: standing, its charge lane showing.
const CHARGE_WARN: int = 2
## Slot mode: charging down its lane.
const CHARGE: int = 3
## Slot mode: standing, winding up a slam.
const SLAM_WARN: int = 4

## Mode of each swarm slot of this kind (WALK..SLAM_WARN).
var mode: PackedByteArray = PackedByteArray()
## Seconds left in the current aim / telegraph / windup of each slot.
var timer: PackedFloat32Array = PackedFloat32Array()
## Seconds until each slot may fire again.
var cd_shot: PackedFloat32Array = PackedFloat32Array()
## Seconds until each slot may charge again.
var cd_charge: PackedFloat32Array = PackedFloat32Array()
## Seconds until each slot may slam again.
var cd_slam: PackedFloat32Array = PackedFloat32Array()
## Charge direction of each slot on the ground plane, x (unit with dir_z).
var dir_x: PackedFloat32Array = PackedFloat32Array()
## Charge direction of each slot on the ground plane, z.
var dir_z: PackedFloat32Array = PackedFloat32Array()
## Charge distance still to run of each slot, m.
var left: PackedFloat32Array = PackedFloat32Array()
## Bolts still to fire in the current burst of each slot (a "shot" row with a "gap"), count.
var burst_left: PackedInt32Array = PackedInt32Array()
## 1 once the current charge of each slot has hit the necromancer.
var charge_hit: PackedByteArray = PackedByteArray()
## Walking speed of each slot outside its attacks, m/s (set_speed() changes it).
var base_speed: PackedFloat32Array = PackedFloat32Array()
## Multiplier on every attack cooldown of this kind, × (a boss's phase lowers it).
var cd_mult: float = 1.0
## Ground-plane x of each travelling shockwave ring's centre, m.
var ring_x: PackedFloat32Array = PackedFloat32Array()
## Ground-plane z of each ring's centre, m.
var ring_z: PackedFloat32Array = PackedFloat32Array()
## Current radius of each ring, m.
var ring_r: PackedFloat32Array = PackedFloat32Array()
## Damage of each ring's hit, HP (scaled at the slam).
var ring_dmg: PackedFloat32Array = PackedFloat32Array()
## 1 once each ring has hit the necromancer.
var ring_hit: PackedByteArray = PackedByteArray()
## Damage this kind's own attacks (charge, slam, melee; not bolts or contact) dealt to the necromancer, HP.
var dealt: float = 0.0
## Volleys fired by this kind this run.
var volleys: int = 0
## Charges run by this kind this run.
var charges: int = 0
## Slams made by this kind this run.
var slams: int = 0


func _init() -> void:
	mode.resize(C.ALIVE_CAP)
	timer.resize(C.ALIVE_CAP)
	cd_shot.resize(C.ALIVE_CAP)
	cd_charge.resize(C.ALIVE_CAP)
	cd_slam.resize(C.ALIVE_CAP)
	dir_x.resize(C.ALIVE_CAP)
	dir_z.resize(C.ALIVE_CAP)
	left.resize(C.ALIVE_CAP)
	charge_hit.resize(C.ALIVE_CAP)
	burst_left.resize(C.ALIVE_CAP)
	base_speed.resize(C.ALIVE_CAP)


## This kind's EnemyData row.
func row() -> Dictionary:
	return E.KINDS[kind]


func on_spawn(sim: Sim, i: int) -> void:
	var r: Dictionary = row()
	mode[i] = WALK
	base_speed[i] = sim.swarm.speed[i]
	# Staggered first attacks, so a pack does not fire as one.
	cd_shot[i] = float(r["shot"]["interval"]) * sim.rng.randf() if r.has("shot") else 0.0
	cd_charge[i] = float(r["charge"]["cooldown"]) * 0.5 if r.has("charge") else 0.0
	cd_slam[i] = float(r["slam"]["cooldown"]) * 0.5 if r.has("slam") else 0.0


func on_death(sim: Sim, i: int) -> void:
	var r: Dictionary = row()
	if not r.has("split"):
		return
	var k: int = sim.spawner.kind_index(r["split"]["kind"])
	var n: int = int(r["split"]["count"])
	for j in n:
		var a: float = TAU * float(j) / float(n)
		sim.spawner.spawn_at(sim, k, Vector2(sim.swarm.xs[i] + cos(a), sim.swarm.zs[i] + sin(a)))


## Sets slot i's walking speed outside its attacks (the Reckoning's speed ramp), m/s.
func set_speed(sim: Sim, i: int, s: float) -> void:
	base_speed[i] = s
	if mode[i] == WALK:
		sim.swarm.speed[i] = s


## Multiplier on slot i's attack damage: its contact damage over its row's (run-time growth, the Reckoning).
func scale(sim: Sim, i: int) -> float:
	var c: float = float(row()["contact_dps"])
	return sim.swarm.dps[i] / c if c > 0.0 else 1.0


func step(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 1 and sw.kind[i] == kind:
			_slot(sim, i, dt)
	_rings(sim, dt)


## Hurts the necromancer through Sim.damage_player() and tallies it (nothing during i-frames).
func _hurt(sim: Sim, amount: float) -> void:
	if sim.motor.invulnerable():
		return
	dealt += amount
	sim.damage_player(amount)


func _slot(sim: Sim, i: int, dt: float) -> void:
	var r: Dictionary = row()
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	var dx: float = p.x - sw.xs[i]
	var dz: float = p.z - sw.zs[i]
	var d: float = sqrt(dx * dx + dz * dz)
	match mode[i]:
		WALK:
			cd_shot[i] -= dt
			cd_charge[i] -= dt
			cd_slam[i] -= dt
			if r.has("slam") and cd_slam[i] <= 0.0 and d <= float(r["slam"]["range"]):
				mode[i] = SLAM_WARN
				timer[i] = float(r["slam"]["windup"])
				sw.speed[i] = 0.0
			elif r.has("charge") and cd_charge[i] <= 0.0 and d >= float(r["charge"]["min"]) and d <= float(r["charge"]["max"]):
				mode[i] = CHARGE_WARN
				timer[i] = float(r["charge"]["telegraph"])
				dir_x[i] = dx / d
				dir_z[i] = dz / d
				sw.speed[i] = 0.0
			elif r.has("shot") and cd_shot[i] <= 0.0 and d <= float(r["shot"]["range"]):
				mode[i] = AIM
				timer[i] = float(r["shot"]["windup"])
				burst_left[i] = int(r["shot"]["count"])
				sw.speed[i] = base_speed[i] * float(r["shot"]["aim_slow"])
		AIM:
			timer[i] -= dt
			if timer[i] <= 0.0 and r["shot"].has("gap"):  # a burst: one bolt, aimed afresh, then the next after `gap`
				_bolt(sim, i, r["shot"], burst_left[i] == int(r["shot"]["count"]))
				burst_left[i] -= 1
				if burst_left[i] > 0:
					timer[i] = float(r["shot"]["gap"])
				else:
					cd_shot[i] = float(r["shot"]["interval"]) * cd_mult
					_walk(sim, i)
			elif timer[i] <= 0.0:
				_volley(sim, i, r["shot"])
				cd_shot[i] = float(r["shot"]["interval"]) * cd_mult
				_walk(sim, i)
		CHARGE_WARN:
			timer[i] -= dt
			if timer[i] <= 0.0:
				mode[i] = CHARGE
				left[i] = float(r["charge"]["length"])
				charge_hit[i] = 0
				charges += 1
		CHARGE:
			var ch: Dictionary = r["charge"]
			var s: float = minf(float(ch["speed"]) * dt, left[i])
			var q: Vector2 = sim.ground.clamp_inside(Vector2(sw.xs[i] + dir_x[i] * s, sw.zs[i] + dir_z[i] * s), WorldData.EDGE_MARGIN)
			sw.xs[i] = q.x
			sw.zs[i] = q.y
			sw.ys[i] = sim.ground.height(sw.xs[i], sw.zs[i]) + sw.lift[i]
			sw.travel[i] += s  # the stuck check counts the dash (it moves outside EnemySwarm.step())
			left[i] -= s
			if charge_hit[i] == 0 and HostileShots.touches_body(sim, sw.centre(i), float(ch["width"]) * 0.5):
				charge_hit[i] = 1
				_hurt(sim, float(ch["damage"]) * scale(sim, i))
			if left[i] <= 0.0:
				cd_charge[i] = float(ch["cooldown"]) * cd_mult
				_walk(sim, i)
		SLAM_WARN:
			timer[i] -= dt
			if timer[i] <= 0.0:
				add_ring(sw.xs[i], sw.zs[i], float(r["slam"]["damage"]) * scale(sim, i))
				slams += 1
				cd_slam[i] = float(r["slam"]["cooldown"]) * cd_mult
				_walk(sim, i)


## Starts a shockwave ring at ground point (x, z) hitting for `dmg` HP (its speed, width and reach
## are the row's "slam"; a slam, or a boss's own move such as Seraphine's arrival nova).
func add_ring(x: float, z: float, dmg: float) -> void:
	ring_x.append(x)
	ring_z.append(z)
	ring_r.append(0.0)
	ring_dmg.append(dmg)
	ring_hit.append(0)


## Makes slot i show its charge lane along unit (dx, dz) for `warn` s, then charge (a boss's call:
## Marshal Vael's Templar Charge). Its row must have a "charge".
func force_charge(sim: Sim, i: int, dx: float, dz: float, warn: float) -> void:
	mode[i] = CHARGE_WARN
	timer[i] = warn
	dir_x[i] = dx
	dir_z[i] = dz
	sim.swarm.speed[i] = 0.0


## Back to walking at the slot's own speed.
func _walk(sim: Sim, i: int) -> void:
	mode[i] = WALK
	sim.swarm.speed[i] = base_speed[i]


## Fires a fan of bolts from slot i's body centre at the necromancer's body centre (no lead).
func _volley(sim: Sim, i: int, sh: Dictionary) -> void:
	var from: Vector3 = sim.swarm.centre(i)
	var aim: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0) - from
	if aim.length_squared() < 0.0001:
		return
	aim = aim.normalized()
	var n: int = int(sh["count"])
	for j in n:
		var a: float = (float(j) - float(n - 1) * 0.5) * float(sh["spread"])
		sim.hostile_shots.fire(from, aim.rotated(Vector3.UP, a) * float(sh["speed"]), float(sh["life"]),
				float(sh["damage"]) * scale(sim, i), float(sh["radius"]), i, sim.swarm.gen[i])
	volleys += 1


## One bolt of a burst from slot i's body centre at the necromancer's body centre (no lead); `first` counts the volley.
func _bolt(sim: Sim, i: int, sh: Dictionary, first: bool) -> void:
	var from: Vector3 = sim.swarm.centre(i)
	var aim: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0) - from
	if aim.length_squared() < 0.0001:
		return
	sim.hostile_shots.fire(from, aim.normalized() * float(sh["speed"]), float(sh["life"]), float(sh["damage"]) * scale(sim, i), float(sh["radius"]))
	if first:
		volleys += 1


## Grows every shockwave ring; one passing under grounded feet hits once.
func _rings(sim: Sim, dt: float) -> void:
	if ring_r.is_empty():
		return
	var sl: Dictionary = row()["slam"]
	var p: Vector3 = sim.motor.pos
	var j: int = 0
	while j < ring_r.size():
		ring_r[j] += float(sl["speed"]) * dt
		if ring_hit[j] == 0:
			var hd: float = Vector2(p.x - ring_x[j], p.z - ring_z[j]).length()
			var grounded: bool = p.y - sim.ground.height(p.x, p.z) < float(sl["jump_clear"])
			if grounded and absf(hd - ring_r[j]) <= float(sl["width"]) * 0.5 + HD.BODY_RADIUS:
				ring_hit[j] = 1
				_hurt(sim, ring_dmg[j])
		if ring_r[j] >= float(sl["max_radius"]):
			ring_x.remove_at(j)
			ring_z.remove_at(j)
			ring_r.remove_at(j)
			ring_dmg.remove_at(j)
			ring_hit.remove_at(j)
		else:
			j += 1


## Appends this kind's telegraphs for the view (view only; see EnemyBehavior.marks()).
func marks(sim: Sim, out: Array) -> void:
	var r: Dictionary = row()
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 0 or sw.kind[i] != kind:
			continue
		match mode[i]:
			AIM:
				out.append({"type": "line", "from": sw.centre(i), "to": sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)})
			CHARGE_WARN:
				var ch: Dictionary = r["charge"]
				out.append({"type": "lane", "x": sw.xs[i], "z": sw.zs[i], "dx": dir_x[i], "dz": dir_z[i],
						"length": float(ch["length"]), "width": float(ch["width"]),
						"k": 1.0 - timer[i] / float(ch["telegraph"])})
			CHARGE:
				out.append({"type": "lane", "x": sw.xs[i], "z": sw.zs[i], "dx": dir_x[i], "dz": dir_z[i],
						"length": left[i], "width": float(r["charge"]["width"]), "k": 1.0})
			SLAM_WARN:
				var sl: Dictionary = r["slam"]
				out.append({"type": "disc", "x": sw.xs[i], "z": sw.zs[i], "r": sw.radius[i] + 1.5,
						"k": 1.0 - timer[i] / float(sl["windup"])})
	for j in ring_r.size():
		out.append({"type": "ring", "x": ring_x[j], "z": ring_z[j], "r": ring_r[j], "width": float(r["slam"]["width"])})


## The miniboss's health bar for the HUD (its first living slot), else {}.
func bar(sim: Sim) -> Dictionary:
	if not row().get("miniboss", false):
		return {}
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 1 and sw.kind[i] == kind:
			return {"name": row()["name"], "hp": sw.hp[i], "max": sw.hp_max[i], "boss": false}
	return {}
