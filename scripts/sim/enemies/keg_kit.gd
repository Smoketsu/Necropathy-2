## KegKit: the behaviour of the Powder Runner (Act II, the Black Tide; N1's Powder Runner; GDD §15.0 "Black Tide
## kinds"), driven by its EnemyData row's "keg" key. A fast, frail boarder with a lit keg on its back: it runs at the
## necromancer like everything else, and once its feet are within `fuse_range` m of his it lights the fuse: it slows to
## `fuse_slow` of its pace and its blast circle fills on the ground for `fuse` s, then the keg goes off: a blast of
## `radius` m that hurts the necromancer (unless his feet are `clear` m up: a high hop) and every other enemy in it
## (`enemy_damage`, through Sim.damage_area(), source "powder_keg"). The runner is blown apart with it: freed without
## drops or tallies (it was not killed). A runner killed before its fuse ends never goes off. The answer is speed:
## a moving necromancer leaves the circle long before it fills; the kegs blow holes in their own crowd.
## Damage to the necromancer scales like the slot's contact damage (run time, the Reckoning) and goes through
## Sim.damage_player(). Deterministic: no RNG; per-slot state in arrays over the swarm's slots, reset on spawn.
class_name KegKit
extends EnemyBehavior

const C := preload("res://scripts/data/combat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const HD := preload("res://scripts/data/hostile_data.gd")

## Damage source id of the blast on other enemies (Sim.damage_by tallies it).
const SOURCE: String = "powder_keg"

## Seconds left on each slot's fuse; below 0 = unlit.
var fuse_left: PackedFloat32Array = PackedFloat32Array()
## Walking speed of each slot when it spawned, m/s (the fuse slows it from this).
var base_speed: PackedFloat32Array = PackedFloat32Array()
## Fuses lit this run, count.
var lit: int = 0
## Kegs that went off this run, count.
var blasts: int = 0
## Damage the blasts dealt the necromancer this run, HP.
var dealt: float = 0.0
## Damage the blasts dealt other enemies this run, HP (Sim.damage_by[SOURCE]).
var crowd_dealt: float = 0.0


func _init() -> void:
	fuse_left.resize(C.ALIVE_CAP)
	base_speed.resize(C.ALIVE_CAP)


## This kind's "keg" numbers.
func keg() -> Dictionary:
	return E.KINDS[kind]["keg"]


func on_spawn(sim: Sim, i: int) -> void:
	fuse_left[i] = -1.0
	base_speed[i] = sim.swarm.speed[i]


## True if a blast of radius r centred on ground point (cx, cz) reaches the necromancer whose feet are at `feet`
## over ground height `ground_y`: within r (plus his body radius) on the ground plane and his feet below `clear` m.
static func blast_hits(feet: Vector3, ground_y: float, cx: float, cz: float, r: float, clear: float) -> bool:
	return Vector2(feet.x - cx, feet.z - cz).length() <= r + HD.BODY_RADIUS and feet.y - ground_y < clear


func step(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 0 or sw.kind[i] != kind:
			continue
		var kg: Dictionary = keg()
		if fuse_left[i] < 0.0:
			if Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length() <= float(kg["fuse_range"]):
				fuse_left[i] = float(kg["fuse"])
				sw.speed[i] = base_speed[i] * float(kg["fuse_slow"])
				lit += 1
			continue
		fuse_left[i] -= dt
		if fuse_left[i] <= 0.0:
			_blast(sim, i, kg)


## Slot i's keg goes off: the necromancer, then every other enemy in the radius; the runner is freed (no drops).
func _blast(sim: Sim, i: int, kg: Dictionary) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = float(kg["radius"])
	var x: float = sw.xs[i]
	var z: float = sw.zs[i]
	var c := Vector3(x, sim.ground.height(x, z) + 0.5, z)
	var c_dps: float = float(E.KINDS[kind]["contact_dps"])
	var mult: float = sw.dps[i] / c_dps if c_dps > 0.0 else 1.0
	blasts += 1
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, c, r, SOURCE)
		sim.fx.add(FxEvents.Kind.DEATH, sw.centre(i), sw.radius[i], "")
	sw.kill(i)  # blown apart, not killed: no tallies, drops or rewards
	var p: Vector3 = sim.motor.pos
	if blast_hits(p, sim.ground.height(p.x, p.z), x, z, r, float(kg["clear"])) and not sim.motor.invulnerable():
		var dmg: float = float(kg["damage"]) * mult
		dealt += dmg
		sim.damage_player(dmg)
	var before: float = float(sim.damage_by.get(SOURCE, 0.0))
	sim.damage_area(c, r, float(kg["enemy_damage"]), SOURCE)
	crowd_dealt += float(sim.damage_by.get(SOURCE, 0.0)) - before


## Each lit keg's blast circle filling on the ground, for the view.
func marks(sim: Sim, out: Array) -> void:
	var sw: EnemySwarm = sim.swarm
	var kg: Dictionary = keg()
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 1 and sw.kind[i] == kind and fuse_left[i] >= 0.0:
			out.append({"type": "disc", "x": sw.xs[i], "z": sw.zs[i], "r": float(kg["radius"]), "k": 1.0 - fuse_left[i] / float(kg["fuse"])})
