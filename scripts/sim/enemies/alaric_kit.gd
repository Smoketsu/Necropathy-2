## AlaricKit: Sir Alaric, the Gravebreaker, stage 1's boss (GDD §7), N1's kit rebuilt
## for 3D around attacks dodged by moving. A BossKit: he arrives ALARIC_SPAWN_DISTANCE from the
## necromancer the first tick Sim.boss_requested is true on the Graveyard (the Boss Gate sets it),
## with fixed HP (the same boss whenever the gate opens, × the stage's HP multiplier), and:
##   Divine Charge  (CovenantKit "charge"): a lane shows, then he dashes down it; step out sideways;
##   Hammerfall     (CovenantKit "slam"): a windup, then a shockwave ring runs out along the ground; jump it;
##   Call to Arms   a guard of infantry appears around him every ALARIC_CALL_INTERVAL s;
##   his melee      damage while the necromancer stands within his reach (BossKit's, so it is tallied);
##   Wrath          below ALARIC_WRATH_AT of his HP (N1's phase 2): shorter cooldowns, faster walk,
##                  an immediate Call to Arms.
## While he lives the spawn timeline is held; his death opens the stage's portal (BossKit).
class_name AlaricKit
extends BossKit

const B := preload("res://scripts/data/boss_data.gd")

## Seconds until his next Call to Arms.
var call_left: float = 0.0
## Calls to Arms made this fight.
var calls: int = 0
## True once he is in Wrath.
var wrath: bool = false
## Run time he entered Wrath, s (-1 = never).
var wrath_at: float = -1.0


func _init() -> void:
	super()
	arrive_distance = B.ALARIC_SPAWN_DISTANCE
	melee_dps = B.ALARIC_MELEE_DPS
	melee_reach = B.ALARIC_MELEE_REACH


func on_arrive(_sim: Sim, _i: int) -> void:
	call_left = B.ALARIC_CALL_FIRST


func fight(sim: Sim, i: int, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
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


func counts() -> String:
	return "charges=%d slams=%d calls=%d wrath_at=%.1f s" % [charges, slams, calls, wrath_at]
