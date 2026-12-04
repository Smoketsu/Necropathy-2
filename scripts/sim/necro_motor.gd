## NecroMotor: the necromancer's momentum simulation (GDD §3 "Movement model",
## §15.0 "the player is physically simulated"). The game's own fixed-step code,
## not the engine's physics: velocity, gravity, friction and the slope pull are
## stepped every tick against Ground, and speed is whatever they produce.
##   - Running: accelerate toward RUN_SPEED; speed above it decays by GROUND_FRICTION.
##   - Jump and hop: jump held (or pressed within HOP_WINDOW) re-jumps on the landing
##     tick before any ground friction runs, so a hop chain keeps its horizontal speed.
##   - Air: steering that can turn but never add speed above max(speed, RUN_SPEED);
##     strafing into a camera turn adds up to AIR_STRAFE_GAIN per hop.
##   - Slide: low constant friction plus the downhill pull of gravity along the slope.
##   - Leaving the ground: when the ground falls away faster than a ballistic arc
##     (a crest at speed), the necromancer launches with its along-slope vertical speed.
##   - Landing: the velocity's into-ground part is removed, so landing on a downslope
##     turns the fall into forward speed. No fall damage.
##   - Drag: in the air and while sliding, horizontal speed v loses SPEED_DRAG * v² per
##     second. No cap: gaining speed simply gets harder the faster you go.
##   - Walls (ground steeper than WALL_GRADE_LO, fully from WALL_GRADE_HI, blended between):
##     not ground to stand on or jump from. The motion there is a slide whatever is held (gravity
##     pulls back down, nothing holds), no jump, re-jump or coyote jump, and rising speed above
##     RISE_SOFT_CAP bleeds off as in the air. Carried speed rides up as far as that allows.
##   - Grave Step: a short fixed-speed dash with i-frames, on a cooldown. When it ends
##     the earlier speed comes back, unless slide is held at that moment or pressed
##     within GRAVE_STEP_SLIDE_GRACE after it: then the dash's own velocity (times
##     GRAVE_STEP_SLIDE_CARRY) is kept as the slide's start, and from there only the
##     usual slide friction, slope pull and drag act on it.
class_name NecroMotor
extends RefCounted

const M := preload("res://scripts/data/movement_data.gd")

## Feet position in the world, m.
var pos: Vector3 = Vector3.ZERO
## Velocity, m/s.
var vel: Vector3 = Vector3.ZERO
## True while standing on the ground.
var on_ground: bool = true
## True while sliding (only on the ground; kept through a landing if slide is held).
var sliding: bool = false
## Seconds since the necromancer last stood on the ground (0 on the ground).
var air_time: float = 0.0
## True once a jump was made since the last ground tick (blocks a coyote double jump).
var jumped: bool = false
## Seconds a pressed jump stays buffered, 0..HOP_WINDOW.
var jump_buffer: float = 0.0
## Camera yaw of the previous tick, rad (for the yaw rate that air strafing reads).
var prev_yaw: float = 0.0
## Speed air strafing may still add in this hop, m/s (0..AIR_STRAFE_GAIN).
var strafe_budget: float = 0.0
## Seconds until Grave Step is ready again (0 = ready).
var step_cooldown: float = 0.0
## Seconds left of the current Grave Step (0 = not dashing).
var step_left: float = 0.0
## Unit direction of the current Grave Step on the ground plane (x, z).
var step_dir: Vector2 = Vector2.ZERO
## Horizontal speed before the current Grave Step, m/s (restored after it).
var step_speed: float = 0.0
## Seconds after a Grave Step in which pressing slide still keeps the dash's speed (0 = none).
var carry_left: float = 0.0
## Grave Steps whose speed was carried into a slide this run.
var carries: int = 0
## Seconds of invulnerability left (Grave Step).
var iframes: float = 0.0
## Unit facing on the ground plane (x, z): the last direction of real motion.
var facing: Vector2 = Vector2(0.0, -1.0)
## Current hop chain: re-jumps on landing in a row with no ground friction between.
var chain: int = 0
## Total re-jumps on landing this run (the "hops chained" stat).
var hops_total: int = 0
## Longest hop chain this run.
var chain_best: int = 0
## Landings this run (for the self-check).
var landings: int = 0
## True on a tick that landed (with or without a re-jump).
var landed_tick: bool = false
## Grave Steps used this run.
var steps_used: int = 0
## Wall blend of the ground under the necromancer at the last ground tick, 0 (ground) .. 1 (wall).
var wall: float = 0.0
## True while on a wall (blend above 0.6; it stays true until the blend falls under 0.4), for the view and the bot.
var on_wall: bool = false
## Ticks on which the disc's edge held the necromancer in (_clamp_to_world; 0 when the rim alone turns riders back).
var clamps: int = 0

