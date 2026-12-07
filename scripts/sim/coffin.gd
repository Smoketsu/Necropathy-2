## Coffin: a point of interest that costs gold (GDD §6, §8). The price starts at
## COFFIN_BASE_COST and grows by COFFIN_COST_GROWTH for every coffin opened this run
## (Mourner's Bell makes it cheaper). Opening one gives grant_reward(): an evolution
## that is Ready comes first (GDD §5, §15.0 "Evolutions: Ready and Mastered"), a relic
## (Relics.grant_random()) otherwise. A **free** coffin (owner: "Maybe a free coffin on miniboss and
## boss kills?") is dropped where the miniboss dies and beside the portal when a stage's boss dies:
## it opens at no cost, gives the same reward and does not raise the next coffin's price.
class_name Coffin
extends MapObject

const MD := preload("res://scripts/data/map_data.gd")

## Index into RelicData.ROWS of the relic this coffin gave (-1 = none: not opened, or it evolved a weapon).
var relic: int = -1
## Id of the weapon this coffin evolved ("" = none).
var evolved: String = ""
## True for a free coffin (a miniboss's or a boss's drop): it costs nothing.
var free: bool = false


func _init(at: Vector3, free_: bool = false) -> void:
	pos = at
	free = free_
	radius = MD.COFFIN_RADIUS
	sprite = MD.COFFIN_SPRITE


## Price of the next bought coffin in this run, gold (free coffins opened do not count).
static func price(sim: Sim) -> int:
	var opened: int = 0
	for o: MapObject in sim.objects:
		if o is Coffin and not o.alive and not (o as Coffin).free:
			opened += 1
	return int(round(float(MD.COFFIN_BASE_COST) * pow(MD.COFFIN_COST_GROWTH, float(opened)) * sim.relics.coffin_cost_mult()))


## What opening this coffin costs now, gold (0 for a free one).
func cost(sim: Sim) -> int:
	return 0 if free else price(sim)


func interact(sim: Sim) -> void:
	var c: int = cost(sim)
	if sim.gold < c:
		return
	sim.gold -= c
	alive = false
	sim.relics.on_coffin(sim)  # Coffin Nail heals
	var r: Variant = grant_reward(sim, "free_coffin" if free else "coffin")
	if r is String:
		evolved = r
	else:
		relic = r


## A coffin's reward (GDD §5, §6), bought or free: evolves the first weapon
## ready to evolve (slot order) and gives no relic, else grants a random relic. Returns the
## evolved weapon's id (String) or the relic's row index (int). `by` names the source.
static func grant_reward(sim: Sim, by: String) -> Variant:
	var ready: Array[String] = sim.arsenal.eligible_evolutions()
	if not ready.is_empty() and sim.arsenal.evolve(ready[0], sim.t, by):
		return ready[0]
	return sim.relics.grant_random(sim)


func prompt(sim: Sim) -> String:
	if free:
		return "[E] Open coffin (free)"
	var c: int = price(sim)
	return "[E] Open coffin (%d gold)" % c if sim.gold >= c else "Coffin: %d gold (you have %d)" % [c, sim.gold]
