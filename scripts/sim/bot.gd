## Bot: the autotest's player. It visits the ramps in turn: hop-chains to a ramp's
## top (holding jump, air-strafing with the camera on its velocity so every turn
## earns speed, weaving a little to earn more), slides down the slope, jumps off
## the bottom with the slide's speed, and Grave Steps when an enemy gets close or
## the ramp is far: on the way to a ramp every dash is a dash-slide (slide held
## through the dash's end, a short slide, then back to the hop chain), the Grave
## Step speed technique of GDD §3. Between ramps it farms: while a soul crystal or
## gold lies within SEEK_RANGE with no enemy near it, and none is near the bot, it stops hopping and runs to the nearest one (running
## sheds the hop speed, so it can turn onto the pickup); an enemy within SEEK_SAFE sends
## it back to hopping for at least FLEE_TIME. A careful farmer: once the
## map is littered with crystals it spends most of the run farming, not on the ramps.
## On a card offer it picks by a fixed policy (choose()): a new weapon, then a weapon
## upgrade, a new tome (TOME_PREFERENCE order), a tome upgrade (higher rarity first), then heal or gold; with
## --weapons / --tomes given it takes no new weapon or tome outside those lists.
## While a boss lives it fights him instead (BossBot.goal(): circle him, step out of his charge lanes).
## It reads the Sim and writes a PlayerInput or a card index; it never touches the simulation.
class_name Bot
extends RefCounted

## Heading wobble the bot aims at while hopping, rad (alternates side each hop to earn strafe speed).
const WEAVE: float = 0.3  # TUNING (not in GDD), bot behaviour only
## Heading error below which the bot stops strafing and holds forward, rad.
const AIM_DEADZONE: float = 0.04  # TUNING (not in GDD), bot behaviour only
## Distance from a ramp's top at which the bot starts its slide, m.
const TOP_REACH: float = 5.0  # TUNING (not in GDD), bot behaviour only
## Share of a ramp's length after which the bot jumps off the slide (0..1).
const SLIDE_END: float = 0.9  # TUNING (not in GDD), bot behaviour only
## Seconds a phase may last before the bot gives up on that ramp.
const PHASE_LIMIT: float = 30.0  # TUNING (not in GDD), bot behaviour only
## An enemy this close (m, body centre to body centre) makes the bot Grave Step.
const STEP_THREAT: float = 1.6  # TUNING (not in GDD), bot behaviour only
## On the way to a ramp, the bot dash-slides whenever Grave Step is ready and the ramp's top is farther than this, m.
const DASH_SLIDE_MIN_DIST: float = 40.0  # TUNING (not in GDD), bot behaviour only
## Seconds the bot keeps sliding after a dash-slide's dash before it hops again.
const DASH_SLIDE_HOLD: float = 0.3  # TUNING (not in GDD), bot behaviour only
## New tomes the bot likes best, best first (others after these; Curse is never in it, so last).
const TOME_PREFERENCE: Array[String] = ["max_hp", "damage", "attack_speed", "ghost_count", "strike_range", "area", "pickup_radius", "xp_gain", "move_speed", "duration", "luck"]  # TUNING (not in GDD), bot behaviour only
## A pickup lying this close (ground plane, m) makes the bot run to it instead of the ramp.
const SEEK_RANGE: float = 18.0  # TUNING (not in GDD), bot behaviour only
## The bot skips a pickup with an enemy this close to it, and stops farming while an enemy is this close to itself, m.
const SEEK_SAFE: float = 3.0  # TUNING (not in GDD), bot behaviour only
## After an enemy comes within SEEK_SAFE, the bot hops on toward its ramp for at least this long (no dithering in place), s.
const FLEE_TIME: float = 0.5  # TUNING (not in GDD), bot behaviour only

## Index into WorldData.RAMPS of the ramp being visited.
var ramp: int = 0
## True while sliding down the current ramp, false while hopping to its top.
var sliding: bool = false
## Seconds spent in the current phase.
var phase_time: float = 0.0
## The input handed to the sim each tick (reused).
var inp: PlayerInput = PlayerInput.new()
## Ground-plane position of the pickup the bot runs to (valid while seek() is true), m.
var seek_point: Vector2 = Vector2.ZERO
## Seconds left before the bot may farm again after an enemy came near, s.
var flee_left: float = 0.0
## Ticks spent running to pickups this run.
var farm_ticks: int = 0
## Ramps fully slid this run.
var ramps_done: int = 0
## Seconds left of the current dash-slide (dash plus DASH_SLIDE_HOLD; 0 = none).
var dash_slide_left: float = 0.0
## The only new weapons the bot takes (empty = any), from --weapons.
var allowed_weapons: PackedStringArray = PackedStringArray()
## The only new tomes the bot takes (empty = any), from --tomes.
var allowed_tomes: PackedStringArray = PackedStringArray()


