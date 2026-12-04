## SelfCheck: asserts the movement claims of GDD §3 against NecroMotor on test
## planes (`-- --selfcheck`). Prints one PASS / FAIL line per claim and returns the
## exit code (0 = all passed, 1 = any failed).
##   1. Flat running tops out at RUN_SPEED and never passes it.
##   2. A held-jump hop chain on flat ground loses nothing on landing: only the air drag acts.
##   3. Plain running after a landing applies ground friction (speed falls toward RUN_SPEED).
##   4. Sliding down a ramp ends faster than it started.
##   5. Sliding on flat ground slowly loses speed (slide friction plus drag).
##   6. Speed drag (no cap): negligible at 16 m/s, a strafed hop's net gain shrinks as speed
##      rises, and a skilled strafing hop chain settles near the drag's balance speed.
##   7. Air strafing into a camera turn gains speed, at most AIR_STRAFE_GAIN per hop.
##   8. Grave Step covers GRAVE_STEP_DISTANCE and gives i-frames.
##   9. A Grave Step ending into a slide (held, or pressed within the grace window) keeps
##      the dash's speed, which then only decays; without slide the old speed comes back.
##  10. The Skeleton Warrior's slash cone (SkeletonWarrior.in_cone): an enemy in front within
##      reach is hit; one behind, one outside the arc and one beyond reach are not.
##  11. The Skeleton Archer's target (SkeletonArcher.pick): the nearest enemy within range of
##      the necromancer, none when every enemy is out of range.
##  12. The Bone Hounds' bite (BoneHounds.bite_targets): enemies whose bodies reach into the
##      bite radius around the landing point are bitten, ones beyond it are not; the pounce
##      path (BoneHounds.pounce_pos) leaves the post, lands on the point and comes back.
##  13. Orb Shield (OrbShieldSpell.orb_pos / touches): orbs sit evenly on the ring; an orb hits a
##      body it reaches on the ground plane within the height limit, and not one beyond either.
##  14. Soul Chains (SoulChainsSpell.chain_targets): the chain starts at the nearest enemy in range,
##      leaps to the nearest unstruck one within the leap, stops at the count or a gap, and is
##      empty when nothing is in range.
##  15. The Radiant Inquisitor's holy ground (HolyGroundKit.burns): feet on the ground inside it
##      burn; feet in the air over it, or outside it, do not.
##  16. The Banner Bearer's haste (BannerKit.haste_step): the extra step goes toward the
##      necromancer by its length and never inside the stopping distance.
##  17. The movement relics (Relics.step): Leaper's Skull fires its volley on the 5th chained hop
##      (not the 4th); Shroud of the Step bursts once per Grave Step; Sled of Ribs cuts only while
##      sliding fast and not the same enemy twice within its re-hit time; the Lodestone's Pickup
##      Radius multiplier is on while sliding and fully off after.
##  18. Unlocks (Unlocks.blocked_set, with a test weapon row, not a shipped weapon): a locked
##      unlockable weapon is blocked; unlocked and switched off it is blocked; unlocked and on it is
##      offered; an original is offered even when marked off, and SaveGame cannot switch it off.
##  19. The card draw and the relic roll never offer a blocked id (300 offers, 500 relic rolls), and
##      offer it when it is not blocked.
##  20. SaveGame: a save written and read back is the same; a corrupt file, another version and a
##      missing file all give the defaults without a crash (a scratch file outside user://).
##  21. Settings in the save: a fresh save holds SettingsData.DEFAULTS; changed settings written and
##      read back are the same; a number out of range is clamped, a wrong type gives its default, a
##      settings section of another version gives the defaults, and so does a corrupt file.
##  22. Curse Skulls (CurseSkull, GDD §15.0): pressing one adds one stack (a second press adds
##      none); a new enemy's HP and contact damage carry the HP and damage steps, an enemy alive
##      before keeps its stats; the spawn rate share and the XP and gold steps apply, and gold keeps
##      its fraction (20 coins at +15% pay 23).
##  23. Coin Jars (CoinJars.touches / smash): feet passing within the break radius on the ground
##      break a jar, also along a fast tick's path that jumps over it; feet beyond the radius, or a
##      hop high above it, do not; a broken jar spills its gold as gold pickups and stays broken.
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
	_speed_drag()
	_air_strafe_gains()
	_grave_step()
	_grave_step_slide()
	_rise_soft_cap()
	_steep_friction()
	_slash_cone()
	_archer_pick()
	_hound_bite()
	_orb_shield()
	_soul_chains()
	_holy_ground()
	_banner_haste()
	_movement_relics()
	_unlock_rules()
	_offer_filter()
	_save_round_trip()
	_settings_round_trip()
	_curse_skull()
	_coin_jars()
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
	var ok: bool = true
	# Every tick of the chain is airborne (a landing re-jumps in the same tick), and the drag
	# is exact per tick (1/v grows by SPEED_DRAG * dt), so the speed at tick n is known.
	for i in 300:
		m.step(inp)
		if m.landed_tick:
			at_landing.append(m.speed())
			ok = ok and absf(m.speed() - 1.0 / (1.0 / 11.0 + M.SPEED_DRAG * M.TICK * float(i + 1))) < 1e-3
	ok = ok and at_landing.size() >= 4
	_check(ok, "hop chain on flat loses only the drag across %d landings (start 11.0 m/s, last %.2f)" % [at_landing.size(), at_landing[-1]])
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


