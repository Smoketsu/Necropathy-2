## SlowList: the slows one weapon has put on enemies (GDD §5: Shadow Blast "wounds and
## slows", Soul Chains "slowing each"). slow() multiplies a slot's walk speed by a factor
## and remembers it; step() counts each slow down and divides the factor back out when it
## expires (or forgets it if the slot died or was reused: its gen changed). A slot slowed
## again by the same weapon only has its time refreshed, so one weapon's slows never stack.
## Moved out of ShadowBlastSpell unchanged (Dec 3, 2026) so Soul Chains shares it.
class_name SlowList
extends RefCounted

## Enemy slots slowed right now.
var slot: PackedInt32Array = PackedInt32Array()
## Each slowed slot's EnemySwarm.gen when it was slowed (a changed gen = it died or was reused).
var gen: PackedInt32Array = PackedInt32Array()
## Seconds of slow left for each slowed slot.
var left: PackedFloat32Array = PackedFloat32Array()
## Factor each slowed slot's walk speed was multiplied by, 0..1 (divided back out on expiry).
var factor: PackedFloat32Array = PackedFloat32Array()


## Slows slot i by `share` of its walk speed (0..1) for `time` s, or refreshes its time.
func slow(sim: Sim, i: int, share: float, time: float) -> void:
	var n: int = slot.find(i)
	if n >= 0 and gen[n] == sim.swarm.gen[i]:
		left[n] = time
		return
	var f: float = clampf(1.0 - share, 0.0, 1.0)
	sim.swarm.speed[i] *= f
	slot.append(i)
	gen.append(sim.swarm.gen[i])
	left.append(time)
	factor.append(f)


## Counts the slows down; an expired slow on a living, same-gen slot gives its speed back.
func step(sim: Sim, dt: float) -> void:
	var n: int = slot.size() - 1
	while n >= 0:
		left[n] -= dt
		var i: int = slot[n]
		var gone: bool = sim.swarm.alive[i] == 0 or sim.swarm.gen[i] != gen[n]
		if gone or left[n] <= 0.0:
			if not gone and factor[n] > 0.0:
				sim.swarm.speed[i] /= factor[n]
			slot.remove_at(n)
			gen.remove_at(n)
			left.remove_at(n)
			factor.remove_at(n)
		n -= 1
