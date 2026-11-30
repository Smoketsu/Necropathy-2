## Pickups: soul crystals (XP) and gold lying on the map, in one fixed pool (GDD §2).
## A pickup lies still until the necromancer comes within the Pickup Radius stat,
## then flies to its body centre, speeding up, and is collected on arrival
## (Sim.collect). With the pool full, a new drop merges its value into an old pickup
## of the same kind (round-robin), so no XP or gold is ever lost.
class_name Pickups
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")

## Pickup kind: a soul crystal (value = XP).
const CRYSTAL: int = 0
## Pickup kind: gold (value = gold).
const GOLD: int = 1

## Position of each pickup (its centre), m.
var pos: PackedVector3Array = PackedVector3Array()
## Kind of each pickup (CRYSTAL or GOLD).
var kind: PackedByteArray = PackedByteArray()
## Value of each pickup: XP for a crystal, gold for gold.
var value: PackedFloat32Array = PackedFloat32Array()
## 1 while the slot holds a pickup, else 0.
var alive: PackedByteArray = PackedByteArray()
## Flight speed of each pickup, m/s (0 = lying still).
var fly: PackedFloat32Array = PackedFloat32Array()
## Free slot indices (a stack).
var free: PackedInt32Array = PackedInt32Array()
## Next slot an overflowing drop merges into (round-robin over the pool).
var merge_cursor: int = 0
## Pickups lying or flying right now.
var count: int = 0


func _init() -> void:
	pos.resize(R.PICKUP_POOL)
	kind.resize(R.PICKUP_POOL)
	value.resize(R.PICKUP_POOL)
	alive.resize(R.PICKUP_POOL)
	fly.resize(R.PICKUP_POOL)
	for i in R.PICKUP_POOL:
		free.append(R.PICKUP_POOL - 1 - i)


## Drops a pickup of kind k worth v at ground point p (feet height; it floats PICKUP_HEIGHT above).
func drop(k: int, p: Vector3, v: float) -> void:
	if free.is_empty():
		for n in R.PICKUP_POOL:
			var j: int = (merge_cursor + n) % R.PICKUP_POOL
			if kind[j] == k:
				value[j] += v
				merge_cursor = (j + 1) % R.PICKUP_POOL
				return
		return
	var i: int = free[free.size() - 1]
	free.resize(free.size() - 1)
	pos[i] = p + Vector3(0.0, R.PICKUP_HEIGHT, 0.0)
	kind[i] = k
	value[i] = v
	alive[i] = 1
	fly[i] = 0.0
	count += 1


## Wakes the pickups inside the Pickup Radius, flies the awake ones home, collects arrivals.
func step(sim: Sim, dt: float) -> void:
	var c: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var r: float = sim.stats.value(S.Stat.PICKUP_RADIUS)
	var r2: float = r * r
	for i in R.PICKUP_POOL:
		if alive[i] == 0:
			continue
		var d: Vector3 = c - pos[i]
		var d2: float = d.length_squared()
		if fly[i] <= 0.0:
			if d2 > r2:
				continue
			fly[i] = R.PICKUP_FLY_SPEED
		fly[i] += R.PICKUP_FLY_ACCEL * dt
		var dist: float = sqrt(d2)
		var stride: float = fly[i] * dt
		if dist <= R.PICKUP_COLLECT_RADIUS or stride >= dist:
			alive[i] = 0
			count -= 1
			free.append(i)
			sim.collect(kind[i], value[i])
		else:
			pos[i] += d * (stride / dist)
