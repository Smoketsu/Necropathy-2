## VaelKit: Marshal Vael, the Crimson Bulwark, stage 2's boss (GDD §7, §15.0 "Marshal Vael and
## Seraphine"): a commander who fights through his troops at mid range. A BossKit (arrival, the
## held timeline, his melee, death and the portal); numbers in BossData.VAEL_*. He walks at the
## necromancer while farther than VAEL_HOLD_RANGE and holds his ground inside it (he never backs
## away: enemies always advance), and:
##   Arrow Storm    a sweep of VAEL_VOLLEY_LANES long lanes side by side across the Vael-to-necromancer
##                  axis, appearing one after another from one side; each lands VAEL_VOLLEY_WARN s after it
##                  shows. Answer: move across, ahead of the sweep's far edge or back through a lane
##                  that already landed; running away along the lanes does nothing. A hop does not help.
##   Phalanx        a line of footmen and Shielded Footmen forms between him and the necromancer
##                  (its place shows first) and advances: go round its ends or through a gap.
##   Holy Standard  he plants his standard for VAEL_RALLY_TIME s and stands still: every other enemy
##                  in its aura closes VAEL_RALLY_HASTE faster (BannerKit.haste_step()), and he takes
##                  VAEL_RALLY_VULN × damage (damage_taken_mult(), read by Sim.damage_enemy()): outrun the
##                  pack, or dive in and punish him.
##   Last Stand     below VAEL_LAST_STAND_AT of his HP: shorter cooldowns, a faster walk, an immediate
##                  Phalanx, every Arrow Storm crossed by a second sweep from the other side, and the
##                  Templar Charge: Templars appear round the necromancer and charge down marked lanes
##                  through his spot (their own CovenantKit charge, forced with a longer warning).
class_name VaelKit
extends BossKit

const B := preload("res://scripts/data/boss_data.gd")

## Seconds until his next Arrow Storm.
var volley_cd: float = 0.0
## Seconds until his next Phalanx.
var phalanx_cd: float = 0.0
## Seconds until he next plants his standard.
var rally_cd: float = 0.0
## Seconds he still stands planted (0 = not planted).
var rally_left: float = 0.0
## Seconds until the standard's next view pulse.
var pulse_left: float = 0.0
## Seconds until his next Templar Charge (Last Stand only).
var cavalry_cd: float = 0.0
## True once he makes his Last Stand.
var last_stand: bool = false
## Run time his Last Stand began, s (-1 = never).
var last_stand_at: float = -1.0
## Arrow Storms called (a crossed storm counts once).
var storms: int = 0
## Phalanxes called.
var phalanxes: int = 0
## Times he planted his standard.
var rallies: int = 0
## Templar Charges called.
var cavalry: int = 0
## Enemy-ticks his standard hurried (sum over ticks of the enemies hurried).
var hurried_ticks: int = 0
## Scratch list of enemy slots near the standard.
var near: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	super()
	arrive_distance = B.VAEL_SPAWN_DISTANCE
	melee_dps = B.VAEL_MELEE_DPS
	melee_reach = B.VAEL_MELEE_REACH


func on_arrive(_sim: Sim, _i: int) -> void:
	volley_cd = B.VAEL_VOLLEY_FIRST
	phalanx_cd = B.VAEL_PHALANX_FIRST
	rally_cd = B.VAEL_RALLY_FIRST


## He takes more damage while his standard is planted (Sim.damage_enemy() multiplies by this).
func damage_taken_mult(_sim: Sim, i: int) -> float:
	return B.VAEL_RALLY_VULN if i == slot and rally_left > 0.0 else 1.0


