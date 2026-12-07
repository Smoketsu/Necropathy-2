## CorpseExplosionSpell: the kill burst (GDD §5 "Spells: 17 shapes kept", Corpse Explosion; §15.0 "The last six
## spells"). Every enemy killed within `range` m of the necromancer (by anything: the Sim's kill feed,
## Sim.kill_at / kill_src) leaves a fresh corpse for SpellData.CORPSE_FRESH s. On a steady rhythm (`interval`)
## up to `count` of the newest fresh corpses swell into charges; `fuse` s later each charge bursts: every enemy
## whose body centre is within `radius` m (× Area) of it (in_burst(), self-checked) takes `damage` once. An enemy
## a burst kills can burst in turn (a chain), up to `chain` links deep (0 = none). The chain is bounded: at most
## CORPSE_CAP charges swell at once, at most CORPSE_PER_TICK burst in one tick (the rest wait a tick) and at most
## CORPSE_PER_SECOND in any one second (a rolling window). Evolved (Grave Eruption) it chains three links deep, wider
## and harder. A cast waits while no fresh corpse is near him (it needs kills: a finisher, not an opener).
class_name CorpseExplosionSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Charges laid, bursts and enemies struck this run (the autotest's spells line).
var laid: int = 0
## See laid.
var bursts: int = 0
## See laid.
var struck: int = 0
## Charges a burst's kill started (chain links) this run, and the deepest link reached.
var chained: int = 0
## See chained.
var deepest: int = 0
## Most bursts in one tick and in one rolling second this run (the chain bounds, self-checked).
var peak_tick: int = 0
## See peak_tick.
var peak_second: int = 0
## sim.kills the last time the feed was read (-1 = not read yet: start from now).
var seen: int = -1
## Fresh corpses: feet position, m.
var fresh_at: PackedVector3Array = PackedVector3Array()
## Each fresh corpse's sim time of death, s.
var fresh_t: PackedFloat32Array = PackedFloat32Array()
## Swelling charges: feet position, m.
var at: PackedVector3Array = PackedVector3Array()
## Each charge's seconds left to its burst (<= 0: due, waiting for the per-tick or per-second bound).
var left: PackedFloat32Array = PackedFloat32Array()
## Each charge's whole fuse, s (the view swells it).
var fuse_of: PackedFloat32Array = PackedFloat32Array()
## Each charge's chain depth (0 = laid from a kill by anything else).
var depth: PackedInt32Array = PackedInt32Array()
## Sim ticks of the bursts of the last second, oldest first (the per-second bound: no burst while it holds
## CORPSE_PER_SECOND).
var recent: PackedInt32Array = PackedInt32Array()
## Scratch list of the burst's enemy slots.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	_read_feed(sim)
	_burst_due(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	if fresh_at.is_empty():
		return false
	var fuse: float = float(stats["fuse"])
	for m in int(stats["count"]):
		if fresh_at.is_empty():
			break
		var n: int = fresh_at.size() - 1  # the newest first
		_charge(fresh_at[n], fuse, 0)
		fresh_at.remove_at(n)
		fresh_t.remove_at(n)
	return true


## Takes the kills since the last look from the Sim's kill feed: those near the necromancer (and not by this
## spell's own bursts, which chain directly) become fresh corpses; stale ones are forgotten.
func _read_feed(sim: Sim) -> void:
	if seen < 0:
		seen = sim.kills
	var from: int = maxi(seen, sim.kills - SP.KILL_FEED_CAP)
	var reach: float = float(stats["range"])
	var p: Vector3 = sim.motor.pos
	for n in range(from, sim.kills):
		var k: int = n % SP.KILL_FEED_CAP
		var c: Vector3 = sim.kill_at[k]
		if sim.kill_src[k] != id and Vector2(c.x - p.x, c.z - p.z).length_squared() <= reach * reach:
			fresh_at.append(c)
			fresh_t.append(sim.t)
	seen = sim.kills
	while fresh_at.size() > SP.CORPSE_FRESH_CAP or (not fresh_t.is_empty() and sim.t - fresh_t[0] > SP.CORPSE_FRESH):
		fresh_at.remove_at(0)
		fresh_t.remove_at(0)


## Starts a charge at feet point c (refused past CORPSE_CAP); returns true if it was laid.
func _charge(c: Vector3, fuse: float, d: int) -> bool:
	if at.size() >= SP.CORPSE_CAP:
		return false
	at.append(c)
	left.append(fuse)
	fuse_of.append(fuse)
	depth.append(d)
	if d == 0:
		laid += 1
	return true


## Ages the charges; the due ones burst, oldest first, within the per-tick and per-second bounds.
func _burst_due(sim: Sim, dt: float) -> void:
	while not recent.is_empty() and sim.ticks - recent[0] >= roundi(1.0 / MovementData.TICK):
		recent.remove_at(0)
	var now: int = 0
	var n: int = 0
	var count0: int = at.size()  # charges a burst starts this tick wait for the next tick
	while n < mini(at.size(), count0):
		left[n] -= dt
		if left[n] > 0.0 or now >= SP.CORPSE_PER_TICK or recent.size() >= SP.CORPSE_PER_SECOND:
			n += 1
			continue
		var c: Vector3 = at[n]
		var d: int = depth[n]
		at.remove_at(n)
		left.remove_at(n)
		fuse_of.remove_at(n)
		depth.remove_at(n)
		count0 -= 1
		now += 1
		recent.append(sim.ticks)
		_burst(sim, c, d)
	peak_tick = maxi(peak_tick, now)
	peak_second = maxi(peak_second, recent.size())


## One burst at feet point c of chain depth d: every enemy inside takes the damage; one it kills charges up
## (depth d + 1) while d < `chain`.
func _burst(sim: Sim, c: Vector3, d: int) -> void:
	var r: float = float(stats["radius"]) * sim.stats.value(S.Stat.AREA)
	bursts += 1
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, c + Vector3(0.0, 0.5, 0.0), r, id)
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(c.x, c.z, r + sw.max_radius, hits)
	var dmg: float = hit_damage(sim)
	var chain: int = int(stats.get("chain", 0))
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 0 or not in_burst(c, r, sw.centre(i)):
			continue
		var feet := Vector3(sw.xs[i], sw.ys[i], sw.zs[i])
		sim.damage_enemy(i, dmg, id)
		struck += 1
		if sw.alive[i] == 0 and d < chain and _charge(feet, float(stats["fuse"]), d + 1):
			chained += 1
			deepest = maxi(deepest, d + 1)


## True if body centre p is inside a burst of radius r at feet point c (MeteorCallSpell.in_strike()'s test).
static func in_burst(c: Vector3, r: float, p: Vector3) -> bool:
	return MeteorCallSpell.in_strike(c, r, p)


func props(_sim: Sim, out: PackedVector3Array) -> void:
	for c: Vector3 in at:
		out.append(c)


func marks(sim: Sim, out: Array) -> void:
	var r: float = float(stats["radius"]) * sim.stats.value(S.Stat.AREA)
	for n in at.size():
		var u: float = clampf(1.0 - left[n] / maxf(0.01, fuse_of[n]), 0.0, 1.0)
		out.append({"type": "ring", "at": at[n], "r": r * u, "w": 0.2, "k": 0.3 + 0.5 * u})  # the burst's reach, swelling to full
		out.append({"type": "glow", "at": at[n] + Vector3(0.0, 0.35, 0.0), "r": 0.4 + 0.5 * u, "k": 0.5 + 0.5 * u})


## The autotest's entry.
func report() -> String:
	return "laid=%d bursts=%d struck=%d chained=%d deepest=%d peak_tick=%d peak_s=%d" % [laid, bursts, struck, chained, deepest, peak_tick, peak_second]
