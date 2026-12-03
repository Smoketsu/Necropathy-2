## HolyGroundKit: the EnemyBehavior of the Radiant Inquisitor (GDD §7, §15.0 "Radiant
## Inquisitor and Banner Bearer"), driven by its EnemyData row's "zone" key. Within `range`
## of the necromancer and off cooldown it slows (`aim_slow`), raises its censer for `windup`
## s while a crimson disc fills on the ground where the necromancer stood when it began,
## then that spot ignites as consecrated ground: a disc of `radius` m that burns for `life` s
## and hurts the necromancer `dps` HP/s (scaled like its contact damage) while his feet are on
## the ground inside it (HolyGroundKit.burns(), self-checked). Hop over it, dash through it
## (Grave Step's i-frames) or go around; a slide is on the ground and burns. Between throws
## it walks at the necromancer like everything else (enemies always advance). At most `cap`
## zones burn at once (the oldest goes out). Hurts only through Sim.damage_player().
class_name HolyGroundKit
extends EnemyBehavior

const C := preload("res://scripts/data/combat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const HD := preload("res://scripts/data/hostile_data.gd")

## Slot mode: walking at the necromancer (the throw counts down).
const WALK: int = 0
## Slot mode: raising the censer (the target disc fills).
const AIM: int = 1

## Mode of each swarm slot of this kind (WALK or AIM).
var mode: PackedByteArray = PackedByteArray()
## Seconds left of each slot's windup.
var timer: PackedFloat32Array = PackedFloat32Array()
## Seconds until each slot may throw again.
var cd: PackedFloat32Array = PackedFloat32Array()
## Walking speed of each slot outside its windup, m/s.
var base_speed: PackedFloat32Array = PackedFloat32Array()
## Ground-plane x of each slot's target spot, m.
var tx: PackedFloat32Array = PackedFloat32Array()
## Ground-plane z of each slot's target spot, m.
var tz: PackedFloat32Array = PackedFloat32Array()
## Ground-plane x of each burning zone's centre, m.
var zone_x: PackedFloat32Array = PackedFloat32Array()
## Ground-plane z of each burning zone's centre, m.
var zone_z: PackedFloat32Array = PackedFloat32Array()
## Seconds each zone still burns.
var zone_left: PackedFloat32Array = PackedFloat32Array()
## Damage of each zone to the necromancer standing in it, HP/s (scaled at the throw).
var zone_dps: PackedFloat32Array = PackedFloat32Array()
## Zones ignited this run.
var zones: int = 0
## Damage the zones dealt to the necromancer this run, HP.
var dealt: float = 0.0


func _init() -> void:
	mode.resize(C.ALIVE_CAP)
	timer.resize(C.ALIVE_CAP)
	cd.resize(C.ALIVE_CAP)
	base_speed.resize(C.ALIVE_CAP)
	tx.resize(C.ALIVE_CAP)
	tz.resize(C.ALIVE_CAP)


## This kind's "zone" numbers.
func zone() -> Dictionary:
	return E.KINDS[kind]["zone"]


func on_spawn(sim: Sim, i: int) -> void:
	mode[i] = WALK
	base_speed[i] = sim.swarm.speed[i]
	cd[i] = float(zone()["interval"]) * sim.rng.randf()  # staggered, so a pack does not throw as one


func step(sim: Sim, dt: float) -> void:
	var z: Dictionary = zone()
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 0 or sw.kind[i] != kind:
			continue
		if mode[i] == WALK:
			cd[i] -= dt
			if cd[i] <= 0.0 and Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length() <= float(z["range"]):
				mode[i] = AIM
				timer[i] = float(z["windup"])
				tx[i] = p.x
				tz[i] = p.z
				sw.speed[i] = base_speed[i] * float(z["aim_slow"])
		else:
			timer[i] -= dt
			if timer[i] <= 0.0:
				_ignite(sim, i, z)
				cd[i] = float(z["interval"])
				mode[i] = WALK
				sw.speed[i] = base_speed[i]
	_burn(sim, z, dt)


## Lights a zone at slot i's target spot (the oldest goes out past `cap`).
func _ignite(sim: Sim, i: int, z: Dictionary) -> void:
	if zone_x.size() >= int(z["cap"]):
		zone_x.remove_at(0)
		zone_z.remove_at(0)
		zone_left.remove_at(0)
		zone_dps.remove_at(0)
	var c: float = float(E.KINDS[kind]["contact_dps"])
	zone_x.append(tx[i])
	zone_z.append(tz[i])
	zone_left.append(float(z["life"]))
	zone_dps.append(float(z["dps"]) * (sim.swarm.dps[i] / c if c > 0.0 else 1.0))
	zones += 1
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, Vector3(tx[i], sim.ground.height(tx[i], tz[i]) + 0.3, tz[i]), float(z["radius"]), "holy_ground")


## Counts the zones down and burns the necromancer standing in any of them.
func _burn(sim: Sim, z: Dictionary, dt: float) -> void:
	var p: Vector3 = sim.motor.pos
	var gy: float = sim.ground.height(p.x, p.z)
	var j: int = zone_x.size() - 1
	while j >= 0:
		zone_left[j] -= dt
		if zone_left[j] <= 0.0:
			zone_x.remove_at(j)
			zone_z.remove_at(j)
			zone_left.remove_at(j)
			zone_dps.remove_at(j)
		elif burns(p, gy, zone_x[j], zone_z[j], float(z["radius"]) + HD.BODY_RADIUS, float(z["jump_clear"])) and not sim.motor.invulnerable():
			dealt += zone_dps[j] * dt
			sim.damage_player(zone_dps[j] * dt)
		j -= 1


## True if feet at p (ground height gy under them) are on the ground (less than jump_clear
## above it) within r of the zone centre (x, z) on the ground plane.
static func burns(p: Vector3, gy: float, x: float, z: float, r: float, jump_clear: float) -> bool:
	if p.y - gy >= jump_clear:
		return false
	return Vector2(p.x - x, p.z - z).length_squared() <= r * r


## Telegraphs for the view: each windup's aim line and filling disc, each burning zone.
func marks(sim: Sim, out: Array) -> void:
	var z: Dictionary = zone()
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 1 and sw.kind[i] == kind and mode[i] == AIM:
			var spot := Vector3(tx[i], sim.ground.height(tx[i], tz[i]) + 0.1, tz[i])
			out.append({"type": "line", "from": sw.centre(i), "to": spot})
			out.append({"type": "disc", "x": tx[i], "z": tz[i], "r": float(z["radius"]), "k": 1.0 - timer[i] / float(z["windup"])})
	for j in zone_x.size():
		out.append({"type": "zone", "x": zone_x[j], "z": zone_z[j], "r": float(z["radius"]), "k": zone_left[j] / float(z["life"])})
