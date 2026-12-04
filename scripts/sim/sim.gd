## Sim: one run of one depth on plain data, stepped at a fixed 60 Hz (GDD §2, §8, §13).
## It owns the ground, the necromancer's motor and health, the run stats (RunStats,
## the one stat path), what the run holds (Arsenal: weapons and tomes), the ghost
## host, the shots (both sides), the enemies and their spawner, the pickups, the map objects, the
## level-up cards, the depth clock and the Reckoning, plus the numbers the autotest
## prints. damage_enemy() is the one path for every hit on an enemy and every kill
## (drops and per-weapon tallies happen there); damage_player() is the one path for
## damage to the necromancer. The view and the bot only read it and hand it a
## PlayerInput, or pick a card with pick(). Deterministic per seed: one seeded
## RandomNumberGenerator, no clock, no instance IDs, no dictionary-order dependence.
class_name Sim
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const C := preload("res://scripts/data/combat_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")

## Run state.
enum State {
	PLAYING,  ## the simulation steps
	CARDS,    ## a card offer is on screen; step() does nothing until pick()
	DEAD,     ## the necromancer died; the run is over (defeat)
	CLEARED,  ## the depth's boss is dead (clear_depth()); the run is over (victory for M1)
}

## Current run state.
var state: State = State.PLAYING
## The world surface.
var ground: Ground = Ground.new()
## The necromancer's momentum simulation.
var motor: NecroMotor
## The run stats: every modifier goes in here, every reader reads here.
var stats: RunStats = RunStats.new()
## The weapons and tomes held, and the one weapon dispatch.
var arsenal: Arsenal = Arsenal.new()
## The ghosts of every summon class.
var host: GhostHost = GhostHost.new()
## Every projectile on the necromancer's side.
var shots: Shots = Shots.new()
## The enemies.
var swarm: EnemySwarm = EnemySwarm.new()
## Puts enemies on the map (the depth's timeline) and owns the kinds' behaviours.
var spawner: Spawner = Spawner.new()
## What happens at 0:00 (the Reckoning).
var reckoning: Reckoning = Reckoning.new()
## Every projectile on the enemies' side.
var hostile_shots: HostileShots = HostileShots.new()
## True once the Boss Gate has been opened: the boss system spawns the depth's boss when it sees it.
## Set only by the Boss Gate (or the autotest's --boss-at).
var boss_requested: bool = false
## Soul crystals and gold on the map.
var pickups: Pickups = Pickups.new()
## The clay jars of coins (PoiGen fills them; broken by running through).
var jars: CoinJars = CoinJars.new()
## Level-up and other card offers.
var level_ups: LevelUps = LevelUps.new()
## Points of interest on the map (MapGen fills it at the start of the run).
var objects: Array[MapObject] = []
## The relics held (GDD §6): stat relics live in `stats`, triggered ones step here.
var relics: Relics = Relics.new()
## The only random source in gameplay, seeded once.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Current depth, 1..DEPTHS_PER_RUN (M1 plays depth 1 only).
var depth: int = 1
## Seconds of play elapsed on this depth (stops while cards are shown or the run is over).
var t: float = 0.0
## Ticks stepped (only while playing).
var ticks: int = 0
## The necromancer's health, HP (0..max_hp).
var hp: float = 0.0
## The necromancer's maximum health right now, HP (the Max HP stat).
var max_hp: float = 0.0
## Current level (starts at 1).
var level: int = 1
## XP toward the next level.
var xp: float = 0.0
## Gold held.
var gold: int = 0
## Curse stacks taken this run (Curse Skulls), 0+: the one count Spawner and collect() read.
var curses: int = 0
## Fraction of a gold coin owed by the curse's reward step, 0..1 (paid once it reaches a whole coin).
var gold_carry: float = 0.0
## RunStats.version last pushed into max_hp and the motor (-1 = never).
var stats_seen: int = -1
## Seconds until the next stuck check.
var stuck_timer: float = C.STUCK_CHECK_INTERVAL
## Path length the necromancer moved since the last stuck check, m (a path, not a displacement:
## farming a crystal field in loops is moving).
var player_travel: float = 0.0
## What just happened in the fight, for the view's effects (null = nobody draws them: the autotest,
## the self-check). Write-only for the sim: it never reads it back.
var fx: FxEvents = null
## Debug menu (DebugCheats): the necromancer takes no damage (checked once, in damage_player()). Default off;
## the autotest never sets it.
var god: bool = false
## Debug menu (DebugCheats): the spawn timeline is stopped (checked once, in Spawner.step()). Default off.
var spawns_off: bool = false
## True once any debug cheat was used this run (the HUD shows a DEBUG tag; such a run earns no unlocks).
var cheated: bool = false
## Weapon, tome and relic ids this run never offers (Unlocks.offerable()), as keys; set by the view
## from the save before the first tick and never changed after. Empty (everything offered) in the
## autotest and the self-check.
var blocked: Dictionary = {}
## Scratch list for area damage (kept apart from the swarm's own scratch list).
var area_hits: PackedInt32Array = PackedInt32Array()

