## ChallengeCairn: a rune stone that wakes an elite pack (GDD §8 "Challenge Cairn: touch to spawn an elite pack; kill
## it for a relic"; §15.0 "World content"). PoiGen places CAIRNS_PER_DEPTH on each stage. Interact wakes it: a pack of
## CAIRN_PACK (+ CAIRN_PACK_PER_STAGE per stage after the first) enemies of CAIRN_KINDS in turn appears
## CAIRN_SPAWN_DISTANCE m away on a golden-angle spiral (EvoAltar's machinery: no RNG, Spawner.spawn_at() scaled by
## stage time, stage and curse, × CAIRN_MULT) and walks in on the necromancer. There is no ring to stay in: the cairn
## counts its pack down (a marked slot is gone once it is dead or its swarm gen changed) and when the last one dies
## it gives a relic (Relics.grant_random()). One use per cairn; the stone stays, broken. Splitting elites' children
## are not part of the pack.
class_name ChallengeCairn
extends MapObject

const PD := preload("res://scripts/data/poi_data.gd")

## True from the touch until the pack is beaten.
var active: bool = false
## True once its relic was given.
var won: bool = false
## Swarm slots of the pack (checked against marked_gen).
var marked: PackedInt32Array = PackedInt32Array()
## The swarm generation of each marked slot when it was spawned (parallel to `marked`).
var marked_gen: PackedInt32Array = PackedInt32Array()
## Pack members still alive, count (updated every tick while active).
var left: int = 0
## Row index of the relic it gave (-1 = none yet).
var relic: int = -1


func _init(at: Vector3) -> void:
	pos = at
	radius = PD.CAIRN_RADIUS
	sprite = PD.CAIRN_SPRITE


func interact(sim: Sim) -> void:
	if not active and not won:
		start(sim)


## Wakes the pack now (the autotest's --cairn-at calls it directly).
func start(sim: Sim) -> void:
	active = true
	sprite = PD.CAIRN_SPENT_SPRITE
	radius = 0.0  # no prompt and no Interact press any more
	var n: int = PD.CAIRN_PACK + PD.CAIRN_PACK_PER_STAGE * (sim.depth - 1)
	for j in n:
		var k: int = sim.spawner.kind_index(PD.CAIRN_KINDS[j % PD.CAIRN_KINDS.size()])
		var a: float = float(j) * PD.ALTAR_SPAWN_ANGLE_STEP
		var q: Vector2 = sim.ground.clamp_floor(Vector2(pos.x + cos(a) * PD.CAIRN_SPAWN_DISTANCE, pos.z + sin(a) * PD.CAIRN_SPAWN_DISTANCE), WorldData.SPAWN_FLOOR_MARGIN)
		var i: int = sim.spawner.spawn_at(sim, k, q, PD.CAIRN_MULT)
		if i < 0:
			break  # the pool is full
		marked.append(i)
		marked_gen.append(sim.swarm.gen[i])
	left = marked.size()
	_pulse(sim)


func step(sim: Sim, _dt: float) -> void:
	if not active:
		return
	left = alive_count(sim.swarm, marked, marked_gen)
	if left == 0:
		active = false
		won = true
		relic = sim.relics.grant_random(sim)
		_pulse(sim)


## Members of a pack still alive: slots alive with the generation they were spawned with.
static func alive_count(sw: EnemySwarm, slots: PackedInt32Array, gens: PackedInt32Array) -> int:
	var n: int = 0
	for j in slots.size():
		if sw.alive[slots[j]] == 1 and sw.gen[slots[j]] == gens[j]:
			n += 1
	return n


func _pulse(sim: Sim) -> void:
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, pos + Vector3(0.0, 0.8, 0.0), PD.CAIRN_PULSE_RADIUS, "challenge_cairn")


func prompt(_sim: Sim) -> String:
	return "" if active or won else "[E] Challenge Cairn: wake an elite pack, kill it for a relic"
