## PowderWraith: the bomber class (GDD §5, §15.0 "The last five summon classes"): a small squad of ghost powder
## wraiths on the inner ring. When one's timer is up it marks the densest pack within `range` (× Strike Range) of
## the necromancer (GhostAim.densest()), aimed ahead of that pack's walk (SkeletonMage.lead_point()), and flies
## at the mark on a fixed high arc (BoneHounds.pounce_pos(); `travel` s; GhostHost.pounce_tick / pounce_at; the
## view rings the mark while it flies). At the end it bursts: re-aimed at that moment (GhostAim.release_point()),
## every enemy body within `blast_radius` (× Area) is hit once through Sim.damage_enemy() for the biggest single
## hit of any class; a BLAST event draws it. The wraith is then gone (ghost_visible() false) and re-forms at its
## post `reform` s later; it cannot fly again before that (the longest cooldown of the classes). Never a body:
## a post, a timer and a fixed path. Evolved (Magazine Lord) a third wraith joins, the bursts are wider and
## harder and it re-forms sooner. Deterministic: ties as GhostAim, every enemy in the burst is hit.
class_name PowderWraith
extends SummonClass

const FX := preload("res://scripts/data/fx_data.gd")

## Scratch list of enemy slots in a burst.
var hits: PackedInt32Array = PackedInt32Array()
## Scratch lists for GhostAim.densest().
var near: PackedInt32Array = PackedInt32Array()
## See near.
var scratch: PackedInt32Array = PackedInt32Array()
## Bursts this run (the autotest's line).
var bursts: int = 0
## Enemy hits by those bursts this run.
var burst_hits: int = 0


## Steps every wraith one tick: a flying wraith bursts `travel` s after it left; it is back on its post
## `travel` + `reform` s after it left, and flies again once its timer is up and it is back.
func step(sim: Sim, dt: float) -> void:
	var h: GhostHost = sim.host
	var t: float = float(stats["travel"])
	for k in range(first, first + count):
		h.timer[k] -= dt
		var busy: bool = false
		if h.pounce_tick[k] >= 0:
			var age: float = float(sim.ticks - h.pounce_tick[k]) * MovementData.TICK
			if h.target[k] >= 0 and age >= t:
				_burst(sim, k)
				h.target[k] = -1
			busy = age < t + float(stats["reform"])
		if busy or h.timer[k] > 0.0:
			continue
		if attack(sim, k):
			h.timer[k] = maxf(h.timer[k], 0.0) + attack_interval(sim)
			h.attacks += 1
		else:
			h.timer[k] = 0.0


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var c: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var r: float = float(stats["blast_radius"]) * sim.stats.value(S.Stat.AREA)
	var e: int = GhostAim.densest(sw, c, reach(sim), r, h.claimed, near, scratch)
	if e < 0:
		return false
	h.claimed.append(e)
	h.target[k] = e
	h.target_gen[k] = sw.gen[e]
	h.pounce_tick[k] = sim.ticks
	h.pounce_at[k] = SkeletonMage.lead_point(sw.centre(e), c, sw.speed[e], float(stats["travel"]))
	return true


## The end of the flight: the burst, on the pack as it is now.
func _burst(sim: Sim, k: int) -> void:
	var h: GhostHost = sim.host
	var r: float = float(stats["blast_radius"]) * sim.stats.value(S.Stat.AREA)
	var at: Vector3 = GhostAim.release_point(sim.swarm, h.pounce_at[k], h.target[k], h.target_gen[k], r, near, scratch)
	h.pounce_at[k] = at
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, r, id)
	var dmg: float = hit_damage(sim)
	BoneHounds.bite_targets(sim.swarm, at, r, hits)
	for i: int in hits:
		sim.damage_enemy(i, dmg, id)  # no origin: the burst comes from above
	bursts += 1
	burst_hits += hits.size()


## Gone between its burst and re-forming at its post.
func ghost_visible(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	if h.pounce_tick[k] < 0:
		return true
	var age: float = float(sim.ticks - h.pounce_tick[k]) * MovementData.TICK
	var t: float = float(stats["travel"])
	return age < t or age >= t + float(stats["reform"])


## A gathering glow at the post over the last FxData.REFORM_GLOW_TIME s before a wraith re-forms there.
func marks(sim: Sim, out: Array) -> void:
	var h: GhostHost = sim.host
	var t: float = float(stats["travel"]) + float(stats["reform"])
	for k in range(first, first + count):
		if h.pounce_tick[k] < 0:
			continue
		var left: float = t - float(sim.ticks - h.pounce_tick[k]) * MovementData.TICK
		if left > 0.0 and left < FX.REFORM_GLOW_TIME:
			var u: float = 1.0 - left / FX.REFORM_GLOW_TIME
			out.append({"type": "glow", "at": ghost_pos(sim, k, sim.motor.pos, sim.motor.facing) + Vector3(0.0, FX.REFORM_GLOW_UP, 0.0),
					"r": FX.REFORM_GLOW_SIZE * u, "k": u, "anchor": true})


## The autotest's part of the classes line.
func report() -> String:
	return "bursts=%d hits=%d avg=%.2f" % [bursts, burst_hits, float(burst_hits) / float(maxi(1, bursts))]
