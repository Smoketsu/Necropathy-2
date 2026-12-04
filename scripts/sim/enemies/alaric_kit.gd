## AlaricKit: Sir Alaric, the Gravebreaker, stage 1's boss (GDD §7), N1's kit rebuilt
## for 3D around attacks dodged by moving. He arrives ALARIC_SPAWN_DISTANCE from the
## necromancer the first tick Sim.boss_requested is true (the Boss Gate sets it), with
## fixed HP (the same boss whenever the gate opens, × the depth's HP multiplier), and:
##   Divine Charge  (CovenantKit "charge"): a lane shows, then he dashes down it; step out sideways;
##   Hammerfall     (CovenantKit "slam"): a windup, then a shockwave ring runs out along the ground; jump it;
##   Call to Arms   a guard of infantry appears around him every ALARIC_CALL_INTERVAL s;
##   his melee      damage while the necromancer stands within his reach (his own, so it is tallied);
##   Wrath          below ALARIC_WRATH_AT of his HP (N1's phase 2): shorter cooldowns, faster walk,
##                  an immediate Call to Arms.
## While he lives the spawn timeline is held (Spawner.held): the fight is a duel with his guard.
## His death calls Sim.clear_depth() (the stage's portal opens). bar() feeds the HUD's boss bar.
## He arrives only on a stage whose row names his kind as its boss; until Marshal Vael and Seraphine
## exist, their placeholder rows (EnemyData "vael", "seraphine") use this kit too, with the stage's HP.
class_name AlaricKit
extends CovenantKit

const B := preload("res://scripts/data/boss_data.gd")

## Swarm slot Sir Alaric holds (-1 = not spawned yet).
var slot: int = -1
## EnemySwarm.gen of his slot when he spawned (a changed gen = he is gone).
var slot_gen: int = 0
## Run time he arrived, s (-1 = not yet).
var spawned_at: float = -1.0
## Run time he died, s (-1 = alive or never spawned).
var killed_at: float = -1.0
## Necromancer's damage taken when he arrived, HP (the fight's total is measured from here).
var taken_at_spawn: float = 0.0
## Seconds until his next Call to Arms.
var call_left: float = 0.0
## Calls to Arms made this fight.
var calls: int = 0
## True once he is in Wrath.
var wrath: bool = false
## Run time he entered Wrath, s (-1 = never).
var wrath_at: float = -1.0


## His slot while he lives, else -1.
func boss_slot(sim: Sim) -> int:
	if slot < 0 or sim.swarm.alive[slot] == 0 or sim.swarm.gen[slot] != slot_gen:
		return -1
	return slot


func step(sim: Sim, dt: float) -> void:
	if sim.boss_requested and spawned_at < 0.0 and String(row()["id"]) == String(sim.stage["boss"]):
		_arrive(sim)
	super.step(sim, dt)
	var i: int = boss_slot(sim)
	sim.spawner.held = i >= 0  # the duel: the timeline waits while he lives
	if i < 0:
		return
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	var reach: float = sw.radius[i] + B.ALARIC_MELEE_REACH
	if Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length() <= reach and absf(p.y - sw.ys[i]) <= C.CONTACT_HEIGHT:
		_hurt(sim, B.ALARIC_MELEE_DPS * dt)
	if not wrath and sw.hp[i] < sw.hp_max[i] * B.ALARIC_WRATH_AT:
		wrath = true
		wrath_at = sim.t
		cd_mult = B.ALARIC_WRATH_COOLDOWN
		set_speed(sim, i, base_speed[i] * B.ALARIC_WRATH_SPEED)
		call_left = 0.0
	call_left -= dt
	if call_left <= 0.0:
		call_left = B.ALARIC_CALL_INTERVAL * cd_mult
		_call_to_arms(sim, i)


## Puts him on the map (retried next tick if the pool is full).
func _arrive(sim: Sim) -> void:
	var a: float = sim.rng.randf() * TAU
	var q: Vector2 = sim.ground.clamp_floor(Vector2(sim.motor.pos.x + cos(a) * B.ALARIC_SPAWN_DISTANCE,
			sim.motor.pos.z + sin(a) * B.ALARIC_SPAWN_DISTANCE), WorldData.SPAWN_FLOOR_MARGIN)
	var i: int = sim.spawner.spawn_at(sim, kind, q)
	if i < 0:
		return
	var hp: float = float(row()["hp"]) * float(sim.stage["hp_mult"])
	sim.swarm.hp[i] = hp  # fixed: no run-time growth
	sim.swarm.hp_max[i] = hp
	slot = i
	slot_gen = sim.swarm.gen[i]
	spawned_at = sim.t
	sim.stage_log[-1]["boss_at"] = sim.stage_t()
	taken_at_spawn = sim.damage_taken
	call_left = B.ALARIC_CALL_FIRST


## A guard of infantry appears in a circle around him.
func _call_to_arms(sim: Sim, i: int) -> void:
	calls += 1
	var total: int = 0
	for g: Array in B.ALARIC_GUARD:
		total += int(g[1])
	var n: int = 0
	for g: Array in B.ALARIC_GUARD:
		var k: int = sim.spawner.kind_index(g[0])
		for c in int(g[1]):
			var a: float = TAU * float(n) / float(total)
			n += 1
			sim.spawner.spawn_at(sim, k, sim.ground.clamp_inside(Vector2(sim.swarm.xs[i] + cos(a) * B.ALARIC_GUARD_RADIUS,
					sim.swarm.zs[i] + sin(a) * B.ALARIC_GUARD_RADIUS), WorldData.EDGE_MARGIN))


func on_death(sim: Sim, _i: int) -> void:
	killed_at = sim.t
	sim.stage_log[-1]["killed_at"] = sim.stage_t()
	sim.clear_depth()


func bar(sim: Sim) -> Dictionary:
	var i: int = boss_slot(sim)
	if i < 0:
		return {}
	return {"name": row()["name"], "hp": sim.swarm.hp[i], "max": sim.swarm.hp_max[i], "boss": true}
