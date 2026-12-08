## MarrecKit: Admiral Marrec, the Sea Wolf, the Wrecked Fleet's boss (Act II's second; GDD §7, §15.0 "Act II
## bosses"), N1's gun commander rebuilt for 3D. A BossKit (arrival, the held timeline, her cutlass, death and the
## portal); numbers in MarrecData (B) and her EnemyData row. She walks at the necromancer while farther than
## HOLD_RANGE and holds her ground inside it (never backing away), and:
##   Broadside     BROADSIDE_LANES cannon lanes along her line through the necromancer, side by side with
##                 4 m gaps between them, all firing at once after BROADSIDE_WARN s: step sideways into a gap
##                 (running along the lanes does nothing; a hop does not help).
##   Mortar Barrage shells marked round the necromancer (the first at his feet), landing one after another:
##                 keep moving.
##   Chain Shot    a narrow lane from her through the necromancer that flies low after CHAIN_WARN s: step out
##                 of it or hop it.
##   Rapier Lunge  (her row's "charge", CovenantKit): a lane, then a dash; step out.
##   Gold Fever    below PHASE2_AT of her HP (phase 2): shorter cooldowns, a faster walk, more shells, a
##                 Boarding Party of marines at once and every MARINES_EVERY s, and every broadside is
##                 followed, as it lands, by a second one over the first's gaps that lands BROADSIDE_SECOND s
##                 later: step back into a lane that already fired.
## On the Fleet the split hull trench and the cannon craters are where to break line of fire.
class_name MarrecKit
extends BossKit

const B := preload("res://scripts/data/marrec_data.gd")

## Current phase, 1..2.
var phase: int = 1
## Run time phase 2 (Gold Fever) began, s (-1 = not yet).
var phase2_at: float = -1.0
## Seconds until her next broadside.
var broadside_cd: float = 0.0
## Seconds until her next mortar barrage.
var mortar_cd: float = 0.0
## Seconds until her next chain shot.
var chain_cd: float = 0.0
## Seconds until her next Boarding Party (phase 2 only).
var marines_cd: float = 0.0
## Broadsides fired (a doubled one counts once).
var broadsides: int = 0
## Mortar shells fired.
var shells: int = 0
## Chain shots fired.
var chains: int = 0
## Boarding Parties called.
var boardings: int = 0
## Seconds until a doubled broadside's second volley shows (as the first lands; < 0 = none pending).
var second_left: float = -1.0
## Ground centre of the pending second volley (the first's centre), m.
var second_c: Vector2 = Vector2.ZERO
## Lane direction of the pending second volley (the first's), unit.
var second_ax: Vector2 = Vector2.RIGHT


func _init() -> void:
	super()
	arrive_distance = B.SPAWN_DISTANCE
	melee_dps = B.MELEE_DPS
	melee_reach = B.MELEE_REACH


func on_arrive(_sim: Sim, _i: int) -> void:
	broadside_cd = B.BROADSIDE_FIRST
	mortar_cd = B.MORTAR_FIRST
	chain_cd = B.CHAIN_FIRST


