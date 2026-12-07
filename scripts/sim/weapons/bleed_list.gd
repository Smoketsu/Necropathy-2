## BleedList: the bleeds one weapon has put on enemies (GDD §5 Grave Rogue "bleeds"), damage over time.
## add() pours an amount of damage into a slot's bleed and restarts its time; step() deals what is left
## evenly over that time in pulses every BLEED_TICK s through Sim.damage_enemy() (so a bleed never floods
## the hit effects), and forgets a slot that died or was reused (its gen changed). A slot cut again keeps
## its unpaid bleed and adds the new one, so every bleed is paid in full while the enemy lives.
## Deterministic: entries are kept in the order they were added and stepped in that order.
class_name BleedList
extends RefCounted

const H := preload("res://scripts/data/host_data.gd")

## Enemy slots bleeding right now.
var slot: PackedInt32Array = PackedInt32Array()
## Each bleeding slot's EnemySwarm.gen when it was cut (a changed gen = it died or was reused).
var gen: PackedInt32Array = PackedInt32Array()
## Damage still to be dealt to each bleeding slot, HP.
var pool: PackedFloat32Array = PackedFloat32Array()
## Seconds of bleed left for each slot.
var left: PackedFloat32Array = PackedFloat32Array()
## Seconds until each slot's next pulse.
var pulse: PackedFloat32Array = PackedFloat32Array()
## Bleed damage dealt this run, HP (the autotest's line).
var dealt: float = 0.0


## Adds `amount` HP of bleed to slot i, paid over `time` s from now.
func add(sim: Sim, i: int, amount: float, time: float) -> void:
	var n: int = slot.find(i)
	if n >= 0 and gen[n] == sim.swarm.gen[i]:
		pool[n] += amount
		left[n] = maxf(time, H.BLEED_TICK)
		return
	slot.append(i)
	gen.append(sim.swarm.gen[i])
	pool.append(amount)
	left.append(maxf(time, H.BLEED_TICK))
	pulse.append(H.BLEED_TICK)


## Counts the bleeds down and deals each pulse's share; a slot that died, was reused or is paid in full is dropped.
func step(sim: Sim, dt: float, source: String) -> void:
	var n: int = 0
	while n < slot.size():
		var i: int = slot[n]
		if sim.swarm.alive[i] == 0 or sim.swarm.gen[i] != gen[n] or pool[n] <= 0.0:
			_drop(n)
			continue
		pulse[n] -= dt
		if pulse[n] <= 0.0:
			var share: float = minf(1.0, H.BLEED_TICK / maxf(left[n], H.BLEED_TICK))
			var d: float = pool[n] * share
			pool[n] -= d
			left[n] -= H.BLEED_TICK
			pulse[n] += H.BLEED_TICK
			dealt += minf(d, sim.swarm.hp[i])
			sim.damage_enemy(i, d, source)  # no origin: a bleed has no direction
		n += 1


func _drop(n: int) -> void:
	slot.remove_at(n)
	gen.remove_at(n)
	pool.remove_at(n)
	left.remove_at(n)
	pulse.remove_at(n)
