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

## The slows this spell has put on enemies (SlowList: they never stack, they expire).
var slows: SlowList = SlowList.new()
## Seconds until the pending second detonation (< 0 = none pending).
var second_left: float = -1.0
## Centre of the pending second detonation, m.
var second_at: Vector3 = Vector3.ZERO
## Scratch list of enemy slots in a blast.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	slows.step(sim, dt)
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
		sim.damage_enemy(i, dmg, id, c)  # origin: the blast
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
	slows.slow(sim, i, float(stats["slow"]), float(stats["slow_time"]) * sim.stats.value(S.Stat.DURATION))
