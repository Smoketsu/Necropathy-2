## SeraphineKit: Grand Inquisitor Seraphine, Voice of the Dawn, stage 3's boss and the run's last
## (GDD §7, §15.0 "Marshal Vael and Seraphine"): light and zones, in three phases. A BossKit (arrival,
## the held timeline, her melee, death and the portal); numbers in BossData.SERAPHINE_*. She walks at
## the necromancer while farther than SERAPHINE_HOLD_RANGE and stands still while she casts, and:
##   Lance of Dawn  1 / 2 / 3 beams (by phase) from her feet, the first aimed at the necromancer; each
##                  line shows SERAPHINE_BEAM_WARN s (with a faint outline on the side it will turn
##                  toward), then burns SERAPHINE_BEAM_BURN s turning round her. Answer: step out of the
##                  line, then hop the beam as it comes (it burns at the shins) or outrun it close in.
##   Judgment       the ground SERAPHINE_JUDGE_RADIUS m round the necromancer is marked to burn except
##                  SERAPHINE_JUDGE_SAFE small safe discs; it falls after 2.6 / 2.3 / 2.0 s. Answer: reach
##                  a safe disc, or leave the judged ground; a hop does not help.
##   Blink          her destination shows SERAPHINE_BLINK_DIST m from the necromancer, then she appears
##                  there and a nova ring runs out along the ground (her row's "slam"): jump it. From
##                  phase 2 two Radiant Inquisitors come with her (their holy ground layers on hers).
##   Phases         at SERAPHINE_PHASES of her HP: shorter cooldowns, more beams, a shorter Judgment, an
##                  immediate blink; phase 3 (The Last Light) lights a ring of holy fire round where she
##                  stands that closes to SERAPHINE_RING_MIN m and burns grounded feet outside it (hop
##                  over its edge to come back in); her blinks then stay inside it.
class_name SeraphineKit
extends BossKit

const B := preload("res://scripts/data/boss_data.gd")

## Current phase, 1..3.
var phase: int = 1
## Run time each phase began, s (index 0 = phase 1 = her arrival; -1 = not reached).
var phase_at: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0])
## Seconds until her next Lance of Dawn.
var beam_cd: float = 0.0
## Seconds until her next Judgment.
var judge_cd: float = 0.0
## Seconds until her next blink.
var blink_cd: float = 0.0
## Seconds she still stands casting (beams), s (0 = free to walk).
var cast_left: float = 0.0
## True while a blink's destination shows (no other blink, no beams until she lands).
var blinking: bool = false
## The Last Light's closing ring (a "wall" strike; empty until phase 3).
var ring: Dictionary = {}
## Beam casts made (a cast of several beams counts once).
var lances: int = 0
## Beams lit.
var beams: int = 0
## Judgments called.
var judgments: int = 0
## Blinks made (each with its arrival nova).
var blinks: int = 0


func _init() -> void:
	super()
	arrive_distance = B.SERAPHINE_SPAWN_DISTANCE
	melee_dps = B.SERAPHINE_MELEE_DPS
	melee_reach = B.SERAPHINE_MELEE_REACH


func on_arrive(sim: Sim, _i: int) -> void:
	phase_at[0] = sim.t
	beam_cd = B.SERAPHINE_BEAM_FIRST
	judge_cd = B.SERAPHINE_JUDGE_FIRST
	blink_cd = B.SERAPHINE_BLINK_FIRST


