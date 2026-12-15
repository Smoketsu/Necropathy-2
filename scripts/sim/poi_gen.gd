## PoiGen: places the later points of interest (GDD §8, §15.0 "Curse Skulls" and "Coin Jars")
## after MapGen has built the map. It draws from its OWN RandomNumberGenerator, seeded from the
## run seed and PoiData.PLACE_STREAM, so the older objects keep their positions and the sim's RNG
## stream is untouched by placement. For a valid spot it asks MapGen's own helper (`_spot()`,
## which owns every rule about the map's shape), lending it this stream for the call; the spacing
## list starts from every object already placed. Coin Jars go into Sim.jars; the Evolution Altars
## (GDD §15.0 "Evolutions: Ready and Mastered") come after them, then the Challenge Cairns, Soul Bells and the
## Ferryman (§15.0 "World content"), so each later kind moves nothing placed before.
class_name PoiGen
extends RefCounted

const PD := preload("res://scripts/data/poi_data.gd")
const MD := preload("res://scripts/data/map_data.gd")


## Places a stage's Curse Skulls (and Coin Jars) for `seed_value` (the run seed and stage number hashed). Call right after each MapGen.generate().
static func generate(sim: Sim, seed_value: int) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = seed_value * PD.PLACE_STREAM + PD.PLACE_STREAM
	var spots: Array[Vector2] = []
	for o: MapObject in sim.objects:
		spots.append(Vector2(o.pos.x, o.pos.z))
	for i in PD.SKULLS_PER_DEPTH:
		sim.objects.append(CurseSkull.new(_spot(sim, own, spots)))
	# Coin Jars last: a cluster's centre keeps the spacing from every object but not from other
	# clusters (a copy of the list each time), its jars stand around it on the ground.
	for c in PD.JAR_CLUSTERS:
		var centre: Vector3 = _spot(sim, own, spots.duplicate())
		for j in own.randi_range(PD.JARS_PER_CLUSTER.x, PD.JARS_PER_CLUSTER.y):
			var ang: float = own.randf() * TAU
			var r: float = sqrt(own.randf()) * PD.JAR_CLUSTER_RADIUS
			var x: float = centre.x + cos(ang) * r
			var z: float = centre.z + sin(ang) * r
			sim.jars.add(Vector3(x, sim.ground.height(x, z), z), CoinJars.roll_gold(own))
	for i in PD.ALTARS_PER_DEPTH:
		sim.objects.append(EvoAltar.new(_spot(sim, own, spots)))
	# Dec 7, 2026 (GDD §15.0 "World content"): after the altars, so nothing older moves.
	for i in PD.CAIRNS_PER_DEPTH:
		sim.objects.append(ChallengeCairn.new(_spot(sim, own, spots)))
	for i in PD.BELLS_PER_DEPTH:
		sim.objects.append(SoulBell.new(_spot(sim, own, spots)))
	for i in PD.FERRY_PER_DEPTH:
		sim.objects.append(Ferryman.new(_spot(sim, own, spots)))
	for i in PD.PACTS_PER_DEPTH:
		sim.objects.append(PactAltar.new(_spot(sim, own, spots)))
	for f: Dictionary in sim.ground.features:
		if f.k == Features.Kind.GAP:
			sim.objects.append(RibVault.new(sim.ground, f))


## A ground point from MapGen's placement rules, drawn from `own` instead of the sim's RNG.
static func _spot(sim: Sim, own: RandomNumberGenerator, spots: Array[Vector2]) -> Vector3:
	var main: RandomNumberGenerator = sim.map_rng  # MapGen._spot() draws from the map's stream
	sim.map_rng = own
	var p: Vector3 = MapGen._spot(sim, spots, MD.POI_START_CLEARANCE)
	sim.map_rng = main
	return p
