## Reckoning: what happens at 0:00 on the depth clock if the boss still lives (GDD §8,
## N1's rule): the map floods with escalating, near-unbeatable enemies. Sim calls
## start() once when the clock runs out and step() every tick after. Each
## act's RECKONING_STREAMS row (Spawner.reckoning_streams; SpawnData's in Act I) spawns faster every second; every Reckoning enemy is
## RECKONING_MULT times as tough and hard-hitting, growing ×RECKONING_MULT_GROWTH a
## minute; the Inquisitors of the End (RECKONING_FAST_KIND) fire fans of bolts and walk
## faster every second until they outrun any hop chain. It ends when the necromancer dies.
class_name Reckoning
extends RefCounted

const SD := preload("res://scripts/data/spawn_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## True once the clock has reached 0:00.
var active: bool = false
## Run time the Reckoning began, s (-1 = not yet).
var started_at: float = -1.0
## Fractional enemies owed by each stream (parallel to Spawner.reckoning_streams).
var acc: PackedFloat32Array = PackedFloat32Array()
## Enemies the Reckoning spawned.
var spawned: int = 0
## The HP and damage multiplier of the latest Reckoning spawn, ×.
var mult: float = 0.0


## The clock reached 0:00.
func start(sim: Sim) -> void:
	active = true
	started_at = sim.t
	acc.resize(sim.spawner.reckoning_streams.size())
	acc.fill(0.0)


## One tick of the Reckoning (only while active).
func step(sim: Sim, dt: float) -> void:
	if not active:
		return
	var e: float = sim.t - started_at
	mult = SD.RECKONING_MULT * pow(SD.RECKONING_MULT_GROWTH, e / 60.0)
	var fast: int = sim.spawner.kind_index(SD.RECKONING_FAST_KIND)
	var fast_speed: float = minf(SD.RECKONING_SPEED_CAP, float(E.KINDS[fast]["speed"]) + SD.RECKONING_SPEED_GROWTH * e)
	for r in sim.spawner.reckoning_streams.size():
		var row: Dictionary = sim.spawner.reckoning_streams[r]
		acc[r] += (float(row["rate"]) + float(row["rate_growth"]) * e) * dt
		var k: int = sim.spawner.kind_index(row["kind"])
		while acc[r] >= 1.0:
			acc[r] -= 1.0
			var i: int = sim.spawner.spawn_ring(sim, k, mult)
			if i < 0:
				acc[r] = 0.0  # the pool is full
				break
			spawned += 1
	# Every living Inquisitor speeds up with the clock, not only new ones.
	var b := sim.spawner.behaviours[fast] as CovenantKit
	var sw: EnemySwarm = sim.swarm
	for i in sw.alive.size():
		if sw.alive[i] == 1 and sw.kind[i] == fast:
			b.set_speed(sim, i, fast_speed)


## Seconds the Reckoning has lasted (0 if it has not begun).
func lasted(sim: Sim) -> float:
	return sim.t - started_at if active else 0.0
