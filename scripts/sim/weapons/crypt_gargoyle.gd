## CryptGargoyle: the aerial dive class (GDD §5, §15.0 "Five more summon classes"): a small squad of ghost
## gargoyles that circle overhead on a fixed orbit above the necromancer (ghost_pos(): `orbit_radius` m out,
## `orbit_height` m up, turning at `spin` rad/s; a post that moves on a fixed path, never a body). When a
## gargoyle's timer is up it marks the densest pack within `range` (× Strike Range) of the necromancer
## (GhostAim.densest()) and dives on it: a straight drop from its orbit to the mark in `travel` s and the climb
## back in another `travel` s (BoneHounds.step() / pounce_pos(); GhostHost.pounce_tick / pounce_at; the view
## rings the mark while the gargoyle drops). At the bottom every enemy body within `dive_radius` (× Area) of
## the mark, measured in 3D from the mark (so a flier at that height would be in reach too), is hit once
## through Sim.damage_enemy() (CorpseAbomination.stomp()); a BLAST event draws the impact. Evolved (Cathedral
## Horror) the dives come more often, hit a wider mark harder and stagger what they hit (the stomp's
## stagger, capped on bosses). Deterministic as the hounds; the orbit turns with sim time.
class_name CryptGargoyle
extends BoneHounds

## The staggers this class has put on enemies (the Cathedral Horror's dive).
var slows: SlowList = SlowList.new()
## Scratch lists for GhostAim.densest().
var near: PackedInt32Array = PackedInt32Array()
## See near.
var scratch: PackedInt32Array = PackedInt32Array()
## Dives this run (the autotest's line).
var dives: int = 0
## Enemy hits by those dives this run.
var dive_hits: int = 0


func step(sim: Sim, dt: float) -> void:
	slows.step(sim, dt)
	super.step(sim, dt)


## On the orbit: the post's angle, turned by `spin` × sim time, in the world frame (not the facing's).
func ghost_pos(sim: Sim, k: int, p: Vector3, _f: Vector2) -> Vector3:
	return orbit_pos(p, sim.host.post_angle[k] + float(stats["spin"]) * float(sim.ticks) * MovementData.TICK,
			float(stats["orbit_radius"]), float(stats["orbit_height"]))


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var c: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var r: float = float(stats["dive_radius"]) * sim.stats.value(S.Stat.AREA)
	var e: int = GhostAim.densest(sw, c, reach(sim), r, h.claimed, near, scratch)
	if e < 0:
		return false
	h.claimed.append(e)
	h.target[k] = e
	h.target_gen[k] = sw.gen[e]
	h.pounce_tick[k] = sim.ticks
	h.pounce_at[k] = sw.centre(e)
	return true


## The bottom of the dive: the impact (overrides the hound's bite).
func _bite(sim: Sim, k: int) -> void:
	var h: GhostHost = sim.host
	var r: float = float(stats["dive_radius"]) * sim.stats.value(S.Stat.AREA)
	var at: Vector3 = GhostAim.release_point(sim.swarm, h.pounce_at[k], h.target[k], h.target_gen[k], r, near, scratch)  # re-aimed at the landing
	h.pounce_at[k] = at
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, r, id)
	CorpseAbomination.stomp(sim, self, slows, at, r, hit_damage(sim), hits)  # no origin: the dive falls from above
	dives += 1
	dive_hits += hits.size()


## A point on the orbit: `r` m from the necromancer's feet p at world angle `a` (rad, atan2(z, x)), `height` m up. Pure.
static func orbit_pos(p: Vector3, a: float, r: float, height: float) -> Vector3:
	return p + Vector3(cos(a) * r, height, sin(a) * r)


## The autotest's part of the classes line.
func report() -> String:
	return "dives=%d hits=%d avg=%.2f" % [dives, dive_hits, float(dive_hits) / float(maxi(1, dives))]