## The surface this motor stands on.
var ground: Ground
## Multiplier on RUN_SPEED from the Move Speed run stat, × (1 = the GDD value). Sim sets it;
## nothing else in the movement model reads run stats, so every other value stays as tuned.
var run_speed_mult: float = 1.0


func _init(g: Ground, start: Vector3) -> void:
	ground = g
	pos = start
	pos.y = g.height(start.x, start.z)


## Horizontal speed, m/s.
func speed() -> float:
	return Vector2(vel.x, vel.z).length()


## True while the necromancer cannot be hurt.
func invulnerable() -> bool:
	return iframes > 0.0


## Advances the simulation one fixed tick.
func step(inp: PlayerInput, dt: float = M.TICK) -> void:
	landed_tick = false
	var yaw_rate: float = wrapf(inp.yaw - prev_yaw, -PI, PI) / dt
	prev_yaw = inp.yaw
	var fwd := Vector2(-sin(inp.yaw), -cos(inp.yaw))
	var right := Vector2(cos(inp.yaw), -sin(inp.yaw))
	var wish: Vector2 = (right * inp.move.x + fwd * inp.move.y).limit_length(1.0)
	var wish_len: float = wish.length()
	var wish_dir: Vector2 = wish / wish_len if wish_len > 0.0 else Vector2.ZERO

	jump_buffer = M.HOP_WINDOW if inp.jump_pressed else maxf(0.0, jump_buffer - dt)
	var want_jump: bool = inp.jump_held or jump_buffer > 0.0
	step_cooldown = maxf(0.0, step_cooldown - dt)
	iframes = maxf(0.0, iframes - dt)

	if inp.step_pressed and step_cooldown <= 0.0 and step_left <= 0.0:
		_start_step(wish_dir)
	if step_left > 0.0:
		_dash(inp, dt)
		return
	if carry_left > 0.0:
		if inp.slide_held:
			_carry()
		else:
			carry_left = maxf(0.0, carry_left - dt)

	if on_ground:
		if want_jump and wall_blend(ground.gradient(pos.x, pos.z).length()) < M.WALL_JUMP_MAX:
			_jump()
		else:
			_ground_move(inp, wish_dir, wish_len, dt)
	elif want_jump and not jumped and air_time < M.COYOTE_TIME and wall < M.WALL_JUMP_MAX:
		_jump()
	if not on_ground:
		_air_move(inp, wish_dir, wish_len, yaw_rate, dt)
		if pos.y <= ground.height(pos.x, pos.z):
			_land(inp, want_jump)

	if not on_ground or sliding:
		_drag(dt)
	var h := Vector2(vel.x, vel.z)
	if h.length() > 0.5:
		facing = h.normalized()


## How much ground of this grade (rise per m) is a wall: 0 up to WALL_GRADE_LO, 1 from WALL_GRADE_HI.
static func wall_blend(grade: float) -> float:
	return smoothstep(M.WALL_GRADE_LO, M.WALL_GRADE_HI, grade)


func _jump() -> void:
	on_wall = false
	vel.y = M.JUMP_SPEED
	on_ground = false
	jumped = true
	sliding = false
	jump_buffer = 0.0
	strafe_budget = M.AIR_STRAFE_GAIN