## Height gained in 3 s on a plane of the given grade, starting at `speed` m/s straight uphill
## with forward held (and slide, if `slide`), m.
static func _climb(grade: float, speed: float, slide: bool) -> float:
	var m := NecroMotor.new(Ground.plane(Vector2(0.0, -grade)), Vector3.ZERO)  # -z is uphill
	m.vel = Vector3(0.0, 0.0, -speed)
	var inp := _forward()
	inp.slide_held = slide
	for i in 180:
		m.step(inp)
	return m.pos.y


static func _steep_friction() -> void:
	var wall: float = M.STEEP_GRADE + 0.7  # a sheer ramp back (56°)
	var hill: float = M.STEEP_GRADE  # the steepest ground that is not braked
	var run_wall: float = _climb(wall, M.RUN_SPEED, false)
	var run_hill: float = _climb(hill, M.RUN_SPEED, false)
	var free: float = M.RUN_SPEED * hill * 3.0  # unbraked climb of the hill in 3 s, m
	# At top speed the brake is off: 0.5 s up the wall loses only what the slide itself costs.
	var m := NecroMotor.new(Ground.plane(Vector2(0.0, -wall)), Vector3.ZERO)
	m.vel = Vector3(0.0, 0.0, -40.0)
	var inp := _forward()
	inp.slide_held = true
	for i in 30:
		m.step(inp)
	_check(run_wall < 0.25 * run_hill and absf(run_hill - free) < 0.01 and m.speed() > M.STEEP_FREE_SPEED,
		"steep ground brakes a walk, not top speed (3 s up a %.2f wall: run %.1f m; up a %.2f hill %.1f m, unbraked; a 40 m/s slide still at %.1f m/s after 0.5 s)" % [wall, run_wall, hill, run_hill, m.speed()])


static func _slide_flat_loses() -> void:
	var m := _flat_motor(10.0)
	var inp := PlayerInput.new()
	inp.slide_held = true
	for i in 60:
		m.step(inp)
	# Expected from the data, tick by tick: slide friction, then the drag (1/v grows by SPEED_DRAG * dt).
	var want: float = 10.0
	for i in 60:
		want = 1.0 / (1.0 / (want - M.SLIDE_FRICTION * M.TICK) + M.SPEED_DRAG * M.TICK)
	_check(m.sliding and absf(m.speed() - want) < 0.01,
		"slide on flat slowly loses speed (10.00 -> %.2f m/s in 1 s, want %.2f; SLIDE_FRICTION %.1f m/s², SPEED_DRAG %.4f 1/m)" % [m.speed(), want, M.SLIDE_FRICTION, M.SPEED_DRAG])


## A skilled strafer's input for one tick: W plus the strafe key of the turn, the camera
## weaving ±0.4 rad around the velocity once per hop, so every hop earns AIR_STRAFE_GAIN.
static func _weave(m: NecroMotor, inp: PlayerInput, t: float) -> void:
	var ph: float = TAU * t / (2.0 * M.JUMP_SPEED / M.GRAVITY)
	inp.yaw = atan2(-m.vel.x, -m.vel.z) + 0.4 * sin(ph)
	inp.move = Vector2(1.0 if cos(ph) < 0.0 else -1.0, 1.0)


