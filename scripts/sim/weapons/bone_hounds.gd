## BoneHounds: the pack class (GDD §5): many cheap ghosts that all strike one shared
## prey (the nearest enemy within reach of the necromancer, kept until it dies or leaves
## reach). A bite gains `pack_bonus` for every other hound mid-strike on the same prey,
## up to `pack_cap` others; damage grows with the necromancer's speed (`speed_scale`).
## Evolved (Hellhound) the bites also scorch the enemies around the prey (cleave).
class_name BoneHounds
extends SummonClass

## Enemy slot the pack hunts (-1 = none).
var prey: int = -1
## The prey's EnemySwarm.gen when it was picked (a changed gen = it died or was reused).
var prey_gen: int = 0


func attack(sim: Sim, k: int) -> bool:
	var sw: EnemySwarm = sim.swarm
	var centre: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var r: float = reach(sim)
	if prey < 0 or sw.alive[prey] == 0 or sw.gen[prey] != prey_gen or sw.centre(prey).distance_to(centre) > r:
		prey = sw.nearest(centre, r)
		if prey < 0:
			return false
		prey_gen = sw.gen[prey]
		sim.host.claimed.append(prey)  # other melee classes look elsewhere
	var h: GhostHost = sim.host
	h.target[k] = prey
	h.target_gen[k] = prey_gen
	h.strike_t[k] = 0.0
	return true


func land(sim: Sim, k: int) -> void:
	var h: GhostHost = sim.host
	var e: int = h.target[k]
	if e < 0 or sim.swarm.alive[e] == 0 or sim.swarm.gen[e] != h.target_gen[k]:
		return
	var others: int = -1  # this hound counts itself below
	for j in range(first, first + count):
		if h.strike_t[j] >= 0.0 and h.target[j] == e:
			others += 1
	var bonus: float = float(stats["pack_bonus"]) * float(mini(others, int(stats["pack_cap"])))
	var c: Vector3 = sim.swarm.centre(e)
	var dmg: float = hit_damage(sim) * (1.0 + bonus)
	sim.damage_enemy(e, dmg, id)
	cleave(sim, c, dmg)
