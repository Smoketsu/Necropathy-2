## SoulChainsSpell: the lightning (GDD §5 "Arcs from enemy to enemy, slowing each"). Each
## cast a bolt of soul lightning leaps from the necromancer to the nearest enemy within
## `range`, then from that enemy to the nearest one not yet struck within `jump` m (× Area),
## and so on, up to `chains` enemies (SoulChainsSpell.chain_targets(), self-checked). Every
## enemy struck takes `damage` through Sim.damage_enemy() and is slowed by `slow` (share of
## its walk speed) for `slow_time` s (× Duration; SlowList: never stacks). A cast waits while
## no enemy is in range. Each link is recorded for the view as one ARC event (staff to the
## first enemy, then enemy to enemy), drawn as one jagged flash. Evolved (Chains of the
## Damned) the chain runs longer, leaps farther and bites harder. Deterministic: nearest
## breaks ties by slot index.
class_name SoulChainsSpell
extends Spell

## The slows this spell has put on enemies.
var slows: SlowList = SlowList.new()
## Casts this run (the autotest's chains line).
var casts: int = 0
## Enemies struck this run, every link counted (the autotest's chains line).
var links: int = 0
## Scratch list of the enemies struck by one cast, in chain order.
var struck: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	slows.step(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	var from: Vector3 = origin(sim)
	chain_targets(sim.swarm, from, float(stats["range"]), float(stats["jump"]) * sim.stats.value(S.Stat.AREA), int(stats["chains"]), struck)
	if struck.is_empty():
		return false
	casts += 1
	links += struck.size()
	var dmg: float = hit_damage(sim)
	var slow_t: float = float(stats["slow_time"]) * sim.stats.value(S.Stat.DURATION)
	var prev: Vector3 = from
	for i: int in struck:
		var at: Vector3 = sim.swarm.centre(i)
		if sim.fx != null:
			sim.fx.add(FxEvents.Kind.ARC, prev, 0.0, id, at)
		prev = at
		sim.damage_enemy(i, dmg, id, prev)  # origin: the previous link
		if sim.swarm.alive[i] == 1:
			slows.slow(sim, i, float(stats["slow"]), slow_t)
	return true


## Fills `out` with the chain from point `from`: the nearest enemy within `first_range`, then
## repeatedly the nearest enemy not yet in the chain within `jump` of the last one, up to `n`
## enemies (fewer if the chain runs out of neighbours; empty if none is in range).
static func chain_targets(sw: EnemySwarm, from: Vector3, first_range: float, jump: float, n: int, out: PackedInt32Array) -> void:
	out.clear()
	var e: int = sw.nearest(from, first_range)
	while e >= 0 and out.size() < n:
		out.append(e)
		e = sw.nearest(sw.centre(e), jump, out)
