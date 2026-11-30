## SelfCheck: asserts the movement claims of GDD §3 against NecroMotor on test
## planes (`-- --selfcheck`). Prints one PASS / FAIL line per claim and returns the
## exit code (0 = all passed, 1 = any failed).
##   1. Flat running tops out at RUN_SPEED and never passes it.
##   2. A held-jump hop chain on flat ground keeps its horizontal speed across landings.
##   3. Plain running after a landing applies ground friction (speed falls toward RUN_SPEED).
##   4. Sliding down a ramp ends faster than it started.
##   5. Sliding on flat ground slowly loses speed.
##   6. Overspeed decays toward SOFT_SPEED_CAP and stays above it.
##   7. Air strafing into a camera turn gains speed, at most AIR_STRAFE_GAIN per hop.
##   8. Grave Step covers GRAVE_STEP_DISTANCE and gives i-frames.
##   9. A Grave Step ending into a slide (held, or pressed within the grace window) keeps
##      the dash's speed, which then only decays; without slide the old speed comes back.
class_name SelfCheck
extends RefCounted

const M := preload("res://scripts/data/movement_data.gd")

## Failed checks in this run.
static var failures: int = 0


static func run() -> int:
	failures = 0
	_running_tops_out()
	_hop_chain_keeps_speed()
	_slide_down_ramp_gains()
	_slide_flat_loses()
	_overspeed_decays()
	_air_strafe_gains()
	_grave_step()
	_grave_step_slide()
	print("selfcheck: %s (%d failed)" % ["PASS" if failures == 0 else "FAIL", failures])
	return 0 if failures == 0 else 1


static func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1


static func _flat_motor(speed: float) -> NecroMotor:
	var m := NecroMotor.new(Ground.plane(Vector2.ZERO), Vector3.ZERO)
	m.vel = Vector3(0.0, 0.0, -speed)  # moving forward (-z) at yaw 0
	return m


static func _forward() -> PlayerInput:
	var inp := PlayerInput.new()
	inp.move = Vector2(0.0, 1.0)
	return inp


static func _running_tops_out() -> void:
	var m := _flat_motor(0.0)
	var inp := _forward()
	var peak: float = 0.0
	for i in 180:
		m.step(inp)
		peak = maxf(peak, m.speed())
	_check(absf(m.speed() - M.RUN_SPEED) < 1e-4 and peak <= M.RUN_SPEED + 1e-4,
		"flat running tops out at RUN_SPEED (end %.4f, peak %.4f, RUN_SPEED %.1f m/s)" % [m.speed(), peak, M.RUN_SPEED])


static func _hop_chain_keeps_speed() -> void:
	var m := _flat_motor(11.0)
	var inp := _forward()
	inp.jump_held = true
	var at_landing: PackedFloat32Array = PackedFloat32Array()
	for i in 300:
		m.step(inp)
		if m.landed_tick:
			at_landing.append(m.speed())
	var ok: bool = at_landing.size() >= 4
	for s: float in at_landing:
		ok = ok and absf(s - 11.0) < 1e-4
	_check(ok, "hop chain on flat keeps its speed across %d landings (speeds %s, start 11.0 m/s)" % [at_landing.size(), str(at_landing)])
	# Same landing, jump released: the ground run's friction must now apply.
	inp.jump_held = false
	while not m.on_ground:
		m.step(inp)
	var landed: float = m.speed()
	for i in 30:
		m.step(inp)
	_check(m.speed() < landed - 1.0 and m.speed() >= M.RUN_SPEED - 1e-4,
		"plain running after a landing applies friction (%.2f -> %.2f m/s in 0.5 s)" % [landed, m.speed()])


static func _slide_down_ramp_gains() -> void:
	var g := Ground.plane(Vector2(0.0, 0.3))  # rises toward +z, so -z is downhill (~17°)
	var m := NecroMotor.new(g, Vector3.ZERO)
	m.vel = Vector3(0.0, 0.0, -6.0)
	var inp := PlayerInput.new()
	inp.slide_held = true
	var start: float = m.speed()
	for i in 120:
		m.step(inp)
	_check(m.sliding and m.on_ground and m.speed() > start + 3.0,
		"slide down a 17° ramp ends faster (%.2f -> %.2f m/s in 2 s)" % [start, m.speed()])


