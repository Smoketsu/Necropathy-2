## Relics: the relics a run holds (GDD §6), stacking without limit. grant() adds one
## copy: a stat relic's lines go straight into RunStats (the one stat path), once per
## copy; a triggered relic is run by step() once a tick with its copy count as its
## strength, only through the single paths (Sim.heal(), Sim.damage_area(), RunStats.add()).
## roll() draws a relic with the run's seeded RNG (RELIC_RARITY_ODDS, Luck raising the
## rarer ones, then uniform among that rarity in row order). Coffins call grant_random();
## a boss or any later source can call grant() / grant_random() the same way.
class_name Relics
extends RefCounted

const RD := preload("res://scripts/data/relic_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")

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


func _init() -> void:
	counts.resize(RD.ROWS.size())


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
		if int(RD.ROWS[i]["rarity"]) == rarity:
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