## Net speed change over one strafed hop on flat ground from speed v, m/s.
static func _hop_gain(v: float) -> float:
	var m := _flat_motor(v)
	var inp := PlayerInput.new()
	inp.jump_held = true
	var t: float = 0.0
	var start: float = v
	for i in 120:
		_weave(m, inp, t)
		m.step(inp)
		t += M.TICK
		if m.landed_tick:
			return m.speed() - start
	return 0.0


static func _speed_drag() -> void:
	# Falling high in the air from 16 m/s for one hop's air time: only the drag acts.
	var hop_time: float = 2.0 * M.JUMP_SPEED / M.GRAVITY
	var m := _flat_motor(16.0)
	m.pos.y = 500.0
	m.on_ground = false
	m.jumped = true
	var inp := PlayerInput.new()
	var ticks: int = int(round(hop_time / M.TICK))
	for i in ticks:
		m.step(inp)
	var want: float = 1.0 / (1.0 / 16.0 + M.SPEED_DRAG * M.TICK * float(ticks))
	var loss: float = 16.0 - m.speed()
	_check(absf(m.speed() - want) < 1e-3 and loss < 0.5 * M.AIR_STRAFE_GAIN,
		"drag is mild at 16 m/s (loses %.2f m/s over one hop's %.2f s, under half of AIR_STRAFE_GAIN %.1f)" % [loss, hop_time, M.AIR_STRAFE_GAIN])
	var g12: float = _hop_gain(12.0)
	var g20: float = _hop_gain(20.0)
	var g28: float = _hop_gain(28.0)
	_check(g12 > g20 and g20 > g28 and g12 <= M.AIR_STRAFE_GAIN + 1e-4,
		"a strafed hop gains less the faster you go (12: %+.2f, 20: %+.2f, 28: %+.2f m/s per hop)" % [g12, g20, g28])
	# Five minutes of perfect strafing hops from running speed: bounded near the speed where
	# one hop's drag loss equals AIR_STRAFE_GAIN.
	var balance: float = sqrt(M.AIR_STRAFE_GAIN / (M.SPEED_DRAG * hop_time))
	m = _flat_motor(M.RUN_SPEED)
	inp.jump_held = true
	var t: float = 0.0
	var at_4min: float = 0.0
	for i in 5 * 3600:
		_weave(m, inp, t)
		m.step(inp)
		t += M.TICK
		if i == 4 * 3600:
			at_4min = m.speed()
	_check(m.speed() < balance * 1.05 and m.speed() > balance * 0.9 and absf(m.speed() - at_4min) < 0.5,
		"a perfect strafing hop chain is bounded (%.2f m/s after 5 min, %.2f after 4; balance %.2f m/s)" % [m.speed(), at_4min, balance])


## Height gained (m) by a motor thrown straight up at `vy` m/s from high in the air.
static func _rise(vy: float) -> float:
	var m := _flat_motor(0.0)
	m.pos.y = 500.0  # high in the air: the ground never interferes
	m.on_ground = false
	m.jumped = true
	m.vel.y = vy
	var inp := PlayerInput.new()
	while m.vel.y > 0.0:
		m.step(inp)
	return m.pos.y - 500.0


static func _rise_soft_cap() -> void:
	var launch: float = 40.0  # m/s upward, a dash-speed crest launch
	var high: float = _rise(launch)
	var jump: float = _rise(M.JUMP_SPEED)
	var free_jump: float = M.JUMP_SPEED * M.JUMP_SPEED / (2.0 * M.GRAVITY)  # apex with gravity alone, m
	var free_launch: float = launch * launch / (2.0 * M.GRAVITY)
	_check(absf(jump - free_jump) < 0.3 and high < 0.25 * free_launch and high > jump,
		"vertical soft cap: a %.0f m/s launch rises %.1f m (uncapped %.0f m), a jump still %.2f m" % [launch, high, free_launch, jump])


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
			ok = ok and m.sliding and m.carries == 1 and ends[variant] > carried * 0.9 and ends[variant] <= carried + 1e-3 and prev < carried - M.SLIDE_FRICTION * 2.0
	ok = ok and absf(ends[2] - M.RUN_SPEED) < 0.5
	_check(ok, "Grave Step into a slide keeps the dash speed, then decays (held %.2f, late %.2f, no slide %.2f m/s; carry %.1f m/s)" % [ends[0], ends[1], ends[2], carried])


