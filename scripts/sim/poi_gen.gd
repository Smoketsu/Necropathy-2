## PoiGen: places the later points of interest (GDD §8, §15.0 "Curse Skulls" and "Coin Jars")
## after MapGen has built the map. It draws from its OWN RandomNumberGenerator, seeded from the
## run seed and PoiData.PLACE_STREAM, so the older objects keep their positions and the sim's RNG
## stream is untouched by placement. For a valid spot it asks MapGen's own helper (`_spot()`,
## which owns every rule about the map's shape), lending it this stream for the call; the spacing
## list starts from every object already placed.
class_name PoiGen
extends RefCounted

const PD := preload("res://scripts/data/poi_data.gd")
const MD := preload("res://scripts/data/map_data.gd")


## Places this run's Curse Skulls (and Coin Jars) for `seed_value`. Call once, right after MapGen.generate().
static func generate(sim: Sim, seed_value: int) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = seed_value * PD.PLACE_STREAM + PD.PLACE_STREAM
	var spots: Array[Vector2] = []
	for o: MapObject in sim.objects:
		spots.append(Vector2(o.pos.x, o.pos.z))
	for i in PD.SKULLS_PER_DEPTH:
		sim.objects.append(CurseSkull.new(_spot(sim, own, spots)))


## A ground point from MapGen's placement rules, drawn from `own` instead of the sim's RNG.
static func _spot(sim: Sim, own: RandomNumberGenerator, spots: Array[Vector2]) -> Vector3:
	var main: RandomNumberGenerator = sim.rng
	sim.rng = own
	var p: Vector3 = MapGen._spot(sim, spots, MD.POI_START_CLEARANCE)
	sim.rng = main
	return p
