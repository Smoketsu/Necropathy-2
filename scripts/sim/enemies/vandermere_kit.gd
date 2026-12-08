## VandermereKit: Captain Vandermere, Master of the Hollow Queen, the Maelstrom's boss and Act II's last
## (GDD §7, §15.0 "Act II bosses"), N1's ghost captain rebuilt for 3D, in three phases. A BossKit (arrival, the
## held timeline, his melee, death and the portal); numbers in VandermereData (B) and his EnemyData row. He
## drifts at the necromancer while farther than HOLD_RANGE, and:
##   The Crew        every CREW_EVERY s his drowned crew rises all round the necromancer CREW_RADIUS m out.
##   Dead Men's Oath while any of his latest crew still stands he takes OATH_TAKEN of every hit
##                   (damage_taken_mult(); an aura on him shows it): cut the crew down, then hit him.
##   Lantern Volley  (his row's "shot", CovenantKit): a fan of slow spectral shots; step through a gap.
##   The Heave       HEAVE_WAVES (2 / 3 / 4 by phase) waves from the whirlpool's heart (the stage's gate_at;
##                   where he stands if the necromancer is far from it), the first through the necromancer;
##                   each shows HEAVE_WARN s, then rolls round the heart for HEAVE_BURN s, low: step out of the
##                   line, then hop the wave as it comes. The whirlpool never pulls the necromancer (movement
##                   has no outside push, owner-accepted): its pull is this hazard.
##   Anchor Drop     ANCHOR_COUNT anchors, each marked where the necromancer stands when it is cast, one after
##                   another: keep moving.
##   Phases          at PHASES of his HP: shorter cooldowns, more waves, an immediate crew; phase 3 (the
##                   Maelstrom) raises a wall of water round the heart that closes to WALL_MIN m and drowns
##                   grounded feet outside it (hop over its edge to come back in).
## On the Maelstrom the basin's spiral banks carry speed round the waves; its lanes lead out.
class_name VandermereKit
extends BossKit

const B := preload("res://scripts/data/vandermere_data.gd")

## Current phase, 1..3.
var phase: int = 1
## Run time each phase began, s (index 0 = phase 1 = his arrival; -1 = not reached).
var phase_at: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0])
## Seconds until his next crew.
var crew_cd: float = 0.0
## Seconds until his next heave.
var heave_cd: float = 0.0
## Seconds until his next anchor drop.
var anchor_cd: float = 0.0
## Anchors of the current drop still to be marked, count.
var anchors_left: int = 0
## Seconds until the next anchor of the current drop is marked.
var anchor_next: float = 0.0
## His latest crew: slot, gen, slot, gen ... (BossKit.spawn_adds()).
var crew: PackedInt32Array = PackedInt32Array()
## The Maelstrom's closing wall (a "wall" strike; empty until phase 3).
var wall: Dictionary = {}
## Crews called.
var crews: int = 0
## Crewmen raised in all.
var crewmen: int = 0
## Heaves called.
var heaves: int = 0
## Waves rolled in all.
var waves: int = 0
## Anchors dropped in all.
var anchors: int = 0
## Ticks the Oath held while he lived.
var oath_ticks: int = 0


func _init() -> void:
	super()
	arrive_distance = B.SPAWN_DISTANCE
	melee_dps = B.MELEE_DPS
	melee_reach = B.MELEE_REACH


func on_arrive(sim: Sim, _i: int) -> void:
	phase_at[0] = sim.t
	crew_cd = B.CREW_FIRST
	heave_cd = B.HEAVE_FIRST
	anchor_cd = B.ANCHOR_FIRST


## Dead Men's Oath: he takes OATH_TAKEN of a hit while any of his latest crew stands (Sim.damage_enemy()).
func damage_taken_mult(sim: Sim, i: int) -> float:
	return B.OATH_TAKEN if i == slot and oath_holds(sim) else 1.0


## True while any of his latest crew still stands.
func oath_holds(sim: Sim) -> bool:
	var sw: EnemySwarm = sim.swarm
	for j in range(0, crew.size(), 2):
		if sw.alive[crew[j]] == 1 and sw.gen[crew[j]] == crew[j + 1]:
			return true
	return false


## The whirlpool's heart: the stage's gate_at while the necromancer is within VORTEX_REACH of it, else boss slot i's feet.
func heart(sim: Sim, i: int) -> Vector2:
	var g: Vector2 = sim.stage.get("gate_at", Vector2.INF)
	if g.is_finite() and g.distance_to(Vector2(sim.motor.pos.x, sim.motor.pos.z)) <= B.VORTEX_REACH:
		return g
	return Vector2(sim.swarm.xs[i], sim.swarm.zs[i])


