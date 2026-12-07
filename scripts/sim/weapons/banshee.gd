## Banshee: the wail class (GDD §5, §15.0 "The last five summon classes"): a small squad of ghost banshees on
## the inner ring. When a banshee's timer is up and an enemy body is within `wail_radius` (× Area) of her post,
## she wails: a ring that spreads from her post (a BLAST event draws the wave) and hits every enemy body inside
## once through Sim.damage_enemy(), slowing it by `slow` (a boss or the miniboss by at most `boss_slow`) and
## weakening it for `weak_time` × Duration s: while it is in the wail list (one SlowList, refreshed by a later
## wail, never stacked), its contact and its bolts hurt the necromancer `weak` less (Sim.damage_player() reads
## weak_mult() once per hit). The wail is recorded on the ghost (GhostHost.slash_tick / slash_yaw: a short kick).
## Evolved (Keening Lady) the wail carries further and weakens and slows harder. Deterministic: every enemy in
## the ring is hit, in slot order.
class_name Banshee
extends SummonClass

const FX := preload("res://scripts/data/fx_data.gd")

## The wail's slows; membership (same gen) is also the weakness Sim.damage_player() reads.
var wails: SlowList = SlowList.new()
## Scratch list of enemy slots in a wail.
var hits: PackedInt32Array = PackedInt32Array()
## Wails this run (the autotest's line).
var wail_count: int = 0
## Enemy hits by those wails this run.
var wail_hits: int = 0


func step(sim: Sim, dt: float) -> void:
	wails.step(sim, dt)
	sim.weak_list = wails
	sim.weak_share = float(stats["weak"])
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
	var post: Vector3 = ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	var r: float = float(stats["wail_radius"]) * sim.stats.value(S.Stat.AREA)
	BoneHounds.bite_targets(sim.swarm, post, r, hits)
	if hits.is_empty():
		return false
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, post, r, id)
	var dmg: float = hit_damage(sim)
	var time: float = float(stats["weak_time"]) * sim.stats.value(S.Stat.DURATION)
	var near: int = hits[0]
	for i: int in hits:
		sim.damage_enemy(i, dmg, id, post)  # origin: the banshee
		if sim.swarm.alive[i] == 1:
			wails.slow(sim, i, GhostAim.slow_share(sim.swarm, i, float(stats["slow"]), float(stats["boss_slow"])), time)
	wail_count += 1
	wail_hits += hits.size()
	var at: Vector3 = sim.swarm.centre(near) if sim.swarm.alive[near] == 1 else post
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(at.z - post.z, at.x - post.x)
	return true


## The damage factor for a hit from enemy slot i (gen `g`): 1 - `share` while it is in the wail list `l`, else 1.
## One list, so it never stacks with itself. Pure on the list.
static func weak_mult(l: SlowList, i: int, g: int, share: float) -> float:
	for n in l.slot.size():
		if l.slot[n] == i and l.gen[n] == g:
			return 1.0 - share
	return 1.0


## A pale glint on every weakened enemy (at most FxData.WEAK_MARKS).
func marks(sim: Sim, out: Array) -> void:
	var sw: EnemySwarm = sim.swarm
	var n2: int = 0
	for n in wails.slot.size():
		var i: int = wails.slot[n]
		if n2 >= FX.WEAK_MARKS or sw.alive[i] == 0 or sw.gen[i] != wails.gen[n]:
			continue
		n2 += 1
		out.append({"type": "glow", "at": sw.centre(i) + Vector3(0.0, sw.ctr[i] * FX.WEAK_UP, 0.0), "r": sw.radius[i] * FX.WEAK_SIZE, "k": FX.WEAK_ALPHA})


## The autotest's part of the classes line.
func report() -> String:
	return "wails=%d hits=%d avg=%.2f weakened_now=%d" % [wail_count, wail_hits, float(wail_hits) / float(maxi(1, wail_count)), wails.slot.size()]
