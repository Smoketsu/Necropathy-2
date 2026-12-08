## BossKit: what every stage boss shares (GDD §7, §8), the common interface the Sim, the bot, the
## HUD and the autotest read: Sir Alaric, Marshal Vael and Grand Inquisitor Seraphine each extend it.
##   Arrival   the first tick Sim.boss_requested is true on a stage whose row names this kind as its
##             "boss", it spawns `arrive_distance` m from the necromancer with fixed HP (its row's "hp"
##             × the stage's hp_mult, no run-time growth), then on_arrive();
##   The duel  while the stage's boss lives the spawn timeline is held (Spawner.held; only the stage's
##             own boss kit sets it), and its melee hurts the necromancer standing within its reach;
##   Strikes   telegraphed ground hits any boss can queue (add_strike()): a mark shows for `warn` s,
##             then it lands (on_strike()), hitting the necromancer once (damage) or burning him while
##             he stands in it (dps) for `burn` s. Shapes: "lane" (a strip from an origin; a burning
##             lane can turn round its origin: a beam), "disc", "judge" (a disc that burns all but its
##             safe discs) and "wall" (everything outside a radius burns; it can close in). Feet at
##             least `clear` m above the ground pass over (INF: a hop does not help). The hit tests are
##             the static covers() family, self-checked; hits go through Sim.damage_player() (_hurt);
##   Death     on_death() logs it, clears its strikes and calls Sim.clear_depth() (the portal opens).
## A boss adds its moves in fight() (called each tick while it lives, after its melee) and its
## summary in counts() (the autotest's `boss:` line). bar() feeds the HUD's boss bar; marks() draws
## the strikes (plus CovenantKit's own lanes, discs and rings). BossBot reads boss_slot(), the
## CovenantKit charge state and `strikes` to keep the bot out of them.
class_name BossKit
extends CovenantKit

## Swarm slot the boss holds (-1 = not spawned yet).
var slot: int = -1
## EnemySwarm.gen of its slot when it spawned (a changed gen = it is gone).
var slot_gen: int = 0
## Run time it arrived, s (-1 = not yet).
var spawned_at: float = -1.0
## Run time it died, s (-1 = alive or never spawned).
var killed_at: float = -1.0
## Necromancer's damage taken when it arrived, HP (the fight's total is measured from here).
var taken_at_spawn: float = 0.0
## Distance from the necromancer at which it arrives, m (set by the subclass from BossData).
var arrive_distance: float = 20.0
## Its melee damage while the necromancer stands within its reach, HP/s (set by the subclass; 0 = none).
var melee_dps: float = 0.0
## Its melee reach beyond its body radius, m (set by the subclass).
var melee_reach: float = 0.0
## The queued and burning strikes, oldest first. Each is a Dictionary: shape ("lane", "disc", "judge",
## "wall"), tag (String, the move it belongs to), x / z (origin or centre, m), dx / dz (lane direction,
## unit), length (m), width (lane width, m), r (disc / judge / wall radius, m), warn (s left before it
## lands), warn0 (its whole warning, s), burn (s left burning after it lands; 0 = one tick), spin (lane
## turn while burning, rad/s), grow (radius change while burning, m/s), r_min (smallest radius, m),
## damage (HP once), dps (HP/s while covered), clear (m), hit (bool, its damage landed), safe
## (PackedVector2Array, judge's safe centres), sr (safe radius, m), landed (bool).
var strikes: Array[Dictionary] = []
## Damage the strikes dealt to the necromancer by strike tag, HP (read by key only, never iterated).
var dealt_by: Dictionary = {}


## The boss's slot while it lives, else -1.
func boss_slot(sim: Sim) -> int:
	if slot < 0 or sim.swarm.alive[slot] == 0 or sim.swarm.gen[slot] != slot_gen:
		return -1
	return slot


## True if this kind is the current stage's boss.
func is_stage_boss(sim: Sim) -> bool:
	return String(row()["id"]) == String(sim.stage["boss"])