static func _slash_cone() -> void:
	var o := Vector3(1.0, 0.3, 2.0)  # a warrior's post
	var f := Vector2(0.0, -1.0)  # facing -z
	var cone := func(p: Vector3) -> bool: return SkeletonWarrior.in_cone(o, f, 2.6, 0.9, p)
	var ahead: bool = cone.call(o + Vector3(0.0, 0.6, -2.0))
	var aside: bool = cone.call(o + Vector3(0.9, 0.6, -1.5))  # ~31° off the facing: inside 0.9 rad
	var behind: bool = cone.call(o + Vector3(0.0, 0.6, 1.5))
	var wide: bool = cone.call(o + Vector3(2.0, 0.6, -0.5))  # ~76° off the facing
	var far: bool = cone.call(o + Vector3(0.0, 0.6, -3.0))
	var on_post: bool = cone.call(o)
	_check(ahead and aside and on_post and not behind and not wide and not far,
			"warrior slash cone hits in front (ahead %s, aside %s, on post %s) and misses behind %s, wide %s, far %s" % [ahead, aside, on_post, behind, wide, far])


## A swarm on flat ground holding one enemy (body radius 0.5 m, centre 0.9 m up) at each (x, z).
static func _swarm(points: Array[Vector2]) -> EnemySwarm:
	var g := Ground.plane(Vector2.ZERO)
	var sw := EnemySwarm.new()
	for q: Vector2 in points:
		sw.spawn(0, q.x, q.y, 100.0, 0.0, 0.0, 0.5, 0.9, g)
	sw.grid.build(sw.xs, sw.zs, sw.alive)
	return sw


static func _archer_pick() -> void:
	var sw: EnemySwarm = _swarm([Vector2(9.0, 0.0), Vector2(0.0, -5.0), Vector2(30.0, 0.0)])
	var c := Vector3(0.0, 0.9, 0.0)  # the necromancer's body centre
	var near: int = SkeletonArcher.pick(sw, c, 18.0)
	var short: int = SkeletonArcher.pick(sw, c, 4.0)
	var lone: EnemySwarm = _swarm([Vector2(30.0, 0.0)])
	var none: int = SkeletonArcher.pick(lone, c, 18.0)
	_check(sw.zs[near] == -5.0 and short == -1 and none == -1,
			"archer picks the nearest enemy in range (z %.1f), none when out of range (%d, %d)" % [sw.zs[near], short, none])


static func _hound_bite() -> void:
	# Landing at (0, 0.9, 0), bite radius 1.0 m: bodies (radius 0.5) reach in up to 1.5 m away.
	var sw: EnemySwarm = _swarm([Vector2(0.0, 0.0), Vector2(1.2, 0.0), Vector2(0.0, -1.45), Vector2(1.6, 0.0), Vector2(-3.0, 0.0)])
	var out := PackedInt32Array()
	BoneHounds.bite_targets(sw, Vector3(0.0, 0.9, 0.0), 1.0, out)
	var got: Array[float] = []
	for i: int in out:
		got.append(absf(sw.xs[i]) + absf(sw.zs[i]))
	got.sort()
	var bite_ok: bool = got.size() == 3 and is_zero_approx(got[0]) and is_equal_approx(got[1], 1.2) and is_equal_approx(got[2], 1.45)
	var post := Vector3(2.0, 0.3, 0.0)
	var at := Vector3(6.0, 0.9, 0.0)
	var path_ok: bool = BoneHounds.pounce_pos(post, at, 0.0, 0.9).is_equal_approx(post) \
			and BoneHounds.pounce_pos(post, at, 0.5, 0.9).is_equal_approx(at) \
			and BoneHounds.pounce_pos(post, at, 1.0, 0.9).is_equal_approx(post) \
			and BoneHounds.pounce_pos(post, at, 0.25, 0.9).y > lerpf(post.y, at.y, 0.5) + 0.8
	_check(bite_ok and path_ok, "hound bite hits the bodies reaching the landing (%s) and not beyond; pounce path out, land, back %s" % [str(got), path_ok])


