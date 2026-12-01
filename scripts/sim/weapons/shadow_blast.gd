## ShadowBlastSpell: the emanating blast (GDD §5). Each cast wounds every enemy within
## `radius` (× Area) of the necromancer and slows the survivors by `slow` (share of
## their walk speed) for `slow_time` s (× Duration). Evolved (Abyssal Detonation) it
## first drags each enemy hit `pull` m toward the centre (never inside `pull_inner` × the
## radius, so it does not pile them onto the necromancer), and `second_delay` s later the
## same spot detonates again for `second` × the damage. The visible ring is a burst of
## shots with no hit radius (Shots draws them; they never hit). A cast waits while no
## enemy is in the radius.
class_name ShadowBlastSpell
extends Spell

## Cosmetic shards in the visible ring (view only through Shots; they never hit).
const RING_SHARDS: int = 14  # TUNING (not in GDD), look only
## Seconds the visible ring takes to reach the blast radius.
const RING_TIME: float = 0.25  # TUNING (not in GDD), look only

## Enemy slots slowed by this spell right now.
var slow_i: PackedInt32Array = PackedInt32Array()
## Each slowed slot's EnemySwarm.gen when it was slowed (a changed gen = it died or was reused).
var slow_gen: PackedInt32Array = PackedInt32Array()
## Seconds of slow left for each slowed slot.
var slow_left: PackedFloat32Array = PackedFloat32Array()
## Factor each slowed slot's walk speed was multiplied by, 0..1 (divided back out on expiry).
var slow_factor: PackedFloat32Array = PackedFloat32Array()
## Seconds until the pending second detonation (< 0 = none pending).
var second_left: float = -1.0
## Centre of the pending second detonation, m.
var second_at: Vector3 = Vector3.ZERO
## Scratch list of enemy slots in a blast.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	_step_slows(sim, dt)
	if second_left >= 0.0:
		second_left -= dt
		if second_left < 0.0:
			_detonate(sim, second_at, hit_damage(sim) * float(stats["second"]), false)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	var c: Vector3 = origin(sim)
	if sim.swarm.nearest(c, _radius(sim)) < 0:
		return false
	_detonate(sim, c, hit_damage(sim), true)
	if float(stats.get("second", 0.0)) > 0.0:
		second_left = float(stats["second_delay"])
		second_at = c
	return true


## Blast radius right now: `radius` × the Area stat, m.
func _radius(sim: Sim) -> float:
	return float(stats["radius"]) * sim.stats.value(S.Stat.AREA)


## Hits every enemy within the radius of c; the first detonation also pulls and slows.
func _detonate(sim: Sim, c: Vector3, dmg: float, first_blast: bool) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = _radius(sim)
	sw.grid.query(c.x, c.z, r, hits)
	var pull: float = float(stats.get("pull", 0.0)) if first_blast else 0.0
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, c, r, id)
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 0 or sw.centre(i).distance_squared_to(c) > r * r:
			continue
		sim.damage_enemy(i, dmg, id)
		if sw.alive[i] == 0 or not first_blast:
			continue
		if pull > 0.0:
			var to := Vector2(c.x - sw.xs[i], c.z - sw.zs[i])
			var d: float = to.length()
			if d > 0.01:
				var move: Vector2 = to / d * minf(pull, maxf(0.0, d - float(stats["pull_inner"]) * r))
				sw.xs[i] += move.x
				sw.zs[i] += move.y
		_slow(sim, i)
	if first_blast:
		var spr: int = sim.shots.sprite_id(row["sprite"])
		for j in RING_SHARDS:
			var a: float = TAU * float(j) / float(RING_SHARDS)
			sim.shots.fire(id, spr, c, Vector3(cos(a), 0.0, sin(a)), r / RING_TIME, RING_TIME, 0.0, 0.0)


## Slows slot i (or refreshes its slow; slows never stack).
func _slow(sim: Sim, i: int) -> void:
	var t: float = float(stats["slow_time"]) * sim.stats.value(S.Stat.DURATION)
	var n: int = slow_i.find(i)
	if n >= 0 and slow_gen[n] == sim.swarm.gen[i]:
		slow_left[n] = t
		return
	var f: float = clampf(1.0 - float(stats["slow"]), 0.0, 1.0)
	sim.swarm.speed[i] *= f
	slow_i.append(i)
	slow_gen.append(sim.swarm.gen[i])
	slow_left.append(t)
	slow_factor.append(f)


## Counts the slows down; an expired slow on a living, same-gen slot gives its speed back.
func _step_slows(sim: Sim, dt: float) -> void:
	var n: int = slow_i.size() - 1
	while n >= 0:
		slow_left[n] -= dt
		var i: int = slow_i[n]
		var gone: bool = sim.swarm.alive[i] == 0 or sim.swarm.gen[i] != slow_gen[n]
		if gone or slow_left[n] <= 0.0:
			if not gone and slow_factor[n] > 0.0:
				sim.swarm.speed[i] /= slow_factor[n]
			slow_i.remove_at(n)
			slow_gen.remove_at(n)
			slow_left.remove_at(n)
			slow_factor.remove_at(n)
		n -= 1
