## SoulBell: a bell on its frame (GDD §8 "Soul Bell: pulls every crystal on the map to the player"; §15.0 "World
## content"). PoiGen places BELLS_PER_DEPTH on each stage. Ringing it (Interact) wakes every soul crystal lying on the
## map at once: each starts flying home through the ordinary magnet path (Pickups.step(), speeding up as it goes), so
## the whole map's XP streams in over a few seconds. A soul-teal ring and a deep toll mark it. One ring per bell; the
## bell stays, silent.
class_name SoulBell
extends MapObject

const PD := preload("res://scripts/data/poi_data.gd")

## True once it was rung.
var rung: bool = false
## Crystals its toll set flying, count.
var pulled: int = 0


func _init(at: Vector3) -> void:
	pos = at
	radius = PD.BELL_RADIUS
	sprite = PD.BELL_SPRITE


func interact(sim: Sim) -> void:
	if rung:
		return
	rung = true
	radius = 0.0  # no prompt and no Interact press any more (it stays drawn)
	pulled = pull(sim.pickups)
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, pos + Vector3(0.0, 2.0, 0.0), PD.BELL_PULSE_RADIUS, "soul_bell")


## Sets every lying soul crystal in `pk` flying home (the magnet path takes it from there); returns how many.
static func pull(pk: Pickups) -> int:
	const R := preload("res://scripts/data/run_data.gd")
	var n: int = 0
	for i in pk.alive.size():
		if pk.alive[i] == 1 and pk.kind[i] == Pickups.CRYSTAL and pk.fly[i] <= 0.0:
			pk.fly[i] = R.PICKUP_FLY_SPEED
			n += 1
	return n


func prompt(_sim: Sim) -> String:
	return "" if rung else "[E] Soul Bell: call every soul crystal on the map to you"
