## Bot: the autotest's player. It visits the ramps in turn: hop-chains to a ramp's
## top (holding jump, air-strafing with the camera on its velocity so every turn
## earns speed, weaving a little to earn more), slides down the slope, jumps off
## the bottom with the slide's speed, and Grave Steps when an enemy gets close or
## the ramp is far: on the way to a ramp every dash is a dash-slide (slide held
## through the dash's end, a short slide, then back to the hop chain), the Grave
## Step speed technique of GDD §3.
## It reads the Sim and writes a PlayerInput; it never touches the simulation.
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

## Index into WorldData.RAMPS of the ramp being visited.
var ramp: int = 0
## True while sliding down the current ramp, false while hopping to its top.
var sliding: bool = false
## Seconds spent in the current phase.
var phase_time: float = 0.0
## The input handed to the sim each tick (reused).
var inp: PlayerInput = PlayerInput.new()
## Ramps fully slid this run.
var ramps_done: int = 0
## Seconds left of the current dash-slide (dash plus DASH_SLIDE_HOLD; 0 = none).
var dash_slide_left: float = 0.0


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

	var goal: Vector2
	if sliding:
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

	var centre: Vector3 = m.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0)
	var threat: bool = sim.swarm.nearest(centre, STEP_THREAT) >= 0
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
