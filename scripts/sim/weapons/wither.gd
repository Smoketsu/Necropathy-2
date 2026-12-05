## WitherSpell: the aura (GDD §5 "A decay field around you"; §15.0: its armour shred is a
## "vulnerable" multiplier). A field of `radius` m (× Area) always surrounds the necromancer. Every
## `interval` s it hits every enemy whose body centre is inside (in_aura(), self-checked) for
## `damage`, and while an enemy stands inside, every OTHER weapon's hit on it deals × (1 + `vuln`):
## the one multiplier Sim.damage_enemy() reads once per hit (vulnerable_mult(); never stacked with
## itself, never past SpellData.VULN_CEILING, Wither's own ticks not raised). The spell hands the Sim
## its live radius and share each tick (Sim.vuln_radius / vuln_share). Evolved (Necrotic Blight) the
## field is wider, the shred deeper and enemies inside are slowed by `slow` (SlowList). A tick waits
## while nobody is inside.
class_name WitherSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Aura ticks that hit something and enemy-ticks dealt this run (the autotest's spells line).
var pulses: int = 0
## See pulses.
var touched: int = 0
## Extra damage the shred has given other weapons this run, HP (copied from Sim.vuln_bonus each tick).
var bonus: float = 0.0
## The slows the blight has put on enemies (Necrotic Blight).
var slows: SlowList = SlowList.new()
## Scratch list of enemy slots near the necromancer.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	sim.vuln_radius = _radius(sim)
	sim.vuln_share = minf(float(stats["vuln"]), SP.VULN_CEILING)
	bonus = sim.vuln_bonus
	slows.step(sim, dt)
	super.step(sim, dt)


func cast(sim: Sim) -> bool:
	var c: Vector3 = origin(sim)
	var r: float = _radius(sim)
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(c.x, c.z, r + sw.max_radius, hits)
	var dmg: float = hit_damage(sim)
	var slow: float = float(stats.get("slow", 0.0))
	var n: int = 0
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 0 or not in_aura(c, r, sw.centre(i)):
			continue
		sim.damage_enemy(i, dmg, id)
		n += 1
		if slow > 0.0 and sw.alive[i] == 1:
			slows.slow(sim, i, slow, float(stats["interval"]) * 2.0)
	if n == 0:
		return false
	pulses += 1
	touched += n
	return true


## Field radius right now: `radius` × the Area stat, m.
func _radius(sim: Sim) -> float:
	return float(stats["radius"]) * sim.stats.value(S.Stat.AREA)


## True if body centre p is inside a field of radius r around body centre c (horizontally, and within
## SpellData.REACH_Y in height).
static func in_aura(c: Vector3, r: float, p: Vector3) -> bool:
	return absf(p.y - c.y) <= SP.REACH_Y and Vector2(p.x - c.x, p.z - c.z).length_squared() <= r * r


## The damage multiplier for a hit by `source` on an enemy at body centre p, with the field of radius
## r (0 = no Wither held) and share `share` around body centre c: 1 + share inside, 1 outside, and 1
## for Wither's own ticks. Sim.damage_enemy() calls it once per hit; nothing stores it on the enemy,
## so it can never compound.
static func vulnerable_mult(c: Vector3, r: float, share: float, source: String, p: Vector3) -> float:
	if r <= 0.0 or source == "wither" or not in_aura(c, r, p):
		return 1.0
	return 1.0 + clampf(share, 0.0, SP.VULN_CEILING)


func marks(sim: Sim, out: Array) -> void:
	var r: float = _radius(sim)
	var beat: float = 1.0 - clampf(cooldown / maxf(0.01, attack_interval(sim)), 0.0, 1.0)  # brightens toward each tick
	out.append({"type": "ring", "at": sim.motor.pos, "r": r, "w": 0.08, "k": 0.55 + 0.35 * beat, "anchor": true})
	out.append({"type": "ring", "at": sim.motor.pos, "r": r * (0.35 + 0.6 * beat), "w": 0.25, "k": 0.25 * (1.0 - beat), "anchor": true})
	out.append({"type": "disc", "at": sim.motor.pos, "r": r, "k": 0.18, "anchor": true})


## The autotest's entry: ticks, enemy-ticks and the extra damage the shred gave other weapons.
func report() -> String:
	return "pulses=%d touched=%d shred_bonus=%.0f" % [pulses, touched, bonus]
