## GraveMender: the healer class (GDD §5, §15.0 "The last five summon classes"): a small squad of ghost menders
## on the inner ring. Every `interval` s each mender pulses (held while he is unhurt and no enemy is in the ring): the necromancer is healed `heal` HP through
## Sim.weapon_heal() (all weapon healing, this and Soul Siphon, shares one per-second ceiling,
## CombatData.WEAPON_HEAL_CAP, so stacking healers never outheals a crowd), and the pulse's ring, `pulse_radius`
## (× Area) round him, nips every enemy body inside once for hit_damage() through Sim.damage_enemy(); a BLAST
## event draws the ring and the view a short beam from the mender to him. Evolved (Profane Bishop) each pulse
## also wards him: every hit on him is cut by `ward` for `ward_time` s after it (Sim.ward_until / ward_share, one
## multiplier read once in Sim.damage_player(); a later pulse refreshes it, never stacks), and the ring sears
## harder. Deterministic: every enemy in the ring is hit, in slot order.
class_name GraveMender
extends SummonClass

const FX := preload("res://scripts/data/fx_data.gd")

## Scratch list of enemy slots in a pulse.
var hits: PackedInt32Array = PackedInt32Array()
## Pulses this run (the autotest's line).
var pulses: int = 0
## HP these pulses healed this run (after the shared ceiling and max HP).
var healed: float = 0.0
## Enemy hits by the pulses' rings this run.
var pulse_hits: int = 0


func step(sim: Sim, dt: float) -> void:
	var h: GhostHost = sim.host
	for k in range(first, first + count):
		h.timer[k] -= dt
		if h.timer[k] > 0.0:
			continue
		if attack(sim, k):
			h.timer[k] += attack_interval(sim)
			h.attacks += 1
		else:
			h.timer[k] = 0.0  # held until it is needed: it pulses the moment he is hurt or an enemy steps into the ring


func attack(sim: Sim, k: int) -> bool:
	var h: GhostHost = sim.host
	var c: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var r: float = float(stats["pulse_radius"]) * sim.stats.value(S.Stat.AREA)
	BoneHounds.bite_targets(sim.swarm, c, r, hits)
	if hits.is_empty() and sim.hp >= sim.max_hp:
		return false  # nothing to heal and nobody to nip: no pulse
	var hp0: float = sim.hp
	sim.weapon_heal(float(stats["heal"]))
	healed += sim.hp - hp0
	if float(stats.get("ward", 0.0)) > 0.0:
		sim.ward_until = sim.t + float(stats["ward_time"])
		sim.ward_share = float(stats["ward"])
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, c, r, id)
	var dmg: float = hit_damage(sim)
	for i: int in hits:
		sim.damage_enemy(i, dmg, id, c)  # origin: the necromancer
	pulses += 1
	pulse_hits += hits.size()
	var post: Vector3 = ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	h.slash_tick[k] = sim.ticks
	h.slash_yaw[k] = atan2(c.z - post.z, c.x - post.x)
	return true


## A beam from each mender to the necromancer for FxData.MEND_BEAM_TIME s after its pulse, and a ring round him
## while the Profane Bishop's ward holds.
func marks(sim: Sim, out: Array) -> void:
	var h: GhostHost = sim.host
	var c: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	for k in range(first, first + count):
		if h.slash_tick[k] < 0:
			continue
		var age: float = float(sim.ticks - h.slash_tick[k]) * MovementData.TICK
		if age < FX.MEND_BEAM_TIME:
			out.append({"type": "beam", "at": ghost_pos(sim, k, sim.motor.pos, sim.motor.facing), "to": c, "w": FX.MEND_BEAM_WIDTH,
					"k": 1.0 - age / FX.MEND_BEAM_TIME, "anchor": true})
	if sim.t < sim.ward_until:
		out.append({"type": "ring", "at": sim.motor.pos, "r": FX.WARD_RING, "w": FX.WARD_RING_WIDTH, "k": FX.WARD_ALPHA, "anchor": true})


## The autotest's part of the classes line.
func report() -> String:
	return "pulses=%d healed=%.1f hits=%d warded=%s" % [pulses, healed, pulse_hits, "yes" if float(stats.get("ward", 0.0)) > 0.0 else "no"]
