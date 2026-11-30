## Sim: the whole M0 simulation on plain data, stepped at a fixed 60 Hz (GDD §13).
## Owns the ground, the necromancer's motor, the enemy swarm, the ghost host and
## Shadow Bolt, plus the run stats the autotest prints. damage_enemy() is the one
## path for every hit and kill; damage to the necromancer happens only in
## _contact(). The view and the bot only read it and hand it a PlayerInput.
## Deterministic per seed: one seeded RandomNumberGenerator, no clock, no instance IDs.
class_name Sim
extends RefCounted

## Damage source id: a Warrior ghost strike.
const SRC_GHOST: int = 0
## Damage source id: a Shadow Bolt.
const SRC_BOLT: int = 1

## The world surface.
var ground: Ground = Ground.new()
## The necromancer's momentum simulation (replaced on a run reset).
var motor: NecroMotor
## The fodder enemies.
var swarm: EnemySwarm
## The Warrior ghosts.
var host: GhostHost
## The Shadow Bolt spell.
var bolts: ShadowBolt
## The only random source in gameplay, seeded once.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seconds since the current life began (resets on death; drives the spawn ramp).
var t: float = 0.0
## Ticks stepped since the sim was made (never resets).
var ticks: int = 0
## The necromancer's health, HP (0..PLAYER_MAX_HP).
var hp: float = MovementData.PLAYER_MAX_HP
## Seconds until the next stuck check.
var stuck_timer: float = CombatData.STUCK_CHECK_INTERVAL
## The necromancer's position at the last stuck check, m.
var player_check: Vector3 = Vector3.ZERO

# --- Run stats (kept across deaths) -------------------------------------------------

## Fastest horizontal speed seen outside a Grave Step (the dash's fixed 40 m/s is not momentum), m/s.
var top_speed: float = 0.0
## Sum of horizontal speed over all ticks, m/s·ticks (average = speed_sum / ticks).
var speed_sum: float = 0.0
## Kills by Warrior ghosts.
var kills_ghost: int = 0
## Kills by Shadow Bolt.
var kills_bolt: int = 0
## Damage the necromancer took, HP.
var damage_taken: float = 0.0
## Most enemies alive at once.
var peak_alive: int = 0
## Deaths (each one resets the run in M0).
var deaths: int = 0
## Ghost strikes started.
var ghost_strikes: int = 0
## Shadow Bolts cast.
var bolts_cast: int = 0
## Most units found stuck at one stuck check.
var stuck_max: int = 0
## Ticks on which any position was NaN or infinite.
var nan_ticks: int = 0
## Hops chained (re-jumps on landing) over all lives.
var hops_done: int = 0
## Longest hop chain over all lives.
var chain_best: int = 0
## Grave Steps over all previous lives (add motor.steps_used for the total).
var steps_done: int = 0
## Grave Step slides (dash speed carried into a slide) over all previous lives (add motor.carries).
var carries_done: int = 0
## Fastest horizontal speed seen in the 3 s after a Grave Step slide began, m/s (the carry peak).
var carry_top: float = 0.0
## Horizontal speed 2 s after the latest Grave Step slide, m/s (how much the decay left; -1 = none yet).
var carry_2s: float = -1.0
## Seconds since the latest Grave Step slide began (counts up; large = none recent).
var carry_age: float = 1e9


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	swarm = EnemySwarm.new()
	host = GhostHost.new(HostData.WARRIOR_COUNT)
	bolts = ShadowBolt.new()
	_new_life()


func _new_life() -> void:
	if motor != null:
		hops_done += motor.hops_total
		steps_done += motor.steps_used
		carries_done += motor.carries
	motor = NecroMotor.new(ground, Vector3(WorldData.START.x, 0.0, WorldData.START.y))
	player_check = motor.pos
	hp = MovementData.PLAYER_MAX_HP
	t = 0.0
	for i in CombatData.ALIVE_CAP:
		if swarm.alive[i] == 1:
			swarm.kill(i)
	swarm.spawn_acc = 0.0
	bolts.clear()


## Advances the whole simulation one fixed tick.
func step(inp: PlayerInput) -> void:
	var dt: float = MovementData.TICK
	ticks += 1
	t += dt
	var carries_before: int = motor.carries
	motor.step(inp, dt)
	if motor.carries != carries_before:
		carry_age = 0.0
	swarm.step(motor.pos, t, dt, ground, rng)
	host.step(self, dt)
	bolts.step(self, dt)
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
	chain_best = maxi(chain_best, motor.chain_best)
	if not (motor.pos.is_finite() and motor.vel.is_finite()):
		nan_ticks += 1
	stuck_timer -= dt
	if stuck_timer <= 0.0:
		stuck_timer += CombatData.STUCK_CHECK_INTERVAL
		_stuck_check()
	if hp <= 0.0:
		deaths += 1
		_new_life()


## The one path for damage to an enemy; kills are counted by source.
func damage_enemy(i: int, amount: float, source: int) -> void:
	if swarm.alive[i] == 0:
		return
	swarm.hp[i] -= amount
	if swarm.hp[i] <= 0.0:
		swarm.kill(i)
		if source == SRC_GHOST:
			kills_ghost += 1
		else:
			kills_bolt += 1


## Hops chained this run so far, including the current life.
func hops_chained() -> int:
	return hops_done + motor.hops_total


## Grave Steps this run so far, including the current life.
func grave_steps() -> int:
	return steps_done + motor.steps_used


## Grave Step slides this run so far, including the current life.
func grave_step_slides() -> int:
	return carries_done + motor.carries


## Average horizontal speed so far, m/s.
func avg_speed() -> float:
	return speed_sum / float(maxi(1, ticks))


func _contact(dt: float) -> void:
	if motor.invulnerable():
		return
	var p: Vector3 = motor.pos
	swarm.grid.query(p.x, p.z, CombatData.CONTACT_RANGE, swarm.near)
	var r2: float = CombatData.CONTACT_RANGE * CombatData.CONTACT_RANGE
	for i: int in swarm.near:
		if swarm.alive[i] == 0 or p.y - swarm.ys[i] > CombatData.CONTACT_HEIGHT:
			continue
		var dx: float = swarm.xs[i] - p.x
		var dz: float = swarm.zs[i] - p.z
		if dx * dx + dz * dz <= r2:
			var dmg: float = CombatData.CONTACT_DPS * dt
			hp -= dmg
			damage_taken += dmg


func _stuck_check() -> void:
	var stuck: int = 0
	var p: Vector3 = motor.pos
	if p.distance_to(player_check) < CombatData.STUCK_MIN_MOVE:
		stuck += 1  # the necromancer itself (the bot never stands still)
	player_check = p
	for i in CombatData.ALIVE_CAP:
		if swarm.alive[i] == 0:
			continue
		var x: float = swarm.xs[i]
		var z: float = swarm.zs[i]
		if is_nan(x) or is_nan(z) or is_inf(x) or is_inf(z):
			nan_ticks += 1
		var far: bool = Vector2(x - p.x, z - p.z).length() > CombatData.STUCK_FAR
		if far and swarm.travel[i] < CombatData.STUCK_MIN_MOVE:
			stuck += 1
		swarm.travel[i] = 0.0
	stuck_max = maxi(stuck_max, stuck)
