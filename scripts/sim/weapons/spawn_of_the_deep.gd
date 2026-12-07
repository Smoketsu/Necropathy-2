## SpawnOfTheDeep: the grab class (GDD §5, §15.0 "The last five summon classes"): one or two ghost spawn on the
## Bone Ring. When one's timer is up it picks the densest pack whose body is within `range` (× Strike Range) of
## its post (GhostAim.densest()) and tentacles rise from the ground under that pack's centre: every enemy body
## within `grab_radius` (× Area) is held fast (its hold SlowList at `hold` of its walk speed, for `hold_time` ×
## Duration s but never past `hold_cap`; a boss or the miniboss only slowed by `boss_slow`; Sim.holds keeps any
## enemy from being held again, by this or the Frost Wraith, until `thaw_grace` s after it was let go, so nothing
## is held for good or counts as stuck) and squeezed: every `squeeze_tick` s each held enemy takes `damage` ×
## squeeze_tick / hold_time through Sim.damage_enemy() (the whole `damage` over a plain hold). The grab is
## recorded on the ghost (GhostHost.slash_tick / slash_yaw for the turn and kick, pounce_at for where the
## tentacles stand; the ghost never leaves its post); a BLAST event marks the grab. Evolved (Leviathan) a third
## spawn rises, the grip is wider, longer and crushes harder. Deterministic: ties as GhostAim, slot order.
class_name SpawnOfTheDeep
extends SummonClass

const FX := preload("res://scripts/data/fx_data.gd")

## The holds this class has put on enemies (read by the squeeze and the view).
var holds: SlowList = SlowList.new()
## Seconds until the next squeeze.
var squeeze_t: float = 0.0
## Scratch list of enemy slots in a grab.
var hits: PackedInt32Array = PackedInt32Array()
## Scratch lists for GhostAim.densest().
var near: PackedInt32Array = PackedInt32Array()
## See near.
var scratch: PackedInt32Array = PackedInt32Array()
## Grabs this run (the autotest's line).
var grabs: int = 0
## Enemies held by them this run.
var held: int = 0
## Squeeze hits this run.
var squeezes: int = 0


func step(sim: Sim, dt: float) -> void:
	holds.step(sim, dt)
	squeeze_t -= dt
	if squeeze_t <= 0.0:
		squeeze_t += float(stats["squeeze_tick"])
		squeeze(sim)
	var h: GhostHost = sim.host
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
	var r: float = float(stats["grab_radius"]) * sim.stats.value(S.Stat.AREA)
	var e: int = GhostAim.densest(sw, post, reach(sim), r, h.claimed, near, scratch)
	if e < 0:
		return false
	h.claimed.append(e)  # this tick only: two spawn ready together grab two packs
	var at: Vector3 = sw.centre(e)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, r, id)
	var time: float = hold_for(sim)
	BoneHounds.bite_targets(sw, at, r, hits)
	for i: int in hits:
		if sim.holds.can_hold(sim, i):
			sim.holds.mark(sim, i, time, float(stats["thaw_grace"]))
			holds.slow(sim, i, GhostAim.slow_share(sw, i, float(stats["hold"]), float(stats["boss_slow"])), time)
			held += 1
	grabs += 1
	h.pounce_at[k] = at
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(at.z - post.z, at.x - post.x)
	return true


## Seconds a grab holds right now: `hold_time` × Duration, never past `hold_cap`.
func hold_for(sim: Sim) -> float:
	return minf(float(stats["hold_time"]) * sim.stats.value(S.Stat.DURATION), float(stats["hold_cap"]))


## One squeeze: every enemy still held (same gen) takes its share of the grab's damage.
func squeeze(sim: Sim) -> void:
	if holds.slot.is_empty():
		return
	var dmg: float = hit_damage(sim) * float(stats["squeeze_tick"]) / float(stats["hold_time"])
	var list: PackedInt32Array = holds.slot.duplicate()  # a kill does not change the list (step() drops it next tick)
	var gens: PackedInt32Array = holds.gen.duplicate()
	for n in list.size():
		if sim.swarm.alive[list[n]] == 1 and sim.swarm.gen[list[n]] == gens[n]:
			sim.damage_enemy(list[n], dmg, id)  # no origin: it squeezes from below
			squeezes += 1


## The tentacles of every live grab: a ring on the ground and FxData.TENTACLES beams rising round it (they grow
## up over TENTACLE_RISE s and sink at the end), and a glint on each held enemy.
func marks(sim: Sim, out: Array) -> void:
	var h: GhostHost = sim.host
	var area: float = sim.stats.value(S.Stat.AREA)
	var time: float = hold_for(sim)
	for k in range(first, first + count):
		if h.slash_tick[k] < 0:
			continue
		var age: float = float(sim.ticks - h.slash_tick[k]) * MovementData.TICK
		if age >= time:
			continue
		var at: Vector3 = h.pounce_at[k]
		var r: float = float(stats["grab_radius"]) * area
		var up: float = minf(age, time - age) / FX.TENTACLE_RISE
		up = clampf(up, 0.0, 1.0)
		var feet: float = sim.ground.height(at.x, at.z)
		out.append({"type": "ring", "at": at, "r": r, "w": FX.TENTACLE_RING_WIDTH, "k": FX.TENTACLE_ALPHA})
		for j in FX.TENTACLES:
			var a: float = TAU * float(j) / float(FX.TENTACLES) + float(k)
			var base := Vector3(at.x + cos(a) * r * FX.TENTACLE_OUT, feet, at.z + sin(a) * r * FX.TENTACLE_OUT)
			var tip: Vector3 = base.lerp(Vector3(at.x, feet, at.z), FX.TENTACLE_LEAN) + Vector3(0.0, FX.TENTACLE_HEIGHT * up, 0.0)
			out.append({"type": "beam", "at": base, "to": tip, "w": FX.TENTACLE_WIDTH, "k": up})


## The autotest's part of the classes line.
func report() -> String:
	return "grabs=%d held=%d avg=%.2f squeezes=%d held_now=%d" % [grabs, held, float(held) / float(maxi(1, grabs)), squeezes, holds.slot.size()]