static func _orb_shield() -> void:
	var c := Vector3(0.0, 0.9, 0.0)
	var o0: Vector3 = OrbShieldSpell.orb_pos(c, 2.0, 0.0, 0, 4)
	var o1: Vector3 = OrbShieldSpell.orb_pos(c, 2.0, 0.0, 1, 4)
	var ring_ok: bool = o0.is_equal_approx(Vector3(2.0, 0.9, 0.0)) and o1.is_equal_approx(Vector3(0.0, 0.9, 2.0))
	var t := func(p: Vector3) -> bool: return OrbShieldSpell.touches(o0, p, 0.45, 0.55, 1.6)
	var hit: bool = t.call(Vector3(2.9, 0.9, 0.0))  # 0.9 m off: within 0.55 + 0.45
	var hit_low: bool = t.call(Vector3(2.0, -0.5, 0.3))  # 1.4 m below: inside the height limit
	var miss_far: bool = t.call(Vector3(3.1, 0.9, 0.0))
	var miss_high: bool = t.call(Vector3(2.0, 2.7, 0.0))  # 1.8 m above
	_check(ring_ok and hit and hit_low and not miss_far and not miss_high,
			"orb shield ring %s, hits a body in reach (%s, low %s), misses beyond (%s) and far above (%s)" % [ring_ok, hit, hit_low, miss_far, miss_high])


static func _soul_chains() -> void:
	var sw: EnemySwarm = _swarm([Vector2(3.0, 0.0), Vector2(6.0, 0.0), Vector2(9.5, 0.0), Vector2(20.0, 0.0), Vector2(-5.0, 0.0)])
	var from := Vector3(0.0, 0.9, 0.0)
	var out := PackedInt32Array()
	SoulChainsSpell.chain_targets(sw, from, 14.0, 4.0, 10, out)
	var xs: Array[float] = []
	for i: int in out:
		xs.append(sw.xs[i])
	var gap_ok: bool = xs == [3.0, 6.0, 9.5]  # 9.5 -> 20 is too far; -5 is 8 m from the nearest struck one
	SoulChainsSpell.chain_targets(sw, from, 14.0, 4.0, 2, out)
	var count_ok: bool = out.size() == 2
	SoulChainsSpell.chain_targets(sw, from, 2.0, 4.0, 10, out)
	var none_ok: bool = out.is_empty()
	_check(gap_ok and count_ok and none_ok, "soul chains leap nearest-first and stop at a gap (%s), at the count (%s), none out of range (%s)" % [str(xs), count_ok, none_ok])


static func _holy_ground() -> void:
	var b := func(p: Vector3) -> bool: return HolyGroundKit.burns(p, 0.0, 1.0, 1.0, 2.8, 0.5)
	var inside: bool = b.call(Vector3(2.5, 0.0, 1.0))
	var sliding: bool = b.call(Vector3(1.0, 0.1, 3.0))
	var air: bool = b.call(Vector3(1.0, 1.2, 1.0))
	var out: bool = b.call(Vector3(4.0, 0.0, 1.0))
	_check(inside and sliding and not air and not out, "holy ground burns grounded feet inside (%s, edge %s), not a hop over it (%s) or outside (%s)" % [inside, sliding, air, out])


static func _banner_haste() -> void:
	var a: Vector2 = BannerKit.haste_step(Vector2(10.0, 0.0), Vector2.ZERO, 0.5, 0.6)
	var b: Vector2 = BannerKit.haste_step(Vector2(0.9, 0.0), Vector2.ZERO, 0.5, 0.6)
	var c: Vector2 = BannerKit.haste_step(Vector2(0.5, 0.0), Vector2.ZERO, 0.5, 0.6)
	_check(a.is_equal_approx(Vector2(9.5, 0.0)) and b.is_equal_approx(Vector2(0.6, 0.0)) and c.is_equal_approx(Vector2(0.5, 0.0)),
			"banner haste steps toward the necromancer (%s), stops at the stopping distance (%s), never pulls inside it (%s)" % [a, b, c])


