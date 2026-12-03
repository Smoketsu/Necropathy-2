## Relics: the relics a run holds (GDD §6), stacking without limit. grant() adds one
## copy: a stat relic's lines go straight into RunStats (the one stat path), once per
## copy; a triggered relic is run by step() once a tick with its copy count as its
## strength, only through the single paths (Sim.heal(), Sim.damage_area() / damage_enemy(),
## RunStats.add(), Shots.fire() for the Leaper's Skull's bolts). The movement relics read the
## motor's own counters and flags (hops_total, steps_used, sliding) and never change the motor.
## roll() draws a relic with the run's seeded RNG (RELIC_RARITY_ODDS, Luck raising the
## rarer ones, then uniform among that rarity's offerable rows in row order; Unlocks.offerable()). Coffins call grant_random();
## a boss or any later source can call grant() / grant_random() the same way.
class_name Relics
extends RefCounted

const RD := preload("res://scripts/data/relic_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")
const C := preload("res://scripts/data/combat_data.gd")

## Copies held per relic, indexed like RelicData.ROWS (0 = none).
var counts: PackedInt32Array = PackedInt32Array()
## Relics gained this run, count (every copy).
var total: int = 0
## Row index of the latest relic gained (-1 = none yet; the HUD's toast).
var last: int = -1
## Sim time the latest relic was gained, s (the HUD's toast timer).
var last_t: float = -1e9
## Fallen Halo: Damage share currently applied through RunStats (moved in HALO_STEP steps), 0+.
var halo_applied: float = 0.0
## Black Banner: seconds until the next nova may fire (0..BANNER_INTERVAL).
var banner_left: float = 0.0
## Black Banner: novas fired this run.
var novas: int = 0
## Lich's Phylactery: HP healed this run (only HP actually restored counts), HP.
var healed: float = 0.0
## Leaper's Skull: the motor's hops_total last tick (a rise is a new chained hop).
var hops_seen: int = 0
## Leaper's Skull: volleys fired this run.
var volleys: int = 0
## Shroud of the Step: the motor's steps_used last tick (a rise is a new Grave Step).
var steps_seen: int = 0
## Shroud of the Step: where the necromancer's body centre was at the end of last tick, m (a dash begins there).
var last_centre: Vector3 = Vector3.ZERO
## Shroud of the Step: bursts left this run.
var step_bursts: int = 0
## Sled of Ribs: sim time at which each enemy slot may be cut again, s (index = swarm slot).
var sled_next: PackedFloat32Array = PackedFloat32Array()
## Sled of Ribs: each slot's EnemySwarm.gen when sled_next was set (a changed gen = a new enemy).
var sled_gen: PackedInt32Array = PackedInt32Array()
## Sled of Ribs: cuts this run.
var sled_cuts: int = 0
## Gravedigger's Lodestone: Pickup Radius multiplier currently applied through RunStats, × (1 = none).
var lodestone_applied: float = 1.0
## Leaper's Skull: scratch list of enemies a volley already aims at.
var aimed: PackedInt32Array = PackedInt32Array()
## Sled of Ribs: scratch list of enemy slots near the necromancer.
var near: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	counts.resize(RD.ROWS.size())
	sled_next.resize(C.ALIVE_CAP)
	sled_gen.resize(C.ALIVE_CAP)


## Row index of relic `id` (-1 if there is none).
static func index_of(id: String) -> int:
	for i in RD.ROWS.size():
		if RD.ROWS[i]["id"] == id:
			return i
	return -1


## Copies held of relic `id`.
func count(id: String) -> int:
	var i: int = index_of(id)
	return counts[i] if i >= 0 else 0


## Adds one copy of the relic at row i.
func grant(sim: Sim, i: int) -> void:
	var row: Dictionary = RD.ROWS[i]
	for line: Array in row["stats"]:
		sim.stats.add(int(line[0]), float(line[1]), float(line[2]), float(line[3]))
	counts[i] += 1
	total += 1
	last = i
	last_t = sim.t


## Draws a relic with the run's RNG and grants it; returns its row index.
func grant_random(sim: Sim) -> int:
	var i: int = roll(sim)
	grant(sim, i)
	return i


## Draws a relic row index: a rarity (RELIC_RARITY_ODDS, non-common weights × (1 + Luck)), then one row of it.
func roll(sim: Sim) -> int:
	var luck: float = sim.stats.value(S.Stat.LUCK)
	var w := PackedFloat64Array()
	var sum: float = 0.0
	for r in RD.RELIC_RARITY_ODDS.size():
		var x: float = RD.RELIC_RARITY_ODDS[r] * (1.0 if r == 0 else 1.0 + R.LUCK_RARITY_SCALE * luck)
		w.append(x)
		sum += x
	var roll_v: float = sim.rng.randf() * sum
	var rarity: int = 0
	for r in w.size():
		roll_v -= w[r]
		if roll_v < 0.0:
			rarity = r
			break
	var pool := PackedInt32Array()
	for i in RD.ROWS.size():
		if int(RD.ROWS[i]["rarity"]) == rarity and Unlocks.offerable(sim.blocked, RD.ROWS[i]["id"]):
			pool.append(i)
	if pool.is_empty():  # every relic of that rarity locked: fall back to the offerable commons
		for i in RD.ROWS.size():
			if int(RD.ROWS[i]["rarity"]) == 0 and Unlocks.offerable(sim.blocked, RD.ROWS[i]["id"]):
				pool.append(i)
	return pool[sim.rng.randi_range(0, pool.size() - 1)]


