## EvoAltar: an Evolution Altar (GDD §8 points of interest, §15.0 "Evolutions: Ready and Mastered"; owner:
## "Lets go with a mix of A and C"). PoiGen places ALTARS_PER_DEPTH on each stage. While the run holds a
## Ready weapon (Arsenal.eligible_evolutions(): Lv 8 and its paired tome Lv 5), pressing Interact starts a
## **challenge**: waves of tougher, elite-heavy enemies (ALTAR_WAVE_*) close in for ALTAR_CHALLENGE_TIME
## while the necromancer stays within ALTAR_RING_RADIUS of the altar. ALTAR_LEAVE_GRACE s outside in a row
## fails it (the altar goes cold for ALTAR_COLD_TIME; the enemies stay); lasting it out wins: one Ready
## weapon evolves through Arsenal.evolve() (by "altar"), the player's choice on a card screen of Evolve
## cards when several are Ready. A won altar rests ALTAR_COOLDOWN and can be used again while Ready weapons
## remain. One challenge at a time on the map. Deterministic: the waves' kinds go in turn and their places
## on a golden-angle spiral (no RNG); the enemies come from Spawner.spawn_at() (scaled by stage and time).
class_name EvoAltar
extends MapObject

const PD := preload("res://scripts/data/poi_data.gd")
const R := preload("res://scripts/data/run_data.gd")

## True while a challenge runs.
var active: bool = false
## Run time the altar can be used again, s (0 = now; set by a win or a failure).
var cold_until: float = 0.0
## Run time the running challenge ends in a win, s.
var ends_at: float = 0.0
## Run time the running challenge began, s.
var began_at: float = 0.0
## Waves of the running challenge spawned so far, 0..ALTAR_WAVE_TIMES.size().
var waves: int = 0
## Seconds in a row the necromancer has been outside the ring, s (0 while inside).
var outside: float = 0.0
## Swarm slots of the challenge's enemies (the view marks them; checked against marked_gen).
var marked: PackedInt32Array = PackedInt32Array()
## The swarm generation of each marked slot when it was spawned (parallel to `marked`).
var marked_gen: PackedInt32Array = PackedInt32Array()
## Challenges started, won and failed at this altar this stage.
var starts: int = 0
## See starts.
var wins: int = 0
## See starts.
var fails: int = 0
## Run time of the latest win or failure, s (-1 = none), and which (1 = won, -1 = failed); the HUD's banner.
var result_at: float = -1.0
## See result_at.
var result: int = 0
## Enemies spawned so far by this altar's challenges (the next one's place on the spiral).
var spawned: int = 0


func _init(at: Vector3) -> void:
	pos = at
	radius = PD.ALTAR_RADIUS
	sprite = PD.ALTAR_SPRITE


## True if a challenge could start here now: not running, not cold, a Ready weapon held, and no other
## altar's challenge running.
func can_start(sim: Sim) -> bool:
	if active or sim.t < cold_until or sim.arsenal.eligible_evolutions().is_empty():
		return false
	for o: MapObject in sim.objects:
		if o is EvoAltar and (o as EvoAltar).active:
			return false
	return true


func interact(sim: Sim) -> void:
	if can_start(sim):
		start(sim)


## Starts a challenge now (the autotest's --altar-at calls it directly, Ready weapon or not).
func start(sim: Sim) -> void:
	active = true
	began_at = sim.t
	ends_at = sim.t + sim.relics.altar_time(PD.ALTAR_CHALLENGE_TIME)  # Altar Ember shortens it
	waves = 0
	outside = 0.0
	marked.clear()
	marked_gen.clear()
	starts += 1
	_pulse(sim)


func step(sim: Sim, dt: float) -> void:
	if not active:
		return
	while waves < PD.ALTAR_WAVE_TIMES.size() and sim.t - began_at >= PD.ALTAR_WAVE_TIMES[waves]:
		_wave(sim)
		waves += 1
	if distance_to_player(sim) > PD.ALTAR_RING_RADIUS:
		outside += dt
		if outside >= PD.ALTAR_LEAVE_GRACE:
			_end(sim, false)
			return
	else:
		outside = 0.0
	if sim.t >= ends_at:
		_end(sim, true)


## Seconds left in the running challenge, s (0 when none runs).
func time_left(sim: Sim) -> float:
	return maxf(0.0, ends_at - sim.t) if active else 0.0


## Ends the challenge: a win evolves one Ready weapon (the only one at once, else a card screen of
## them), a failure evolves none; either way the altar rests (cooldown or cold) and the marks go.
func _end(sim: Sim, won: bool) -> void:
	active = false
	marked.clear()
	marked_gen.clear()
	result = 1 if won else -1
	result_at = sim.t
	cold_until = sim.t + (PD.ALTAR_COOLDOWN if won else PD.ALTAR_COLD_TIME)
	_pulse(sim)
	if not won:
		fails += 1
		return
	wins += 1
	var ready: Array[String] = sim.arsenal.eligible_evolutions()
	if ready.size() == 1:
		sim.arsenal.evolve(ready[0], sim.t, "altar")
	elif ready.size() > 1:
		var offer: Array[Dictionary] = []
		for id: String in ready:
			if offer.size() < R.CARDS_PER_LEVEL:
				offer.append(LevelUps.evolve_card(sim, id, "altar"))
		sim.level_ups.queue(offer)


## One wave: ALTAR_WAVE_SIZE (+ ALTAR_WAVE_PER_STAGE per stage after the first) enemies of
## ALTAR_WAVE_KINDS in turn, on a golden-angle spiral ALTAR_SPAWN_DISTANCE from the altar, kept on the floor.
func _wave(sim: Sim) -> void:
	var n: int = PD.ALTAR_WAVE_SIZE + PD.ALTAR_WAVE_PER_STAGE * (sim.depth - 1)
	for j in n:
		var k: int = sim.spawner.kind_index(PD.ALTAR_WAVE_KINDS[spawned % PD.ALTAR_WAVE_KINDS.size()])
		var a: float = float(spawned) * PD.ALTAR_SPAWN_ANGLE_STEP
		spawned += 1
		var q: Vector2 = sim.ground.clamp_floor(Vector2(pos.x + cos(a) * PD.ALTAR_SPAWN_DISTANCE, pos.z + sin(a) * PD.ALTAR_SPAWN_DISTANCE), WorldData.SPAWN_FLOOR_MARGIN)
		var i: int = sim.spawner.spawn_at(sim, k, q, PD.ALTAR_WAVE_MULT)
		if i < 0:
			break  # the pool is full
		if marked.size() < PD.ALTAR_MARK_CAP:
			marked.append(i)
			marked_gen.append(sim.swarm.gen[i])


func _pulse(sim: Sim) -> void:
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, pos + Vector3(0.0, 0.8, 0.0), PD.ALTAR_PULSE_RADIUS, "evo_altar")


func prompt(sim: Sim) -> String:
	if active:
		return ""
	if sim.t < cold_until:
		return "Evolution Altar: cold for %d s" % ceili(cold_until - sim.t)
	if sim.arsenal.eligible_evolutions().is_empty():
		return "Evolution Altar: needs a Ready weapon (Lv %d + its tome Lv %d)" % [R.EVO_READY_WEAPON, R.EVO_READY_TOME]
	if not can_start(sim):
		return "Evolution Altar: another altar's challenge is running"
	return "[E] Evolution Altar: survive %d s within %d m to evolve a weapon" % [roundi(PD.ALTAR_CHALLENGE_TIME), roundi(PD.ALTAR_RING_RADIUS)]