func step(sim: Sim, dt: float) -> void:
	if sim.boss_requested and spawned_at < 0.0 and is_stage_boss(sim):
		_arrive(sim)
	super.step(sim, dt)
	var i: int = boss_slot(sim)
	if is_stage_boss(sim):
		sim.spawner.held = i >= 0  # the duel: the timeline waits while it lives
	if i < 0:
		return
	_strikes(sim, dt)
	var sw: EnemySwarm = sim.swarm
	var p: Vector3 = sim.motor.pos
	if melee_dps > 0.0 and Vector2(p.x - sw.xs[i], p.z - sw.zs[i]).length() <= sw.radius[i] + melee_reach \
			and absf(p.y - sw.ys[i]) <= C.CONTACT_HEIGHT:
		_hurt(sim, melee_dps * dt)
	fight(sim, i, dt)


## The boss's own moves, once a tick while it lives (override).
func fight(_sim: Sim, _i: int, _dt: float) -> void:
	pass


## Called once when it arrives in slot i (override: first cooldowns).
func on_arrive(_sim: Sim, _i: int) -> void:
	pass


## A strike just landed (override: the moves that do something when their mark runs out).
func on_strike(_sim: Sim, _s: Dictionary) -> void:
	pass


## The per-move part of the autotest's `boss:` line (override).
func counts() -> String:
	return ""


## Puts it on the map (retried next tick if the pool is full).
func _arrive(sim: Sim) -> void:
	var a: float = sim.rng.randf() * TAU
	var q: Vector2 = sim.ground.clamp_floor(Vector2(sim.motor.pos.x + cos(a) * arrive_distance,
			sim.motor.pos.z + sin(a) * arrive_distance), WorldData.SPAWN_FLOOR_MARGIN)
	var i: int = sim.spawner.spawn_at(sim, kind, q)
	if i < 0:
		return
	var hp: float = float(row()["hp"]) * float(sim.stage["hp_mult"])
	sim.swarm.hp[i] = hp  # fixed: no run-time growth
	sim.swarm.hp_max[i] = hp
	slot = i
	slot_gen = sim.swarm.gen[i]
	spawned_at = sim.t
	sim.stage_log[-1]["boss_at"] = sim.stage_t()
	taken_at_spawn = sim.damage_taken
	on_arrive(sim, i)


func on_death(sim: Sim, _i: int) -> void:
	killed_at = sim.t
	if sim.damage_taken <= taken_at_spawn:
		sim.flawless_bosses += 1  # quests: not hit once since it arrived
	sim.stage_log[-1]["killed_at"] = sim.stage_t()
	strikes.clear()
	sim.clear_depth()


func bar(sim: Sim) -> Dictionary:
	var i: int = boss_slot(sim)
	if i < 0:
		return {}
	return {"name": row()["name"], "hp": sim.swarm.hp[i], "max": sim.swarm.hp_max[i], "boss": true}


## Queues a strike (see `strikes` for its keys; missing keys take harmless defaults) and returns it.
func add_strike(s: Dictionary) -> Dictionary:
	var d: Dictionary = {"shape": "disc", "tag": "", "x": 0.0, "z": 0.0, "dx": 1.0, "dz": 0.0, "length": 0.0, "width": 0.0,
			"r": 0.0, "warn": 0.0, "burn": 0.0, "spin": 0.0, "grow": 0.0, "r_min": 0.0, "damage": 0.0, "dps": 0.0,
			"clear": INF, "hit": false, "safe": PackedVector2Array(), "sr": 0.0, "landed": false}
	d.merge(s, true)
	d["warn0"] = maxf(float(d["warn"]), 0.0001)
	strikes.append(d)
	return d


