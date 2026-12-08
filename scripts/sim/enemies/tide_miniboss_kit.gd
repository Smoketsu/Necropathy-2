## TideMinibossKit: the behaviour of the Black Tide's three minibosses (Bosun Gorran, Old Hollow-Eye, the Ghost
## Bosun; GDD §15.0 "Black Tide kinds"). CovenantKit's charge and slam (from their rows) plus one telegraphed move of
## their own, the row's "barrage" key (documented in enemy_data.gd):
##   shape "ring": `count` ground discs, one on the spot the necromancer stands and the rest on a ring `spread` m
##                 around it (Gorran's keg toss; the Ghost Bosun's whistle, whose discs raise his ghost crew);
##   shape "lane": one strip from the miniboss's feet through the necromancer, `length` m by `width` m (Hollow-Eye's
##                 tentacle slamming down it).
## Each shows for `warn` s, then lands once: `damage` to a necromancer inside it whose feet are below `clear` m, and
## `spawn_count` enemies of kind `spawn` on each disc's centre ("" = none). With `stand` the miniboss stops while its
## barrage shows (a lane comes from its feet). Run out of a disc or step out of the lane: every mark lasts ~1 s or
## more. Damage scales like its contact damage (CovenantKit.scale()) and goes through Sim.damage_player() (_hurt).
## Deterministic: positions come from the necromancer's place, no RNG.
class_name TideMinibossKit
extends CovenantKit

## Slot mode: standing while its barrage shows (after CovenantKit's modes).
const BARRAGE: int = 5

## Seconds until each slot may throw its barrage again.
var cd_barrage: PackedFloat32Array = PackedFloat32Array()
## Ground-plane x of each pending strike (a disc's centre or a lane's start), m.
var sx: PackedFloat32Array = PackedFloat32Array()
## Ground-plane z of each pending strike, m.
var sz: PackedFloat32Array = PackedFloat32Array()
## Lane direction of each pending strike, x (unit with sdz; unused for a disc).
var sdx: PackedFloat32Array = PackedFloat32Array()
## Lane direction of each pending strike, z.
var sdz: PackedFloat32Array = PackedFloat32Array()
## Seconds left before each pending strike lands.
var st: PackedFloat32Array = PackedFloat32Array()
## Damage of each pending strike, HP (scaled when thrown).
var sdmg: PackedFloat32Array = PackedFloat32Array()
## Barrages thrown by this kind this run, count.
var barrages: int = 0
## Enemies raised by its barrage this run, count.
var raised: int = 0


func _init() -> void:
	super()
	cd_barrage.resize(C.ALIVE_CAP)


func on_spawn(sim: Sim, i: int) -> void:
	super(sim, i)
	cd_barrage[i] = float(row()["barrage"]["interval"]) * 0.5


## True if the necromancer's feet `feet` (over ground height `ground_y`) are in the disc of radius r at (x, z),
## below `clear` m.
static func in_disc(feet: Vector3, ground_y: float, x: float, z: float, r: float, clear: float) -> bool:
	return Vector2(feet.x - x, feet.z - z).length() <= r + HD.BODY_RADIUS and feet.y - ground_y < clear


## True if the feet `feet` (over ground height `ground_y`) are in the lane from (x, z) along unit (dx, dz),
## `length` m long and `width` m wide, below `clear` m.
static func in_lane(feet: Vector3, ground_y: float, x: float, z: float, dx: float, dz: float, length: float, width: float, clear: float) -> bool:
	var rx: float = feet.x - x
	var rz: float = feet.z - z
	var along: float = rx * dx + rz * dz
	var side: float = absf(rx * dz - rz * dx)
	return along >= 0.0 and along <= length and side <= width * 0.5 + HD.BODY_RADIUS and feet.y - ground_y < clear


func step(sim: Sim, dt: float) -> void:
	super(sim, dt)
	var b: Dictionary = row()["barrage"]
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	for i in C.ALIVE_CAP:
		if sw.alive[i] == 0 or sw.kind[i] != kind:
			continue
		cd_barrage[i] -= dt
		if mode[i] == BARRAGE:
			timer[i] -= dt
			if timer[i] <= 0.0:
				_walk(sim, i)
		elif mode[i] == WALK and cd_barrage[i] <= 0.0 and Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length() <= float(b["range"]):
			_throw(sim, i, b)
	_strikes(sim, dt, b)


