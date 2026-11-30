## Reckoning: what happens at 0:00 on the depth clock (GDD §8). Sim calls start() once
## when the clock runs out and step() every tick after. PLACEHOLDER: it floods the
## map with RECKONING_KIND at RECKONING_RATE, each RECKONING_MULT times as tough and
## hard-hitting, until the necromancer dies. The boss work replaces the body of
## start() / step() with the real escalation; nothing else needs to change.
class_name Reckoning
extends RefCounted

const SD := preload("res://scripts/data/spawn_data.gd")

## True once the clock has reached 0:00.
var active: bool = false
## Fractional enemies owed by the flood.
var acc: float = 0.0
## Enemies the Reckoning spawned.
var spawned: int = 0


## The clock reached 0:00.
func start(_sim: Sim) -> void:
	active = true


## One tick of the Reckoning (only while active).
func step(sim: Sim, dt: float) -> void:
	if not active:
		return
	acc += SD.RECKONING_RATE * dt
	var k: int = sim.spawner.kind_index(SD.RECKONING_KIND)
	while acc >= 1.0:
		acc -= 1.0
		if sim.spawner.spawn_ring(sim, k, SD.RECKONING_MULT) < 0:
			acc = 0.0
			break
		spawned += 1
