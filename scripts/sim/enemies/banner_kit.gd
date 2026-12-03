## BannerKit: the EnemyBehavior of the Banner Bearer (GDD §7, §15.0 "Radiant Inquisitor and
## Banner Bearer"), driven by its EnemyData row's "aura" key: a support kind whose banner
## drives every other enemy within `radius` m of it on, so they close on the necromancer
## `haste` × faster (an extra step toward him each tick, BannerKit.haste_step(), self-checked)
## until the bearer dies. An enemy inside two banners is hurried once; other bearers and
## bosses are never hurried; an enemy standing still (aiming, winding up) stays still. The
## bearer itself walks at the necromancer like everything else and does nothing else. Every
## `pulse` s it records a ring for the view's effects; its aura is drawn on the ground
## (marks()). Movement only through the swarm's arrays; it hurts nothing itself.
class_name BannerKit
extends EnemyBehavior

const C := preload("res://scripts/data/combat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## 1 for each swarm slot already hurried this tick (cleared every tick a bearer lives).
var hurried: PackedByteArray = PackedByteArray()
## Seconds until each bearer's next ring pulse (index = swarm slot).
var pulse_left: PackedFloat32Array = PackedFloat32Array()
## Enemy-ticks hurried this run (sum over ticks of the enemies hurried), for the autotest.
var hurried_ticks: int = 0
## Most enemies hurried in one tick this run.
var hurried_peak: int = 0
## Scratch list of enemy slots near a bearer.
var near: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	hurried.resize(C.ALIVE_CAP)
	pulse_left.resize(C.ALIVE_CAP)


## This kind's "aura" numbers.
func aura() -> Dictionary:
	return E.KINDS[kind]["aura"]


func on_spawn(_sim: Sim, i: int) -> void:
	pulse_left[i] = 0.0


func step(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var a: Dictionary = aura()
	var r: float = float(a["radius"])
	var haste: float = float(a["haste"])
	var p: Vector3 = sim.motor.pos
	var cleared: bool = false
	var n: int = 0
	for b in C.ALIVE_CAP:
		if sw.alive[b] == 0 or sw.kind[b] != kind:
			continue
		if not cleared:
			hurried.fill(0)
			cleared = true
		pulse_left[b] -= dt
		if pulse_left[b] <= 0.0:
			pulse_left[b] = float(a["pulse"])
			if sim.fx != null:
				sim.fx.add(FxEvents.Kind.BLAST, sw.centre(b), r, "banner_bearer")
		sw.grid.query(sw.xs[b], sw.zs[b], r, near)
		for i: int in near:
			if hurried[i] == 1 or sw.alive[i] == 0 or sw.kind[i] == kind or E.KINDS[sw.kind[i]].get("boss", false):
				continue
			if Vector2(sw.xs[i] - sw.xs[b], sw.zs[i] - sw.zs[b]).length_squared() > r * r:
				continue
			hurried[i] = 1
			n += 1
			var stop: float = (C.CONTACT_RANGE + sw.radius[i] - C.ENEMY_RADIUS) * 0.7
			var q: Vector2 = haste_step(Vector2(sw.xs[i], sw.zs[i]), Vector2(p.x, p.z), sw.speed[i] * haste * dt, stop)
			sw.travel[i] += Vector2(q.x - sw.xs[i], q.y - sw.zs[i]).length()
			sw.xs[i] = q.x
			sw.zs[i] = q.y
			sw.ys[i] = sim.ground.height(q.x, q.y)
	hurried_ticks += n
	hurried_peak = maxi(hurried_peak, n)


## Where an enemy at `from` ends after an extra step of `step_len` m toward `to`, never
## closer than `stop` m (the swarm's own stopping distance).
static func haste_step(from: Vector2, to: Vector2, step_len: float, stop: float) -> Vector2:
	var d: Vector2 = to - from
	var len: float = d.length()
	if len <= stop or step_len <= 0.0:
		return from
	return from + d / len * minf(step_len, len - stop)


## Each living bearer's aura on the ground, for the view.
func marks(sim: Sim, out: Array) -> void:
	var sw: EnemySwarm = sim.swarm
	var r: float = float(aura()["radius"])
	for b in C.ALIVE_CAP:
		if sw.alive[b] == 1 and sw.kind[b] == kind:
			out.append({"type": "aura", "x": sw.xs[b], "z": sw.zs[b], "r": r})
