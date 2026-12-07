## GhostAim: shared targeting and hit tests of the later summon classes (GDD §5, §15.0 "Five more summon
## classes"): the densest pack within reach (the Skeleton Mage's orb, the Corpse Abomination's leap, the
## Crypt Gargoyle's dive, the Frost Wraith's freeze), whether an enemy is a boss or the miniboss (slowed,
## never locked), and the slow share a freeze or stagger puts on it. Pure functions on plain swarm data;
## deterministic: every tie breaks by distance, then by slot index.
class_name GhostAim
extends RefCounted

const E := preload("res://scripts/data/enemy_data.gd")


## The living enemy within r of point c (its body reaching in) that has the most other enemy bodies within
## `pack_r` of its body centre, or -1. Ties: the nearer to c, then the lower slot. `skip` holds slots
## already claimed by another ghost: they are passed over while any unclaimed enemy is in reach, and taken
## when only claimed ones are (an area hit loses nothing by sharing a target). `near` and `scratch` are
## caller-owned scratch lists.
static func densest(sw: EnemySwarm, c: Vector3, r: float, pack_r: float, skip: PackedInt32Array,
		near: PackedInt32Array, scratch: PackedInt32Array) -> int:
	sw.grid.query(c.x, c.z, r + sw.max_radius, near)
	var best := PackedInt32Array([-1, -1])  # [unclaimed, claimed] best slot
	var best_n := PackedInt32Array([-1, -1])
	var best_d2 := PackedFloat32Array([INF, INF])
	for i: int in near:
		if sw.alive[i] == 0:
			continue
		var ci: Vector3 = sw.centre(i)
		var d2: float = ci.distance_squared_to(c)
		var reach_i: float = r + sw.radius[i]
		if d2 > reach_i * reach_i:
			continue
		BoneHounds.bite_targets(sw, ci, pack_r, scratch)
		var n: int = scratch.size()
		var j: int = 1 if skip.has(i) else 0
		if n > best_n[j] or (n == best_n[j] and (d2 < best_d2[j] or (d2 == best_d2[j] and i < best[j]))):
			best[j] = i
			best_n[j] = n
			best_d2[j] = d2
	return best[0] if best[0] >= 0 else best[1]


## True if slot i is a boss or the miniboss (a freeze or a stagger only slows it).
static func big(sw: EnemySwarm, i: int) -> bool:
	var row: Dictionary = E.KINDS[sw.kind[i]]
	return row.get("boss", false) or row.get("miniboss", false)


## The slow share a freeze or stagger of `share` (0..1) puts on slot i: `share`, or at most `boss_cap` on a
## boss or the miniboss.
static func slow_share(sw: EnemySwarm, i: int, share: float, boss_cap: float) -> float:
	return minf(share, boss_cap) if big(sw, i) else share
