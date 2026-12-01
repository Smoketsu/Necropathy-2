## Spell: the base of a weapon that fires from the necromancer (GDD §5). It keeps one
## cooldown on attack_interval() and calls cast() when it runs out; a cast that finds
## nothing to hit returns false and is tried again next tick. Subclasses override cast().
class_name Spell
extends Weapon

## Seconds until the next cast (<= 0 = ready).
var cooldown: float = 0.0


## Counts the cooldown down and casts when it is ready.
func step(sim: Sim, dt: float) -> void:
	cooldown -= dt
	if cooldown > 0.0:
		return
	if cast(sim):
		cooldown += attack_interval(sim)
		if sim.fx != null:
			sim.fx.add(FxEvents.Kind.CAST, origin(sim), 0.0, id)
	else:
		cooldown = 0.0


## Fires the spell; returns true if it fired (override).
func cast(_sim: Sim) -> bool:
	return false


## Where the necromancer's spells start: its body centre, m.
func origin(sim: Sim) -> Vector3:
	return sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