static func _movement_relics() -> void:
	var RD := preload("res://scripts/data/relic_data.gd")
	var S := preload("res://scripts/data/stat_data.gd")
	var sim := Sim.new(1)
	var p: Vector3 = sim.motor.pos
	var k: int = sim.spawner.kind_index("footman")
	sim.spawner.spawn_at(sim, k, Vector2(p.x + 0.8, p.z), 100.0)
	sim.swarm.grid.build(sim.swarm.xs, sim.swarm.zs, sim.swarm.alive)
	for id: String in ["leapers_skull", "step_shroud", "sled_ribs", "lodestone"]:
		sim.relics.grant(sim, Relics.index_of(id))
	var dt: float = MovementData.TICK
	var fired0: int = sim.shots.fired
	sim.motor.hops_total = 4
	sim.relics.step(sim, dt)
	var no_volley: bool = sim.shots.fired == fired0
	sim.motor.hops_total = 5
	sim.relics.step(sim, dt)
	var volley: bool = sim.shots.fired == fired0 + RD.LEAPER_BOLTS and sim.relics.volleys == 1
	sim.motor.steps_used = 1
	sim.relics.step(sim, dt)
	sim.relics.step(sim, dt)
	var burst: bool = sim.relics.step_bursts == 1
	var base_pick: float = sim.stats.value(S.Stat.PICKUP_RADIUS)
	sim.motor.vel = Vector3(15.0, 0.0, 0.0)
	sim.relics.step(sim, dt)  # fast, not sliding: no cut
	var no_cut: bool = sim.relics.sled_cuts == 0
	sim.motor.sliding = true
	sim.relics.step(sim, dt)
	sim.relics.step(sim, dt)  # same enemy within SLED_REHIT: one cut
	var cut: bool = sim.relics.sled_cuts == 1
	var magnet: bool = is_equal_approx(sim.stats.value(S.Stat.PICKUP_RADIUS), base_pick * RD.LODESTONE_MULT)
	sim.motor.sliding = false
	sim.relics.step(sim, dt)
	var magnet_off: bool = is_equal_approx(sim.stats.value(S.Stat.PICKUP_RADIUS), base_pick)
	_check(no_volley and volley and burst and no_cut and cut and magnet and magnet_off,
			"movement relics: skull volley on the 5th hop (4th %s, 5th %s), one step burst %s, sled cuts only sliding (%s, %s), lodestone on %s / off %s" % [no_volley, volley, burst, no_cut, cut, magnet, magnet_off])


static func _unlock_rules() -> void:
	var rows: Array = [{"id": "ach_test", "name": "Test", "kind": "weapon", "target": "test_weapon", "type": "kills", "value": 10, "text": "test"}]
	var originals: Array = ["shadow_bolt"]
	var locked: bool = Unlocks.blocked_set(rows, {}, {}, originals).has("test_weapon")
	var off: bool = Unlocks.blocked_set(rows, {"ach_test": true}, {"test_weapon": true}, originals).has("test_weapon")
	var on: bool = not Unlocks.blocked_set(rows, {"ach_test": true}, {}, originals).has("test_weapon")
	var orig: bool = not Unlocks.blocked_set(rows, {}, {"shadow_bolt": true}, originals).has("shadow_bolt")
	var sg := SaveGame.new()
	sg.set_weapon_on("shadow_bolt", false)
	var orig_save: bool = sg.weapon_on("shadow_bolt") and sg.weapon_off.is_empty()
	var met: bool = Unlocks.newly_met(rows, {"kills": 10}, {}).size() == 1 and Unlocks.newly_met(rows, {"kills": 9}, {}).is_empty() \
			and Unlocks.newly_met(rows, {"kills": 50}, {"ach_test": true}).is_empty()
	_check(locked and off and on and orig and orig_save and met,
			"unlocks: locked blocked %s, unlocked+off blocked %s, unlocked+on offered %s, original never off (%s, save %s), conditions met at the value %s" % [locked, off, on, orig, orig_save, met])


## True if any of `n` card offers on a fresh Sim with this blocked set shows a new-weapon or new-tome card for `id`.
static func _offered(blocked: Dictionary, id: String, n: int) -> bool:
	var sim := Sim.new(3)
	sim.blocked = blocked
	for k in n:
		for c: Dictionary in sim.level_ups._roll(sim):
			if c["id"] == id and String(c["type"]).ends_with("_new"):
				return true
	return false


