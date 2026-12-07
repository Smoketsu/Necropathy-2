## BoneMinesSpell: the trail (GDD §5 "Spells: 17 shapes kept", Bone Mines; §15.0 "The last six spells"). The
## necromancer drops a bone mine at his feet every `spacing` m he travels on the ground plane (so speed lays more:
## the momentum game's own weapon), never sooner than `interval` s after the last (÷ Attack Speed). A mine arms
## after SpellData.MINE_ARM_TIME s; the first enemy body to touch an armed mine (touches(), self-checked) sets it
## off: every enemy whose body centre is within `radius` m (× Area) takes `damage` once. At most `mines` are down
## (never past MINE_CAP; a new one replaces the oldest) and each lasts `mine_time` s (× Duration). Standing still
## lays nothing. Evolved (Killing Ground) the mines are linked: a burst sets off every armed mine within `link` m
## MINE_LINK_DELAY s later, so the chain ripples down the trail (each mine bursts once: bounded by the cap).
class_name BoneMinesSpell
extends Spell

const SP := preload("res://scripts/data/spell_data.gd")

## Mines dropped, mines burst and enemies struck this run (the autotest's spells line).
var dropped: int = 0
## See dropped.
var burst_n: int = 0
## See dropped.
var struck: int = 0
## Bursts set off by a linked neighbour this run (Killing Ground).
var linked: int = 0
## Distance travelled on the ground plane since the last mine, m.
var trail: float = 0.0
## Where the necromancer stood last tick (feet), m; NAN x = not yet seen.
var last: Vector3 = Vector3(NAN, 0.0, 0.0)
## Mines: feet position, m.
var at: PackedVector3Array = PackedVector3Array()
## Each mine's age, s.
var age: PackedFloat32Array = PackedFloat32Array()
## Each mine's seconds until a linked burst sets it off (< 0 = none pending).
var fuse: PackedFloat32Array = PackedFloat32Array()
## Scratch list of enemy slots.
var hits: PackedInt32Array = PackedInt32Array()


func step(sim: Sim, dt: float) -> void:
	var p: Vector3 = sim.motor.pos
	if is_nan(last.x):
		last = p
	trail = minf(trail + Vector2(p.x - last.x, p.z - last.z).length(), 2.0 * float(stats["spacing"]))  # a portal jump lays no row of mines
	last = p
	cooldown -= dt
	if trail >= float(stats["spacing"]) and cooldown <= 0.0:
		trail -= float(stats["spacing"])
		cooldown = attack_interval(sim)
		_drop(sim, p)
	_tick_mines(sim, dt)


## Drops a mine at the ground under feet point p (the oldest goes past the cap).
func _drop(sim: Sim, p: Vector3) -> void:
	while at.size() >= mini(int(stats["mines"]), SP.MINE_CAP):
		_remove(0)
	at.append(Vector3(p.x, sim.ground.height(p.x, p.z), p.z))
	age.append(0.0)
	fuse.append(-1.0)
	dropped += 1
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.CAST, at[at.size() - 1] + Vector3(0.0, 0.3, 0.0), 0.0, id)


## Forgets mine n.
func _remove(n: int) -> void:
	at.remove_at(n)
	age.remove_at(n)
	fuse.remove_at(n)


## Ages the mines; expired ones go, linked ones count down, armed ones touched by an enemy burst.
func _tick_mines(sim: Sim, dt: float) -> void:
	var sw: EnemySwarm = sim.swarm
	var life: float = float(stats["mine_time"]) * sim.stats.value(S.Stat.DURATION)
	var n: int = 0
	while n < at.size():
		age[n] += dt
		var go: bool = false
		var chained: bool = fuse[n] >= 0.0
		if chained:
			fuse[n] -= dt
			go = fuse[n] <= 0.0
		elif age[n] >= SP.MINE_ARM_TIME:
			var c: Vector3 = at[n]
			sw.grid.query(c.x, c.z, SP.MINE_TRIGGER + sw.max_radius, hits)
			for i: int in hits:
				if sw.alive[i] == 1 and touches(c, sw.centre(i), sw.radius[i]):
					go = true
					break
		if go:
			var c2: Vector3 = at[n]
			if chained:
				linked += 1
			_remove(n)
			_burst(sim, c2)
			continue
		if age[n] >= life:
			_remove(n)
			continue
		n += 1


## A mine bursts at feet point c: every enemy inside takes the damage; linked (Killing Ground) armed mines within
## `link` m are set to follow.
func _burst(sim: Sim, c: Vector3) -> void:
	var r: float = float(stats["radius"]) * sim.stats.value(S.Stat.AREA)
	burst_n += 1
	if sim.fx != null:
		sim.fx.add(FxEvents.Kind.BLAST, c + Vector3(0.0, 0.4, 0.0), r, id)
	var sw: EnemySwarm = sim.swarm
	sw.grid.query(c.x, c.z, r + sw.max_radius, hits)
	var dmg: float = hit_damage(sim)
	for i: int in hits.duplicate():  # damage_enemy() may reuse the grid's scratch list
		if sw.alive[i] == 1 and MeteorCallSpell.in_strike(c, r, sw.centre(i)):
			sim.damage_enemy(i, dmg, id, c)  # origin: the mine
			struck += 1
	var link: float = float(stats.get("link", 0.0))
	if link <= 0.0:
		return
	for m in at.size():
		if fuse[m] < 0.0 and age[m] >= SP.MINE_ARM_TIME and Vector2(at[m].x - c.x, at[m].z - c.z).length() <= link:
			fuse[m] = SP.MINE_LINK_DELAY


## True if an enemy body (centre p, radius br) touches a mine at feet point c: within MINE_TRIGGER + br
## horizontally, and not above SpellData.REACH_Y over the ground there (a body leaping high passes over).
static func touches(c: Vector3, p: Vector3, br: float) -> bool:
	if p.y - c.y > SP.REACH_Y + MovementData.BODY_CENTRE:
		return false
	var r: float = SP.MINE_TRIGGER + br
	return Vector2(p.x - c.x, p.z - c.z).length_squared() <= r * r


func props(_sim: Sim, out: PackedVector3Array) -> void:
	for c: Vector3 in at:
		out.append(c)


func marks(sim: Sim, out: Array) -> void:
	var beat: float = 0.5 + 0.5 * sin(float(sim.ticks) * MovementData.TICK * 8.0)
	var link: float = float(stats.get("link", 0.0))
	for n in at.size():
		var armed: bool = age[n] >= SP.MINE_ARM_TIME
		out.append({"type": "ring", "at": at[n], "r": SP.MINE_TRIGGER + 0.4, "w": 0.25, "k": (0.35 + 0.45 * beat) if armed else 0.15})
		if armed:
			out.append({"type": "glow", "at": at[n] + Vector3(0.0, 0.35, 0.0), "r": 0.35, "k": 0.4 + 0.4 * beat})
		if link > 0.0 and n > 0 and armed and age[n - 1] >= SP.MINE_ARM_TIME and Vector2(at[n].x - at[n - 1].x, at[n].z - at[n - 1].z).length() <= link:
			out.append({"type": "tether", "at": at[n - 1] + Vector3(0.0, 0.25, 0.0), "to": at[n] + Vector3(0.0, 0.25, 0.0), "w": 0.12, "seed": float(n), "k": 0.5})


## The autotest's entry.
func report() -> String:
	return "dropped=%d burst=%d struck=%d linked=%d" % [dropped, burst_n, struck, linked]