func fight(sim: Sim, i: int, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	while phase < 3 and sw.hp[i] < sw.hp_max[i] * float(B.PHASES[phase - 1]):
		phase += 1
		phase_at[phase - 1] = sim.t
		cd_mult = B.COOLDOWN[phase - 1]
		crew_cd = 0.0
		if phase == 3:
			var c: Vector2 = heart(sim, i)
			wall = add_strike({"shape": "wall", "tag": "vandermere_wall", "x": c.x, "z": c.y, "r": B.WALL_START,
					"burn": INF, "grow": -B.WALL_SPEED, "r_min": B.WALL_MIN, "dps": B.WALL_DPS, "clear": B.WALL_CLEAR})
	if mode[i] == WALK:
		var d: float = Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length()
		sw.speed[i] = 0.0 if d <= B.HOLD_RANGE else base_speed[i]
		if sw.speed[i] == 0.0:
			sw.travel[i] = INF  # standing on purpose: the stuck check does not judge this window
	if oath_holds(sim):
		oath_ticks += 1
	crew_cd -= dt
	heave_cd -= dt
	anchor_cd -= dt
	if crew_cd <= 0.0:
		crew_cd = B.CREW_EVERY * cd_mult
		_crew(sim)
	if heave_cd <= 0.0 and anchors_left == 0:
		heave_cd = B.HEAVE_EVERY * cd_mult
		_gap()
		_heave(sim, i)
	elif anchor_cd <= 0.0 and anchors_left == 0:
		anchor_cd = B.ANCHOR_EVERY * cd_mult
		_gap()
		anchors_left = B.ANCHOR_COUNT
		anchor_next = 0.0
	if anchors_left > 0:
		anchor_next -= dt
		if anchor_next <= 0.0:
			anchor_next = B.ANCHOR_GAP
			anchors_left -= 1
			_anchor(sim)


## Holds his other moves back MOVE_GAP s after one starts.
func _gap() -> void:
	heave_cd = maxf(heave_cd, B.MOVE_GAP)
	anchor_cd = maxf(anchor_cd, B.MOVE_GAP)


## The Crew: his drowned crew rises all round the necromancer (it becomes the Oath).
func _crew(sim: Sim) -> void:
	crews += 1
	crew = spawn_adds(sim, B.CREW, Vector2(sim.motor.pos.x, sim.motor.pos.z), B.CREW_RADIUS)
	crewmen += crew.size() / 2


## The Heave: the phase's waves from the heart, evenly turned, the first through the necromancer.
func _heave(sim: Sim, i: int) -> void:
	heaves += 1
	var c: Vector2 = heart(sim, i)
	var o := Vector2(sim.motor.pos.x, sim.motor.pos.z) - c
	var a0: float = o.angle() if o.length() > 0.5 else sim.rng.randf() * TAU
	var spin: float = B.HEAVE_SPIN * (1.0 if sim.rng.randf() < 0.5 else -1.0)
	var n: int = int(B.HEAVE_WAVES[phase - 1])
	waves += n
	for j in n:
		var d := Vector2.from_angle(a0 + TAU * float(j) / float(n))
		add_strike({"shape": "lane", "tag": "vandermere_heave", "x": c.x, "z": c.y, "dx": d.x, "dz": d.y,
				"length": B.HEAVE_LENGTH, "width": B.HEAVE_WIDTH, "warn": B.HEAVE_WARN, "burn": B.HEAVE_BURN,
				"spin": spin, "damage": B.HEAVE_DAMAGE, "clear": B.HEAVE_CLEAR})


## One anchor, marked where the necromancer stands now.
func _anchor(sim: Sim) -> void:
	anchors += 1
	var q: Vector2 = sim.ground.clamp_inside(Vector2(sim.motor.pos.x, sim.motor.pos.z), WorldData.EDGE_MARGIN)
	add_strike({"shape": "disc", "tag": "vandermere_anchor", "x": q.x, "z": q.y, "r": B.ANCHOR_RADIUS,
			"warn": B.ANCHOR_WARN, "damage": B.ANCHOR_DAMAGE})


## The Oath's aura while it holds, then the strikes and CovenantKit's marks (view only).
func marks(sim: Sim, out: Array) -> void:
	var i: int = boss_slot(sim)
	if i >= 0 and oath_holds(sim):
		out.append({"type": "aura", "x": sim.swarm.xs[i], "z": sim.swarm.zs[i], "r": sim.swarm.radius[i] + 1.5})
	super.marks(sim, out)


func counts() -> String:
	return "phase=%d phase2_at=%.1f s phase3_at=%.1f s crews=%d crewmen=%d oath_s=%.1f heaves=%d waves=%d anchors=%d lanterns=%d wall_r=%.1f m strike_dmg: %s" % [
		phase, phase_at[1], phase_at[2], crews, crewmen, float(oath_ticks) * MovementData.TICK, heaves, waves, anchors, volleys,
		float(wall.get("r", 0.0)), strike_damage(PackedStringArray(["vandermere_heave", "vandermere_anchor", "vandermere_wall"]))]
