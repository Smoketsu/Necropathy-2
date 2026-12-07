## BoneHounds: the pack class (GDD §5, §15.0 "Skeleton Archer and Bone Hounds rework"): a
## small pack of ghost hounds that wait on their posts on the Bone Ring and pounce. When a
## hound's timer is up and an enemy body is within `range` (× Strike Range) of its post, it
## picks the nearest one no other hound is pouncing on and leaps at the point where that
## enemy is now: a fixed arc out to that landing point in `travel` s and back to its post in
## another `travel` s (pounce_pos(); a post offset and a timer, never a body). At the landing
## it bites once: every enemy body within `bite_radius` (× Area) of the landing point is hit
## through Sim.damage_enemy() (bite_targets()); damage grows with the necromancer's speed
## (`speed_scale`). The pounce is recorded on the ghost (GhostHost.pounce_tick / pounce_at)
## for the view; the bite is also a BLAST event for the view's ring. Evolved (Hellhound) the
## bites burn harder over a wider scorch. Deterministic: ties break by slot index and every
## enemy in the bite is hit, so the hit order never changes who is hit.
class_name BoneHounds
extends SummonClass

## Scratch list of enemy slots near a bite.
var hits: PackedInt32Array = PackedInt32Array()


## Steps every hound one tick: a pouncing hound bites when it lands, and is back on its post
## 2 × `travel` s after it leapt; its timer runs meanwhile, and it leaps again once the timer
## is up and it is back.
func step(sim: Sim, dt: float) -> void:
	var h: GhostHost = sim.host
	var t: float = float(stats["travel"])
	for k in range(first, first + count):
		h.timer[k] -= dt
		var busy: bool = false
		if h.pounce_tick[k] >= 0:
			var age: float = float(sim.ticks - h.pounce_tick[k]) * MovementData.TICK
			if h.target[k] >= 0 and age >= t:
				_bite(sim, k)
				h.target[k] = -1  # landed: the enemy is free for the others again
			busy = age < 2.0 * t
		if busy or h.timer[k] > 0.0:
			continue
		if attack(sim, k):
			h.timer[k] = maxf(h.timer[k], 0.0) + attack_interval(sim)  # no debt piles up while it was away
			h.attacks += 1
		else:
			h.timer[k] = 0.0


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var post: Vector3 = h.post_pos(k, sim.motor.pos, sim.motor.facing)
	var r: float = reach(sim)
	var e: int = sw.nearest(post, r + sw.max_radius, h.claimed)
	if e < 0 or sw.centre(e).distance_to(post) > r + sw.radius[e]:
		return false
	h.claimed.append(e)
	h.target[k] = e
	h.target_gen[k] = sw.gen[e]
	h.pounce_tick[k] = sim.ticks
	h.pounce_at[k] = sw.centre(e)
	return true


## The landing: one bite on every enemy within the bite radius of the landing point.
func _bite(sim: Sim, k: int) -> void:
	var at: Vector3 = sim.host.pounce_at[k]
	var r: float = float(stats["bite_radius"]) * sim.stats.value(S.Stat.AREA)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, r, id)
	var dmg: float = hit_damage(sim)
	bite_targets(sim.swarm, at, r, hits)
	for i: int in hits:
		sim.damage_enemy(i, dmg, id, at)  # origin: the landing hound


## Fills `out` with every living enemy whose body (its radius included) is within r of the
## landing point `at` (3D distance from its body centre), in slot order.
static func bite_targets(sw: EnemySwarm, at: Vector3, r: float, out: PackedInt32Array) -> void:
	out.clear()
	var near := PackedInt32Array()
	sw.grid.query(at.x, at.z, r + sw.max_radius, near)
	for i: int in near:
		var reach_i: float = r + sw.radius[i]
		if sw.alive[i] == 1 and sw.centre(i).distance_squared_to(at) <= reach_i * reach_i:
			out.append(i)
	out.sort()


## Where a pouncing hound is, u (0..1) through its whole pounce (0 = leaving the post, 0.5 =
## landing, 1 = back): along the straight line between `post` and the landing point `at`, out
## then back, lifted by a hump of `height` m at the middle of each half. Pure; the view draws it.
static func pounce_pos(post: Vector3, at: Vector3, u: float, height: float) -> Vector3:
	var s: float = clampf(1.0 - absf(2.0 * u - 1.0), 0.0, 1.0)  # 0 -> 1 -> 0
	return post.lerp(at, s) + Vector3(0.0, height * sin(PI * fposmod(2.0 * u, 1.0)), 0.0)