## Running or sliding on the ground, then following (or leaving) the surface.
func _ground_move(inp: PlayerInput, wish_dir: Vector2, wish_len: float, dt: float) -> void:
	air_time = 0.0
	jumped = false
	var h := Vector2(vel.x, vel.z)
	var h0: Vector2 = h  # the speed before this tick (the wall's slide starts from it)
	var spd: float = h.length()
	sliding = inp.slide_held and spd >= M.SLIDE_MIN_SPEED
	if sliding:
		h = h.move_toward(Vector2.ZERO, M.SLIDE_FRICTION * dt)
		var n: Vector3 = ground.normal(pos.x, pos.z)
		# Horizontal part of gravity projected onto the slope plane.
		h += Vector2(n.x, n.z) * (M.SLIDE_SLOPE_GAIN * M.GRAVITY * n.y * dt)
		if wish_len > 0.0:
			var keep: float = h.length()
			h = h.move_toward(wish_dir * keep, M.SLIDE_STEER * dt).normalized() * keep
	elif wish_len > 0.0:
		var target: float = M.RUN_SPEED * run_speed_mult * wish_len
		if spd > target:
			var decayed: float = target + (spd - target) * maxf(0.0, 1.0 - M.GROUND_FRICTION * dt)
			h = h.move_toward(wish_dir * spd, M.RUN_ACCEL * dt)
			h = h.normalized() * decayed if h.length() > 0.0 else Vector2.ZERO
		else:
			h = h.move_toward(wish_dir * target, M.RUN_ACCEL * dt)
	else:
		h = h.move_toward(Vector2.ZERO, maxf(M.RUN_ACCEL, M.GROUND_FRICTION * spd) * dt)

	var grad: Vector2 = ground.gradient(pos.x, pos.z)
	var g: float = grad.length()
	wall = wall_blend(g)
	on_wall = wall > 0.6 or (on_wall and wall > 0.4)
	if wall > 0.0 and not sliding:
		# A wall moves as a slide whatever is held: friction and gravity's pull along the slope, no
		# running and no stopping brake (so nothing stands on it), blended in by the wall weight. The
		# run keeps (1 - wall)² of its say: its 60 m/s² would otherwise out-pull gravity's ~10 and hold
		# the necromancer well up the blend band.
		var n: Vector3 = ground.normal(pos.x, pos.z)
		var hw: Vector2 = h0.move_toward(Vector2.ZERO, M.SLIDE_FRICTION * dt) + Vector2(n.x, n.z) * (M.SLIDE_SLOPE_GAIN * M.GRAVITY * n.y * dt)
		h = h.lerp(hw, 1.0 - (1.0 - wall) * (1.0 - wall))
	# Steep-ground friction: past STEEP_GRADE the uphill part of the speed is braked, harder the
	# steeper the ground (rate STEEP_FRICTION x the square of the grade past the limit) and the
	# slower the necromancer (the brake fades to nothing at STEEP_FREE_SPEED). It only ever shrinks
	# uphill speed toward zero (never reverses it), so there is no edge to bounce on.
	# On a wall the rise cap below takes over from this brake (it fades out with the wall weight).
	if g > M.STEEP_GRADE and wall < 1.0:
		var up: float = h.dot(grad) / g  # uphill speed, m/s
		var grip: float = clampf(1.0 - h.length() / M.STEEP_FREE_SPEED, 0.0, 1.0)  # 1 = full brake (standing) .. 0 = none (fast)
		if up > 0.0 and grip > 0.0:
			# Exact for the tick (du/dt = -rate x u), so it cannot overshoot below zero.
			h -= grad / g * (up - up / (1.0 + M.STEEP_FRICTION * (1.0 - wall) * grip * (g - M.STEEP_GRADE) * (g - M.STEEP_GRADE) * dt))
	if wall > 0.0:
		# On a wall, rising speed above RISE_SOFT_CAP bleeds off as in the air: only the uphill part
		# of the speed is cut (the climb stays on the face), blended in by the wall weight.
		var up2: float = h.dot(grad) / g  # uphill speed, m/s
		var rise: float = up2 * g  # vertical speed of following the face, m/s
		if rise > M.RISE_SOFT_CAP:
			var capped: float = M.RISE_SOFT_CAP + (rise - M.RISE_SOFT_CAP) * maxf(0.0, 1.0 - M.RISE_OVERSPEED_DECAY * dt)
			h -= grad / g * ((up2 - capped / g) * wall)
	var vy: float = h.dot(grad)  # vertical speed of following the surface
	var nx: float = pos.x + h.x * dt
	var nz: float = pos.z + h.y * dt
	var gy: float = ground.height(nx, nz)
	var ballistic: float = pos.y + vy * dt - 0.5 * M.GRAVITY * dt * dt
	if gy < ballistic:
		# The ground falls away faster than a free fall would: launch.
		on_ground = false
		sliding = false
		vel = Vector3(h.x, vy - M.GRAVITY * dt, h.y)
		pos = Vector3(nx, ballistic, nz)
	else:
		vel = Vector3(h.x, (gy - pos.y) / dt, h.y)
		pos = Vector3(nx, gy, nz)
	_clamp_to_world()


func _air_move(inp: PlayerInput, wish_dir: Vector2, wish_len: float, yaw_rate: float, dt: float) -> void:
	air_time += dt
	var h := Vector2(vel.x, vel.z)
	var before: float = h.length()
	if wish_len > 0.0:
		var add: float = M.RUN_SPEED * run_speed_mult * wish_len - h.dot(wish_dir)
		if add > 0.0:
			h += wish_dir * minf(M.AIR_ACCEL * dt, add)
		var limit: float = maxf(before, M.RUN_SPEED * run_speed_mult)
		if h.length() > limit:
			h = h.normalized() * limit
		# Air strafing: a strafe key held while the camera turns toward it adds speed.
		if inp.move.x != 0.0 and yaw_rate * inp.move.x < 0.0 and strafe_budget > 0.0 and h.length() > 0.0:
			var gain: float = minf(strafe_budget, M.AIR_STRAFE_PER_RAD * absf(yaw_rate) * absf(inp.move.x) * dt)
			strafe_budget -= gain
			h = h.normalized() * (h.length() + gain)
	var vy: float = vel.y - M.GRAVITY * dt
	# Vertical soft cap: only rising speed above RISE_SOFT_CAP decays (a fast crest launch).
	if vy > M.RISE_SOFT_CAP:
		vy = M.RISE_SOFT_CAP + (vy - M.RISE_SOFT_CAP) * maxf(0.0, 1.0 - M.RISE_OVERSPEED_DECAY * dt)
	vel = Vector3(h.x, vy, h.y)
	pos += vel * dt
	_clamp_to_world()


