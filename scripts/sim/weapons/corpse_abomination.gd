## CorpseAbomination: the ground stomp class (GDD §5, §15.0 "Five more summon classes"): one or two big
## ghosts on the Bone Ring. When an abomination's timer is up it picks the densest pack whose body is within
## `range` (× Strike Range) of its post (GhostAim.densest()) and leaps at that pack's centre: the same fixed
## out-and-back arc as the Bone Hounds' pounce (BoneHounds.step() / pounce_pos(), `travel` s each way,
## heavier and higher; GhostHost.pounce_tick / pounce_at; a post offset and a timer, never a body). At the
## landing it stomps: every enemy body within `stomp_radius` (× Area) of the landing point is hit once
## through Sim.damage_enemy() and staggered (its own SlowList: `stagger` of its walk speed for `stagger_time`
## × Duration s; a boss or the miniboss at most `boss_slow`). A BLAST event draws the ring. Evolved (Bone
## Colossus) the ring is far wider, hits harder and holds longer. Deterministic as the hounds.
class_name CorpseAbomination
extends BoneHounds

## The staggers this class has put on enemies.
var slows: SlowList = SlowList.new()
## Scratch lists for GhostAim.densest().
var near: PackedInt32Array = PackedInt32Array()
## See near.
var scratch: PackedInt32Array = PackedInt32Array()
## Stomps this run (the autotest's line).
var stomps: int = 0
## Enemy hits by those stomps this run.
var stomp_hits: int = 0


func step(sim: Sim, dt: float) -> void:
	slows.step(sim, dt)
	super.step(sim, dt)


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var post: Vector3 = ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	var r: float = float(stats["stomp_radius"]) * sim.stats.value(S.Stat.AREA)
	var e: int = GhostAim.densest(sw, post, reach(sim), r, h.claimed, near, scratch)
	if e < 0:
		return false
	h.claimed.append(e)
	h.target[k] = e
	h.target_gen[k] = sw.gen[e]
	h.pounce_tick[k] = sim.ticks
	h.pounce_at[k] = sw.centre(e)
	return true


## The landing: the stomp ring (overrides the hound's bite).
func _bite(sim: Sim, k: int) -> void:
	var h: GhostHost = sim.host
	var r: float = float(stats["stomp_radius"]) * sim.stats.value(S.Stat.AREA)
	var at: Vector3 = GhostAim.release_point(sim.swarm, h.pounce_at[k], h.target[k], h.target_gen[k], r, near, scratch)  # re-aimed at the landing
	h.pounce_at[k] = at
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, r, id)
	stomp(sim, self, slows, at, r, hit_damage(sim), hits, at)  # origin: the stomp
	stomps += 1
	stomp_hits += hits.size()


## One stomp or dive of weapon w at `at`: every enemy body within r is hit for `dmg` through
## Sim.damage_enemy() and, if w has a `stagger`, staggered through `slows` (GhostAim.slow_share() caps a
## boss or the miniboss). `origin` goes to the hits (INF = none: the Gargoyle's dive falls from above). `out` ends holding the slots hit, in slot order. Shared with the Crypt Gargoyle.
static func stomp(sim: Sim, w: Weapon, slows: SlowList, at: Vector3, r: float, dmg: float, out: PackedInt32Array, origin: Vector3 = Vector3.INF) -> void:
	bite_targets(sim.swarm, at, r, out)
	var share: float = float(w.stats.get("stagger", 0.0))
	var time: float = float(w.stats.get("stagger_time", 0.0)) * sim.stats.value(S.Stat.DURATION)
	for i: int in out:
		sim.damage_enemy(i, dmg, w.id, origin)
		if share > 0.0 and sim.swarm.alive[i] == 1:
			slows.slow(sim, i, GhostAim.slow_share(sim.swarm, i, share, float(w.stats.get("boss_slow", 1.0))), time)


## The autotest's part of the classes line.
func report() -> String:
	return "stomps=%d hits=%d avg=%.2f staggered_now=%d" % [stomps, stomp_hits, float(stomp_hits) / float(maxi(1, stomps)), slows.slot.size()]
