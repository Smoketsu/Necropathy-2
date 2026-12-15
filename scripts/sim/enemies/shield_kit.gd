## ShieldKit: the EnemyBehavior of the Shieldbearer (GDD §7 heavy), driven by its EnemyData row's "shield" key.
## It walks at the necromancer like everything else (slowly), with a tower shield held toward him: each slot keeps a
## facing (plain unit x, z per slot) that turns toward the necromancer at `turn` rad/s, so a player moving fast round
## it gets behind the shield before it comes round. A hit whose origin lies inside the shield's front (`arc` either
## side of the facing) lets only `block` of its damage through: hit_from_mult(), the one directional multiplier,
## read once per hit by Sim.damage_enemy() when the caller passes the hit's origin. Hits with no origin (blasts,
## clouds, auras, damage over time) and hits from beside or behind count in full, so flanking, area and overhead
## hits are the answer. An origin inside its body counts as unblocked too (no direction to block). marks() draws
## a short crimson arc on the ground in front of each one so the shield's side reads at speed.
class_name ShieldKit
extends EnemyBehavior

const C := preload("res://scripts/data/combat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## Facing of each slot's shield on the ground plane, x (unit with face_z; index = swarm slot).
var face_x: PackedFloat32Array = PackedFloat32Array()
## See face_x.
var face_z: PackedFloat32Array = PackedFloat32Array()
## Hits this kind's shields blocked this run (the autotest).
var blocked: int = 0
## Hits with an origin that came from beside or behind this run (the autotest; hits with no origin are not counted).
var flanked: int = 0


func _init() -> void:
	face_x.resize(C.ALIVE_CAP)
	face_z.resize(C.ALIVE_CAP)


## This kind's "shield" numbers.
func shield() -> Dictionary:
	return E.KINDS[kind]["shield"]


func on_spawn(sim: Sim, i: int) -> void:
	var d := Vector2(sim.motor.pos.x - sim.swarm.xs[i], sim.motor.pos.z - sim.swarm.zs[i])
	var f: Vector2 = d.normalized() if d.length() > 0.01 else Vector2(1.0, 0.0)
	face_x[i] = f.x
	face_z[i] = f.y


func step(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var turn: float = float(shield()["turn"]) * dt
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 0 or sw.kind[i] != kind:
			continue
		var f := turn_toward(Vector2(face_x[i], face_z[i]), Vector2(sim.motor.pos.x - sw.xs[i], sim.motor.pos.z - sw.zs[i]), turn)
		face_x[i] = f.x
		face_z[i] = f.y


## Unit facing `f` turned toward direction `to` by at most `step` rad (unchanged when `to` is zero).
static func turn_toward(f: Vector2, to: Vector2, step: float) -> Vector2:
	if to.length_squared() < 0.0001:
		return f
	var a: float = f.angle_to(to)
	return f.rotated(clampf(a, -step, step)).normalized()


## True if a hit from ground point `origin` meets the front of a shield at `at` facing unit `f` with half-angle
## `arc` (an origin within `body` of its centre has no direction: false).
static func in_front(at: Vector2, f: Vector2, arc: float, origin: Vector2, body: float) -> bool:
	var d: Vector2 = origin - at
	if d.length() <= body:
		return false
	return absf(f.angle_to(d)) <= arc


func hit_from_mult(sim: Sim, i: int, origin: Vector3) -> float:
	var sh: Dictionary = shield()
	if in_front(Vector2(sim.swarm.xs[i], sim.swarm.zs[i]), Vector2(face_x[i], face_z[i]), float(sh["arc"]), Vector2(origin.x, origin.z), sim.swarm.radius[i]):
		blocked += 1
		return float(sh["block"])
	flanked += 1
	return 1.0


func marks(sim: Sim, out: Array) -> void:
	var sw: EnemySwarm = sim.swarm
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 1 and sw.kind[i] == kind:
			out.append({"type": "shield", "y": sw.ys[i], "x": sw.xs[i], "z": sw.zs[i], "dx": face_x[i], "dz": face_z[i], "r": sw.radius[i] + 0.5,
					"arc": float(shield()["arc"])})