## Slot i throws its barrage at the necromancer's present spot.
func _throw(sim: Sim, i: int, b: Dictionary) -> void:
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	var dmg: float = float(b["damage"]) * scale(sim, i)
	var warn: float = float(b["warn"])
	if String(b["shape"]) == "lane":
		var d := Vector2(p.x - sw.xs[i], p.z - sw.zs[i])
		if d.length_squared() < 0.0001:
			return
		d = d.normalized()
		_add(sw.xs[i], sw.zs[i], d.x, d.y, warn, dmg)
	else:
		var n: int = int(b["count"])
		_add(p.x, p.z, 0.0, 0.0, warn, dmg)
		for j in n - 1:
			var a: float = TAU * float(j) / float(n - 1)
			var q: Vector2 = sim.ground.clamp_inside(Vector2(p.x + cos(a) * float(b["spread"]), p.z + sin(a) * float(b["spread"])), WorldData.EDGE_MARGIN)
			_add(q.x, q.y, 0.0, 0.0, warn, dmg)
	barrages += 1
	cd_barrage[i] = float(b["interval"]) * cd_mult
	if b.get("stand", false):
		mode[i] = BARRAGE
		timer[i] = warn
		sw.speed[i] = 0.0


## Appends one pending strike.
func _add(x: float, z: float, dx: float, dz: float, t: float, dmg: float) -> void:
	sx.append(x)
	sz.append(z)
	sdx.append(dx)
	sdz.append(dz)
	st.append(t)
	sdmg.append(dmg)


## Counts every pending strike down; one that lands hurts the necromancer inside it and raises its crew.
func _strikes(sim: Sim, dt: float, b: Dictionary) -> void:
	var lane: bool = String(b["shape"]) == "lane"
	var p: Vector3 = sim.motor.pos
	var gy: float = sim.ground.height(p.x, p.z)
	var j: int = 0
	while j < st.size():
		st[j] -= dt
		if st[j] > 0.0:
			j += 1
			continue
		var hit: bool = in_lane(p, gy, sx[j], sz[j], sdx[j], sdz[j], float(b["length"]), float(b["width"]), float(b["clear"])) if lane \
				else in_disc(p, gy, sx[j], sz[j], float(b["radius"]), float(b["clear"]))
		if hit and sdmg[j] > 0.0:
			_hurt(sim, sdmg[j])
		if sim.fx != null:
			sim.fx.add(FxEvents.Kind.BLAST, Vector3(sx[j], sim.ground.height(sx[j], sz[j]) + 0.3, sz[j]), float(b.get("radius", b.get("width", 1.0))), "tide_barrage")
		if String(b.get("spawn", "")) != "" and not lane:
			var k: int = sim.spawner.kind_index(String(b["spawn"]))
			for n in int(b["spawn_count"]):
				if sim.spawner.spawn_at(sim, k, Vector2(sx[j] + 0.6 * float(n), sz[j])) >= 0:
					raised += 1
		sx.remove_at(j)
		sz.remove_at(j)
		sdx.remove_at(j)
		sdz.remove_at(j)
		st.remove_at(j)
		sdmg.remove_at(j)


## CovenantKit's telegraphs plus each pending strike filling.
func marks(sim: Sim, out: Array) -> void:
	super(sim, out)
	var b: Dictionary = row()["barrage"]
	var warn: float = float(b["warn"])
	for j in st.size():
		var k: float = clampf(1.0 - st[j] / warn, 0.0, 1.0)
		if String(b["shape"]) == "lane":
			out.append({"type": "lane", "x": sx[j], "z": sz[j], "dx": sdx[j], "dz": sdz[j], "length": float(b["length"]), "width": float(b["width"]), "k": k})
		else:
			out.append({"type": "disc", "x": sx[j], "z": sz[j], "r": float(b["radius"]), "k": k})


## Its part of the autotest's tide_kinds line.
func counts() -> String:
	return "barrages=%d raised=%d" % [barrages, raised]
