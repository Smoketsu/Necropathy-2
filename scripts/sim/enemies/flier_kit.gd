## FlierKit: the behaviour of a flying kind (GDD §7 "Fliers (Censer Angel): ignores terrain, dives"), driven by
## its EnemyData row's "fly" and "charge" keys. It walks at the necromancer like everything else (enemies always
## advance; the swarm moves it) but hovers: its feet ride `height` m above the ground (EnemySwarm.lift, one plain
## number per slot), out of reach of contact and of the ground strikes (EnemyData.GROUND_ONLY_SOURCES, dropped
## in Sim.damage_enemy()). Its attack is CovenantKit's charge used as a **swoop**: it holds still while its lane
## shows, then dives down it, sinking at `dive` m/s to `low` (where contact and the ground strikes reach it, and
## the charge's hit test, against the body, can touch the necromancer: step out of the lane or hop over it), and
## after the lane climbs back at `climb` m/s. Every 3D hit test (shots, beams, blasts, the Gargoyle's dive) reads
## its real height through EnemySwarm.centre(). marks() adds a dark shadow under each one so its place reads.
## Deterministic: the lift is plain data stepped once a tick from the slot's mode.
class_name FlierKit
extends CovenantKit


## Lift of a swoop's bottom: low enough to count as low (AIR_LOW_LIFT), never below `low`.
static func swoop_lift(lift: float, low: float, dive: float, dt: float) -> float:
	return maxf(low, lift - dive * dt)


## Lift while hovering or climbing back: up toward `height` at `climb` m/s.
static func hover_lift(lift: float, height: float, climb: float, dt: float) -> float:
	return minf(height, lift + climb * dt)


func on_spawn(sim: Sim, i: int) -> void:
	super(sim, i)
	sim.swarm.lift[i] = float(row()["fly"]["height"])  # it arrives in the air
	sim.swarm.ys[i] += sim.swarm.lift[i]


func step(sim: Sim, dt: float) -> void:
	super(sim, dt)
	var fl: Dictionary = row()["fly"]
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 0 or sw.kind[i] != kind:
			continue
		if mode[i] == CHARGE:
			sw.lift[i] = swoop_lift(sw.lift[i], float(fl["low"]), float(fl["dive"]), dt)
		elif mode[i] != CHARGE_WARN:
			sw.lift[i] = hover_lift(sw.lift[i], float(fl["height"]), float(fl["climb"]), dt)
		sw.ys[i] = sim.ground.height(sw.xs[i], sw.zs[i]) + sw.lift[i]


func marks(sim: Sim, out: Array) -> void:
	super(sim, out)
	var r: float = float(row()["fly"]["shadow"])
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 1 and sw.kind[i] == kind:
			out.append({"type": "shadow", "x": sw.xs[i], "z": sw.zs[i], "r": r * (1.0 + 0.1 * sw.lift[i])})