## Coffin price multiplier from the relics held, × (Mourner's Bell).
func coffin_cost_mult() -> float:
	return pow(RD.BELL_COST_MULT, float(count("mourners_bell")))


## One tick of the triggered relics.
func step(sim: Sim, dt: float) -> void:
	var regen: int = count("lichs_phylactery")
	if regen > 0 and sim.hp < sim.max_hp:
		var before: float = sim.hp
		sim.heal(RD.PHYLACTERY_REGEN * float(regen) * dt)
		healed += sim.hp - before
	var spd: float = sim.motor.speed()
	var halo: int = count("fallen_halo")
	if halo > 0:
		var want: float = floorf(spd / RD.HALO_STEP) * RD.HALO_STEP * RD.HALO_DAMAGE_PER_MPS * float(halo)
		if not is_equal_approx(want, halo_applied):
			sim.stats.add(S.Stat.DAMAGE, 0.0, want - halo_applied)
			halo_applied = want
	var banner: int = count("black_banner")
	if banner > 0:
		banner_left = maxf(0.0, banner_left - dt)
		if banner_left <= 0.0 and spd >= RD.BANNER_MIN_SPEED:
			banner_left = RD.BANNER_INTERVAL
			novas += 1
			var c: Vector3 = sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
			sim.damage_area(c, RD.BANNER_RADIUS * sim.stats.value(S.Stat.AREA),
				RD.BANNER_DAMAGE * float(banner) * sim.stats.value(S.Stat.DAMAGE), "relic_black_banner")
	var m: NecroMotor = sim.motor
	var centre: Vector3 = m.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var skull: int = count("leapers_skull")
	if skull > 0:
		for h in range(hops_seen + 1, m.hops_total + 1):
			if h % RD.LEAPER_HOPS == 0:
				_volley(sim, centre, RD.LEAPER_BOLTS * skull)
	hops_seen = m.hops_total
	var shroud: int = count("step_shroud")
	if shroud > 0 and m.steps_used > steps_seen:
		step_bursts += 1
		var br: float = RD.STEP_BURST_RADIUS * sim.stats.value(S.Stat.AREA)
		if sim.fx != null:
			sim.fx.add(FxEvents.Kind.BLAST, last_centre, br, "relic_step_shroud")
		sim.damage_area(last_centre, br, RD.STEP_BURST_DAMAGE * float(shroud) * sim.stats.value(S.Stat.DAMAGE), "relic_step_shroud")
	steps_seen = m.steps_used
	last_centre = centre
	var sled: int = count("sled_ribs")
	if sled > 0 and m.sliding and spd >= RD.SLED_MIN_SPEED:
		_sled(sim, centre, RD.SLED_DAMAGE * float(sled) * sim.stats.value(S.Stat.DAMAGE))
	var stone: int = count("lodestone")
	var want_mult: float = 1.0 + (RD.LODESTONE_MULT - 1.0) * float(stone) if m.sliding else 1.0
	if want_mult != lodestone_applied:
		sim.stats.add(S.Stat.PICKUP_RADIUS, 0.0, 0.0, want_mult / lodestone_applied)
		lodestone_applied = want_mult


## Leaper's Skull: `n` homing soul bolts from c, each at a different one of the nearest enemies.
func _volley(sim: Sim, c: Vector3, n: int) -> void:
	var sw: EnemySwarm = sim.swarm
	var first: int = sw.nearest(c, RD.LEAPER_RANGE)
	if first < 0:
		return
	volleys += 1
	aimed.clear()
	var spr: int = sim.shots.sprite_id(RD.LEAPER_SPRITE)
	var dmg: float = RD.LEAPER_DAMAGE * sim.stats.value(S.Stat.DAMAGE)
	for k in n:
		var e: int = first if k == 0 else sw.nearest(c, RD.LEAPER_RANGE, aimed)
		if e < 0:
			e = first
		aimed.append(e)
		sim.shots.fire("relic_leapers_skull", spr, c, sw.centre(e) - c, RD.LEAPER_SPEED, RD.LEAPER_LIFE,
				dmg, RD.LEAPER_HIT_RADIUS, e, sw.gen[e], RD.LEAPER_TURN)


## Sled of Ribs: cuts every enemy within reach of the sliding necromancer's body centre c (each at most every SLED_REHIT s).
func _sled(sim: Sim, c: Vector3, dmg: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = RD.SLED_RADIUS * sim.stats.value(S.Stat.AREA)
	sw.grid.query(c.x, c.z, r + sw.max_radius, near)
	for i: int in near.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 0 or sw.centre(i).distance_squared_to(c) > r * r:
			continue
		if sled_gen[i] == sw.gen[i] and sim.t < sled_next[i]:
			continue
		sled_gen[i] = sw.gen[i]
		sled_next[i] = sim.t + RD.SLED_REHIT
		sled_cuts += 1
		sim.damage_enemy(i, dmg, "relic_sled_ribs")