func fight(sim: Sim, i: int, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	if not last_stand and sw.hp[i] < sw.hp_max[i] * B.VAEL_LAST_STAND_AT:
		last_stand = true
		last_stand_at = sim.t
		cd_mult = B.VAEL_LAST_STAND_COOLDOWN
		phalanx_cd = 0.0
		cavalry_cd = B.VAEL_CAVALRY_FIRST
	var d: float = Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length()
	var walk: float = base_speed[i] * (B.VAEL_LAST_STAND_SPEED if last_stand else 1.0)
	sw.speed[i] = 0.0 if rally_left > 0.0 or d <= B.VAEL_HOLD_RANGE else walk
	if sw.speed[i] == 0.0:
		sw.travel[i] = INF  # standing on purpose: the stuck check does not judge this window
	if rally_left > 0.0:
		rally_left -= dt
		_rally(sim, i, dt)
	volley_cd -= dt
	phalanx_cd -= dt
	rally_cd -= dt
	if volley_cd <= 0.0:
		volley_cd = B.VAEL_VOLLEY_EVERY * cd_mult
		_storm(sim, i)
	if phalanx_cd <= 0.0:
		phalanx_cd = B.VAEL_PHALANX_EVERY * cd_mult
		_phalanx(sim, i)
	if rally_cd <= 0.0 and rally_left <= 0.0:
		rally_cd = B.VAEL_RALLY_EVERY * cd_mult
		rally_left = B.VAEL_RALLY_TIME
		pulse_left = 0.0
		rallies += 1
	if last_stand:
		cavalry_cd -= dt
		if cavalry_cd <= 0.0:
			cavalry_cd = B.VAEL_CAVALRY_EVERY * cd_mult
			_cavalry(sim)


## Unit ground direction from him to the necromancer (RIGHT if they overlap).
func _axis(sim: Sim, i: int) -> Vector2:
	var o := Vector2(sim.motor.pos.x - sim.swarm.xs[i], sim.motor.pos.z - sim.swarm.zs[i])
	return o.normalized() if o.length() > 0.01 else Vector2.RIGHT


## An Arrow Storm: one sweep from a random side (two crossing sweeps in his Last Stand).
func _storm(sim: Sim, i: int) -> void:
	storms += 1
	var side: float = 1.0 if sim.rng.randf() < 0.5 else -1.0
	_sweep(sim, i, side, 0.0)
	if last_stand:
		_sweep(sim, i, -side, B.VAEL_VOLLEY_CROSS_DELAY)


## One sweep of lanes along his axis, centred on the necromancer, appearing from `side` (±1) of it;
## the first shows after `delay` s.
func _sweep(sim: Sim, i: int, side: float, delay: float) -> void:
	var ax: Vector2 = _axis(sim, i)
	var across: Vector2 = ax.orthogonal()
	var c := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var n: int = B.VAEL_VOLLEY_LANES
	for j in n:
		var off: float = (float(j) - float(n - 1) * 0.5) * B.VAEL_VOLLEY_SPACING * side
		var start: Vector2 = c + across * off - ax * (B.VAEL_VOLLEY_LENGTH * 0.5)
		add_strike({"shape": "lane", "tag": "vael_volley", "x": start.x, "z": start.y, "dx": ax.x, "dz": ax.y,
				"length": B.VAEL_VOLLEY_LENGTH, "width": B.VAEL_VOLLEY_WIDTH, "damage": B.VAEL_VOLLEY_DAMAGE,
				"warn": B.VAEL_VOLLEY_WARN + delay + B.VAEL_VOLLEY_STEP * float(j)})


## A Phalanx: the shield line's place shows across his axis, between him and the necromancer.
func _phalanx(sim: Sim, i: int) -> void:
	phalanxes += 1
	var ax: Vector2 = _axis(sim, i)
	var across: Vector2 = ax.orthogonal()
	var mid: Vector2 = sim.ground.clamp_inside(Vector2(sim.motor.pos.x, sim.motor.pos.z) - ax * B.VAEL_PHALANX_AHEAD, WorldData.EDGE_MARGIN)
	var half: float = float(B.VAEL_PHALANX.size() - 1) * 0.5 * B.VAEL_PHALANX_GAP
	var start: Vector2 = mid - across * half
	add_strike({"shape": "lane", "tag": "vael_phalanx", "x": start.x, "z": start.y, "dx": across.x, "dz": across.y,
			"length": half * 2.0, "width": 1.2, "warn": B.VAEL_PHALANX_WARN})


func on_strike(sim: Sim, s: Dictionary) -> void:
	if s["tag"] != "vael_phalanx":
		return
	var n: int = B.VAEL_PHALANX.size()
	for j in n:
		var u: float = float(s["length"]) * float(j) / float(maxi(1, n - 1))
		var q: Vector2 = sim.ground.clamp_inside(Vector2(float(s["x"]) + float(s["dx"]) * u, float(s["z"]) + float(s["dz"]) * u), WorldData.EDGE_MARGIN)
		sim.spawner.spawn_at(sim, sim.spawner.kind_index(B.VAEL_PHALANX[j]), q)


## The Holy Standard's aura for one tick: every other non-boss enemy in it takes an extra step.
func _rally(sim: Sim, b: int, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = B.VAEL_RALLY_RADIUS
	var p: Vector3 = sim.motor.pos
	pulse_left -= dt
	if pulse_left <= 0.0:
		pulse_left = B.VAEL_RALLY_PULSE
		if sim.fx != null:
			sim.fx.add(FxEvents.Kind.BLAST, sw.centre(b), r, "vael_rally")
	sw.grid.query(sw.xs[b], sw.zs[b], r, near)
	for i: int in near:
		if i == b or sw.alive[i] == 0 or E.KINDS[sw.kind[i]].get("boss", false):
			continue
		if Vector2(sw.xs[i] - sw.xs[b], sw.zs[i] - sw.zs[b]).length_squared() > r * r:
			continue
		hurried_ticks += 1
		var stop: float = (C.CONTACT_RANGE + sw.radius[i] - C.ENEMY_RADIUS) * 0.7
		var q: Vector2 = BannerKit.haste_step(Vector2(sw.xs[i], sw.zs[i]), Vector2(p.x, p.z), sw.speed[i] * B.VAEL_RALLY_HASTE * dt, stop)
		sw.travel[i] += Vector2(q.x - sw.xs[i], q.y - sw.zs[i]).length()
		sw.xs[i] = q.x
		sw.zs[i] = q.y
		sw.ys[i] = sim.ground.height(q.x, q.y)


## A Templar Charge: Templars appear evenly round the necromancer and charge through his spot.
func _cavalry(sim: Sim) -> void:
	cavalry += 1
	var k: int = sim.spawner.kind_index("templar")
	var tk := sim.spawner.behaviours[k] as CovenantKit
	var p := Vector2(sim.motor.pos.x, sim.motor.pos.z)
	var a0: float = sim.rng.randf() * TAU
	for j in B.VAEL_CAVALRY_COUNT:
		var a: float = a0 + TAU * float(j) / float(B.VAEL_CAVALRY_COUNT)
		var q: Vector2 = sim.ground.clamp_inside(p + Vector2(cos(a), sin(a)) * B.VAEL_CAVALRY_DIST, WorldData.EDGE_MARGIN)
		var t: int = sim.spawner.spawn_at(sim, k, q)
		if t < 0:
			continue
		var dir: Vector2 = p - q
		dir = dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT
		tk.force_charge(sim, t, dir.x, dir.y, B.VAEL_CAVALRY_WARN)


## The standard's aura while planted, then the strikes and CovenantKit's marks (view only).
func marks(sim: Sim, out: Array) -> void:
	var i: int = boss_slot(sim)
	if i >= 0 and rally_left > 0.0:
		out.append({"type": "aura", "x": sim.swarm.xs[i], "z": sim.swarm.zs[i], "r": B.VAEL_RALLY_RADIUS})
	super.marks(sim, out)


func counts() -> String:
	return "storms=%d phalanxes=%d rallies=%d hurried_enemy_s=%.0f cavalry=%d last_stand_at=%.1f s strike_dmg: %s" % [
		storms, phalanxes, rallies, float(hurried_ticks) * MovementData.TICK, cavalry, last_stand_at,
		strike_damage(PackedStringArray(["vael_volley"]))]
