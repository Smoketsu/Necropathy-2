## BoundSuccubus: the charm class (GDD §5, §15.0 "The last five summon classes"): a small squad of ghost succubi
## on the inner ring. When one's timer is up and fewer than `charms` enemies are charmed, she charms the nearest
## charmable enemy whose body is within `range` (× Strike Range) of her post: a plain kind (no behaviour kit of its
## own: kits fire bolts, charge or lay holy ground at the necromancer, which a charm cannot turn), never a boss or
## the miniboss, and an elite only once evolved (`charm_elites` 1). For `charm_time` × Duration s (never past
## `charm_cap`) the charmed enemy stops advancing on the necromancer: it walks at the nearest other uncharmed enemy
## within `seek` m, one farther out first (EnemySwarm.lure, the one bend of "enemies always advance", bounded to `charms` <= 3 at once),
## its contact damage is off (EnemySwarm.dps, given back on release), and every `bite_every` s while it touches
## its victim (bodies within `bite_reach` m) it bites it for hit_damage() through Sim.damage_enemy(), credited to
## this weapon. A victim that dies is replaced by the next nearest; with none left in reach, the charm ends early.
## It ends when its time is up or the charmed enemy dies. A charmed enemy is not judged by the stuck check while
## charmed (EnemySwarm.travel = INF: it is walking where it was told, not stuck). The charm is recorded on the
## ghost (slash_tick / slash_yaw); a BLAST event marks the charmed enemy. Evolved (Lilim Matriarch) the charms
## last longer, bite far harder and take elites too. Deterministic: ties break by distance, then slot.
class_name BoundSuccubus
extends SummonClass

const FX := preload("res://scripts/data/fx_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## Enemy slots charmed right now.
var charmed: PackedInt32Array = PackedInt32Array()
## Each charmed slot's EnemySwarm.gen when charmed (a changed gen = it died or was reused).
var charmed_gen: PackedInt32Array = PackedInt32Array()
## Seconds of charm left for each.
var left: PackedFloat32Array = PackedFloat32Array()
## Contact damage each charmed enemy had, HP/s (given back on release).
var saved_dps: PackedFloat32Array = PackedFloat32Array()
## Seconds until each charmed enemy may bite again.
var bite_t: PackedFloat32Array = PackedFloat32Array()
## Charms this run (the autotest's line).
var charm_count: int = 0
## Bites by charmed enemies this run.
var bites: int = 0
## Charmed enemies released (time up, no victim left, or dead) this run.
var released: int = 0


func step(sim: Sim, dt: float) -> void:
	_charmed_step(sim, dt)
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
	if charmed.size() >= int(stats["charms"]):
		return false
	var h: GhostHost = sim.host
	var sw: EnemySwarm = sim.swarm
	var post: Vector3 = ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	var e: int = pick(sim, post, reach(sim))
	if e < 0:
		return false
	var v: int = victim_for(sw, e, float(stats["seek"]), charmed, sim.motor.pos)
	if v < 0:
		return false  # nobody to turn on: keep the charm for later
	charmed.append(e)
	charmed_gen.append(sw.gen[e])
	left.append(minf(float(stats["charm_time"]) * sim.stats.value(S.Stat.DURATION), float(stats["charm_cap"])))
	saved_dps.append(sw.dps[e])
	bite_t.append(0.0)
	sw.dps[e] = 0.0
	sw.lure[e] = v
	charm_count += 1
	var at: Vector3 = sw.centre(e)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, at, sw.radius[e] * FX.CHARM_RING, id)
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(at.z - post.z, at.x - post.x)
	return true


## The nearest charmable enemy whose body is within r of `post`, or -1 (ties: the nearer, then the lower slot).
func pick(sim: Sim, post: Vector3, r: float) -> int:
	var sw: EnemySwarm = sim.swarm
	var near := PackedInt32Array()
	sw.grid.query(post.x, post.z, r + sw.max_radius, near)
	var best: int = -1
	var best_d2: float = INF
	for i: int in near:
		if sw.alive[i] == 0 or charmed.has(i) or not charmable(sim, i, int(stats.get("charm_elites", 0)) > 0):
			continue
		var d2: float = sw.centre(i).distance_squared_to(post)
		var reach_i: float = r + sw.radius[i]
		if d2 <= reach_i * reach_i and (d2 < best_d2 or (d2 == best_d2 and i < best)):
			best = i
			best_d2 = d2
	return best


## True if slot i may be charmed: a plain kind (no behaviour kit), not a boss or the miniboss, and not an elite
## unless `elites`.
static func charmable(sim: Sim, i: int, elites: bool) -> bool:
	var row: Dictionary = E.KINDS[sim.swarm.kind[i]]
	if sim.spawner.behaviours[sim.swarm.kind[i]] != null or row.get("boss", false) or row.get("miniboss", false):
		return false
	return elites or not row.get("elite", false)