func _land(inp: PlayerInput, want_jump: bool) -> void:
	landings += 1
	landed_tick = true
	pos.y = ground.height(pos.x, pos.z)
	var n: Vector3 = ground.normal(pos.x, pos.z)
	var vn: float = vel.dot(n)
	if vn < 0.0:
		vel -= n * vn  # drop the into-ground part; a downslope keeps the rest as speed
	on_ground = true
	air_time = 0.0
	jumped = false
	wall = wall_blend(ground.gradient(pos.x, pos.z).length())
	if want_jump and wall < M.WALL_JUMP_MAX:
		# Hold-to-rehop: jump again on the landing tick, before any ground friction.
		chain += 1
		hops_total += 1
		chain_best = maxi(chain_best, chain)
		_jump()
	else:
		chain = 0
		sliding = inp.slide_held and speed() >= M.SLIDE_MIN_SPEED


## Speed-squared drag on the horizontal velocity (not on running, where ground friction
## rules). Exact for the tick: dv/dt = -k v² gives 1/v' = 1/v + k dt, so it never overshoots.
func _drag(dt: float) -> void:
	var s: float = speed()
	if s <= 0.0:
		return
	var f: float = 1.0 / (1.0 + M.SPEED_DRAG * s * dt)
	vel.x *= f
	vel.z *= f


func _start_step(wish_dir: Vector2) -> void:
	var h := Vector2(vel.x, vel.z)
	step_speed = h.length()
	if wish_dir != Vector2.ZERO:
		step_dir = wish_dir
	elif step_speed > 0.1:
		step_dir = h / step_speed
	else:
		step_dir = facing
	step_left = M.GRAVE_STEP_TIME
	step_cooldown = M.GRAVE_STEP_COOLDOWN
	iframes = M.GRAVE_STEP_IFRAMES
	steps_used += 1


## One tick of the Grave Step: fixed speed along step_dir, no gravity. When it ends,
## a held slide keeps the dash's speed (_carry); otherwise the old horizontal speed
## comes back along the dash direction and the slide grace window opens.
func _dash(inp: PlayerInput, dt: float) -> void:
	var t: float = minf(dt, step_left)
	step_left -= t
	var v: Vector2 = step_dir * (M.GRAVE_STEP_DISTANCE / M.GRAVE_STEP_TIME)
	pos.x += v.x * t
	pos.z += v.y * t
	_clamp_to_world()
	var gy: float = ground.height(pos.x, pos.z)
	if on_ground or pos.y < gy:
		pos.y = gy
	vel = Vector3(v.x, 0.0, v.y)
	facing = step_dir
	if step_left <= 0.0:
		if inp.slide_held:
			_carry()
		else:
			var keep: Vector2 = step_dir * step_speed
			vel = Vector3(keep.x, 0.0, keep.y)
			carry_left = M.GRAVE_STEP_SLIDE_GRACE


## Keeps the dash's speed (its share GRAVE_STEP_SLIDE_CARRY, never less than the speed
## before the dash) along the dash direction as the start of a slide.
func _carry() -> void:
	var s: float = maxf(step_speed, M.GRAVE_STEP_SLIDE_CARRY * M.GRAVE_STEP_DISTANCE / M.GRAVE_STEP_TIME)
	vel.x = step_dir.x * s
	vel.z = step_dir.y * s
	carry_left = 0.0
	carries += 1


## Keeps the necromancer inside the disc (EDGE_MARGIN inside the rim's top): the part of the
## velocity pointing out of it is dropped. A safety net: the rim's shape alone turns a rider back.
func _clamp_to_world() -> void:
	if not ground.is_world:
		return
	var q := Vector2(pos.x, pos.z)
	var c: Vector2 = ground.clamp_inside(q, WorldData.EDGE_MARGIN)
	if c == q:
		return
	pos.x = c.x
	pos.z = c.y
	var out: Vector2 = c.normalized()
	var vo: float = vel.x * out.x + vel.z * out.y
	if vo > 0.0:
		vel.x -= out.x * vo
		vel.z -= out.y * vo
	clamps += 1