func fight(sim: Sim, i: int, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	if phase == 1 and sw.hp[i] < sw.hp_max[i] * B.PHASE2_AT:
		phase = 2
		phase2_at = sim.t
		cd_mult = B.PHASE2_COOLDOWN
		marines_cd = 0.0
	if mode[i] == WALK:
		var d: float = Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length()
		sw.speed[i] = 0.0 if d <= B.HOLD_RANGE else base_speed[i] * (B.PHASE2_SPEED if phase == 2 else 1.0)
		if sw.speed[i] == 0.0:
			sw.travel[i] = INF  # standing on purpose: the stuck check does not judge this window
	broadside_cd -= dt
	mortar_cd -= dt
	chain_cd -= dt
	if broadside_cd <= 0.0:
		broadside_cd = B.BROADSIDE_EVERY * cd_mult
		_gap()
		_broadside(sim, i)
	elif mortar_cd <= 0.0:
		mortar_cd = B.MORTAR_EVERY * cd_mult
		_gap()
		_mortars(sim)
	elif chain_cd <= 0.0:
		chain_cd = B.CHAIN_EVERY * cd_mult
		_gap()
		_chain(sim, i)
	if second_left >= 0.0:
		second_left -= dt
		if second_left < 0.0:
			volley(sim, second_c, second_ax, B.BROADSIDE_SPACING * 0.5, B.BROADSIDE_SECOND)
	if phase == 2:
		marines_cd -= dt
		if marines_cd <= 0.0:
			marines_cd = B.MARINES_EVERY * cd_mult
			boardings += 1
			spawn_adds(sim, B.MARINES, Vector2(sw.xs[i], sw.zs[i]), B.MARINES_RADIUS)


## Holds her other moves back MOVE_GAP s after one starts.
func _gap() -> void:
	broadside_cd = maxf(broadside_cd, B.MOVE_GAP)
	mortar_cd = maxf(mortar_cd, B.MOVE_GAP)
	chain_cd = maxf(chain_cd, B.MOVE_GAP)


## Unit ground direction from her to the necromancer (RIGHT if they overlap).
func _axis(sim: Sim, i: int) -> Vector2:
	var o := Vector2(sim.motor.pos.x - sim.swarm.xs[i], sim.motor.pos.z - sim.swarm.zs[i])
	return o.normalized() if o.length() > 0.01 else Vector2.RIGHT


## A broadside: one volley of lanes centred on the necromancer; in phase 2 a second over its gaps shows as it lands.
func _broadside(sim: Sim, i: int) -> void:
	broadsides += 1
	var c := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var ax: Vector2 = _axis(sim, i)
	volley(sim, c, ax, 0.0, B.BROADSIDE_WARN)
	if phase == 2:
		second_left = B.BROADSIDE_WARN
		second_c = c
		second_ax = ax


## One volley: BROADSIDE_LANES lanes along unit `ax`, centred across it on ground point c shifted by `shift` m,
## landing `warn` s from now (public for the self-check).
func volley(_sim: Sim, c: Vector2, ax: Vector2, shift: float, warn: float) -> void:
	var across: Vector2 = ax.orthogonal()
	var n: int = B.BROADSIDE_LANES
	for j in n:
		var off: float = (float(j) - float(n - 1) * 0.5) * B.BROADSIDE_SPACING + shift
		var start: Vector2 = c + across * off - ax * (B.BROADSIDE_LENGTH * 0.5)
		add_strike({"shape": "lane", "tag": "marrec_broadside", "x": start.x, "z": start.y, "dx": ax.x, "dz": ax.y,
				"length": B.BROADSIDE_LENGTH, "width": B.BROADSIDE_WIDTH, "damage": B.BROADSIDE_DAMAGE,
				"warn": warn})


## A mortar barrage: the first shell at the necromancer's feet, the rest scattered round him.
func _mortars(sim: Sim) -> void:
	var c := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var n: int = int(B.MORTAR_SHELLS[phase - 1])
	shells += n
	for j in n:
		var q: Vector2 = c
		if j > 0:
			var a: float = sim.rng.randf() * TAU
			q = sim.ground.clamp_inside(c + Vector2.from_angle(a) * sim.rng.randf_range(B.MORTAR_SPREAD.x, B.MORTAR_SPREAD.y), WorldData.EDGE_MARGIN)
		add_strike({"shape": "disc", "tag": "marrec_mortar", "x": q.x, "z": q.y, "r": B.MORTAR_RADIUS,
				"warn": B.MORTAR_WARN + B.MORTAR_STEP * float(j), "damage": B.MORTAR_DAMAGE})


## A chain shot: a low lane from her through the necromancer and CHAIN_PAST m beyond.
func _chain(sim: Sim, i: int) -> void:
	chains += 1
	var ax: Vector2 = _axis(sim, i)
	var d: float = Vector2(sim.motor.pos.x - sim.swarm.xs[i], sim.motor.pos.z - sim.swarm.zs[i]).length()
	add_strike({"shape": "lane", "tag": "marrec_chain", "x": sim.swarm.xs[i], "z": sim.swarm.zs[i], "dx": ax.x, "dz": ax.y,
			"length": d + B.CHAIN_PAST, "width": B.CHAIN_WIDTH, "warn": B.CHAIN_WARN, "damage": B.CHAIN_DAMAGE, "clear": B.CHAIN_CLEAR})


func counts() -> String:
	return "phase=%d phase2_at=%.1f s broadsides=%d shells=%d chains=%d lunges=%d boardings=%d strike_dmg: %s" % [
		phase, phase2_at, broadsides, shells, chains, charges, boardings,
		strike_damage(PackedStringArray(["marrec_broadside", "marrec_mortar", "marrec_chain"]))]