## Index of the card the bot takes from the offer on screen (highest score, first on a tie).
func choose(sim: Sim) -> int:
	var best: int = 0
	var best_score: float = -INF
	for i in sim.level_ups.cards.size():
		var c: Dictionary = sim.level_ups.cards[i]
		var rarity: float = float(c["rarity"])
		var score: float = 0.0
		match String(c["type"]):
			"weapon_new":
				score = 100.0 if allowed_weapons.is_empty() or allowed_weapons.has(c["id"]) else -1.0
			"weapon_up":
				score = 60.0 + 10.0 * rarity
			"tome_new":
				if allowed_tomes.is_empty():
					var pref: int = TOME_PREFERENCE.find(c["id"])
					score = 50.0 - float(pref if pref >= 0 else TOME_PREFERENCE.size()) * 0.5
				else:
					score = 50.0 if allowed_tomes.has(c["id"]) else -1.0
			"tome_up":
				score = 40.0 + 10.0 * rarity
			"heal":
				score = 30.0 if sim.hp < sim.max_hp * 0.5 else 5.0
			_:
				score = 10.0
		if score > best_score:
			best_score = score
			best = i
	return best


## Fills and returns the input for this tick.
func think(sim: Sim) -> PlayerInput:
	var m: NecroMotor = sim.motor
	var r: Dictionary = WorldData.RAMPS[ramp]
	var top: Vector2 = r["top"]
	var heading: float = r["heading"]
	var down := Vector2(cos(heading), sin(heading))
	var p := Vector2(m.pos.x, m.pos.z)
	phase_time += MovementData.TICK
	inp.jump_pressed = false
	inp.step_pressed = false
	var centre: Vector3 = m.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var threat: bool = sim.swarm.nearest(centre, STEP_THREAT) >= 0

	flee_left = maxf(0.0, flee_left - MovementData.TICK)
	var near_e: int = sim.swarm.nearest(centre, SEEK_SAFE)
	if near_e >= 0:
		flee_left = FLEE_TIME
	var boss_goal: Vector2 = BossBot.goal(sim, p)  # a living boss overrides the ramps and the farming
	var fighting: bool = boss_goal != BossBot.NONE
	if fighting:
		sliding = false
	if not fighting and not sliding and dash_slide_left <= 0.0 and flee_left <= 0.0 and _seek(sim, p):
		# Farm: run (no hop) straight at the nearest pickup; the ramp's clock waits.
		phase_time -= MovementData.TICK
		farm_ticks += 1
		var to_c: Vector2 = seek_point - p
		inp.yaw = atan2(-to_c.x, -to_c.y)
		inp.move = Vector2(0.0, 1.0)
		inp.jump_held = false
		inp.slide_held = false
		inp.step_pressed = threat and m.step_cooldown <= 0.0
		return inp

	var goal: Vector2
	if fighting:
		goal = boss_goal
		phase_time = 0.0
	elif sliding:
		goal = top + down * float(r["length"])
		var along: float = (p - top).dot(down)
		if along > float(r["length"]) * SLIDE_END or phase_time > PHASE_LIMIT or (m.on_ground and not m.sliding and phase_time > 1.0):
			sliding = false
			phase_time = 0.0
			ramps_done += 1
			ramp = (ramp + 1) % WorldData.RAMPS.size()
			inp.jump_pressed = true
	else:
		goal = top
		if p.distance_to(top) < TOP_REACH or phase_time > PHASE_LIMIT:
			sliding = phase_time <= PHASE_LIMIT
			if not sliding:
				ramp = (ramp + 1) % WorldData.RAMPS.size()
			phase_time = 0.0

	var to_goal: Vector2 = goal - p
	var goal_yaw: float = atan2(-to_goal.x, -to_goal.y)
	var h := Vector2(m.vel.x, m.vel.z)
	inp.slide_held = sliding
	inp.jump_held = not sliding
	if sliding or m.on_ground or h.length() < 3.0:
		inp.yaw = goal_yaw
		inp.move = Vector2(0.0, 1.0)
	else:
		# Air: camera on the velocity, strafe toward the (weaving) goal heading.
		var vel_yaw: float = atan2(-h.x, -h.y)
		var weave: float = WEAVE if m.chain % 2 == 0 else -WEAVE
		var err: float = wrapf(goal_yaw + weave - vel_yaw, -PI, PI)
		inp.yaw = vel_yaw
		inp.move = Vector2(-signf(err), 0.0) if absf(err) > AIM_DEADZONE else Vector2(0.0, 1.0)

	if m.step_cooldown <= 0.0 and (threat or (not sliding and to_goal.length() > DASH_SLIDE_MIN_DIST)):
		inp.step_pressed = true
		if not sliding:
			dash_slide_left = MovementData.GRAVE_STEP_TIME + DASH_SLIDE_HOLD
	if dash_slide_left > 0.0:
		# Dash-slide: aim the dash at the goal, hold slide through its end, then slide a moment.
		dash_slide_left -= MovementData.TICK
		inp.yaw = goal_yaw
		inp.move = Vector2(0.0, 1.0)
		inp.slide_held = true
		inp.jump_held = false
	return inp


## True if a pickup lies within SEEK_RANGE of ground point p; the nearest goes in seek_point.
func _seek(sim: Sim, p: Vector2) -> bool:
	var pk: Pickups = sim.pickups
	var best: float = SEEK_RANGE * SEEK_RANGE
	var found: bool = false
	for i in pk.alive.size():
		if pk.alive[i] == 0:
			continue
		var q := Vector2(pk.pos[i].x, pk.pos[i].z)
		var d2: float = q.distance_squared_to(p)
		if d2 < best and sim.swarm.nearest(pk.pos[i], SEEK_SAFE) < 0:
			best = d2
			seek_point = q
			found = true
	return found
