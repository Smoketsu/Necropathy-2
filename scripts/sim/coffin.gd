## Coffin: a point of interest that costs gold (GDD §6, §8). The price starts at
## COFFIN_BASE_COST and grows by COFFIN_COST_GROWTH for every coffin opened this run
## (Mourner's Bell makes it cheaper). Opening one gives grant_reward(): an evolution
## that is ready comes first (GDD §5: evolutions come from coffins), a relic
## (Relics.grant_random()) otherwise. The miniboss's drop is the same reward, free.
class_name Coffin
extends MapObject

const MD := preload("res://scripts/data/map_data.gd")

## Index into RelicData.ROWS of the relic this coffin gave (-1 = none: not opened, or it evolved a weapon).
var relic: int = -1
## Id of the weapon this coffin evolved ("" = none).
var evolved: String = ""


func _init(at: Vector3) -> void:
	pos = at
	radius = MD.COFFIN_RADIUS
	sprite = MD.COFFIN_SPRITE


## Price of the next coffin in this run, gold.
static func price(sim: Sim) -> int:
	var opened: int = 0
	for o: MapObject in sim.objects:
		if o is Coffin and not o.alive:
			opened += 1
	return int(round(float(MD.COFFIN_BASE_COST) * pow(MD.COFFIN_COST_GROWTH, float(opened)) * sim.relics.coffin_cost_mult()))


func interact(sim: Sim) -> void:
	var cost: int = price(sim)
	if sim.gold < cost:
		return
	sim.gold -= cost
	alive = false
	var r: Variant = grant_reward(sim, "coffin")
	if r is String:
		evolved = r
	else:
		relic = r


## A coffin's reward (GDD §5, §6), also the miniboss's free drop: evolves the first weapon
## ready to evolve (slot order) and gives no relic, else grants a random relic. Returns the
## evolved weapon's id (String) or the relic's row index (int). `by` names the source.
static func grant_reward(sim: Sim, by: String) -> Variant:
	var ready: Array[String] = sim.arsenal.eligible_evolutions()
	if not ready.is_empty() and sim.arsenal.evolve(ready[0], sim.t, by):
		return ready[0]
	return sim.relics.grant_random(sim)


func prompt(sim: Sim) -> String:
	var cost: int = price(sim)
	return "[E] Open coffin (%d gold)" % cost if sim.gold >= cost else "Coffin: %d gold (you have %d)" % [cost, sim.gold]
