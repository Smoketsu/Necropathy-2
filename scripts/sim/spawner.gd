## Spawner: puts enemies on the map (GDD §7, §8). It runs the stage's spawn timeline
## (SpawnData: steady streams and one-off waves, the Curse stat, the Curse Skulls' stacks and the stage's
## spawn_mult multiplying the rates, read timeline_shift further on per stage), scales each new enemy's HP with
## the stage's time, hp_mult and the curse stacks and its contact damage with the stage's time and the curse stacks,
## owns each kind's EnemyBehavior (if its row names one) and counts spawns per kind.
## Anything else that needs an enemy on the map (the Reckoning, a boss's call, a
## Challenge Cairn) calls spawn_ring() or spawn_at().
class_name Spawner
extends RefCounted

const E := preload("res://scripts/data/enemy_data.gd")
const SD := preload("res://scripts/data/spawn_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")

## Kind index by kind id (a lookup built from EnemyData.KINDS; never iterated).
var index: Dictionary = {}
## Behaviour of each kind (null = it only walks at the necromancer), indexed like EnemyData.KINDS.
var behaviours: Array[EnemyBehavior] = []
## Fractional enemies owed by each stream (parallel to SpawnData.STREAMS).
var acc: PackedFloat32Array = PackedFloat32Array()
## 1 once a wave has spawned (parallel to SpawnData.WAVES).
var waves_done: PackedByteArray = PackedByteArray()
## Enemies spawned per kind this run.
var spawned: PackedInt32Array = PackedInt32Array()
## Enemies killed per kind this run (Sim.damage_enemy counts them).
var killed: PackedInt32Array = PackedInt32Array()
## True while the timeline is held (a depth boss lives: his Call to Arms brings the adds). Streams
## owe nothing while held; a wave whose time passed spawns when the hold ends.
var held: bool = false


func _init() -> void:
	for k in E.KINDS.size():
		index[E.KINDS[k]["id"]] = k
	_make_behaviours()
	acc.resize(SD.STREAMS.size())
	waves_done.resize(SD.WAVES.size())
	spawned.resize(E.KINDS.size())
	killed.resize(E.KINDS.size())


## One fresh behaviour per kind that names one (a new stage starts them over).
func _make_behaviours() -> void:
	behaviours.clear()
	for k in E.KINDS.size():
		var row: Dictionary = E.KINDS[k]
		var b: EnemyBehavior = null
		if String(row["behaviour"]) != "":
			b = (load(row["behaviour"]) as GDScript).new()
			b.kind = k
		behaviours.append(b)


## A new stage: the timeline starts over (waves the stage's timeline_shift has passed are skipped),
## fresh behaviours (the new boss, no zones), nothing held. The per-kind run tallies are kept.
func new_stage(sim: Sim) -> void:
	acc.fill(0.0)
	held = false
	var shift: float = sim.stage["timeline_shift"]
	for w in SD.WAVES.size():
		waves_done[w] = 1 if float(SD.WAVES[w]["at"]) < shift else 0
	_make_behaviours()


## The point of the spawn timeline the current stage is at, s: its own elapsed time plus its
## timeline_shift, held just under the timeline's end (so the last rates last to 0:00).
func timeline_t(sim: Sim) -> float:
	return minf(sim.stage_t() + float(sim.stage["timeline_shift"]), R.DEPTH_TIME - 0.001)


## Kind index of a kind id (-1 if unknown).
func kind_index(kind_id: String) -> int:
	return int(index.get(kind_id, -1))


## Runs the timeline for one tick.
func step(sim: Sim, dt: float) -> void:
	if held or sim.spawns_off:  # spawns_off: the debug menu's "stop spawning"
		return
	if sim.stage_t() >= R.DEPTH_TIME:
		return  # 0:00: the timeline is over (the Reckoning takes over)
	var t: float = timeline_t(sim)
	var rate_mult: float = (1.0 + sim.stats.value(S.Stat.CURSE) + CurseSkull.spawn_add(sim.curses)) * float(sim.stage["spawn_mult"])  # the Curse stat and skulls, then the stage
	for r in SD.STREAMS.size():
		var row: Dictionary = SD.STREAMS[r]
		var from: float = row["from"]
		var to: float = row["to"]
		if t < from or t >= to:
			continue
		var rate: Vector2 = row["rate"]
		acc[r] += lerpf(rate.x, rate.y, (t - from) / (to - from)) * rate_mult * dt
		var k: int = kind_index(row["kind"])
		while acc[r] >= 1.0:
			acc[r] -= 1.0
			if spawn_ring(sim, k) < 0:
				acc[r] = 0.0  # the pool is full
				break
	for w in SD.WAVES.size():
		if waves_done[w] == 0 and t >= float(SD.WAVES[w]["at"]):
			waves_done[w] = 1
			var k2: int = kind_index(SD.WAVES[w]["kind"])
			for n in int(SD.WAVES[w]["count"]):
				spawn_ring(sim, k2)


## Spawns one enemy of kind k at a random point of the spawn ring around the necromancer; returns its slot or -1.
func spawn_ring(sim: Sim, k: int, mult: float = 1.0) -> int:
	return spawn_at(sim, k, EnemySwarm.ring_point(sim.motor.pos.x, sim.motor.pos.z, sim.rng, sim.ground), mult)


## Spawns one enemy of kind k at ground point q (x, z) with HP and contact damage scaled
## for the run time, depth and curse stacks (Sim.curses), times `mult`; returns its slot or -1 if the pool is full.
func spawn_at(sim: Sim, k: int, q: Vector2, mult: float = 1.0) -> int:
	var row: Dictionary = E.KINDS[k]
	var minutes: float = sim.stage_t() / 60.0
	var hp: float = float(row["hp"]) * (1.0 + SD.HP_GROWTH * minutes) * float(sim.stage["hp_mult"]) * mult * CurseSkull.hp_mult(sim.curses)
	var dmg: float = float(row["contact_dps"]) * (1.0 + SD.DAMAGE_GROWTH * minutes) * mult * CurseSkull.damage_mult(sim.curses)
	var i: int = sim.swarm.spawn(k, q.x, q.y, hp, dmg, float(row["speed"]), float(row["radius"]),
			float(row["centre"]), sim.ground)
	if i >= 0:
		spawned[k] += 1
		if behaviours[k] != null:
			behaviours[k].on_spawn(sim, i)
	return i