static func _offer_filter() -> void:
	var weapon_seen: bool = _offered({}, "orb_shield", 300)
	var weapon_blocked: bool = _offered({"orb_shield": true}, "orb_shield", 300)
	var tome_seen: bool = _offered({}, "curse", 300)
	var tome_blocked: bool = _offered({"curse": true}, "curse", 300)
	var sim := Sim.new(4)
	var skull: int = Relics.index_of("leapers_skull")
	sim.blocked = {"leapers_skull": true}
	var relic_blocked: bool = false
	for k in 500:
		relic_blocked = relic_blocked or sim.relics.roll(sim) == skull
	sim.blocked = {}
	var relic_seen: bool = false
	for k in 500:
		relic_seen = relic_seen or sim.relics.roll(sim) == skull
	_check(weapon_seen and not weapon_blocked and tome_seen and not tome_blocked and relic_seen and not relic_blocked,
			"offers: a blocked weapon / tome / relic is never offered (%s, %s, %s), and offered when open (%s, %s, %s)" % [weapon_blocked, tome_blocked, relic_blocked, weapon_seen, tome_seen, relic_seen])


static func _save_round_trip() -> void:
	var p: String = OS.get_cache_dir().path_join("necropathy2_selfcheck_save.cfg")
	var a := SaveGame.new()
	a.path = p
	a.earned = {"ach_kills": true}
	a.best = {"kills": 640, "level": 22}
	a.weapon_off = {"test_weapon": true}
	var wrote: bool = a.save()
	var b: SaveGame = SaveGame.load_from(p)
	var same: bool = wrote and b.earned == a.earned and b.best == a.best and b.weapon_off == a.weapon_off
	print("(the next ConfigFile parse ERROR is expected: the corrupt-file check)")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("[meta\nversion = = ][[ not a config \u0000")
	f.close()
	var c: SaveGame = SaveGame.load_from(p)
	var corrupt_ok: bool = c.earned.is_empty() and c.best.is_empty() and c.weapon_off.is_empty()
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", 999)
	cf.set_value("earned", "ach_kills", true)
	cf.save(p)
	var d: SaveGame = SaveGame.load_from(p)
	var version_ok: bool = d.earned.is_empty()
	SaveGame.erase(p)
	var e: SaveGame = SaveGame.load_from(p)
	var missing_ok: bool = e.earned.is_empty() and not FileAccess.file_exists(p)
	_check(same and corrupt_ok and version_ok and missing_ok,
			"save: round trip %s, corrupt file -> defaults %s, other version -> defaults %s, missing -> defaults %s" % [same, corrupt_ok, version_ok, missing_ok])


static func _settings_round_trip() -> void:
	const SET := preload("res://scripts/data/settings_data.gd")
	var p: String = OS.get_cache_dir().path_join("necropathy2_selfcheck_settings.cfg")
	var fresh_ok: bool = SaveGame.new().settings == SET.DEFAULTS
	var a := SaveGame.new()
	a.path = p
	a.settings["music"] = 0.25
	a.settings["sensitivity"] = 2.5
	a.settings["invert_y"] = true
	a.settings["fov"] = 64.0
	a.settings["models"] = false
	var wrote: bool = a.save()
	var b: SaveGame = SaveGame.load_from(p)
	var same: bool = wrote and b.settings == a.settings
	var cf := ConfigFile.new()
	cf.set_value("settings", "version", SET.VERSION)
	cf.set_value("settings", "fov", 500.0)
	cf.set_value("settings", "sfx", -3)
	cf.set_value("settings", "invert_y", "yes")
	cf.save(p)
	var c: SaveGame = SaveGame.load_from(p)
	var clamp_ok: bool = is_equal_approx(float(c.settings["fov"]), float(SET.RANGES["fov"][1])) and float(c.settings["sfx"]) == 0.0 \
			and c.settings["invert_y"] == SET.DEFAULTS["invert_y"] and c.settings["music"] == SET.DEFAULTS["music"]
	cf.set_value("settings", "version", SET.VERSION + 1)
	cf.save(p)
	var version_ok: bool = SaveGame.load_from(p).settings == SET.DEFAULTS
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("[settings\nversion = = ][[ \u0000")
	f.close()
	print("(the next ConfigFile parse ERROR is expected: the corrupt settings check)")
	var corrupt_ok: bool = SaveGame.load_from(p).settings == SET.DEFAULTS
	SaveGame.erase(p)
	_check(fresh_ok and same and clamp_ok and version_ok and corrupt_ok,
			"settings: defaults %s, round trip %s, clamp / wrong type %s, other version -> defaults %s, corrupt -> defaults %s" % [fresh_ok, same, clamp_ok, version_ok, corrupt_ok])


