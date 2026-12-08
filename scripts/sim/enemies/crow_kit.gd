## CrowKit: Captain Crow, the Gull King, the Smugglers' Cove's boss (Act II's first; GDD §7, §15.0 "Act II
## bosses"), N1's duelist rebuilt for 3D. A BossKit (arrival, the held timeline, his cutlass melee, death and the
## portal); numbers in CrowData (B) and his EnemyData row. He walks at the necromancer, quick, and:
##   Cutlass Lunge  (his row's "charge", CovenantKit): a short-warned lane, then a fast dash down it; step out.
##   Pistol         (his row's "shot"): one aimed ball at the chest; step aside or slide under it.
##   The Leap       a landing circle shows where the necromancer stands; he lands in it (LEAP_DAMAGE) and a
##                  shockwave ring runs out from it (his row's "slam"): leave the circle, then hop the ring.
##   Powder Barrels a string of barrels laid along his line through the necromancer, going off one after
##                  another from his end outward: step off the line sideways (a hop does not help).
##   The Fire Ship  below PHASE2_AT of his HP (phase 2): shorter cooldowns, a quicker walk, longer barrel
##                  strings, and every FIRE_EVERY s FIRE_LINES burning lines cross the arena at the
##                  necromancer's spot and burn FIRE_BURN s low to the ground: get off them, hop over them.
## On the Cove the hull half-pipe and the tide channels are where to ride round the lines.
class_name CrowKit
extends BossKit

const B := preload("res://scripts/data/crow_data.gd")

## Current phase, 1..2.
var phase: int = 1
## Run time phase 2 (the Fire Ship) began, s (-1 = not yet).
var phase2_at: float = -1.0
## Seconds until his next leap.
var leap_cd: float = 0.0
## Seconds until his next string of barrels.
var barrel_cd: float = 0.0
## Seconds until his next Fire Ship (phase 2 only).
var fire_cd: float = 0.0
## True while a leap's landing circle shows (he stands and does nothing else until he lands).
var leaping: bool = false
## Leaps made (landed).
var leaps: int = 0
## Strings of barrels laid.
var strings: int = 0
## Barrels laid in all.
var barrels: int = 0
## Fire Ships called (each of FIRE_LINES lines).
var fire_ships: int = 0


func _init() -> void:
	super()
	arrive_distance = B.SPAWN_DISTANCE
	melee_dps = B.MELEE_DPS
	melee_reach = B.MELEE_REACH


func on_arrive(_sim: Sim, _i: int) -> void:
	leap_cd = B.LEAP_FIRST
	barrel_cd = B.BARREL_FIRST


func fight(sim: Sim, i: int, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	if phase == 1 and sw.hp[i] < sw.hp_max[i] * B.PHASE2_AT:
		phase = 2
		phase2_at = sim.t
		cd_mult = B.PHASE2_COOLDOWN
		set_speed(sim, i, base_speed[i] * B.PHASE2_SPEED)
		fire_cd = 0.0
	if leaping:
		cd_charge[i] = maxf(cd_charge[i], B.MOVE_GAP)  # no lunge while he is in the air
		sw.speed[i] = 0.0
		sw.travel[i] = INF  # standing on purpose: the stuck check does not judge this window
	elif mode[i] == WALK:
		sw.speed[i] = base_speed[i]  # walking again once he has landed
	leap_cd -= dt
	barrel_cd -= dt
	if phase == 2:
		fire_cd -= dt
	var free: bool = not leaping and mode[i] == WALK
	if free and leap_cd <= 0.0:
		leap_cd = B.LEAP_EVERY * cd_mult
		_gap()
		_leap(sim)
	elif free and barrel_cd <= 0.0:
		barrel_cd = B.BARREL_EVERY * cd_mult
		_gap()
		_barrels(sim, i)
	if phase == 2 and fire_cd <= 0.0:
		fire_cd = B.FIRE_EVERY * cd_mult
		_fire_ship(sim)


## Holds his other moves back MOVE_GAP s after one starts.
func _gap() -> void:
	leap_cd = maxf(leap_cd, B.MOVE_GAP)
	barrel_cd = maxf(barrel_cd, B.MOVE_GAP)


## The Leap: his landing circle where the necromancer stands now.
func _leap(sim: Sim) -> void:
	var q: Vector2 = sim.ground.clamp_floor(Vector2(sim.motor.pos.x, sim.motor.pos.z), WorldData.SPAWN_FLOOR_MARGIN)
	leaping = true
	add_strike({"shape": "disc", "tag": "crow_leap", "x": q.x, "z": q.y, "r": B.LEAP_RADIUS, "warn": B.LEAP_WARN, "damage": B.LEAP_DAMAGE})


## Powder Barrels: a string along his line, centred on the necromancer, the fuse running from his end.
func _barrels(sim: Sim, i: int) -> void:
	strings += 1
	var c := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var o := c - Vector2(sim.swarm.xs[i], sim.swarm.zs[i])
	var ax: Vector2 = o.normalized() if o.length() > 0.01 else Vector2.RIGHT
	var n: int = int(B.BARREL_COUNT[phase - 1])
	barrels += n
	for j in n:
		var q: Vector2 = sim.ground.clamp_inside(c + ax * ((float(j) - float(n - 1) * 0.5) * B.BARREL_SPACING), WorldData.EDGE_MARGIN)
		add_strike({"shape": "disc", "tag": "crow_barrel", "x": q.x, "z": q.y, "r": B.BARREL_RADIUS,
				"warn": B.BARREL_WARN + B.BARREL_STEP * float(j), "damage": B.BARREL_DAMAGE})


## The Fire Ship: FIRE_LINES burning lines through the necromancer's spot, evenly turned, at a random angle.
func _fire_ship(sim: Sim) -> void:
	fire_ships += 1
	var c := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var a0: float = sim.rng.randf() * PI
	for j in B.FIRE_LINES:
		var d := Vector2.from_angle(a0 + PI * float(j) / float(B.FIRE_LINES))
		var start: Vector2 = c - d * (B.FIRE_LENGTH * 0.5)
		add_strike({"shape": "lane", "tag": "crow_fire", "x": start.x, "z": start.y, "dx": d.x, "dz": d.y,
				"length": B.FIRE_LENGTH, "width": B.FIRE_WIDTH, "warn": B.FIRE_WARN, "burn": B.FIRE_BURN,
				"damage": B.FIRE_DAMAGE, "dps": B.FIRE_DPS, "clear": B.FIRE_CLEAR})


func on_strike(sim: Sim, s: Dictionary) -> void:
	if s["tag"] != "crow_leap":
		return
	leaping = false
	var i: int = boss_slot(sim)
	if i < 0:
		return
	leaps += 1
	var sw: EnemySwarm = sim.swarm
	var x: float = s["x"]
	var z: float = s["z"]
	sw.travel[i] += Vector2(x - sw.xs[i], z - sw.zs[i]).length()  # the stuck check counts the leap
	sw.xs[i] = x
	sw.zs[i] = z
	sw.ys[i] = sim.ground.height(x, z)
	add_ring(x, z, float(row()["slam"]["damage"]))


func counts() -> String:
	return "phase=%d phase2_at=%.1f s lunges=%d pistol=%d leaps=%d strings=%d barrels=%d fire_ships=%d strike_dmg: %s" % [
		phase, phase2_at, charges, volleys, leaps, strings, barrels, fire_ships,
		strike_damage(PackedStringArray(["crow_leap", "crow_barrel", "crow_fire"]))]
