## SoulFont: a shrine point of interest (GDD §8). Press Interact in its circle to wake
## it, then stay inside for FONT_CHARGE_TIME while the swarm closes in (the charge
## pauses while you are outside, so a momentum player can loop back); when full it
## queues an offer of FONT_CARDS small permanent stat boosts (LevelUps "stat" cards,
## each with a rolled rarity, applied through RunStats) and is used up.
class_name SoulFont
extends MapObject

const MD := preload("res://scripts/data/map_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")

## True once Interact woke the font (it charges from then on while the necromancer is inside).
var woken: bool = false
## Seconds of charge gathered, 0..FONT_CHARGE_TIME.
var charge: float = 0.0
## True once the font's offer was queued (the font is then used up).
var claimed: bool = false


func _init(at: Vector3) -> void:
	pos = at
	radius = MD.FONT_RADIUS
	sprite = MD.FONT_SPRITE


func step(sim: Sim, dt: float) -> void:
	if not woken or distance_to_player(sim) > radius:
		return
	charge += dt * sim.relics.font_rate()  # Font Water fills it faster
	if charge < MD.FONT_CHARGE_TIME:
		return
	claimed = true
	alive = false
	sim.level_ups.queue(_offer(sim))


func interact(_sim: Sim) -> void:
	woken = true


func prompt(_sim: Sim) -> String:
	if not woken:
		return "[E] Wake the Soul Font"
	return "Soul Font %d%%  (stay in the circle)" % int(100.0 * charge / MD.FONT_CHARGE_TIME)


## FONT_CARDS distinct boosts drawn with the run's RNG, each with a rolled rarity.
func _offer(sim: Sim) -> Array[Dictionary]:
	var pool: Array[int] = []
	for i in MD.FONT_BOOSTS.size():
		pool.append(i)
	var out: Array[Dictionary] = []
	while out.size() < MD.FONT_CARDS and not pool.is_empty():
		var j: int = sim.rng.randi_range(0, pool.size() - 1)
		var b: Dictionary = MD.FONT_BOOSTS[pool[j]]
		pool.remove_at(j)
		var rarity: int = sim.level_ups.roll_rarity(sim)
		var mult: float = R.RARITY_MULT[rarity]
		var stat: int = int(b["stat"])
		var desc: String
		if float(b["pct"]) != 0.0:
			desc = "+%s%% %s" % [LevelUps._num(float(b["pct"]) * mult * 100.0), S.NAMES[stat]]
		else:
			desc = "+%s %s" % [LevelUps._num(float(b["flat"]) * mult), S.NAMES[stat]]
		out.append({"type": "stat", "id": "font_%d" % stat, "stat": stat, "flat": b["flat"], "pct": b["pct"],
			"rarity": rarity, "mult": mult, "name": b["name"], "tag": "Soul Font", "desc": desc, "icon": MD.FONT_ICON})
	return out