## Counts every strike down; one that runs out lands (on_strike()), then hits or burns while it burns.
func _strikes(sim: Sim, dt: float) -> void:
	var p: Vector3 = sim.motor.pos
	var gy: float = sim.ground.height(p.x, p.z)
	var j: int = 0
	while j < strikes.size():
		var s: Dictionary = strikes[j]
		if not s["landed"]:
			s["warn"] = float(s["warn"]) - dt
			if float(s["warn"]) > 0.0:
				j += 1
				continue
			s["landed"] = true
			on_strike(sim, s)
			_flash(sim, s)
		else:
			s["burn"] = float(s["burn"]) - dt
			if float(s["spin"]) != 0.0:
				var d := Vector2(s["dx"], s["dz"]).rotated(float(s["spin"]) * dt)
				s["dx"] = d.x
				s["dz"] = d.y
			if float(s["grow"]) != 0.0:
				s["r"] = maxf(float(s["r_min"]), float(s["r"]) + float(s["grow"]) * dt)
		if covers(s, p, gy):
			if float(s["damage"]) > 0.0 and not s["hit"]:
				s["hit"] = true
				_tally(sim, s, float(s["damage"]))
			if float(s["dps"]) > 0.0:
				_tally(sim, s, float(s["dps"]) * dt)
		if float(s["burn"]) <= 0.0:
			strikes.remove_at(j)
		else:
			j += 1


## Hurts the necromancer for strike s (through _hurt) and tallies it by the strike's tag.
func _tally(sim: Sim, s: Dictionary, amount: float) -> void:
	var before: float = dealt
	_hurt(sim, amount)
	if dealt > before:
		dealt_by[s["tag"]] = float(dealt_by.get(s["tag"], 0.0)) + amount


## The strikes' damage by tag for the autotest, in a fixed order ("tag=HP ...", "" if none).
func strike_damage(tags: PackedStringArray) -> String:
	var out := PackedStringArray()
	for t: String in tags:
		out.append("%s=%.0f" % [t, float(dealt_by.get(t, 0.0))])
	return " ".join(out)


## The view's flash where a strike lands (FxEvents BLAST, coloured and voiced by its tag).
func _flash(sim: Sim, s: Dictionary) -> void:
	if sim.fx == null:
		return
	var x: float = s["x"]
	var z: float = s["z"]
	match String(s["shape"]):
		"lane":
			for k in 3:  # three bursts along the strip
				var u: float = float(s["length"]) * (float(k) + 0.5) / 3.0
				var q := Vector2(x + float(s["dx"]) * u, z + float(s["dz"]) * u)
				sim.fx.add(FxEvents.Kind.BLAST, Vector3(q.x, sim.ground.height(q.x, q.y) + 0.3, q.y), float(s["width"]), s["tag"])
		"wall":
			pass  # the closing ring is drawn as a mark
		_:
			sim.fx.add(FxEvents.Kind.BLAST, Vector3(x, sim.ground.height(x, z) + 0.3, z), float(s["r"]), s["tag"])