# --- Run tallies (the autotest and the results panel read these) ----------------------

## Enemies killed this run.
var kills: int = 0
## Damage dealt per source id (weapon id), HP (only HP actually removed counts).
var damage_by: Dictionary = {}
## Kills per source id (weapon id).
var kills_by: Dictionary = {}
## Soul crystals collected.
var crystals: int = 0
## XP collected (after XP Gain).
var xp_total: float = 0.0
## Gold collected from pickups.
var gold_picked: int = 0
## Run time of the first level-up, s (-1 = none yet).
var first_level_at: float = -1.0
## Fastest horizontal speed seen outside a Grave Step (the dash's fixed 40 m/s is not momentum), m/s.
var top_speed: float = 0.0
## Sum of horizontal speed over all ticks, m/s·ticks (average = speed_sum / ticks).
var speed_sum: float = 0.0
## Damage the necromancer took, HP.
var damage_taken: float = 0.0
## Most enemies alive at once.
var peak_alive: int = 0
## Most units found stuck at one stuck check.
var stuck_max: int = 0
## Ticks on which any position was NaN or infinite.
var nan_ticks: int = 0
## Fastest horizontal speed seen in the 3 s after a Grave Step slide began, m/s (the carry peak).
var carry_top: float = 0.0
## Horizontal speed 2 s after the latest Grave Step slide, m/s (how much the decay left; -1 = none yet).
var carry_2s: float = -1.0
## Seconds since the latest Grave Step slide began (counts up; large = none recent).
var carry_age: float = 1e9


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	MapGen.generate(self)  # shapes the ground and places the points of interest; before anything reads the ground
	PoiGen.generate(self, seed_value)  # the later points of interest, from their own seeded stream
	motor = NecroMotor.new(ground, Vector3(WorldData.START.x, 0.0, WorldData.START.y))
	for id: String in R.START_WEAPONS:
		arsenal.add_weapon(id)
	_apply_stats()
	hp = max_hp


## Seconds left on the depth clock (0 once the Reckoning has begun).
func clock() -> float:
	return maxf(0.0, R.DEPTH_TIME - t)


## XP needed to go from the current level to the next.
func xp_needed() -> float:
	var n: float = float(level - 1)
	return R.XP_FIRST + R.XP_STEP * n + R.XP_STEP_SQUARED * n * n