static func _slide_flat_loses() -> void:
	var m := _flat_motor(10.0)
	var inp := PlayerInput.new()
	inp.slide_held = true
	for i in 60:
		m.step(inp)
	_check(m.sliding and absf(m.speed() - (10.0 - M.SLIDE_FRICTION)) < 0.01,
		"slide on flat slowly loses speed (10.00 -> %.2f m/s in 1 s, SLIDE_FRICTION %.1f m/s²)" % [m.speed(), M.SLIDE_FRICTION])


static func _overspeed_decays() -> void:
	var m := _flat_motor(26.0)
	m.pos.y = 500.0  # high in the air: only the soft cap acts
	m.on_ground = false
	m.jumped = true
	var inp := PlayerInput.new()
	var prev: float = m.speed()
	var falling: bool = true
	for i in 120:
		m.step(inp)
		falling = falling and m.speed() < prev
		prev = m.speed()
	# Expected speed after 2 s from the data: the excess over the cap shrinks by exp(-decay * t), m/s.
	var want: float = M.SOFT_SPEED_CAP + (26.0 - M.SOFT_SPEED_CAP) * exp(-M.OVERSPEED_DECAY * 2.0)
	_check(falling and m.speed() > M.SOFT_SPEED_CAP and absf(m.speed() - want) < 0.3,
		"overspeed decays toward SOFT_SPEED_CAP (26.00 -> %.2f m/s in 2 s, cap %.1f)" % [m.speed(), M.SOFT_SPEED_CAP])


static func _air_strafe_gains() -> void:
	var m := _flat_motor(9.0)
	var inp := PlayerInput.new()
	inp.jump_held = true
	inp.move = Vector2(1.0, 0.0)  # strafe right...
	var hops: int = 0
	for i in 300:
		inp.yaw -= 1.2 * M.TICK  # ...while turning the camera right
		m.step(inp)
		if m.landed_tick:
			hops += 1
	var gained: float = m.speed() - 9.0
	_check(gained > 0.5 and gained <= M.AIR_STRAFE_GAIN * float(hops + 1) + 1e-4,
		"air strafing gains speed (9.00 -> %.2f m/s over %d hops, cap %.1f per hop)" % [m.speed(), hops, M.AIR_STRAFE_GAIN])


static func _grave_step() -> void:
	var m := _flat_motor(0.0)
	var inp := _forward()
	inp.step_pressed = true
	m.step(inp)
	var inv: bool = m.invulnerable()
	inp.step_pressed = false
	inp.move = Vector2.ZERO
	for i in 20:
		m.step(inp)
	var dist: float = Vector2(m.pos.x, m.pos.z).length()
	_check(inv and dist > M.GRAVE_STEP_DISTANCE - 0.01 and dist < M.GRAVE_STEP_DISTANCE + 0.5,
		"Grave Step covers %.2f m (GRAVE_STEP_DISTANCE %.1f) with i-frames" % [dist, M.GRAVE_STEP_DISTANCE])


static func _grave_step_slide() -> void:
	var carried: float = M.GRAVE_STEP_SLIDE_CARRY * M.GRAVE_STEP_DISTANCE / M.GRAVE_STEP_TIME
	var dash_ticks: int = int(ceil(M.GRAVE_STEP_TIME / M.TICK - 1e-4))
	var grace_ticks: int = int(M.GRAVE_STEP_SLIDE_GRACE / M.TICK) - 1
	var ends: PackedFloat32Array = PackedFloat32Array()
	var ok: bool = true
	# Variant 0: slide held through the dash; 1: slide pressed late in the grace window; 2: no slide.
	for variant in 3:
		var m := _flat_motor(M.RUN_SPEED)
		var inp := _forward()
		inp.step_pressed = true
		inp.slide_held = variant == 0
		for i in dash_ticks:
			m.step(inp)
			inp.step_pressed = false
		for i in grace_ticks:
			m.step(inp)
		inp.slide_held = variant != 2
		m.step(inp)
		ends.append(m.speed())
		var prev: float = m.speed()
		for i in 120:
			m.step(inp)
			ok = ok and (variant == 2 or m.speed() < prev)
			prev = m.speed()
		if variant < 2:
			ok = ok and m.sliding and m.carries == 1 and ends[variant] > carried * 0.9 and ends[variant] <= carried + 1e-3 and prev < carried * 0.5
	ok = ok and absf(ends[2] - M.RUN_SPEED) < 0.5
	_check(ok, "Grave Step into a slide keeps the dash speed, then decays (held %.2f, late %.2f, no slide %.2f m/s; carry %.1f m/s)" % [ends[0], ends[1], ends[2], carried])
