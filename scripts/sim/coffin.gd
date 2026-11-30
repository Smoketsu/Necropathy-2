## Coffin: a point of interest that costs gold (GDD §6, §8). The price starts at
## COFFIN_BASE_COST and grows by COFFIN_COST_GROWTH for every coffin opened this run
## (Mourner's Bell makes it cheaper). Opening one grants a relic (Relics.grant_random());
## once the evolution work lands, an evolution that is ready comes first (one marked
## call site in interact()).
class_name Coffin
extends MapObject

const MD := preload("res://scripts/data/map_data.gd")

## Index into RelicData.ROWS of the relic this coffin gave (-1 = none / not opened).
var relic: int = -1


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
	# INTEGRATION (evolutions, GDD §6): the one place a coffin may evolve a weapon. When the
	# evolution work is merged, replace the line below with:
	#   var ready: Array = sim.arsenal.eligible_evolutions()
	#   if not ready.is_empty():
	#       sim.arsenal.evolve(ready[0])
	#       return
	# so an evolution that is ready comes first and a relic only otherwise.
	relic = sim.relics.grant_random(sim)


func prompt(sim: Sim) -> String:
	var cost: int = price(sim)
	return "[E] Open coffin (%d gold)" % cost if sim.gold >= cost else "Coffin: %d gold (you have %d)" % [cost, sim.gold]