## Spawns [kind id, count] groups evenly round ground point c at `radius` m (a boss's adds); returns the slots
## with their gens interleaved (slot, gen, slot, gen ...) so a kit can tell later whether they still stand.
func spawn_adds(sim: Sim, groups: Array, c: Vector2, radius: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var total: int = 0
	for g: Array in groups:
		total += int(g[1])
	var a0: float = sim.rng.randf() * TAU
	var n: int = 0
	for g: Array in groups:
		var k: int = sim.spawner.kind_index(g[0])
		for _c in int(g[1]):
			var a: float = a0 + TAU * float(n) / float(maxi(1, total))
			n += 1
			if k < 0:
				continue
			var j: int = sim.spawner.spawn_at(sim, k, sim.ground.clamp_inside(c + Vector2(cos(a), sin(a)) * radius, WorldData.EDGE_MARGIN))
			if j >= 0:
				out.append(j)
				out.append(sim.swarm.gen[j])
	return out


## True if feet at p (ground height gy under them) are in strike s's area (see the static tests).
static func covers(s: Dictionary, p: Vector3, gy: float) -> bool:
	var clear: float = s["clear"]
	match String(s["shape"]):
		"lane":
			return in_lane(p, gy, s["x"], s["z"], s["dx"], s["dz"], s["length"], s["width"], clear)
		"disc":
			return in_disc(p, gy, s["x"], s["z"], s["r"], clear)
		"judge":
			return judged(p, gy, s["x"], s["z"], s["r"], s["safe"], s["sr"], clear)
		"wall":
			return outside_wall(p, gy, s["x"], s["z"], s["r"], clear)
	return false


## True if feet at p (ground gy under them, below `clear` above it) touch the strip of `length` and
## `width` m from (x, z) along unit (dx, dz) (the body's radius counts).
static func in_lane(p: Vector3, gy: float, x: float, z: float, dx: float, dz: float, length: float, width: float, clear: float) -> bool:
	if p.y - gy >= clear:
		return false
	var o := Vector2(p.x - x, p.z - z)
	var along: float = o.dot(Vector2(dx, dz))
	var side: float = absf(o.cross(Vector2(dx, dz)))
	return along >= -HD.BODY_RADIUS and along <= length + HD.BODY_RADIUS and side <= width * 0.5 + HD.BODY_RADIUS


## True if feet at p (ground gy, below `clear` above it) touch the disc of radius r round (x, z).
static func in_disc(p: Vector3, gy: float, x: float, z: float, r: float, clear: float) -> bool:
	if p.y - gy >= clear:
		return false
	var rr: float = r + HD.BODY_RADIUS
	return Vector2(p.x - x, p.z - z).length_squared() <= rr * rr


## True if feet at p (ground gy, below `clear` above it) are inside the judged disc of radius r round
## (x, z) and not within sr of any safe centre (the feet's centre decides both).
static func judged(p: Vector3, gy: float, x: float, z: float, r: float, safe: PackedVector2Array, sr: float, clear: float) -> bool:
	if p.y - gy >= clear:
		return false
	var q := Vector2(p.x, p.z)
	if q.distance_squared_to(Vector2(x, z)) > r * r:
		return false
	for c: Vector2 in safe:
		if q.distance_squared_to(c) <= sr * sr:
			return false
	return true


## True if feet at p (ground gy, below `clear` above it) are farther than r from (x, z).
static func outside_wall(p: Vector3, gy: float, x: float, z: float, r: float, clear: float) -> bool:
	if p.y - gy >= clear:
		return false
	return Vector2(p.x - x, p.z - z).length_squared() > r * r


## The strikes' telegraphs, then CovenantKit's own (view only).
func marks(sim: Sim, out: Array) -> void:
	for s: Dictionary in strikes:
		var k: float = 1.0 - float(s["warn"]) / float(s["warn0"])
		match String(s["shape"]):
			"lane":
				if not s["landed"]:
					out.append({"type": "lane", "x": s["x"], "z": s["z"], "dx": s["dx"], "dz": s["dz"], "length": s["length"], "width": s["width"], "k": k})
					if float(s["spin"]) != 0.0:  # where it turns once it burns: a faint outline ahead of it
						var d := Vector2(s["dx"], s["dz"]).rotated(signf(float(s["spin"])) * HD.BEAM_PREVIEW_TURN)
						out.append({"type": "lane", "x": s["x"], "z": s["z"], "dx": d.x, "dz": d.y, "length": s["length"], "width": s["width"], "k": 0.0})
				elif float(s["burn"]) > 0.0:
					out.append({"type": "beam", "x": s["x"], "z": s["z"], "dx": s["dx"], "dz": s["dz"], "length": s["length"], "width": s["width"]})
			"disc":
				if not s["landed"]:
					out.append({"type": "disc", "x": s["x"], "z": s["z"], "r": s["r"], "k": k})
			"judge":
				if not s["landed"]:
					out.append({"type": "judge", "x": s["x"], "z": s["z"], "r": s["r"], "k": k, "safe": s["safe"], "sr": s["sr"]})
			"wall":
				out.append({"type": "wall", "x": s["x"], "z": s["z"], "r": s["r"]})
	super.marks(sim, out)