## Advances the whole simulation one fixed tick (does nothing unless PLAYING).
func step(inp: PlayerInput) -> void:
	if state != State.PLAYING:
		return
	var dt: float = MovementData.TICK
	ticks += 1
	t += dt
	if stats.version != stats_seen:
		_apply_stats()
	var carries_before: int = motor.carries
	var before: Vector3 = motor.pos
	motor.step(inp, dt)
	player_travel += before.distance_to(motor.pos)
	if motor.carries != carries_before:
		carry_age = 0.0
	spawner.step(self, dt)
	if not reckoning.active and t >= R.DEPTH_TIME:
		reckoning.start(self)
	reckoning.step(self, dt)
	swarm.step(motor.pos, dt, ground, rng)
	for b: EnemyBehavior in spawner.behaviours:
		if b != null:
			b.step(self, dt)
	hostile_shots.step(self, dt)
	arsenal.step(self, dt)
	shots.step(self, dt)
	jars.step(self)
	pickups.step(self, dt)
	_objects(inp, dt)
	relics.step(self, dt)
	_contact(dt)

	var s: float = motor.speed()
	if motor.step_left <= 0.0:
		top_speed = maxf(top_speed, s)
	speed_sum += s
	if carry_age < 3.0:
		carry_top = maxf(carry_top, s)
		if carry_age < 2.0 and carry_age + dt >= 2.0:
			carry_2s = s
	carry_age += dt
	peak_alive = maxi(peak_alive, swarm.count)
	if not (motor.pos.is_finite() and motor.vel.is_finite()):
		nan_ticks += 1
	stuck_timer -= dt
	if stuck_timer <= 0.0:
		stuck_timer += C.STUCK_CHECK_INTERVAL
		_stuck_check()
	if state == State.CLEARED:
		return  # the boss died this tick: no death, no card offer after the clear
	if hp <= 0.0:
		state = State.DEAD
		return
	level_ups.next(self)
	if not level_ups.cards.is_empty():
		state = State.CARDS


## Picks card i of the offer on screen; play resumes when no other offer is owed.
func pick(i: int) -> void:
	if state != State.CARDS:
		return
	level_ups.pick(self, i)
	_apply_stats()
	level_ups.next(self)
	state = State.PLAYING if level_ups.cards.is_empty() else State.CARDS


## The depth's boss is dead: the run is over as a clear (the boss work calls this).
func clear_depth() -> void:
	state = State.CLEARED


## The one path for damage to an enemy; a kill drops its crystal (and maybe gold), gives the
## miniboss's free coffin reward or an elite's chance at a relic, and is tallied for `source` (the weapon id).
func damage_enemy(i: int, amount: float, source: String) -> void:
	if swarm.alive[i] == 0:
		return
	damage_by[source] = float(damage_by.get(source, 0.0)) + minf(amount, swarm.hp[i])
	swarm.hp[i] -= amount
	if fx != null:
		fx.add(FxEvents.Kind.HIT, swarm.centre(i), 0.0, source)
	if swarm.hp[i] > 0.0:
		return
	if fx != null:
		fx.add(FxEvents.Kind.DEATH, swarm.centre(i), swarm.radius[i], "")
	kills += 1
	kills_by[source] = int(kills_by.get(source, 0)) + 1
	var k: int = swarm.kind[i]
	spawner.killed[k] += 1
	if spawner.behaviours[k] != null:
		spawner.behaviours[k].on_death(self, i)
	var row: Dictionary = E.KINDS[k]
	var feet := Vector3(swarm.xs[i], swarm.ys[i], swarm.zs[i])
	pickups.drop(Pickups.CRYSTAL, feet, float(row["xp"]))
	if rng.randf() < float(row["gold_chance"]) * (1.0 + stats.value(S.Stat.CURSE)):
		pickups.drop(Pickups.GOLD, feet + Vector3(0.3, 0.0, 0.0), float(row["gold"]))
	if row.get("miniboss", false):
		Coffin.grant_reward(self, "miniboss")  # the free coffin (GDD §7): an evolution if one is ready, else a relic
	elif row.get("elite", false) and rng.randf() < RD.ELITE_RELIC_CHANCE:
		relics.grant_random(self)
	swarm.kill(i)