func fight(sim: Sim, i: int, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	while phase < 3 and sw.hp[i] < sw.hp_max[i] * float(B.SERAPHINE_PHASES[phase - 1]):
		phase += 1
		phase_at[phase - 1] = sim.t
		cd_mult = B.SERAPHINE_COOLDOWN[phase - 1]
		blink_cd = 0.0
		if phase == 3:
			ring = add_strike({"shape": "wall", "tag": "seraphine_ring", "x": sw.xs[i], "z": sw.zs[i], "r": B.SERAPHINE_RING_START,
					"burn": INF, "grow": -B.SERAPHINE_RING_SPEED, "r_min": B.SERAPHINE_RING_MIN, "dps": B.SERAPHINE_RING_DPS,
					"clear": B.SERAPHINE_RING_CLEAR})
	cast_left = maxf(0.0, cast_left - dt)
	var d: float = Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length()
	sw.speed[i] = 0.0 if cast_left > 0.0 or blinking or d <= B.SERAPHINE_HOLD_RANGE else base_speed[i]
	if sw.speed[i] == 0.0:
		sw.travel[i] = INF  # standing on purpose: the stuck check does not judge this window
	beam_cd -= dt
	judge_cd -= dt
	blink_cd -= dt
	if blink_cd <= 0.0 and not blinking and cast_left <= 0.0:
		blink_cd = B.SERAPHINE_BLINK_EVERY * cd_mult
		_blink(sim)
	elif beam_cd <= 0.0 and not blinking and cast_left <= 0.0:
		beam_cd = B.SERAPHINE_BEAM_EVERY * cd_mult
		_lance(sim, i)
	if judge_cd <= 0.0:
		judge_cd = B.SERAPHINE_JUDGE_EVERY * cd_mult
		_judgment(sim)


## Lance of Dawn: her phase's beams from her feet, spread evenly, the first at the necromancer.
func _lance(sim: Sim, i: int) -> void:
	lances += 1
	var o := Vector2(sim.motor.pos.x - sim.swarm.xs[i], sim.motor.pos.z - sim.swarm.zs[i])
	var a0: float = o.angle() if o.length() > 0.01 else 0.0
	var spin: float = B.SERAPHINE_BEAM_SPIN * (1.0 if sim.rng.randf() < 0.5 else -1.0)
	var n: int = B.SERAPHINE_BEAMS[phase - 1]
	beams += n
	for j in n:
		var a: float = a0 + TAU * float(j) / float(n)
		add_strike({"shape": "lane", "tag": "seraphine_beam", "x": sim.swarm.xs[i], "z": sim.swarm.zs[i], "dx": cos(a), "dz": sin(a),
				"length": B.SERAPHINE_BEAM_LENGTH, "width": B.SERAPHINE_BEAM_WIDTH, "warn": B.SERAPHINE_BEAM_WARN,
				"burn": B.SERAPHINE_BEAM_BURN, "spin": spin, "damage": B.SERAPHINE_BEAM_DAMAGE, "clear": B.SERAPHINE_BEAM_CLEAR})
	cast_left = B.SERAPHINE_BEAM_WARN + B.SERAPHINE_BEAM_BURN


## Judgment: the ground round the necromancer, but for a few safe discs spread round him.
func _judgment(sim: Sim) -> void:
	judgments += 1
	var c := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var safe := PackedVector2Array()
	var a0: float = sim.rng.randf() * TAU
	var n: int = B.SERAPHINE_JUDGE_SAFE
	for j in n:
		var a: float = a0 + TAU * float(j) / float(n) + sim.rng.randf_range(-0.4, 0.4)
		var r: float = sim.rng.randf_range(B.SERAPHINE_JUDGE_SAFE_DIST.x, B.SERAPHINE_JUDGE_SAFE_DIST.y)
		safe.append(sim.ground.clamp_inside(c + Vector2(cos(a), sin(a)) * r, WorldData.EDGE_MARGIN))
	add_strike({"shape": "judge", "tag": "seraphine_judgment", "x": c.x, "z": c.y, "r": B.SERAPHINE_JUDGE_RADIUS,
			"safe": safe, "sr": B.SERAPHINE_JUDGE_SAFE_RADIUS, "damage": B.SERAPHINE_JUDGE_DAMAGE,
			"warn": B.SERAPHINE_JUDGE_WARN[phase - 1]})


## Blink: her destination shows SERAPHINE_BLINK_DIST m from the necromancer (inside the ring in phase 3).
func _blink(sim: Sim) -> void:
	var a: float = sim.rng.randf() * TAU
	var q := Vector2(sim.motor.pos.x, sim.motor.pos.z) + Vector2(cos(a), sin(a)) * B.SERAPHINE_BLINK_DIST
	if not ring.is_empty():
		var c := Vector2(ring["x"], ring["z"])
		var keep: float = maxf(0.0, float(ring["r"]) - B.SERAPHINE_RING_KEEP)
		if q.distance_to(c) > keep:
			q = c + (q - c).normalized() * keep
	q = sim.ground.clamp_floor(q, WorldData.SPAWN_FLOOR_MARGIN)
	blinking = true
	add_strike({"shape": "disc", "tag": "seraphine_blink", "x": q.x, "z": q.y, "r": B.SERAPHINE_BLINK_RADIUS, "warn": B.SERAPHINE_BLINK_WARN})


func on_strike(sim: Sim, s: Dictionary) -> void:
	if s["tag"] != "seraphine_blink":
		return
	blinking = false
	var i: int = boss_slot(sim)
	if i < 0:
		return
	blinks += 1
	var sw: EnemySwarm = sim.swarm
	var x: float = s["x"]
	var z: float = s["z"]
	sw.travel[i] += Vector2(x - sw.xs[i], z - sw.zs[i]).length()  # the stuck check counts the blink
	sw.xs[i] = x
	sw.zs[i] = z
	sw.ys[i] = sim.ground.height(x, z)
	add_ring(x, z, float(row()["slam"]["damage"]))
	if phase < 2:
		return
	var total: int = 0
	for g: Array in B.SERAPHINE_ADDS:
		total += int(g[1])
	var n: int = 0
	for g: Array in B.SERAPHINE_ADDS:
		var k: int = sim.spawner.kind_index(g[0])
		for c in int(g[1]):
			var a: float = TAU * float(n) / float(total)
			n += 1
			sim.spawner.spawn_at(sim, k, sim.ground.clamp_inside(Vector2(x + cos(a) * B.SERAPHINE_ADDS_RADIUS, z + sin(a) * B.SERAPHINE_ADDS_RADIUS), WorldData.EDGE_MARGIN))


func counts() -> String:
	return "phase=%d phase2_at=%.1f s phase3_at=%.1f s lances=%d beams=%d judgments=%d blinks=%d ring_r=%.1f m strike_dmg: %s" % [
		phase, phase_at[1], phase_at[2], lances, beams, judgments, blinks, float(ring.get("r", 0.0)),
		strike_damage(PackedStringArray(["seraphine_beam", "seraphine_judgment", "seraphine_ring"]))]