## The nearest living enemy other than e and not in `skip` within `seek` m of e (horizontal, centre to centre),
## preferring one no nearer the necromancer's feet `p` than e is (it walks in to meet the charmed one, instead of
## being chased toward him), or -1. Ties: the lower slot. Pure on the swarm.
static func victim_for(sw: EnemySwarm, e: int, seek: float, skip: PackedInt32Array, p: Vector3) -> int:
	var near := PackedInt32Array()
	sw.grid.query(sw.xs[e], sw.zs[e], seek, near)
	var own: float = Vector2(sw.xs[e] - p.x, sw.zs[e] - p.z).length_squared()
	var best := PackedInt32Array([-1, -1])  # [outward, any]
	var best_d2 := PackedFloat32Array([seek * seek, seek * seek])
	for j: int in near:
		if j == e or sw.alive[j] == 0 or skip.has(j):
			continue
		var d2: float = Vector2(sw.xs[j] - sw.xs[e], sw.zs[j] - sw.zs[e]).length_squared()
		var out: int = 0 if Vector2(sw.xs[j] - p.x, sw.zs[j] - p.z).length_squared() >= own else 1
		for m in range(out, 2):
			if d2 < best_d2[m] or (d2 == best_d2[m] and j < best[m]):
				best[m] = j
				best_d2[m] = d2
	return best[0] if best[0] >= 0 else best[1]


## Counts the charms down, keeps each charmed enemy on a living victim, lands its bites and releases the ended ones.
func _charmed_step(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var n: int = charmed.size() - 1
	while n >= 0:
		var i: int = charmed[n]
		var gone: bool = sw.alive[i] == 0 or sw.gen[i] != charmed_gen[n]
		left[n] -= dt
		if not gone:
			var v: int = sw.lure[i]
			if v < 0 or sw.alive[v] == 0 or charmed.has(v):
				v = victim_for(sw, i, float(stats["seek"]), charmed, sim.motor.pos)
				sw.lure[i] = v
			sw.travel[i] = INF  # walking where it was told: not judged stuck while charmed
			bite_t[n] -= dt
			if v >= 0 and bite_t[n] <= 0.0 and Vector2(sw.xs[v] - sw.xs[i], sw.zs[v] - sw.zs[i]).length() <= sw.radius[i] + sw.radius[v] + float(stats["bite_reach"]):
				bite_t[n] = float(stats["bite_every"])
				sim.damage_enemy(v, hit_damage(sim), id, sw.centre(i))  # origin: the charmed biter
				bites += 1
			if v < 0 or left[n] <= 0.0:
				release(sim, n)
		else:
			release(sim, n)
		n -= 1


## Ends charm n: a living charmed enemy gets its contact damage back and advances on the necromancer again.
func release(sim: Sim, n: int) -> void:
	var sw: EnemySwarm = sim.swarm
	var i: int = charmed[n]
	if sw.alive[i] == 1 and sw.gen[i] == charmed_gen[n]:
		sw.dps[i] = saved_dps[n]
		sw.lure[i] = -1
		sw.travel[i] = INF  # judged afresh from the next stuck check
	charmed.remove_at(n)
	charmed_gen.remove_at(n)
	left.remove_at(n)
	saved_dps.remove_at(n)
	bite_t.remove_at(n)
	released += 1


## A pink heart-glow over every charmed enemy, a ring at its feet and a faint line to its victim.
func marks(sim: Sim, out: Array) -> void:
	var sw: EnemySwarm = sim.swarm
	for n in charmed.size():
		var i: int = charmed[n]
		if sw.alive[i] == 0 or sw.gen[i] != charmed_gen[n]:
			continue
		var c: Vector3 = sw.centre(i)
		out.append({"type": "glow", "at": c + Vector3(0.0, sw.ctr[i] * FX.CHARM_UP, 0.0), "r": FX.CHARM_HEART})
		out.append({"type": "ring", "at": c, "r": sw.radius[i] * FX.CHARM_RING, "w": FX.CHARM_RING_WIDTH})
		var v: int = sw.lure[i]
		if v >= 0 and sw.alive[v] == 1:
			out.append({"type": "tether", "at": c, "to": sw.centre(v), "w": FX.CHARM_LINE_WIDTH, "seed": float(i % 97), "k": FX.CHARM_LINE_ALPHA})


## The autotest's part of the classes line.
func report() -> String:
	return "charms=%d bites=%d released=%d charmed_now=%d" % [charm_count, bites, released, charmed.size()]
