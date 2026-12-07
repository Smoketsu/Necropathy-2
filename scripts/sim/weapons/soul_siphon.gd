## SoulSiphonSpell: the drain tether (GDD §5 "Tethers the strongest enemies and heals you"). Up to
## `tethers` soul lines (never past TETHER_CAP) bind the strongest enemies (most HP left) within
## `range` of the necromancer; a line breaks when its enemy dies or leaves that range (in_reach(),
## self-checked) and a free line takes the next strongest. Every `interval` s each bound enemy takes
## `damage`, and the necromancer is healed by `leech` × the HP drained, but never faster than
## `heal_cap` HP/s: a bucket that refills at heal_cap and holds HEAL_BUCKET_S seconds' worth
## (heal_budget(), self-checked), so the drain cannot outheal a crowd. Evolved (Soul Rapture) more
## lines bite harder, and a bound enemy that dies bursts, hitting everything within `burst_radius` m
## for `burst` × damage. A drain waits while nothing is bound.
class_name SoulSiphonSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Drains that hit something, HP drained and HP healed this run (the autotest's spells line).
var drains: int = 0
## See drains.
var drained: float = 0.0
## See drains.
var healed: float = 0.0
## Soul Rapture bursts this run.
var bursts: int = 0
## Bound enemies: slot and gen.
var tied: PackedInt32Array = PackedInt32Array()
## See tied.
var tied_gen: PackedInt32Array = PackedInt32Array()
## Healing the necromancer may still take now, HP (0..heal_cap × HEAL_BUCKET_S).
var budget: float = 0.0
## Scratch list of enemy slots in range.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	budget = heal_budget(budget, float(stats["heal_cap"]), dt)
	_bind(sim)
	super.step(sim, dt)


## The bucket after dt s: refilled at `cap` HP/s, never above cap × HEAL_BUCKET_S.
static func heal_budget(b: float, cap: float, dt: float) -> float:
	return minf(cap * SP.HEAL_BUCKET_S, b + cap * dt)


## True if body centre p is within the tether's reach r of the necromancer's body centre c (horizontal,
## and within SpellData.REACH_Y in height): a line holds while this is true.
static func in_reach(c: Vector3, r: float, p: Vector3) -> bool:
	return WitherSpell.in_aura(c, r, p)


## Breaks the lines whose enemy died or left, and binds the strongest unbound enemies in range to the free ones.
func _bind(sim: Sim) -> void:
	var sw: EnemySwarm = sim.swarm
	var c: Vector3 = origin(sim)
	var r: float = float(stats["range"])
	var n: int = tied.size() - 1
	while n >= 0:
		var i: int = tied[n]
		if sw.gen[i] != tied_gen[n] or sw.alive[i] == 0 or not in_reach(c, r, sw.centre(i)):
			tied.remove_at(n)
			tied_gen.remove_at(n)
		n -= 1
	var want: int = mini(int(stats["tethers"]), SP.TETHER_CAP)
	if tied.size() >= want:
		return
	sw.grid.query(c.x, c.z, r + sw.max_radius, hits)
	while tied.size() < want:
		var best: int = -1
		for i: int in hits:
			if sw.alive[i] == 0 or tied.has(i) or not in_reach(c, r, sw.centre(i)):
				continue
			if best < 0 or sw.hp[i] > sw.hp[best] or (sw.hp[i] == sw.hp[best] and i < best):
				best = i
		if best < 0:
			return
		tied.append(best)
		tied_gen.append(sw.gen[best])


func cast(sim: Sim) -> bool:
	if tied.is_empty():
		return false
	var sw: EnemySwarm = sim.swarm
	var dmg: float = hit_damage(sim)
	var got: float = 0.0
	for n in tied.size():
		var i: int = tied[n]
		if sw.alive[i] == 0 or sw.gen[i] != tied_gen[n]:
			continue
		var before: float = sw.hp[i]
		var at: Vector3 = sw.centre(i)
		sim.damage_enemy(i, dmg, id, sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0))  # origin: the necromancer (the tether)
		got += before - maxf(0.0, sw.hp[i]) if sw.alive[i] == 1 else before
		if sw.alive[i] == 0 and float(stats.get("burst", 0.0)) > 0.0:
			bursts += 1
			if sim.fx != null:
				sim.fx.add(FxEvents.Kind.BLAST, at, float(stats["burst_radius"]), id)
			sim.damage_area(at, float(stats["burst_radius"]), dmg * float(stats["burst"]), id)  # no origin: the burst rises under the corpse
	drains += 1
	drained += got
	var heal: float = minf(got * float(stats["leech"]), budget)
	budget -= heal
	var hp0: float = sim.hp
	sim.weapon_heal(heal)  # the shared weapon-heal ceiling (CombatData.WEAPON_HEAL_CAP) on top of its own cap
	healed += sim.hp - hp0
	return true


func marks(sim: Sim, out: Array) -> void:
	var sw: EnemySwarm = sim.swarm
	var c: Vector3 = origin(sim) + Vector3(0.0, 0.5, 0.0)
	for n in tied.size():
		var i: int = tied[n]
		if sw.alive[i] == 0 or sw.gen[i] != tied_gen[n]:
			continue
		var p: Vector3 = sw.centre(i)
		# The line runs from the drawn staff to the enemy: anchored at his end only, so draw it as
		# an offset from him and let the view shift both ends (the enemy end lags a hair, unseen).
		out.append({"type": "tether", "at": c, "to": p, "w": 0.35, "seed": float((i * 7 + sim.ticks / 9) % 97), "anchor": true})
		out.append({"type": "glow", "at": p, "r": 0.55, "k": 0.8})


## The autotest's entry.
func report() -> String:
	return "drains=%d drained=%.0f healed=%.1f bursts=%d" % [drains, drained, healed, bursts]
