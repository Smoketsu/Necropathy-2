## SkeletonMage: the burst caster class (GDD §5, §15.0 "Five more summon classes"): a small squad of ghost
## mages on the inner ring. When a mage's timer is up it picks the densest pack within `range` (× Strike
## Range) of the necromancer (GhostAim.densest(), the claimed list keeps two mages off one pack), turns to
## it and lobs one slow glowing orb at where that pack will be: the aim is led toward the necromancer by
## the centre enemy's walk over the flight (lead_point()). The orb is not a body or a shot: it is the
## mage's launch tick and the landing point (GhostHost.slash_tick / slash_yaw for the turn and the kick,
## pounce_at for the point; pounce_tick stays -1, so the mage itself never leaves its post). `travel` s
## later it bursts there: every enemy body within `burst_radius` (× Area) is hit once through
## Sim.damage_enemy() (BoneHounds.bite_targets()), and a BLAST event draws the ring. The view draws the orb
## along lob_pos(). A mage does not lob again while its orb flies. Evolved (Lich) a fourth caster joins and
## the bursts grow wider and harder. Deterministic: ties break by distance then slot, and every enemy in
## the burst is hit.
class_name SkeletonMage
extends SummonClass

## Scratch list of enemy slots in a burst.
var hits: PackedInt32Array = PackedInt32Array()
## Scratch lists for GhostAim.densest().
var near: PackedInt32Array = PackedInt32Array()
## See near.
var scratch: PackedInt32Array = PackedInt32Array()
## Orbs that burst this run (the autotest's line).
var bursts: int = 0
## Enemy hits by those bursts this run.
var burst_hits: int = 0


## Steps every mage one tick: an orb in flight bursts once `travel` s have passed since its launch; a mage
## with no orb in flight lobs again once its timer is up.
func step(sim: Sim, dt: float) -> void:
	var h: GhostHost = sim.host
	var t: float = float(stats["travel"])
	for k in range(first, first + count):
		h.timer[k] -= dt
		if h.target[k] >= 0:
			if float(sim.ticks - h.slash_tick[k]) * MovementData.TICK < t:
				continue  # its orb is still flying
			_burst(sim, k)
			h.target[k] = -1
		if h.timer[k] > 0.0:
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
	var r: float = float(stats["burst_radius"]) * sim.stats.value(S.Stat.AREA)
	var e: int = GhostAim.densest(sw, c, reach(sim), r, h.claimed, near, scratch)
	if e < 0:
		return false
	h.claimed.append(e)
	h.target[k] = e
	h.target_gen[k] = sw.gen[e]
	var at: Vector3 = lead_point(sw.centre(e), c, sw.speed[e], float(stats["travel"]))
	h.pounce_at[k] = at
	var from: Vector3 = ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(at.z - from.z, at.x - from.x)
	return true


func _burst(sim: Sim, k: int) -> void:
	var at: Vector3 = sim.host.pounce_at[k]
	var r: float = float(stats["burst_radius"]) * sim.stats.value(S.Stat.AREA)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, r, id)
	var dmg: float = hit_damage(sim)
	BoneHounds.bite_targets(sim.swarm, at, r, hits)
	bursts += 1
	burst_hits += hits.size()
	for i: int in hits:
		sim.damage_enemy(i, dmg, id, at)  # origin: the burst


## Where an enemy at `at` walking at `speed` m/s straight toward the necromancer's body centre `c` will be
## after `t` s, never past halfway to him (enemies always advance, GDD §1). Pure.
static func lead_point(at: Vector3, c: Vector3, speed: float, t: float) -> Vector3:
	var d: Vector3 = c - at
	var dist: float = d.length()
	if dist < 0.001:
		return at
	return at + d / dist * minf(speed * t, dist * 0.5)


## Where an orb is, u (0..1) through its flight from `from` to `to`: on the straight line, lifted by a
## parabola `height` m tall at the middle. Pure; the view draws it.
static func lob_pos(from: Vector3, to: Vector3, u: float, height: float) -> Vector3:
	var v: float = clampf(u, 0.0, 1.0)
	return from.lerp(to, v) + Vector3(0.0, 4.0 * height * v * (1.0 - v), 0.0)


## The autotest's part of the classes line.
func report() -> String:
	return "bursts=%d hits=%d avg=%.2f" % [bursts, burst_hits, float(burst_hits) / float(maxi(1, bursts))]