## Damages every enemy whose body centre is within r of point c (through damage_enemy()).
func damage_area(c: Vector3, r: float, amount: float, source: String) -> void:
	swarm.grid.query(c.x, c.z, r, area_hits)
	var r2: float = r * r
	for i: int in area_hits.duplicate():
		if swarm.alive[i] == 1 and swarm.centre(i).distance_squared_to(c) <= r2:
			damage_enemy(i, amount, source)


## The one path for damage to the necromancer (nothing while Grave Step's i-frames last, or in god mode).
func damage_player(amount: float) -> void:
	if motor.invulnerable() or god:
		return
	hp -= amount
	damage_taken += amount


## Heals the necromancer, up to max_hp.
func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


## A pickup reached the necromancer: XP (× XP Gain, levelling up as it crosses
## thresholds) or gold; both × the curse's reward factor (CurseSkull.reward_mult()).
func collect(kind: int, value: float) -> void:
	var reward: float = CurseSkull.reward_mult(curses)
	if kind == Pickups.GOLD:
		var g: float = value * reward + gold_carry
		var whole: int = int(g + 1e-6)  # 1e-6: a sum such as 20 × 1.15 lands a hair under 23
		gold_carry = g - float(whole)
		gold += whole
		gold_picked += whole
		return
	var v: float = value * stats.value(S.Stat.XP_GAIN) * reward
	crystals += 1
	xp_total += v
	xp += v
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		level_ups.pending += 1
		if first_level_at < 0.0:
			first_level_at = t


## Grave Steps this run.
func grave_steps() -> int:
	return motor.steps_used


## Average horizontal speed so far, m/s.
func avg_speed() -> float:
	return speed_sum / float(maxi(1, ticks))


## Pushes the stats that live outside RunStats: max HP (a rise also heals by the rise)
## and the motor's run speed.
func _apply_stats() -> void:
	var new_max: float = stats.value(S.Stat.MAX_HP)
	if new_max > max_hp:
		hp += new_max - max_hp
	max_hp = new_max
	hp = minf(hp, max_hp)
	motor.run_speed_mult = stats.value(S.Stat.MOVE_SPEED)
	stats_seen = stats.version


func _objects(inp: PlayerInput, dt: float) -> void:
	var best: MapObject = null
	var best_d: float = INF
	for o: MapObject in objects:
		if not o.alive:
			continue
		o.step(self, dt)
		if inp.interact_pressed and o.alive:
			var d: float = o.distance_to_player(self)
			if d <= o.radius and d < best_d:
				best_d = d
				best = o
	if best != null:
		best.interact(self)


func _contact(dt: float) -> void:
	var p: Vector3 = motor.pos
	swarm.grid.query(p.x, p.z, C.CONTACT_RANGE + swarm.max_radius, area_hits)
	for i: int in area_hits:
		if swarm.alive[i] == 0 or p.y - swarm.ys[i] > C.CONTACT_HEIGHT:
			continue
		var reach: float = C.CONTACT_RANGE + swarm.radius[i] - C.ENEMY_RADIUS
		var dx: float = swarm.xs[i] - p.x
		var dz: float = swarm.zs[i] - p.z
		if dx * dx + dz * dz <= reach * reach:
			damage_player(swarm.dps[i] * dt)


func _stuck_check() -> void:
	var stuck: int = 0
	var p: Vector3 = motor.pos
	if player_travel < C.STUCK_MIN_MOVE:
		stuck += 1  # the necromancer itself (the bot never stands still)
	player_travel = 0.0
	for i in C.ALIVE_CAP:
		if swarm.alive[i] == 0:
			continue
		var x: float = swarm.xs[i]
		var z: float = swarm.zs[i]
		if is_nan(x) or is_nan(z) or is_inf(x) or is_inf(z):
			nan_ticks += 1
		var far: bool = Vector2(x - p.x, z - p.z).length() > C.STUCK_FAR
		if far and swarm.travel[i] < C.STUCK_MIN_MOVE:
			stuck += 1
		swarm.travel[i] = 0.0
	stuck_max = maxi(stuck_max, stuck)