static func _curse_skull() -> void:
	var PD := preload("res://scripts/data/poi_data.gd")
	var sim := Sim.new(5)
	var skull: CurseSkull = null
	for o: MapObject in sim.objects:
		if o is CurseSkull:
			skull = o
			break
	_check(skull != null, "curse skulls are placed on the map")
	if skull == null:
		return
	var k: int = sim.spawner.kind_index("recruit")
	var before: int = sim.spawner.spawn_at(sim, k, Vector2(30.0, 30.0))
	var hp0: float = sim.swarm.hp[before]
	var dps0: float = sim.swarm.dps[before]
	skull.interact(sim)
	skull.interact(sim)
	_check(sim.curses == 1 and skull.used and skull.radius == 0.0 and skull.alive, "a curse skull adds one stack once and stays (used)")
	var after: int = sim.spawner.spawn_at(sim, k, Vector2(32.0, 30.0))
	_check(is_equal_approx(sim.swarm.hp[after], hp0 * (1.0 + PD.CURSE_HP_STEP)) and is_equal_approx(sim.swarm.dps[after], dps0 * (1.0 + PD.CURSE_DAMAGE_STEP)),
			"a new enemy carries the curse's HP and damage steps")
	_check(sim.swarm.hp[before] == hp0 and sim.swarm.dps[before] == dps0, "an enemy alive before the curse keeps its stats")
	_check(is_equal_approx(CurseSkull.spawn_add(3), 3.0 * PD.CURSE_SPAWN_STEP), "curse spawn steps add up")
	var xp0: float = sim.xp_total
	sim.collect(Pickups.CRYSTAL, 1.0)
	_check(is_equal_approx(sim.xp_total - xp0, 1.0 + PD.CURSE_REWARD_STEP), "a crystal pays the curse's XP step")
	var g0: int = sim.gold
	for i in 20:
		sim.collect(Pickups.GOLD, 1.0)
	_check(sim.gold - g0 == int(20.0 * (1.0 + PD.CURSE_REWARD_STEP) + 0.0001), "gold pays the curse's step and keeps its fraction")


static func _coin_jars() -> void:
	var PD := preload("res://scripts/data/poi_data.gd")
	var jar := Vector3(10.0, 0.0, 10.0)
	_check(CoinJars.touches(jar + Vector3(0.5, 0.0, 0.0), jar + Vector3(0.5, 0.0, 0.0), jar), "a jar breaks under feet within its radius")
	_check(CoinJars.touches(jar + Vector3(-2.0, 0.0, 0.2), jar + Vector3(2.0, 0.0, 0.2), jar), "a fast tick's path through a jar breaks it")
	_check(not CoinJars.touches(jar + Vector3(PD.JAR_BREAK_RADIUS + 0.2, 0.0, 0.0), jar + Vector3(PD.JAR_BREAK_RADIUS + 0.2, 0.0, 1.0), jar), "a jar beyond the radius stands")
	_check(not CoinJars.touches(jar + Vector3(0.0, PD.JAR_BREAK_HEIGHT + 0.5, 0.0), jar + Vector3(0.1, PD.JAR_BREAK_HEIGHT + 0.5, 0.0), jar), "a hop high over a jar misses it")
	var sim := Sim.new(5)
	var jars := CoinJars.new()
	jars.add(jar, 3)
	var lying: int = sim.pickups.count
	jars.smash(sim, 0)
	var spilled: float = 0.0
	for i in sim.pickups.alive.size():
		if sim.pickups.alive[i] == 1 and sim.pickups.kind[i] == Pickups.GOLD:
			spilled += sim.pickups.value[i]
	_check(sim.pickups.count - lying == 3 and is_equal_approx(spilled, 3.0) and jars.alive[0] == 0 and jars.broken == 1, "a broken jar spills its gold as pickups")
