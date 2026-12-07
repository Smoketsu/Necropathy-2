## FrostWraith: the freeze class (GDD §5, §15.0 "Five more summon classes"): a small squad of ghost wraiths
## that drift at their posts on the Bone Ring. Every `aura_tick` s each wraith chills every enemy body within
## `aura_radius` (× Area) of its post: `chill` of its walk speed (its chill SlowList, refreshed while the
## enemy stays near). When a wraith's timer is up it picks the densest pack whose body is within `range`
## (× Strike Range) of its post (GhostAim.densest()), turns to it and locks it in ice: every enemy body within
## `freeze_radius` (× Area) of that pack's centre is hit once through Sim.damage_enemy() and frozen (its freeze
## SlowList: `freeze` of its walk speed, for `freeze_time` × Duration s, at most `freeze_cap`, and not again until
## `thaw_grace` s after it thawed (so a pack is held for moments, never for good); a boss or the miniboss is slowed by at
## most `boss_slow`, never locked). The cast is recorded on the ghost (GhostHost.slash_tick / slash_yaw for the
## turn and the kick, pounce_at for the point) and a BLAST event draws the ice ring. Evolved (Winter Revenant)
## the chill and the ice reach wider, and an enemy that dies while frozen shatters: `shatter` × the freeze hit
## on every enemy body within `shatter_radius` (× Area) of where it died, at most `shatter_cap` a tick (a chain
## carries on over the next ticks). Deterministic: ties break by distance then slot; the lists keep their order.
class_name FrostWraith
extends SummonClass

const C := preload("res://scripts/data/combat_data.gd")

## The chills of the wraiths' auras.
var chills: SlowList = SlowList.new()
## The freezes (read by the view to draw the ice on frozen enemies).
var freezes: SlowList = SlowList.new()
## Seconds until the next chill pass.
var aura_t: float = 0.0
## Where each frozen enemy was last seen alive, m (index = enemy slot; only read for slots in `freezes`).
var last_pos: PackedVector3Array = PackedVector3Array()
## Sim time until which each enemy slot cannot be frozen again (its freeze plus `thaw_grace`), s (index = slot).
var immune_until: PackedFloat32Array = PackedFloat32Array()
## The slot's EnemySwarm.gen when immune_until was set (a changed gen = a new enemy, not immune).
var immune_gen: PackedInt32Array = PackedInt32Array()
## Scratch list of enemy slots hit.
var hits: PackedInt32Array = PackedInt32Array()
## Enemy slots that died frozen since the last tick (they shatter this tick).
var broken: PackedInt32Array = PackedInt32Array()
## Scratch lists for GhostAim.densest().
var near: PackedInt32Array = PackedInt32Array()
## See near.
var scratch: PackedInt32Array = PackedInt32Array()
## Freezes cast this run (the autotest's line).
var casts: int = 0
## Enemies frozen by them this run.
var frozen: int = 0
## Shatters this run.
var shatters: int = 0


func step(sim: Sim, dt: float) -> void:
	if last_pos.size() != C.ALIVE_CAP:
		last_pos.resize(C.ALIVE_CAP)
		immune_until.resize(C.ALIVE_CAP)
		immune_gen.resize(C.ALIVE_CAP)
		immune_gen.fill(-1)
	_find_broken(sim)
	freezes.step(sim, dt)
	chills.step(sim, dt)
	_shatter(sim)
	var h: GhostHost = sim.host
	aura_t -= dt
	if aura_t <= 0.0:
		aura_t += float(stats["aura_tick"])
		var r: float = float(stats["aura_radius"]) * sim.stats.value(S.Stat.AREA)
		for k in range(first, first + count):
			BoneHounds.bite_targets(sim.swarm, ghost_pos(sim, k, sim.motor.pos, sim.motor.facing), r, hits)
			for i: int in hits:
				chills.slow(sim, i, float(stats["chill"]), 2.0 * float(stats["aura_tick"]))
	for k in range(first, first + count):
		h.timer[k] -= dt
		if h.timer[k] > 0.0:
			continue
		if attack(sim, k):
			h.timer[k] += attack_interval(sim)
			h.attacks += 1
		else:
			h.timer[k] = 0.0


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var post: Vector3 = ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	var r: float = float(stats["freeze_radius"]) * sim.stats.value(S.Stat.AREA)
	var e: int = GhostAim.densest(sw, post, reach(sim), r, h.claimed, near, scratch)
	if e < 0:
		return false
	h.claimed.append(e)  # this tick only: two wraiths ready together freeze two packs
	var at: Vector3 = sw.centre(e)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, r, id)
	var dmg: float = hit_damage(sim)
	var time: float = minf(float(stats["freeze_time"]) * sim.stats.value(S.Stat.DURATION), float(stats["freeze_cap"]))
	BoneHounds.bite_targets(sw, at, r, hits)
	for i: int in hits:
		sim.damage_enemy(i, dmg, id, post)  # origin: the wraith
		if sw.alive[i] == 1 and (immune_gen[i] != sw.gen[i] or sim.t >= immune_until[i]) and sim.holds.can_hold(sim, i):  # never re-frozen (or held by any class) before it thawed and walked a moment
			immune_until[i] = sim.t + time + float(stats["thaw_grace"])
			immune_gen[i] = sw.gen[i]
			sim.holds.mark(sim, i, time, float(stats["thaw_grace"]))
			freezes.slow(sim, i, GhostAim.slow_share(sw, i, float(stats["freeze"]), float(stats["boss_slow"])), time)
			last_pos[i] = sw.centre(i)
	casts += 1
	frozen += hits.size()
	h.pounce_at[k] = at
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(at.z - post.z, at.x - post.x)
	return true


## Notes where every frozen enemy is, and which frozen enemies died (or vanished) since the last tick while
## still frozen: those shatter this tick (Winter Revenant only).
func _find_broken(sim: Sim) -> void:
	broken.clear()
	var sw: EnemySwarm = sim.swarm
	var on: bool = float(stats.get("shatter", 0.0)) > 0.0
	for n in freezes.slot.size():
		var i: int = freezes.slot[n]
		if sw.alive[i] == 1 and sw.gen[i] == freezes.gen[n]:
			last_pos[i] = sw.centre(i)
		elif on and freezes.left[n] > 0.0 and broken.size() < int(stats.get("shatter_cap", 0)):
			broken.append(i)


## The shatters of the enemies found broken: each hits every enemy body near where it died. A shatter that
## kills a frozen enemy is found next tick, so a chain spreads one ring a tick.
func _shatter(sim: Sim) -> void:
	if broken.is_empty():
		return
	var r: float = float(stats["shatter_radius"]) * sim.stats.value(S.Stat.AREA)
	var dmg: float = hit_damage(sim) * float(stats["shatter"])
	for i: int in broken:
		var at: Vector3 = last_pos[i]
		if sim.fx != null:
			sim.fx.add(FxEvents.Kind.BLAST, at, r, "frost_wraith_shatter")
		BoneHounds.bite_targets(sim.swarm, at, r, hits)
		for j: int in hits:
			sim.damage_enemy(j, dmg, id)  # no origin: the shatter bursts out of the frozen body
		shatters += 1


## The autotest's part of the classes line.
func report() -> String:
	return "freezes=%d frozen=%d avg=%.2f chilled_now=%d shatters=%d" % [casts, frozen, float(frozen) / float(maxi(1, casts)), chills.slot.size(), shatters]
