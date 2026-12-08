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
##  9b. Walls (ground past WALL_GRADE_LO): a standing start slides down; holding jump and forward
##      gains no height (no hop); a fast slide up rides about as high as its speed allows and comes
##      back with no sawtooth in its speed; on the rim even ~48 m/s does not reach the top (the
##      disc's clamp never acts); walking, hopping and sliding on rideable grades never see a wall.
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
##  22. Feature rides (MapGen's shapes on a hill-free Ground, the motor sliding with no other input):
##      every downhill feature (ramp, line, half-pipe straight and carving, rollers, hill) ends faster
##      than it began; line and half-pipe kickers and the gap launch (the gap is cleared); a
##      quarter-pipe sends the rider back out; a bowl entered at speed is left through its exit lane.
##      Prints entry / exit speed and air time per feature.
##  23. Stages (owner Dec 4, 2026): the boss's death opens a portal at the Boss Gate; stepping in during
##      the Reckoning takes the run to stage 2 with the build kept (level, XP, weapons, tomes, relics,
##      gold, max HP; PORTAL_HEAL healed), the clock back to 10:00, the Reckoning escaped, the enemies
##      cleared and a new map and objects; the last stage's portal ends the run in victory.
##  21. Settings in the save: a fresh save holds SettingsData.DEFAULTS; changed settings written and
##      read back are the same; a number out of range is clamped, a wrong type gives its default, a
##      settings section of another version gives the defaults, and so does a corrupt file.
##  22. Curse Skulls (CurseSkull, GDD §15.0): pressing one adds one stack (a second press adds
##      none); a new enemy's HP and contact damage carry the HP and damage steps, an enemy alive
##      before keeps its stats; the spawn rate share and the XP and gold steps apply, and gold keeps
##      its fraction (20 coins at +15% pay 23).
##  24. Level caps (GDD §15.0 "Levels to 50 and 99"): a weapon's Lv 9 takes the first step of its
##      "beyond" cycle; it reaches Lv 50 with every count and interval held to its limit, and Lv 51 is
##      refused; a step on a stat at its limit gives the damage step instead. A tome reaches Lv 99 with
##      the smaller step past Lv 5 and Lv 100 is refused; Attack Speed, Ghost Count and Pickup Radius stop
##      at their StatData.CAP; the Tome of the Shade stops at Lv 5; a capped tome is never offered.
##  25. Evolutions (GDD §15.0 "Evolutions: Ready and Mastered"): Ready (Lv 8 + tome Lv 5) and Mastered
##      (Lv 15 + tome Lv 10) are detected; a Mastered weapon puts exactly one gold Evolve card on every
##      offer (two Mastered: still one), and taking it evolves that weapon; an altar's won challenge with
##      two Ready weapons offers a card screen of both and evolves exactly the one chosen, a failed one
##      (left the ring) evolves none and goes cold; a free coffin costs nothing, does not raise the price,
##      and evolves the first Ready weapon (else gives a relic); the miniboss and the boss drop one each,
##      the boss's beside the portal.
##  23. Coin Jars (CoinJars.touches / smash): feet passing within the break radius on the ground
##      break a jar, also along a fast tick's path that jumps over it; feet beyond the radius, or a
##      hop high above it, do not; a broken jar spills its gold as gold pickups and stays broken.
##  24. Boss strikes (BossKit, GDD §15.0 "Marshal Vael and Seraphine"): Marshal Vael's Arrow Storm lane
##      hurts the necromancer inside it only once its warning has run out, and not one standing beside it;
##      a beam (BossKit.in_lane) hits feet on the ground along its line, not beside it nor feet hopping
##      over it; a Judgment (BossKit.judged) hits inside the judged ground but not in a safe disc nor
##      outside it; the Last Light's ring (BossKit.outside_wall) burns grounded feet outside it only.
##  26. The six M2 spells (GDD §15.0 "Six more spells"): Flaming Sword's arc (in_arc) cuts ahead within
##      reach and the half-angle, not beside, behind, beyond or far above; Death Ray's sweep (swept) hits a
##      body whose bearing it passed (with the beam's width), not one ahead of it nor out of reach; a
##      meteor (in_strike) hits inside its circle only, and PackFinder picks the densest pack; a plague
##      cloud (in_cloud) and Wither's field (in_aura) hit inside only; Wither's vulnerable multiplier is
##      applied exactly once per hit by another weapon (a held Wither in a Sim: 100 -> 115, a second hit
##      the same, its own tick not raised, an enemy outside not raised); Soul Siphon's tether holds in
##      reach only, its heal bucket never holds more than heal_cap × HEAL_BUCKET_S, and a drain heals no
##      more than the bucket.
##  26. Meta save (GDD §15.0 "Meta: ..."): the version-2 round trip (Soul Ash, Ossuary levels, totals,
##      Codex, character); a version-1 file migrates keeping its unlocks, bests, switches and settings.
##  27. Soul Ash and the Ossuary: the earn formula line by line (none when cheated); buying spends the
##      price, a too-poor buy and a buy past the top level are refused; Refund all returns every Soul Ash.
##  28. Quests: run and lifetime conditions, progress, every row well formed and unique, the unlock rows
##      are quests, Soul Ash and character rewards never enter the blocked set, the counters exist.
##  29. Characters: the Gravecaller's loadout is the baseline run; every row starts with a real weapon (a
##      missing one takes its fallback); the Houndmaster's extra hound; the Bone Oracle's speed damage
##      comes and goes through RunStats; Ossuary levels reach the loadout.
##  31. World content (GDD §15.0 "World content"): the Censer Angel hovers out of the ground strikes' reach, swoops
##      down its lane low enough to hit a necromancer standing in it and climbs back; a shot reaches it in the air;
##      zealot packs come out tight; the Shieldbearer's front lets only `block` through from ahead, all from behind or
##      with no origin, and its shield turns at its rate; a Challenge Cairn's pack is marked and its death pays one
##      relic; a Soul Bell sets every lying crystal flying and they arrive; the Ferryman's offers are the same for the
##      same seed, priced by rarity and stage, a buy pays and grants and reopens without it, a too-dear pick does
##      nothing, Leave sends him away; every Dec 7 relic's hook acts with its copies (and its cap where it has one).
##  32. Acts (GDD §15.0 "Acts: Act II, the Black Tide"): every act's stages, bosses, minibosses and timeline kinds
##      exist; the composed rows carry the position's and the act's multipliers; Act I keeps its stage seeds; an
##      Act II run reads its own timeline and its "@miniboss"; Act II is locked until "Act I Ended" is earned, which
##      only an Act I victory meets; "Defeat Sir Alaric" ignores another boss; the version-3 save keeps the act and a
##      version-2 file migrates to Act I with everything kept; the Maelstrom's gate is at its whirlpool's heart and
##      the start on the ring; the Cove's lines start at the cliffs heading in; the trench and the whirlpool ride
##      (entry / exit speeds printed) and no rideable face of theirs is a wall.
##  30. Reroll / Banish / Skip: the same seed and the same uses give the same offers, one charge each, a
##      banished item is never offered again, nothing happens without a charge.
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
	_walls()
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
	_feature_rides()
	_stages()
	_curse_skull()
	_coin_jars()
	_boss_strikes()
	_level_caps()
	_evolution_routes()
	_m2_spells()
	_class_rows()
	_mage_aim()
	_ghost_paths()
	_stomp_and_freeze()
	_rogue_lane()
	_wraith_shatter()
	_synergies()
	_meta_save()
	_meta_ash_and_shop()
	_meta_quests()
	_meta_characters()
	_meta_charges()
	_world_kinds()
	_world_pois()
	_world_relics()
	_class2_rows()
	_banshee_weak()
	_spawn_hold()
	_powder_bomber()
	_succubus_charm()
	_mender_heal()
	_release_point()
	_synergies2()
	_last_six_spells()
	_sword_turns()
	_act_rows()
	_act_unlock_and_quests()
	_act_save()
	_act_maps()
	_act_rides()
	_knockback()
	_shield_origins()
	_tide_kinds()
	_tide_bosses()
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
	# At top speed the brake is off: 0.25 s up the steepest face that is not yet a wall (walls cap the
	# rise instead, _walls()) loses only what the slide itself costs.
	var steep: float = M.WALL_GRADE_LO - 0.02
	var m := NecroMotor.new(Ground.plane(Vector2(0.0, -steep)), Vector3.ZERO)
	m.vel = Vector3(0.0, 0.0, -40.0)
	var inp := _forward()
	inp.slide_held = true
	for i in 15:
		m.step(inp)
	_check(run_wall < 0.25 * run_hill and absf(run_hill - free) < 0.01 and m.speed() > M.STEEP_FREE_SPEED,
		"steep ground brakes a walk, not top speed (3 s up a %.2f wall: run %.1f m; up a %.2f hill %.1f m, unbraked; a 40 m/s slide up a %.2f face still at %.1f m/s after 0.25 s)" % [wall, run_wall, hill, run_hill, steep, m.speed()])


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


## A hill-free world Ground holding one feature of `kind` at the origin heading +x (mid-range sizes from a fixed seed).
static func _feature_ground(kind: String) -> Ground:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var g := Ground.new()
	g.hills = []
	g.features = [MapGen._make(kind, {}, rng, Vector2.ZERO, 0.0)]
	g.build_index()
	return g


## Slides a motor from (x, z) along `heading` at `speed` m/s for `seconds` (slide held, facing the
## velocity, `carve` = a steady sideways lean rad, `fwd` = forward held too); returns entry, exit and peak speed, air time and
## the farthest along-x point reached, plus the end position.
static func _ride(g: Ground, x: float, z: float, heading: float, speed: float, seconds: float, carve: float = 0.0, fwd: bool = false) -> Dictionary:
	var m := NecroMotor.new(g, Vector3(x, 0.0, z))
	m.vel = Vector3(cos(heading), 0.0, sin(heading)) * speed
	var inp := PlayerInput.new()
	inp.slide_held = true
	var air: float = 0.0
	var peak: float = speed
	var far: float = x
	var top: float = m.pos.y
	for i in int(seconds / M.TICK):
		var v := Vector2(m.vel.x, m.vel.z)
		if v.length() > 0.1:
			inp.yaw = atan2(-v.x, -v.y)
		inp.move = Vector2(signf(carve), 0.0) if carve != 0.0 and m.on_ground else (Vector2(0.0, 1.0) if fwd else Vector2.ZERO)
		m.step(inp)
		if not m.on_ground:
			air += M.TICK
		peak = maxf(peak, m.speed())
		far = maxf(far, m.pos.x)
		top = maxf(top, m.pos.y)
	return {"entry": speed, "exit": m.speed(), "peak": peak, "air": air, "far": far, "end": m.pos, "top": top, "vel": m.vel}


static func _feature_rides() -> void:
	var lines := PackedStringArray()
	var ok: bool = true
	# Downhill channels: start on the top at 12 m/s, ride to past the bottom.
	for kind: String in ["ramp", "line", "halfpipe", "rollers"]:
		var g: Ground = _feature_ground(kind)
		var f: Dictionary = g.features[0]
		var to: float = float(f["length"]) + 25.0
		var r: Dictionary = _ride(g, 0.0, 0.0, 0.0, 12.0, to / 15.0)
		var good: bool = r["exit"] > r["entry"] and (not f.has("kick") or r["air"] > 0.3)
		ok = ok and good
		lines.append("%s %.1f -> %.1f m/s (peak %.1f, air %.2f s)%s" % [kind, r["entry"], r["exit"], r["peak"], r["air"], "" if good else " FAIL"])
	# Carving down the half-pipe: start on its floor heading 0.5 rad off the axis, wall to wall.
	var gp: Ground = _feature_ground("halfpipe")
	var rc: Dictionary = _ride(gp, 0.0, 0.0, 0.5, 14.0, 5.0)
	var carve_ok: bool = rc["exit"] > rc["entry"] and (rc["end"] as Vector3).x > float(gp.features[0]["length"]) * 0.5
	ok = ok and carve_ok
	lines.append("halfpipe carving %.1f -> %.1f m/s, %.0f m down (top %.1f m)%s" % [rc["entry"], rc["exit"], (rc["end"] as Vector3).x, rc["top"], "" if carve_ok else " FAIL"])
	# The hill: from its crest at 6 m/s down its long axis.
	var gh: Ground = _feature_ground("hill")
	var rh: Dictionary = _ride(gh, 0.0, 0.0, 0.0, 6.0, 6.0)
	var hill_ok: bool = rh["exit"] > 12.0
	ok = ok and hill_ok
	lines.append("hill %.1f -> %.1f m/s%s" % [rh["entry"], rh["exit"], "" if hill_ok else " FAIL"])
	# The gap: approach at 22 m/s, the kicker launches, the landing is reached.
	var gg: Ground = _feature_ground("gap")
	var fg: Dictionary = gg.features[0]
	var rg: Dictionary = _ride(gg, -12.0, 0.0, 0.0, 22.0, 3.0)
	var clear: float = float(fg["kick_len"]) + float(fg["gap"]) * 0.75  # past the pit, onto the knuckle or the landing
	var gap_ok: bool = rg["air"] > 0.4 and rg["far"] > clear and rg["exit"] > 10.0
	ok = ok and gap_ok
	lines.append("gap %.1f -> %.1f m/s (air %.2f s, cleared %s)%s" % [rg["entry"], rg["exit"], rg["air"], rg["far"] > clear, "" if gap_ok else " FAIL"])
	# The quarter-pipe: in at 14 m/s, up the curve onto its wall and back out the way it came (slower,
	# the slide stalls on the curve's lower, rideable part and stands there); at 30 m/s off the lip,
	# over the deck and down its back.
	var gq: Ground = _feature_ground("quarter")
	var rq: Dictionary = _ride(gq, -15.0, 0.0, 0.0, 14.0, 4.0)
	var ro: Dictionary = _ride(gq, -15.0, 0.0, 0.0, 30.0, 4.0)
	var q_ok: bool = (rq["vel"] as Vector3).x < -4.0 and rq["top"] > 2.0 and ro["air"] > 0.3 and (ro["end"] as Vector3).x > float(gq.features[0]["b"].x) - 5.0
	ok = ok and q_ok
	lines.append("quarter %.1f in, %.1f m/s back out (top %.1f m); %.1f in, over the lip (air %.2f s), %.1f m/s down the back%s" % [rq["entry"], rq["exit"], rq["top"], ro["entry"], ro["air"], ro["exit"], "" if q_ok else " FAIL"])
	# The bowl: dropped into at 16 m/s from the far side, forward held, out through the exit lane (toward +x):
	# the slide dies on the lane (the fall into a flat floor is lost), and the run walks out (nothing is trapped).
	var gb: Ground = _feature_ground("bowl")
	var rb: Dictionary = _ride(gb, -float(gb.features[0]["r"]) - 3.0, 0.0, 0.0, 16.0, 8.0, 0.0, true)
	var b_ok: bool = (rb["end"] as Vector3).x > float(gb.features[0]["r"]) and rb["exit"] > 4.0
	ok = ok and b_ok
	lines.append("bowl %.1f -> %.1f m/s, out at x %.0f%s" % [rb["entry"], rb["exit"], (rb["end"] as Vector3).x, "" if b_ok else " FAIL"])
	print("feature rides: " + "; ".join(lines))
	_check(ok, "every feature rides: downhill ones end faster, kickers and the gap launch, the quarter-pipe and the bowl send the rider out")


## A hill-free world Ground with the default stage's rim and nothing else.
static func _rim_ground() -> Ground:
	var g := Ground.new()
	g.hills = []
	g.build_index()
	return g


## Slides straight out at the rim from radius 150 m at `speed` m/s for 8 s (slide held, and forward if `fwd`;
## with forward held the slide stops and starts at SLIDE_MIN_SPEED near the stall, as on any upslope);
## returns the peak height, whether it came back down off the wall (a slow one stalls on the rim's
## rideable foot and stands there), the clamps, and the uphill
## speed series' sign changes and largest tick-to-tick jump after the first second.
static func _rim_ride(speed: float, fwd: bool) -> Dictionary:
	var g: Ground = _rim_ground()
	var m := NecroMotor.new(g, Vector3(150.0, 0.0, 0.0))
	m.vel = Vector3(speed, 0.0, 0.0)
	var inp := PlayerInput.new()
	inp.slide_held = true
	inp.move = Vector2(0.0, 1.0) if fwd else Vector2.ZERO
	inp.yaw = atan2(-1.0, 0.0)  # forward = +x, out at the rim
	var peak: float = 0.0
	var flips: int = 0
	var saw := _Saw.new()
	var prev: float = speed
	var far: float = 0.0
	for i in 480:
		m.step(inp)
		peak = maxf(peak, m.pos.y)
		far = maxf(far, m.pos.x)
		if m.on_ground and m.pos.x > g.rim_start:
			if signf(m.vel.x) != signf(prev) and m.vel.x != 0.0:
				flips += 1
			saw.add(m.vel.x)
		prev = m.vel.x
	return {"peak": peak, "back": m.pos.x < far - 1.0 and not m.on_wall, "clamps": m.clamps, "flips": flips, "saw": saw.reversals}


## Counts sawtooth in a series: reversals of the sign of its tick-to-tick change (changes under
## 0.02 ignored). A smooth ride up a face and back has a handful at most (where the cap lets go,
## the turn, the foot); a state flipping each tick would give one per tick.
class _Saw:
	## Reversals counted.
	var reversals: int = 0
	## The last value and the sign of the last change (0 = none yet).
	var last: float = NAN
	## See last.
	var dir: float = 0.0

	func add(v: float) -> void:
		if not is_nan(last) and absf(v - last) > 0.02:
			var d: float = signf(v - last)
			if dir != 0.0 and d != dir:
				reversals += 1
			dir = d
		last = v


static func _walls() -> void:
	var wall: float = M.WALL_GRADE_HI + 0.25  # a full wall (56°)
	# Standing still on it: gravity wins, it slides down (no friction holds it).
	var m := NecroMotor.new(Ground.plane(Vector2(0.0, -wall)), Vector3.ZERO)  # -z is uphill
	var idle := PlayerInput.new()
	for i in 120:
		m.step(idle)
	var slid: float = m.pos.y
	# Holding jump and forward up it from a standstill: no hop, no height.
	var c := NecroMotor.new(Ground.plane(Vector2(0.0, -wall)), Vector3.ZERO)
	var hop := _forward()
	hop.jump_held = true
	var top: float = 0.0
	for i in 300:
		c.step(hop)
		top = maxf(top, c.pos.y)
	# A ride straight up it at 20 m/s: up to about what the speed allows (never more), then back down.
	var r := NecroMotor.new(Ground.plane(Vector2(0.0, -wall)), Vector3.ZERO)
	r.vel = Vector3(0.0, 0.0, -20.0)
	var up := _forward()
	up.slide_held = true
	var peak: float = 0.0
	var flips: int = 0
	var prev: float = r.vel.z
	var saw := _Saw.new()
	for i in 240:
		r.step(up)
		peak = maxf(peak, r.pos.y)
		if signf(r.vel.z) != signf(prev):
			flips += 1
		saw.add(r.vel.z)
		prev = r.vel.z
	var energy: float = 20.0 * 20.0 * (1.0 + wall * wall) / (2.0 * M.GRAVITY)  # the slide model's frictionless climb, m
	_check(slid < -1.0 and top < 0.05 and c.chain == 0 and peak > 2.0 and peak < energy and flips == 1 and r.pos.y < peak - 2.0 and saw.reversals <= 3,
		"walls: a standstill slides down (%.1f m in 2 s), jump + forward gains %.2f m (no hop), a 20 m/s ride rises %.1f m (frictionless %.0f) and comes back (one turn, %d reversals in its speed)" % [slid, top, peak, energy, saw.reversals])
	# The rim: a ride out at 25 m/s climbs it and comes back; one at 48 m/s does not reach its top; no clamp.
	var slow: Dictionary = _rim_ride(25.0, false)
	var fast: Dictionary = _rim_ride(48.0, false)
	var held: Dictionary = _rim_ride(48.0, true)  # running into it after the slide dies does not hold him up there
	var rim: float = _rim_ground().rim_height
	_check(slow["back"] and fast["back"] and held["back"] and held["peak"] < rim - 5.0 and fast["peak"] < rim - 5.0 and slow["peak"] > 3.0 and fast["clamps"] == 0 and slow["clamps"] == 0
			and fast["flips"] <= 1 and fast["saw"] <= 4 and slow["saw"] <= 4,
		"rim: 25 m/s rides %.1f m up and back, 48 m/s (slide, or slide and forward) rides %.1f m (the top is %.0f m) and back, no clamp (%d), smooth (one turn %s, %d / %d reversals in the speed)" % [slow["peak"], fast["peak"], rim, fast["clamps"], fast["flips"] <= 1, slow["saw"], fast["saw"]])
	# Rideable grades never see a wall: run, hop and slide traces up and down the steepest ridden face.
	var none: bool = true
	for grade: float in [0.0, 0.3, MapGen.MD.RIDE_GRADE + 0.2]:
		for mode in 3:
			var t := NecroMotor.new(Ground.plane(Vector2(0.0, -grade)), Vector3.ZERO)
			t.vel = Vector3(0.0, 0.0, -12.0)
			var inp := _forward()
			inp.jump_held = mode == 1
			inp.slide_held = mode == 2
			for i in 120:
				t.step(inp)
				none = none and t.wall == 0.0 and not t.on_wall
	_check(none, "rideable grades (up to %.2f) never count as a wall: running, hopping and sliding as before" % [MapGen.MD.RIDE_GRADE + 0.2])


static func _stages() -> void:
	var sim := Sim.new(5)
	sim.level = 12
	sim.xp = 3.0
	sim.gold = 77
	sim.arsenal.add_weapon("skeleton_warrior")
	sim.relics.grant(sim, Relics.index_of("leapers_skull"))
	sim.hp = sim.max_hp * 0.5
	var weapons: int = sim.arsenal.weapons.size()
	var relics: int = sim.relics.total
	var max_hp: float = sim.max_hp
	var shape: float = sim.ground.height(60.0, 60.0) + sim.ground.height(-90.0, 30.0)
	var k: int = sim.spawner.kind_index("recruit")
	for i in 5:
		sim.spawner.spawn_at(sim, k, Vector2(10.0 + float(i), 10.0))
	sim.t = sim.stage_start + 650.0  # 0:50 into the Reckoning
	var inp := PlayerInput.new()
	sim.step(inp)
	var reck: bool = sim.reckoning.active
	sim.clear_depth()
	sim.step(inp)
	var gate: Vector3 = sim.portal.pos if sim.portal != null else Vector3.INF
	var opened: bool = sim.portal != null
	sim.motor.pos = gate
	sim.motor.vel = Vector3.ZERO
	sim.step(inp)  # steps into it: on to stage 2 at the end of this tick
	var kept: bool = sim.level == 12 and is_equal_approx(sim.xp, 3.0) and sim.gold >= 77 and sim.arsenal.weapons.size() == weapons \
			and sim.relics.total == relics and is_equal_approx(sim.max_hp, max_hp)
	var healed: bool = sim.hp > max_hp * 0.5 + 1.0
	var fresh: bool = sim.depth == 2 and sim.stage["id"] == StageData.STAGES[1]["id"] and sim.clock() > 599.9 and not sim.reckoning.active \
			and sim.swarm.count == 0 and sim.portal == null and sim.objects[0] is BossGate and not sim.boss_requested \
			and absf(sim.ground.height(60.0, 60.0) + sim.ground.height(-90.0, 30.0) - shape) > 0.01
	sim.last_stage = 2
	sim.clear_depth()
	sim.step(inp)
	sim.motor.pos = sim.portal.pos
	sim.step(inp)
	var won: bool = sim.state == Sim.State.CLEARED
	_check(reck and opened and kept and healed and fresh and won,
			"stages: Reckoning on %s, portal opened %s, build kept %s, healed %s, stage 2 fresh (clock 10:00, no Reckoning, no enemies, new map) %s, last portal wins %s" % [reck, opened, kept, healed, fresh, won])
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


static func _boss_strikes() -> void:
	var B := preload("res://scripts/data/boss_data.gd")
	# Arrow Storm, in a real stage-2 Sim: a lane over the necromancer and one beside him.
	for beside: bool in [false, true]:
		var sim := Sim.new(5, 2)
		var kit := sim.stage_boss() as VaelKit
		var p: Vector3 = sim.motor.pos
		var off: float = B.VAEL_VOLLEY_WIDTH * 0.5 + 1.0 if beside else 0.0
		kit.add_strike({"shape": "lane", "tag": "vael_volley", "x": p.x + off, "z": p.z - B.VAEL_VOLLEY_LENGTH * 0.5, "dx": 0.0, "dz": 1.0,
				"length": B.VAEL_VOLLEY_LENGTH, "width": B.VAEL_VOLLEY_WIDTH, "damage": B.VAEL_VOLLEY_DAMAGE, "warn": B.VAEL_VOLLEY_WARN})
		var hp0: float = sim.hp
		var ticks: int = int(B.VAEL_VOLLEY_WARN / M.TICK)
		for t in ticks - 2:
			kit._strikes(sim, M.TICK)
		var early: bool = sim.hp == hp0
		for t in 4:
			kit._strikes(sim, M.TICK)
		var hit: bool = sim.hp < hp0
		if beside:
			_check(early and not hit and kit.strikes.is_empty(), "boss: an Arrow Storm lane beside the necromancer never hurts him")
		else:
			_check(early and hit and is_equal_approx(hp0 - sim.hp, B.VAEL_VOLLEY_DAMAGE * float(sim.stage["damage_mult"])),
					"boss: an Arrow Storm lane over the necromancer hurts him once its warning runs out, not before")
	# A beam along +x from the origin, 2 m wide, burning at the shins.
	var w: float = B.SERAPHINE_BEAM_WIDTH
	var c: float = B.SERAPHINE_BEAM_CLEAR
	_check(BossKit.in_lane(Vector3(10.0, 0.0, 0.3), 0.0, 0.0, 0.0, 1.0, 0.0, 30.0, w, c), "boss: a beam hits feet on the ground along its line")
	_check(not BossKit.in_lane(Vector3(10.0, 0.0, w * 0.5 + 0.6), 0.0, 0.0, 0.0, 1.0, 0.0, 30.0, w, c), "boss: a beam misses feet beside it")
	_check(not BossKit.in_lane(Vector3(10.0, c + 0.1, 0.0), 0.0, 0.0, 0.0, 1.0, 0.0, 30.0, w, c), "boss: a beam misses feet hopping over it")
	_check(not BossKit.in_lane(Vector3(31.0, 0.0, 0.0), 0.0, 0.0, 0.0, 1.0, 0.0, 30.0, w, c), "boss: a beam misses feet past its end")
	# A Judgment of radius 20 round the origin with one safe disc at (8, 0).
	var safe := PackedVector2Array([Vector2(8.0, 0.0)])
	var sr: float = B.SERAPHINE_JUDGE_SAFE_RADIUS
	_check(BossKit.judged(Vector3(-5.0, 0.0, 3.0), 0.0, 0.0, 0.0, 20.0, safe, sr, INF), "boss: a Judgment hits feet in the judged ground")
	_check(BossKit.judged(Vector3(-5.0, 1.5, 3.0), 0.0, 0.0, 0.0, 20.0, safe, sr, INF), "boss: a hop does not escape a Judgment")
	_check(not BossKit.judged(Vector3(8.0 + sr * 0.8, 0.0, 0.0), 0.0, 0.0, 0.0, 20.0, safe, sr, INF), "boss: a safe disc is safe from the Judgment")
	_check(not BossKit.judged(Vector3(21.0, 0.0, 0.0), 0.0, 0.0, 0.0, 20.0, safe, sr, INF), "boss: feet outside the judged ground are safe")
	# The Last Light's ring of radius 16 round the origin.
	var rc: float = B.SERAPHINE_RING_CLEAR
	_check(BossKit.outside_wall(Vector3(17.0, 0.0, 0.0), 0.0, 0.0, 0.0, 16.0, rc) and not BossKit.outside_wall(Vector3(15.0, 0.0, 0.0), 0.0, 0.0, 0.0, 16.0, rc)
			and not BossKit.outside_wall(Vector3(17.0, rc + 0.1, 0.0), 0.0, 0.0, 0.0, 16.0, rc), "boss: the closing ring burns grounded feet outside it only")
static func _level_caps() -> void:
	var R := preload("res://scripts/data/run_data.gd")
	var S := preload("res://scripts/data/stat_data.gd")
	var sim := Sim.new(5)
	var bolt: Weapon = sim.arsenal.weapon("shadow_bolt")
	while bolt.level < R.WEAPON_TABLE_LEVEL:
		bolt.level_up(1.0)
	var d8: float = float(bolt.stats["damage"])
	bolt.level_up(1.0)
	var step: float = float((bolt.row["beyond"] as Array)[0]["damage"])
	_check(bolt.level == 9 and is_equal_approx(float(bolt.stats["damage"]), d8 + step), "weapon Lv 9 takes the first beyond step (+%s damage)" % step)
	while bolt.level_up(3.0):  # legendary every time: the limits must still hold
		pass
	var lim: Dictionary = bolt.row["beyond_limit"]
	_check(bolt.level == R.WEAPON_MAX_LEVEL and not bolt.level_up(1.0) and bolt.level == R.WEAPON_MAX_LEVEL,
			"a weapon reaches Lv %d and Lv %d is refused" % [R.WEAPON_MAX_LEVEL, R.WEAPON_MAX_LEVEL + 1])
	_check(int(bolt.stats["count"]) <= int(lim["count"]) and float(bolt.stats["interval"]) >= float(lim["interval"]) - 1e-6,
			"Lv 50 counts and intervals stay inside the limits (count %d, interval %.2f s)" % [int(bolt.stats["count"]), float(bolt.stats["interval"])])
	var war: Weapon = sim.arsenal.add_weapon("skeleton_warrior")
	while war.level < R.WEAPON_TABLE_LEVEL:
		war.level_up(1.0)
	war.stats["ghosts"] = int(war.row["beyond_limit"]["ghosts"])
	var ghost_lv: int = R.WEAPON_TABLE_LEVEL + 1 + (war.row["beyond"] as Array).find({"ghosts": 1})
	while war.level < ghost_lv - 1:
		war.level_up(1.0)
	var g0: Dictionary = war.gains_for(ghost_lv)
	_check(g0 == (war.row["beyond"] as Array)[0], "a beyond step on a stat at its limit gives the damage step instead")
	var dmg_tome: String = "damage"
	for i in R.TOME_MAX_LEVEL:
		sim.arsenal.add_tome(dmg_tome, 1.0, sim.stats)
	var tr: Dictionary = Arsenal.tome_row(dmg_tome)
	var want: float = 1.0 + float(tr["pct"]) * R.TOME_TABLE_LEVEL + float(tr["pct"]) * float(tr["beyond"]) * float(R.TOME_MAX_LEVEL - R.TOME_TABLE_LEVEL)
	_check(sim.arsenal.tome_level(dmg_tome) == R.TOME_MAX_LEVEL and not sim.arsenal.add_tome(dmg_tome, 1.0, sim.stats)
			and is_equal_approx(sim.stats.value(S.Stat.DAMAGE), want), "a tome reaches Lv %d (Damage x%.3f) and Lv %d is refused" % [R.TOME_MAX_LEVEL, sim.stats.value(S.Stat.DAMAGE), R.TOME_MAX_LEVEL + 1])
	for id: String in ["attack_speed", "ghost_count", "pickup_radius"]:
		for i in R.TOME_MAX_LEVEL:
			sim.arsenal.add_tome(id, 3.0, sim.stats)
	var caps_ok: bool = true
	for st: int in [S.Stat.ATTACK_SPEED, S.Stat.GHOST_COUNT, S.Stat.PICKUP_RADIUS]:
		caps_ok = caps_ok and is_equal_approx(sim.stats.value(st), S.CAP[st])
	_check(caps_ok, "Attack Speed, Ghost Count and Pickup Radius stop at their caps (%.2f, %.2f, %.2f)" % [sim.stats.value(S.Stat.ATTACK_SPEED), sim.stats.value(S.Stat.GHOST_COUNT), sim.stats.value(S.Stat.PICKUP_RADIUS)])
	var sim2 := Sim.new(6)
	for i in 10:
		sim2.arsenal.add_tome("move_speed", 1.0, sim2.stats)
	_check(sim2.arsenal.tome_level("move_speed") == 5, "the Tome of the Shade stops at Lv 5")
	var offered_capped: bool = false
	sim.level_ups.pending = 200
	for i in 200:
		sim.level_ups.next(sim)
		for c: Dictionary in sim.level_ups.cards:
			offered_capped = offered_capped or (c["type"] == "tome_up" and c["id"] in ["attack_speed", "ghost_count", "pickup_radius", "damage"])
		sim.level_ups.cards.clear()
	_check(not offered_capped, "a tome at its top level or its stat's cap is never offered")


## A Sim holding Shadow Bolt and Bone Spear at weapon level `wl`, both paired tomes at `tl`.
static func _evo_sim(wl: int, tl: int) -> Sim:
	var sim := Sim.new(7)
	sim.arsenal.add_weapon("bone_spear")
	for w: Weapon in sim.arsenal.weapons:
		while w.level < wl:
			w.level_up(1.0)
		for i in tl:
			sim.arsenal.add_tome(String(w.row["tome"]), 1.0, sim.stats)
	return sim


static func _evolution_routes() -> void:
	var R := preload("res://scripts/data/run_data.gd")
	var PD := preload("res://scripts/data/poi_data.gd")
	var none: Sim = _evo_sim(R.EVO_READY_WEAPON - 1, R.EVO_READY_TOME)
	var ready: Sim = _evo_sim(R.EVO_READY_WEAPON, R.EVO_READY_TOME)
	var almost: Sim = _evo_sim(R.EVO_MASTERED_WEAPON, R.EVO_MASTERED_TOME - 1)
	var master: Sim = _evo_sim(R.EVO_MASTERED_WEAPON, R.EVO_MASTERED_TOME)
	_check(none.arsenal.eligible_evolutions().is_empty() and ready.arsenal.eligible_evolutions().size() == 2 and ready.arsenal.mastered_evolutions().is_empty()
			and almost.arsenal.mastered_evolutions() == ["bone_spear"] and master.arsenal.mastered_evolutions().size() == 2,
			"Ready and Mastered are detected at Lv %d + %d and Lv %d + %d (the Tome of the Shade counts at its own top, Lv 5)" % [
			R.EVO_READY_WEAPON, R.EVO_READY_TOME, R.EVO_MASTERED_WEAPON, R.EVO_MASTERED_TOME])
	var evo_cards: int = 0
	var unique: bool = true
	for i in 20:
		master.level_ups.pending = 1
		master.level_ups.next(master)
		var n: int = 0
		for c: Dictionary in master.level_ups.cards:
			n += 1 if c["type"] == "evolve" else 0
		unique = unique and n == 1 and master.level_ups.cards[0]["id"] == "shadow_bolt"
		evo_cards += n
		master.level_ups.cards.clear()
	var none_cards: int = 0
	for i in 20:
		ready.level_ups.pending = 1
		ready.level_ups.next(ready)
		for c: Dictionary in ready.level_ups.cards:
			none_cards += 1 if c["type"] == "evolve" else 0
		ready.level_ups.cards.clear()
	_check(unique and evo_cards == 20 and none_cards == 0, "a Mastered weapon gets exactly one Evolve card on every offer (20 / 20), a Ready one none")
	master.level_ups.pending = 1
	master.level_ups.next(master)
	master.state = Sim.State.CARDS
	master.pick(0)
	_check(master.arsenal.weapon("shadow_bolt").evolved and master.arsenal.evolved_by.get("shadow_bolt", "") == "card" and not master.arsenal.weapon("bone_spear").evolved,
			"taking the Evolve card evolves that weapon only")
	# An altar: a win with two Ready weapons offers both and evolves the one chosen.
	var altar: EvoAltar = null
	for o: MapObject in ready.objects:
		if o is EvoAltar:
			altar = o
			break
	_check(altar != null, "Evolution Altars are placed on the map")
	if altar == null:
		return
	ready.god = true
	ready.motor.pos = altar.pos
	var inp := PlayerInput.new()
	altar.interact(ready)
	var started: bool = altar.active
	while ready.t < 60.0:
		if ready.state == Sim.State.CARDS:
			if ready.level_ups.cards[0]["type"] == "evolve":
				break  # the altar's offer
			ready.pick(0)  # a level-up from the challenge's kills
			continue
		if not altar.active and altar.wins + altar.fails > 0:
			break
		ready.motor.pos = altar.pos  # stays inside the ring
		ready.step(inp)
		started = started and (altar.marked.size() > 0 or not altar.active)
	var offer: Array[Dictionary] = ready.level_ups.cards.duplicate()
	var both: bool = offer.size() == 2 and offer[0]["type"] == "evolve" and offer[1]["type"] == "evolve"
	if both:
		ready.pick(1)
	var evolved_one: bool = not ready.arsenal.weapon("shadow_bolt").evolved and ready.arsenal.weapon("bone_spear").evolved \
			and ready.arsenal.evolved_by.get("bone_spear", "") == "altar"
	_check(started and altar.wins == 1 and both and evolved_one and not altar.can_start(ready),
			"an altar's won challenge offers both Ready weapons and evolves exactly the one chosen, then rests")
	# A failure: leaving the ring past the grace evolves nothing and turns the altar cold.
	var fail: Sim = _evo_sim(R.EVO_READY_WEAPON, R.EVO_READY_TOME)
	fail.god = true
	var a2: EvoAltar = null
	for o: MapObject in fail.objects:
		if o is EvoAltar:
			a2 = o
			break
	fail.motor.pos = a2.pos
	a2.interact(fail)
	var far := Vector3(a2.pos.x, a2.pos.y, a2.pos.z)
	far.x += PD.ALTAR_RING_RADIUS + 10.0 if a2.pos.x < 0.0 else -(PD.ALTAR_RING_RADIUS + 10.0)
	while a2.active and fail.t < 30.0:
		fail.motor.pos = far
		fail.step(inp)
	_check(a2.fails == 1 and a2.wins == 0 and fail.arsenal.evolved_at.is_empty() and not a2.can_start(fail) and fail.t < PD.ALTAR_LEAVE_GRACE + 1.0,
			"leaving the ring fails the challenge within the grace, evolves nothing and the altar goes cold")
	# Free coffins.
	var fc: Sim = _evo_sim(R.EVO_READY_WEAPON, R.EVO_READY_TOME)
	var price0: int = Coffin.price(fc)
	var c1 := Coffin.new(fc.motor.pos, true)
	fc.objects.append(c1)
	fc.gold = 0
	c1.interact(fc)
	var c2 := Coffin.new(fc.motor.pos, true)
	fc.objects.append(c2)
	var relics0: int = fc.relics.total
	c2.interact(fc)
	_check(not c1.alive and c1.evolved == "shadow_bolt" and fc.arsenal.evolved_by.get("shadow_bolt", "") == "free_coffin" and fc.gold == 0 and Coffin.price(fc) == price0
			and not c2.alive and c2.evolved == "bone_spear", "a free coffin costs nothing, keeps the price and evolves the first Ready weapon")
	var c3 := Coffin.new(fc.motor.pos, true)
	fc.objects.append(c3)
	c3.interact(fc)
	_check(not c3.alive and c3.relic >= 0 and fc.relics.total == relics0 + 1, "with nothing Ready a free coffin gives a relic")
	var mb: Sim = Sim.new(8)
	var k: int = mb.spawner.kind_index("cathedral_guardian")
	var e: int = mb.spawner.spawn_at(mb, k, Vector2(20.0, 20.0))
	var n0: int = mb.objects.size()
	mb.damage_enemy(e, 1e9, "test")
	var drop: Coffin = mb.objects[-1] as Coffin if mb.objects.size() == n0 + 1 else null
	mb.clear_depth()
	mb.step(inp)
	var boss_c: Coffin = mb.objects[-1] as Coffin
	var gap: float = Vector2(boss_c.pos.x - mb.portal.pos.x, boss_c.pos.z - mb.portal.pos.z).length() if boss_c != null and mb.portal != null else 0.0
	_check(drop != null and drop.free and Vector2(drop.pos.x - 20.0, drop.pos.z - 20.0).length() < 0.01 and boss_c != null and boss_c.free
			and gap > mb.portal.radius + boss_c.radius - 0.01, "the miniboss drops a free coffin where it fell; the boss's stands beside the portal (%.1f m)" % gap)


static func _m2_spells() -> void:
	var o := Vector3(0.0, 0.9, 0.0)
	var f := Vector2(1.0, 0.0)
	var arc_ok: bool = FlamingSwordSpell.in_arc(o, f, 4.0, 1.0, Vector3(3.5, 0.9, 1.0)) and not FlamingSwordSpell.in_arc(o, f, 4.0, 1.0, Vector3(0.0, 0.9, 3.0)) \
			and not FlamingSwordSpell.in_arc(o, f, 4.0, 1.0, Vector3(-3.0, 0.9, 0.0)) and not FlamingSwordSpell.in_arc(o, f, 4.0, 1.0, Vector3(4.5, 0.9, 0.0)) \
			and not FlamingSwordSpell.in_arc(o, f, 4.0, 1.0, Vector3(3.0, 4.0, 0.0))
	_check(arc_ok, "flaming sword cuts ahead in the arc, not beside, behind, beyond or far above")
	var ray_ok: bool = DeathRaySpell.swept(o, 0.0, 0.2, 11.0, 0.5, Vector3(8.0, 0.9, 0.8)) and DeathRaySpell.swept(o, 0.0, 0.2, 11.0, 0.5, Vector3(8.0, 0.9, -0.3)) \
			and not DeathRaySpell.swept(o, 0.0, 0.2, 11.0, 0.5, Vector3(8.0, 0.9, 4.0)) and not DeathRaySpell.swept(o, 0.0, 0.2, 11.0, 0.5, Vector3(12.0, 0.9, 0.5)) \
			and DeathRaySpell.swept(o, TAU - 0.1, TAU + 0.1, 11.0, 0.5, Vector3(5.0, 0.9, 0.0))
	_check(ray_ok, "death ray hits what its sweep passed (with its width, across 0 rad), not ahead of it nor out of reach")
	var g := Vector3(5.0, 0.0, 0.0)
	var strike_ok: bool = MeteorCallSpell.in_strike(g, 2.8, Vector3(7.0, 0.9, 1.0)) and not MeteorCallSpell.in_strike(g, 2.8, Vector3(8.5, 0.9, 0.0)) \
			and not MeteorCallSpell.in_strike(g, 2.8, Vector3(5.0, 6.0, 0.0))
	var sw: EnemySwarm = _swarm([Vector2(6.0, 0.0), Vector2(10.0, 0.0), Vector2(10.5, 0.5), Vector2(10.0, 1.0), Vector2(30.0, 0.0)])
	var e: int = PackFinder.densest(sw, Vector3.ZERO, 18.0, 2.0, PackedVector3Array(), 0.0, PackedInt32Array(), PackedInt32Array())
	var pack_ok: bool = e >= 0 and sw.xs[e] >= 10.0 and sw.xs[e] < 11.0
	_check(strike_ok and pack_ok, "a meteor hits inside its circle only (%s) and lands on the densest pack, not the nearest lone enemy (%s)" % [strike_ok, pack_ok])
	var cloud_ok: bool = PlagueCloudSpell.in_cloud(g, 2.6, Vector3(6.5, 0.9, 1.5)) and not PlagueCloudSpell.in_cloud(g, 2.6, Vector3(8.0, 0.9, 0.0))
	var aura_ok: bool = WitherSpell.in_aura(o, 3.2, Vector3(2.0, 0.9, 2.0)) and not WitherSpell.in_aura(o, 3.2, Vector3(3.0, 0.9, 2.0))
	_check(cloud_ok and aura_ok, "a plague cloud (%s) and Wither's field (%s) hit inside only" % [cloud_ok, aura_ok])
	var sim := Sim.new(3)
	var w: Weapon = sim.arsenal.add_weapon("wither")
	w.step(sim, MovementData.TICK)  # hands the Sim its field (3.2 m, +15%)
	var c: Vector3 = sim.motor.pos
	var inside: int = sim.swarm.spawn(0, c.x + 1.5, c.z, 1000.0, 0.0, 0.0, 0.5, 0.9, sim.ground)
	var outside: int = sim.swarm.spawn(0, c.x + 9.0, c.z, 1000.0, 0.0, 0.0, 0.5, 0.9, sim.ground)
	sim.swarm.grid.build(sim.swarm.xs, sim.swarm.zs, sim.swarm.alive)
	var share: float = sim.vuln_share
	sim.damage_enemy(inside, 100.0, "shadow_bolt")
	var once: float = 1000.0 - sim.swarm.hp[inside]
	sim.damage_enemy(inside, 100.0, "shadow_bolt")
	var twice: float = 1000.0 - sim.swarm.hp[inside] - once
	var hp1: float = sim.swarm.hp[inside]
	sim.damage_enemy(inside, 100.0, "wither")
	var own: float = hp1 - sim.swarm.hp[inside]
	sim.damage_enemy(outside, 100.0, "shadow_bolt")
	var out_d: float = 1000.0 - sim.swarm.hp[outside]
	var want: float = 100.0 * (1.0 + share)
	_check(is_equal_approx(once, want) and is_equal_approx(twice, want) and is_equal_approx(own, 100.0) and is_equal_approx(out_d, 100.0),
			"Wither's shred applies once per hit (%.1f, again %.1f; want %.1f), not to its own tick (%.1f) nor outside it (%.1f)" % [once, twice, want, own, out_d])
	var reach_ok: bool = SoulSiphonSpell.in_reach(o, 9.0, Vector3(8.0, 0.9, 1.0)) and not SoulSiphonSpell.in_reach(o, 9.0, Vector3(9.5, 0.9, 0.0))
	var b: float = 0.0
	for i in 600:  # ten seconds of refill: the bucket stops at one second's worth
		b = SoulSiphonSpell.heal_budget(b, 4.0, MovementData.TICK)
	var bucket_ok: bool = b <= 4.0 * preload("res://scripts/data/spell_data.gd").HEAL_BUCKET_S + 1e-4
	var sim2 := Sim.new(4)
	var sip := sim2.arsenal.add_weapon("soul_siphon") as SoulSiphonSpell
	var p: Vector3 = sim2.motor.pos
	for k in 4:
		sim2.swarm.spawn(0, p.x + 2.0 + float(k), p.z, 5000.0, 0.0, 0.0, 0.5, 0.9, sim2.ground)
	sim2.swarm.grid.build(sim2.swarm.xs, sim2.swarm.zs, sim2.swarm.alive)
	sip.stats["damage"] = 2000.0  # a huge drain: the heal must still be held to the cap
	sip.stats["leech"] = 1.0
	sim2.max_hp = 100.0
	sim2.hp = 1.0
	var t: float = 0.0
	for i in 120:  # two seconds of drains (the grid rebuilt each tick, as the swarm does)
		sim2.swarm.grid.build(sim2.swarm.xs, sim2.swarm.zs, sim2.swarm.alive)
		sip.step(sim2, MovementData.TICK)
		t += MovementData.TICK
	var cap: float = float(sip.stats["heal_cap"])
	var heal_ok: bool = sip.healed > 0.0 and sip.healed <= cap * (t + preload("res://scripts/data/spell_data.gd").HEAL_BUCKET_S) + 1e-3
	_check(reach_ok and bucket_ok and heal_ok and sip.tied.size() > 0,
			"soul siphon holds in reach only (%s); its heal bucket stops at %.2f HP; a huge drain heals %.1f HP in %.1f s (cap %d HP/s)" % [reach_ok, b, sip.healed, t, int(cap)])

# --- The five later summon classes and the army synergies (GDD §15.0 "Five more summon classes", "Army synergies") ---

## The new class ids, in WeaponData order.
const NEW_CLASSES: Array[String] = ["skeleton_mage", "corpse_abomination", "grave_rogue", "crypt_gargoyle", "frost_wraith"]


## A swarm on flat ground with one enemy of kind `kinds[j]` (walk speed 4 m/s, body radius 0.5 m, centre 0.9 m up) at each point.
static func _kind_swarm(points: Array[Vector2], kinds: Array[int]) -> EnemySwarm:
	var g := Ground.plane(Vector2.ZERO)
	var sw := EnemySwarm.new()
	for j in points.size():
		sw.spawn(kinds[j], points[j].x, points[j].y, 100.0, 0.0, 4.0, 0.5, 0.9, g)
	sw.grid.build(sw.xs, sw.zs, sw.alive)
	return sw


static func _class_rows() -> void:
	var UD := preload("res://scripts/data/unlock_data.gd")
	var ok: bool = true
	for id: String in NEW_CLASSES:
		var row: Dictionary = Arsenal.weapon_row(id)
		var cyc: Array = row.get("beyond", [])
		ok = ok and row.get("kind", "") == "summon" and (row["levels"] as Array).size() == 7 and not cyc.is_empty() \
				and (cyc[0] as Dictionary).has("damage") and not Arsenal.evolution_row(id).is_empty() \
				and not Arsenal.tome_row(String(row["tome"])).is_empty() and String(row["tome"]) != "move_speed" \
				and not Unlocks.row_for(id, UD.ROWS).is_empty() and not UD.ORIGINAL_WEAPONS.has(id) and ResourceLoader.exists(row["sprite"])
	var sim := Sim.new(13)
	var caps_ok: bool = true
	for id: String in NEW_CLASSES:
		var w: Weapon = sim.arsenal.add_weapon(id)
		while w.level_up(3.0):
			pass
		var lim: Dictionary = w.row["beyond_limit"]
		caps_ok = caps_ok and int(w.stats["ghosts"]) <= int(lim.get("ghosts", w.stats["ghosts"])) and int(w.stats["ghosts"]) <= 4
	_check(ok and caps_ok, "the five new classes have 7 levels, a damage-first beyond cycle, an evolution, a paired tome, an unlock row and art (%s); squads stay at 4 or fewer at Lv 50 (%s)" % [ok, caps_ok])


static func _mage_aim() -> void:
	var sw: EnemySwarm = _swarm([Vector2(2.0, 0.0), Vector2(10.0, 0.0), Vector2(10.8, 0.0), Vector2(10.0, 0.8)])
	var c := Vector3(0.0, 0.9, 0.0)
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	var pack: int = GhostAim.densest(sw, c, 16.0, 2.0, PackedInt32Array(), a, b)
	var short: int = GhostAim.densest(sw, c, 5.0, 2.0, PackedInt32Array(), a, b)
	var skip: int = GhostAim.densest(sw, c, 16.0, 2.0, PackedInt32Array([pack]), a, b)
	var only: int = GhostAim.densest(sw, c, 5.0, 2.0, PackedInt32Array([short]), a, b)  # only a claimed one in reach: taken
	var aim_ok: bool = sw.xs[pack] == 10.0 and sw.zs[pack] == 0.0 and sw.xs[short] == 2.0 and skip != pack and sw.xs[skip] >= 10.0 and only == short
	var from := Vector3(1.0, 2.0, 0.0)
	var to := Vector3(9.0, 0.9, 0.0)
	var lob_ok: bool = SkeletonMage.lob_pos(from, to, 0.0, 2.5).is_equal_approx(from) and SkeletonMage.lob_pos(from, to, 1.0, 2.5).is_equal_approx(to) \
			and is_equal_approx(SkeletonMage.lob_pos(from, to, 0.5, 2.5).y, lerpf(from.y, to.y, 0.5) + 2.5)
	var lead: Vector3 = SkeletonMage.lead_point(Vector3(10.0, 0.9, 0.0), c, 4.0, 0.5)
	var lead_cap: Vector3 = SkeletonMage.lead_point(Vector3(10.0, 0.9, 0.0), c, 100.0, 0.5)
	var lead_ok: bool = lead.is_equal_approx(Vector3(8.0, 0.9, 0.0)) and lead_cap.is_equal_approx(Vector3(5.0, 0.9, 0.0))
	_check(aim_ok and lob_ok and lead_ok, "mage aims at the densest pack in reach (x %.1f), the lone one when only it is in reach, another when claimed (%s); orb arc %s; lead %s" % [sw.xs[pack], aim_ok, lob_ok, lead_ok])


static func _ghost_paths() -> void:
	var post := Vector3(2.0, 0.3, 0.0)
	var at := Vector3(6.0, 0.4, 2.0)
	var ok: bool = true
	for h: float in [2.2, 0.0, 0.6]:  # the abomination's leap, the rogue's dash, the gargoyle's dive
		ok = ok and BoneHounds.pounce_pos(post, at, 0.0, h).is_equal_approx(post) and BoneHounds.pounce_pos(post, at, 0.5, h).is_equal_approx(at) \
				and BoneHounds.pounce_pos(post, at, 1.0, h).is_equal_approx(post) and BoneHounds.pounce_pos(post, at, 0.25, h).distance_to(post) > 1.0
	var flat_ok: bool = is_equal_approx(BoneHounds.pounce_pos(post, at, 0.25, 0.0).y, lerpf(post.y, at.y, 0.5))  # the dash stays on its lane
	var p := Vector3(5.0, 1.0, -3.0)
	var o0: Vector3 = CryptGargoyle.orbit_pos(p, 0.0, 3.0, 3.5)
	var o1: Vector3 = CryptGargoyle.orbit_pos(p, 1.0, 3.0, 3.5)
	var orbit_ok: bool = is_equal_approx(Vector2(o0.x - p.x, o0.z - p.z).length(), 3.0) and is_equal_approx(o0.y, p.y + 3.5) \
			and is_equal_approx(Vector2(o1.x - p.x, o1.z - p.z).length(), 3.0) and o0.distance_to(o1) > 1.0
	var sim := Sim.new(17)
	var g := sim.arsenal.add_weapon("crypt_gargoyle") as CryptGargoyle
	sim.host.sync(sim)
	var k: int = g.first
	var g0: Vector3 = g.ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	sim.ticks += 60
	var g1: Vector3 = g.ghost_pos(sim, k, sim.motor.pos, sim.motor.facing)
	var moving_ok: bool = g.count >= 1 and g0.distance_to(g1) > 0.5 and is_equal_approx(g0.y, sim.motor.pos.y + float(g.stats["orbit_height"]))
	_check(ok and flat_ok and orbit_ok and moving_ok, "leap, dash and dive leave the post, reach the point and come back (%s, dash flat %s); the gargoyle circles overhead (%s) and turns with time (%s)" % [ok, flat_ok, orbit_ok, moving_ok])


static func _stomp_and_freeze() -> void:
	var boss: int = -1
	for k in E_KINDS().size():
		if E_KINDS()[k].get("boss", false):
			boss = k
			break
	var sw: EnemySwarm = _kind_swarm([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(8.0, 0.0)], [0, boss, 0])
	var sim := Sim.new(19)
	sim.swarm = sw
	var share_ok: bool = is_equal_approx(GhostAim.slow_share(sw, 0, 0.95, 0.35), 0.95) and is_equal_approx(GhostAim.slow_share(sw, 1, 0.95, 0.35), 0.35)
	var ab := sim.arsenal.add_weapon("corpse_abomination") as CorpseAbomination
	var hit := PackedInt32Array()
	CorpseAbomination.stomp(sim, ab, ab.slows, Vector3(0.0, 0.9, 0.0), 2.2, 10.0, hit)
	var stomp_ok: bool = hit.size() == 2 and sw.hp[0] < 100.0 and sw.hp[1] < 100.0 and sw.hp[2] == 100.0 \
			and is_equal_approx(sw.speed[0], 4.0 * 0.4) and is_equal_approx(sw.speed[1], 4.0 * 0.7) and sw.speed[2] == 4.0
	ab.slows.step(sim, 5.0)
	var back_ok: bool = is_equal_approx(sw.speed[0], 4.0) and is_equal_approx(sw.speed[1], 4.0)
	var fw := sim.arsenal.add_weapon("frost_wraith") as FrostWraith
	fw.freezes.slow(sim, 0, GhostAim.slow_share(sw, 0, 0.95, 0.35), 1.0)
	var frozen_ok: bool = sw.speed[0] < 0.25
	fw.freezes.step(sim, 1.1)
	_check(share_ok and stomp_ok and back_ok and frozen_ok and is_equal_approx(sw.speed[0], 4.0),
			"stomp hits and staggers the ring only, a boss at most 30%% (%s); staggers wear off (%s); a freeze locks fodder, a boss is only slowed (%s), and thaws (%s)" % [stomp_ok, back_ok, share_ok, frozen_ok])


## The enemy table (a function so the checks above read like the rest of the file).
static func E_KINDS() -> Array[Dictionary]:
	return preload("res://scripts/data/enemy_data.gd").KINDS


static func _rogue_lane() -> void:
	var a := Vector3(0.0, 0.9, 0.0)
	var b := Vector3(6.0, 0.9, 0.0)
	var w: float = 1.2  # lane width 0.7 + a body radius 0.5
	var lane_ok: bool = GraveRogue.in_lane(a, b, w, Vector3(3.0, 0.9, 1.0)) and GraveRogue.in_lane(a, b, w, Vector3(-0.5, 0.9, 0.0)) \
			and not GraveRogue.in_lane(a, b, w, Vector3(3.0, 0.9, 1.5)) and not GraveRogue.in_lane(a, b, w, Vector3(7.5, 0.9, 0.0))
	var sw: EnemySwarm = _swarm([Vector2(1.0, 0.2), Vector2(4.0, -0.9), Vector2(3.0, 2.0), Vector2(9.0, 0.0)])
	var out := PackedInt32Array()
	GraveRogue.lane_targets(sw, a, b, 0.7, out)
	var cut_ok: bool = out.size() == 2 and sw.xs[out[0]] == 1.0 and sw.xs[out[1]] == 4.0
	var sim := Sim.new(23)
	sim.swarm = _swarm([Vector2(30.0, 0.0)])
	var bl := BleedList.new()
	bl.add(sim, 0, 30.0, 3.0)
	for i in 200:  # 3.33 s
		bl.step(sim, MovementData.TICK, "grave_rogue")
	var bleed_ok: bool = is_equal_approx(sim.swarm.hp[0], 70.0) and is_equal_approx(bl.dealt, 30.0) and bl.slot.is_empty()
	_check(lane_ok and cut_ok and bleed_ok, "rogue lane hit test (%s) cuts only the bodies on the lane (%s); a bleed pays its whole amount over its time, then ends (hp %.1f, %s)" % [lane_ok, cut_ok, sim.swarm.hp[0], bleed_ok])


static func _wraith_shatter() -> void:
	var C := preload("res://scripts/data/combat_data.gd")
	var sim := Sim.new(29)
	sim.swarm = _swarm([Vector2(20.0, 0.0), Vector2(21.0, 0.0), Vector2(25.0, 0.0)])
	var fw := sim.arsenal.add_weapon("frost_wraith") as FrostWraith
	sim.arsenal.evolve("frost_wraith", 0.0, "selfcheck", true)
	fw.last_pos.resize(C.ALIVE_CAP)
	fw.freezes.slow(sim, 0, 0.95, 5.0)
	fw._find_broken(sim)  # notes where it stands
	sim.damage_enemy(0, 1000.0, "selfcheck")  # it dies frozen
	fw._find_broken(sim)
	fw.freezes.step(sim, MovementData.TICK)
	fw._shatter(sim)
	var shatter_ok: bool = fw.shatters == 1 and sim.swarm.hp[1] < 100.0 and sim.swarm.hp[2] == 100.0 and fw.freezes.slot.is_empty()
	var plain := Sim.new(31)
	plain.swarm = _swarm([Vector2(20.0, 0.0), Vector2(21.0, 0.0)])
	var fw2 := plain.arsenal.add_weapon("frost_wraith") as FrostWraith
	fw2.last_pos.resize(C.ALIVE_CAP)
	fw2.freezes.slow(plain, 0, 0.95, 5.0)
	fw2._find_broken(plain)
	plain.damage_enemy(0, 1000.0, "selfcheck")
	fw2._find_broken(plain)
	fw2._shatter(plain)
	_check(shatter_ok and fw2.shatters == 0 and plain.swarm.hp[1] == 100.0,
			"a Winter Revenant's frozen enemy shatters on death into the ones near it, not far (%s); an unevolved wraith's does not (%d)" % [shatter_ok, fw2.shatters])


static func _synergies() -> void:
	var sim := Sim.new(37)
	var war: Weapon = sim.arsenal.add_weapon("skeleton_warrior")
	var mage: Weapon = sim.arsenal.add_weapon("skeleton_mage")
	var arch: Weapon = sim.arsenal.add_weapon("skeleton_archer")
	var off_ok: bool = Synergies.active(sim.arsenal).is_empty() and Synergies.mult(sim.arsenal, "skeleton_warrior", "damage") == 1.0
	mage.level_up(1.0)
	var half_ok: bool = Synergies.active(sim.arsenal).is_empty()
	var d1: float = war.hit_damage(sim)
	war.level_up(1.0)  # Lv 2: +8 damage
	var on: Array[Dictionary] = Synergies.active(sim.arsenal)
	var on_ok: bool = on.size() == 1 and on[0]["id"] == "steel_and_sorcery" \
			and is_equal_approx(war.hit_damage(sim), (d1 + 8.0) * 1.15) and is_equal_approx(Synergies.mult(sim.arsenal, "skeleton_mage", "damage"), 1.15) \
			and Synergies.mult(sim.arsenal, "skeleton_archer", "damage") == 1.0 and Synergies.mult(sim.arsenal, "skeleton_warrior", "interval") == 1.0
	var hint_on: String = Synergies.card_hint(sim.arsenal, "skeleton_mage")
	var hint_off: String = Synergies.card_hint(sim.arsenal, "skeleton_archer")
	var hint_ok: bool = hint_on.begins_with("Synergy active") and hint_off.contains("Bone Hounds") and Synergies.card_hint(sim.arsenal, "shadow_bolt") == ""
	var i0: float = arch.attack_interval(sim)
	arch.level_up(1.0)
	var hounds: Weapon = sim.arsenal.add_weapon("bone_hounds")
	hounds.level_up(1.0)
	var hunt_ok: bool = is_equal_approx(arch.attack_interval(sim), i0 * 0.88) and Synergies.active(sim.arsenal).size() == 2
	_check(off_ok and half_ok and on_ok and hint_ok and hunt_ok, "synergies switch on at Lv 2 of both classes (%s, %s, %s), bonus only on their classes, hinted on cards (%s), interval bonus (%s)" % [off_ok, half_ok, on_ok, hint_ok, hunt_ok])
## Meta (GDD §15.0 "Meta: ..."): the version-2 save round trip (Soul Ash, upgrades, totals, codex,
## character) and the migration of a version-1 file (achievements, bests, switches and settings kept).
static func _meta_save() -> void:
	var p: String = OS.get_cache_dir().path_join("necropathy2_selfcheck_meta.cfg")
	var a := SaveGame.new()
	a.path = p
	a.earned = {"q_kills100": true}
	a.ash = 1234
	a.ash_earned = 2000
	a.upgrades = {"might": 2, "reroll": 1}
	a.totals = {"kills": 5000, "runs": 3}
	a.codex = {"enemy:recruit": 40, "weapon:shadow_bolt": 2}
	a.character = "houndmaster"
	var wrote: bool = a.save()
	var b: SaveGame = SaveGame.load_from(p)
	var same: bool = wrote and b.earned == a.earned and b.ash == 1234 and b.ash_earned == 2000 and b.upgrades == a.upgrades \
			and b.totals == a.totals and b.codex == a.codex and b.character == "houndmaster"
	var cf := ConfigFile.new()  # a version-1 file as M1 wrote it
	cf.set_value("meta", "version", 1)
	cf.set_value("earned", "ach_kills", true)
	cf.set_value("best", "kills", 640)
	cf.set_value("weapons_off", "test_weapon", true)
	cf.set_value("settings", "version", SettingsData.VERSION)
	cf.set_value("settings", "fov", 80.0)
	cf.save(p)
	var m: SaveGame = SaveGame.load_from(p)
	var migrated: bool = m.earned == {"ach_kills": true} and m.best == {"kills": 640} and m.weapon_off == {"test_weapon": true} \
			and is_equal_approx(float(m.settings["fov"]), 80.0) and m.ash == 0 and m.upgrades.is_empty() and m.character == "gravecaller"
	m.save()
	var again: SaveGame = SaveGame.load_from(p)
	var vf := ConfigFile.new()
	vf.load(p)
	var rewritten: bool = again.earned == m.earned and int(vf.get_value("meta", "version", -1)) == UnlockData.SAVE_VERSION
	SaveGame.erase(p)
	_check(same and migrated and rewritten, "meta save: v2 round trip %s, v1 file migrated (unlocks, bests, switches, settings kept) %s, rewritten as v%d %s" % [same, migrated, UnlockData.SAVE_VERSION, rewritten])


## Meta: Soul Ash earn maths (MetaData numbers), and the Ossuary's prices, purchase and refund.
static func _meta_ash_and_shop() -> void:
	var MD := preload("res://scripts/data/meta_data.gd")
	var c: Dictionary = {"kills": 1000, "boss_kills": 2, "minibosses": 1, "stages_cleared": 3, "won": 1, "curses": 2}
	var sub: int = int(floor(1000.0 * MD.ASH_PER_KILL)) + 2 * MD.ASH_PER_BOSS + MD.ASH_PER_MINIBOSS + 3 * MD.ASH_PER_STAGE + MD.ASH_VICTORY
	var want: int = sub + int(floor(float(sub) * MD.ASH_PER_CURSE * 2.0))
	var lines: Array = SoulAsh.breakdown(c, false)
	var ash_ok: bool = SoulAsh.total(lines) == want and SoulAsh.breakdown(c, true).is_empty() and SoulAsh.breakdown({}, false).is_empty()
	var sg := SaveGame.new()
	var u: Dictionary = Ossuary.row("might")
	sg.ash = Ossuary.price(u, 0) + Ossuary.price(u, 1) + 5
	var b1: bool = Ossuary.buy(sg, "might")
	var b2: bool = Ossuary.buy(sg, "might")
	var b3: bool = Ossuary.buy(sg, "might")  # 5 Soul Ash left: too poor
	var buy_ok: bool = b1 and b2 and not b3 and sg.ash == 5 and int(sg.upgrades["might"]) == 2 \
			and Ossuary.price(u, 1) == int(round(float(u["base"]) * float(u["growth"])))
	var back: int = Ossuary.refund_all(sg)
	var refund_ok: bool = back == Ossuary.price(u, 0) + Ossuary.price(u, 1) and sg.ash == back + 5 and sg.upgrades.is_empty()
	sg.ash = 1000000
	for k in 20:
		Ossuary.buy(sg, "skip")
	var cap_ok: bool = int(sg.upgrades["skip"]) == int(Ossuary.row("skip")["max"])
	var full: int = 0
	for r: Dictionary in MD.UPGRADES:
		full += Ossuary.spent_on(r, int(r["max"]))
	_check(ash_ok and buy_ok and refund_ok and cap_ok, "meta ash and shop: Soul Ash %d = %d (none when cheated) %s, buy / too poor %s, refund all %s, top level %s; whole shop %d Soul Ash" % [SoulAsh.total(lines), want, ash_ok, buy_ok, refund_ok, cap_ok, full])


## Meta: quest conditions (run and lifetime scope), every quest row well formed and unique, unlock rows
## included as quests, the blocked set ignoring Soul Ash and character rewards.
static func _meta_quests() -> void:
	var run_q: Dictionary = {"id": "t_run", "type": "kills", "value": 100}
	var life_q: Dictionary = {"id": "t_life", "type": "kills", "value": 100, "scope": "life"}
	var met_run: bool = Quests.newly_met([run_q], {"kills": 100}, {}, {}).size() == 1 and Quests.newly_met([run_q], {"kills": 99}, {}, {"kills": 500}).is_empty()
	var met_life: bool = Quests.newly_met([life_q], {"kills": 40}, {}, {"kills": 60}).size() == 1 and Quests.newly_met([life_q], {"kills": 40}, {}, {"kills": 59}).is_empty()
	var earned_skip: bool = Quests.newly_met([run_q], {"kills": 500}, {"t_run": true}, {}).is_empty()
	var prog: bool = Quests.progress(run_q, {"kills": 30}, {"kills": 70}, {}) == 70 and Quests.progress(life_q, {"kills": 30}, {}, {"kills": 50}) == 80 \
			and Quests.progress(run_q, {"kills": 900}, {}, {}) == 100
	var ids: Dictionary = {}
	var rows_ok: bool = true
	for q: Dictionary in Quests.all():
		rows_ok = rows_ok and not ids.has(q["id"]) and String(q["kind"]) in ["ash", "character", "weapon", "tome", "relic"] and int(q["value"]) > 0 \
				and String(q["text"]) != "" and (q["kind"] != "ash" or int(q.get("ash", 0)) > 0)
		ids[q["id"]] = true
	var unlocks_in: bool = Quests.all().size() == UnlockData.ROWS.size() + QuestData.ROWS.size() and Quests.all()[0]["id"] == UnlockData.ROWS[0]["id"]
	var blocked: Dictionary = Unlocks.blocked_set(Quests.all(), {}, {})
	var block_ok: bool = blocked.size() == Unlocks.blocked_set(UnlockData.ROWS, {}, {}).size() and not blocked.has("bone_oracle") and not blocked.has("")
	var sim := Sim.new(1)
	var c: Dictionary = Quests.counters(sim)
	var keys_ok: bool = c.has("kills") and c["won_gravecaller"] == 0 and c["runs"] == 1 and c["lv_shadow_bolt"] == 1 and c["nospell_stages"] == 0 and c["coffins"] == 0
	_check(met_run and met_life and earned_skip and prog and rows_ok and unlocks_in and block_ok and keys_ok,
			"meta quests: run %s, lifetime %s, earned skipped %s, progress %s, %d rows well formed %s, unlock rows are quests %s, blocked set ignores ash / character rewards %s, counters %s" % [met_run, met_life, earned_skip, prog, Quests.all().size(), rows_ok, unlocks_in, block_ok, keys_ok])


## Meta: character rows and the loadout (the Gravecaller is the baseline; the fallback weapon; the innates).
static func _meta_characters() -> void:
	var base := Sim.new(5)
	var grave := Sim.new(5, 1, Loadout.build("gravecaller", {}))
	var same: bool = grave.arsenal.weapons[0].id == base.arsenal.weapons[0].id and grave.max_hp == base.max_hp and grave.stats.version == base.stats.version \
			and grave.rng.randi() == base.rng.randi() and grave.innate == ""
	var rows_ok: bool = true
	for row: Dictionary in CharacterData.ROWS:
		var start: String = Loadout.start_weapon(row)
		rows_ok = rows_ok and Loadout.weapon_exists(start) and Loadout.character_row(row["id"]) == row
	var witch: Dictionary = {"weapon": "no_such_weapon", "fallback": "soul_chains"}
	var fallback_ok: bool = Loadout.start_weapon(witch) == "soul_chains"
	var hounds := Sim.new(5, 1, Loadout.build("houndmaster", {}))
	var plain_hounds: int = int(WeaponData.ROWS.filter(func(r: Dictionary) -> bool: return r["id"] == "bone_hounds")[0]["base"]["ghosts"])
	var hound_ok: bool = hounds.arsenal.weapon("bone_hounds") != null and int(hounds.arsenal.weapon("bone_hounds").stats["ghosts"]) == plain_hounds + CharacterData.HOUNDMASTER_EXTRA_HOUNDS
	var oracle := Sim.new(5, 1, Loadout.build("bone_oracle", {"might": 1}))
	var d0: float = oracle.stats.value(StatData.Stat.DAMAGE)
	oracle.motor.vel = Vector3(25.0, 0.0, 0.0)
	Innates.step(oracle)
	var d1: float = oracle.stats.value(StatData.Stat.DAMAGE)
	oracle.motor.vel = Vector3.ZERO
	Innates.step(oracle)
	var oracle_ok: bool = is_equal_approx(d0, 1.04) and is_equal_approx(d1, 1.04 + 0.15) and is_equal_approx(oracle.stats.value(StatData.Stat.DAMAGE), d0) \
			and is_equal_approx(oracle.max_hp, 90.0)
	var shop := Loadout.build("gravecaller", {"vigor": 2, "reroll": 3, "skip": 9})
	var shop_ok: bool = shop["charges"]["reroll"] == 3 and shop["charges"]["skip"] == 3 and is_equal_approx(Sim.new(5, 1, shop).max_hp, 116.0)
	_check(same and rows_ok and fallback_ok and hound_ok and oracle_ok and shop_ok,
			"meta characters: Gravecaller = baseline %s, rows start with a real weapon %s, fallback %s, Houndmaster +1 hound %s, Bone Oracle speed damage %s, Ossuary loadout %s" % [same, rows_ok, fallback_ok, hound_ok, oracle_ok, shop_ok])


## Meta: Reroll / Banish / Skip are deterministic (the same seed and the same uses give the same offers),
## spend one charge each, act only with a charge, and a banished item is never offered again.
static func _meta_charges() -> void:
	var lo: Dictionary = Loadout.build("gravecaller", {"reroll": 3, "banish": 3, "skip": 3})
	var offers: Array = []
	for n in 2:
		var sim := Sim.new(9, 1, lo)
		sim.collect(Pickups.CRYSTAL, sim.xp_needed() * 3.0)
		sim.step(PlayerInput.new())
		var seen: Array = [sim.level_ups.cards.map(func(c: Dictionary) -> String: return c["id"])]
		sim.use_charge(0)
		seen.append(sim.level_ups.cards.map(func(c: Dictionary) -> String: return c["id"]))
		var bi: int = -1
		for i in sim.level_ups.cards.size():
			if LevelUps.can_banish(sim.level_ups.cards[i]) and bi < 0:
				bi = i
		var banished_id: String = sim.level_ups.cards[bi]["id"] if bi >= 0 else ""
		if bi >= 0:
			sim.use_charge(1, bi)
		seen.append(sim.level_ups.cards.map(func(c: Dictionary) -> String: return c["id"]))
		sim.use_charge(2)
		seen.append([sim.state, sim.level_ups.charges.duplicate(), banished_id])
		var never: bool = true
		for k in 200:
			for c: Dictionary in sim.level_ups._roll(sim):
				never = never and not (c["id"] == banished_id and String(c["type"]).ends_with("_new"))
		seen.append(never)
		offers.append(seen)
	var same: bool = offers[0] == offers[1]
	var spent: Dictionary = offers[0][3][1]
	var spent_ok: bool = spent["reroll"] == 2 and spent["skip"] == 2 and spent["banish"] == (2 if offers[0][3][2] != "" else 3)
	var never_ok: bool = offers[0][4] == true
	var none := Sim.new(9)
	none.collect(Pickups.CRYSTAL, none.xp_needed())
	none.step(PlayerInput.new())
	var before: Array = none.level_ups.cards.duplicate()
	none.use_charge(0)
	none.use_charge(2)
	var no_charge_ok: bool = none.level_ups.cards == before and none.state == Sim.State.CARDS
	_check(same and spent_ok and never_ok and no_charge_ok, "meta charges: same seed same rerolls / banish / skip %s, one charge each %s, banished never offered %s, nothing without a charge %s" % [same, spent_ok, never_ok, no_charge_ok])


# --- World content (GDD §15.0 "World content", Dec 7, 2026) ------------------------------------------------------

## A quiet stage-1 Sim for the world checks: no spawns, the necromancer standing at the start.
static func _quiet_sim(seed_value: int = 5) -> Sim:
	var sim := Sim.new(seed_value)
	sim.spawns_off = true
	return sim


static func _world_kinds() -> void:
	var E := preload("res://scripts/data/enemy_data.gd")
	# The Censer Angel: hovering, swooping through a necromancer who stands in its lane, climbing back.
	var sim := _quiet_sim()
	var k: int = sim.spawner.kind_index("censer_angel")
	var fl: Dictionary = E.KINDS[k]["fly"]
	var p: Vector3 = sim.motor.pos
	var i: int = sim.spawner.spawn_at(sim, k, Vector2(p.x + 12.0, p.z))
	var kit := sim.spawner.behaviours[k] as FlierKit
	kit.cd_charge[i] = 0.0
	sim.swarm.hp[i] = 1e9  # the starting Shadow Bolt must not kill it before it swoops
	var hovered: bool = is_equal_approx(sim.swarm.lift[i], float(fl["height"]))
	var low_seen: float = INF
	var hit_ground: bool = false
	var inp := PlayerInput.new()
	for t in 240:
		sim.step(inp)
		sim.motor.pos = p  # stands still in the lane
		sim.motor.vel = Vector3.ZERO
		if sim.swarm.alive[i] == 1:
			low_seen = minf(low_seen, sim.swarm.lift[i])
			if kit.mode[i] == CovenantKit.CHARGE_WARN and t < 60:
				hovered = hovered and sim.swarm.lift[i] >= float(fl["height"]) - 0.01
	var climbed: bool = sim.swarm.lift[i] > E.AIR_LOW_LIFT
	_check(hovered and low_seen <= E.AIR_LOW_LIFT and kit.charges >= 1 and kit.dealt > 0.0 and climbed,
			"censer angel: hovers %s, swoops low (%.2f m) %s, hits the necromancer in its lane %s, climbs back %s" % [hovered, low_seen, kit.charges >= 1, kit.dealt > 0.0, climbed])
	_check(is_equal_approx(FlierKit.swoop_lift(4.0, 0.3, 10.0, 0.5), 0.3) and is_equal_approx(FlierKit.hover_lift(1.0, 4.5, 2.0, 0.5), 2.0),
			"censer angel: the dive stops at its low point and the climb rises at its rate")
	# High in the air: a ground strike passes under it, a shot reaches it.
	var sim2 := _quiet_sim()
	var j: int = sim2.spawner.spawn_at(sim2, k, Vector2(sim2.motor.pos.x + 8.0, sim2.motor.pos.z))
	var hp0: float = sim2.swarm.hp[j]
	sim2.damage_enemy(j, 5.0, "skeleton_warrior")
	var missed: bool = sim2.swarm.hp[j] == hp0 and sim2.air_misses == 1
	sim2.damage_enemy(j, 5.0, "shadow_bolt")
	var shot: bool = is_equal_approx(sim2.swarm.hp[j], hp0 - 5.0)
	sim2.swarm.lift[j] = 0.3
	sim2.damage_enemy(j, 5.0, "skeleton_warrior")
	var low_hit: bool = is_equal_approx(sim2.swarm.hp[j], hp0 - 10.0)
	_check(missed and shot and low_hit, "censer angel: a ground strike misses it high %s, a shot reaches it %s, a ground strike hits it low %s" % [missed, shot, low_hit])
	# A zealot pack comes out tight.
	var sim3 := _quiet_sim()
	var zk: int = sim3.spawner.kind_index("zealot")
	var placed: int = sim3.spawner.spawn_pack(sim3, zk, 8)
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	for n in sim3.swarm.alive.size():
		if sim3.swarm.alive[n] == 1 and sim3.swarm.kind[n] == zk:
			xs.append(sim3.swarm.xs[n])
			zs.append(sim3.swarm.zs[n])
	var span: float = 0.0
	for a in xs.size():
		for b in xs.size():
			span = maxf(span, Vector2(xs[a] - xs[b], zs[a] - zs[b]).length())
	_check(placed == 8 and xs.size() == 8 and span < 6.0, "zealots: a pack of 8 comes out together (%d placed, %.1f m across)" % [placed, span])
	# The Shieldbearer's front.
	var arc: float = float(E.KINDS[sim.spawner.kind_index("shieldbearer")]["shield"]["arc"])
	var f := Vector2(1.0, 0.0)
	_check(ShieldKit.in_front(Vector2.ZERO, f, arc, Vector2(5.0, 1.0), 0.6) and not ShieldKit.in_front(Vector2.ZERO, f, arc, Vector2(-5.0, 0.5), 0.6)
			and not ShieldKit.in_front(Vector2.ZERO, f, arc, Vector2(0.5, 4.0), 0.6) and not ShieldKit.in_front(Vector2.ZERO, f, arc, Vector2(0.3, 0.0), 0.6),
			"shieldbearer: its front blocks from ahead, not from behind, the side or inside its body")
	var sim4 := _quiet_sim()
	var sk: int = sim4.spawner.kind_index("shieldbearer")
	var block: float = float(E.KINDS[sk]["shield"]["block"])
	var q: Vector3 = sim4.motor.pos + Vector3(10.0, 0.0, 0.0)
	var s: int = sim4.spawner.spawn_at(sim4, sk, Vector2(q.x, q.z))  # faces the necromancer: -x
	var shp: float = sim4.swarm.hp[s]
	sim4.damage_enemy(s, 10.0, "shadow_bolt", q + Vector3(-3.0, 1.0, 0.0))
	var front: bool = is_equal_approx(shp - sim4.swarm.hp[s], 10.0 * block)
	shp = sim4.swarm.hp[s]
	sim4.damage_enemy(s, 10.0, "shadow_bolt", q + Vector3(3.0, 1.0, 0.0))
	var back: bool = is_equal_approx(shp - sim4.swarm.hp[s], 10.0)
	shp = sim4.swarm.hp[s]
	sim4.damage_enemy(s, 10.0, "shadow_blast")
	var none: bool = is_equal_approx(shp - sim4.swarm.hp[s], 10.0)
	var turned: Vector2 = ShieldKit.turn_toward(Vector2(1.0, 0.0), Vector2(0.0, 1.0), 0.1)
	_check(front and back and none and is_equal_approx(turned.angle(), 0.1), "shieldbearer: ×%.1f from its front %s, full from behind %s, full with no origin %s, turns at its rate %s" % [block, front, back, none, is_equal_approx(turned.angle(), 0.1)])


static func _world_pois() -> void:
	var PD := preload("res://scripts/data/poi_data.gd")
	var RD := preload("res://scripts/data/relic_data.gd")
	# Challenge Cairn: the pack, then the relic.
	var sim := _quiet_sim()
	var cairn: ChallengeCairn = null
	var bell: SoulBell = null
	var ferry: Ferryman = null
	var n_c: int = 0
	var n_b: int = 0
	var n_f: int = 0
	for o: MapObject in sim.objects:
		if o is ChallengeCairn:
			n_c += 1
			cairn = o if cairn == null else cairn
		elif o is SoulBell:
			n_b += 1
			bell = o if bell == null else bell
		elif o is Ferryman:
			n_f += 1
			ferry = o
	_check(n_c == PD.CAIRNS_PER_DEPTH and n_b == PD.BELLS_PER_DEPTH and n_f == PD.FERRY_PER_DEPTH, "world: %d cairns, %d bells, %d Ferryman placed" % [n_c, n_b, n_f])
	if cairn == null or bell == null or ferry == null:
		return
	cairn.interact(sim)
	var pack_ok: bool = cairn.active and cairn.marked.size() == PD.CAIRN_PACK and cairn.left == PD.CAIRN_PACK
	var relics0: int = sim.relics.total
	for n in cairn.marked.size() - 1:
		sim.damage_enemy(cairn.marked[n], 1e9, "debug")
	cairn.step(sim, M.TICK)
	var not_yet: bool = cairn.active and cairn.left == 1 and sim.relics.total == relics0
	sim.damage_enemy(cairn.marked[-1], 1e9, "debug")
	cairn.step(sim, M.TICK)
	cairn.interact(sim)
	_check(pack_ok and not_yet and cairn.won and not cairn.active and sim.relics.total == relics0 + 1 and cairn.marked.size() == PD.CAIRN_PACK,
			"challenge cairn: a pack of %d %s, no relic while one lives %s, one relic when the last dies, once" % [PD.CAIRN_PACK, pack_ok, not_yet])
	# Soul Bell: every lying crystal flies home and arrives.
	var crystals0: int = sim.crystals
	for n in 20:
		sim.pickups.drop(Pickups.CRYSTAL, sim.motor.pos + Vector3(60.0 + float(n) * 5.0, 0.0, 30.0), 1.0)
	sim.pickups.drop(Pickups.GOLD, sim.motor.pos + Vector3(80.0, 0.0, -40.0), 1.0)
	bell.interact(sim)
	var flying: bool = bell.rung and bell.pulled >= 20
	for t in 600:
		sim.pickups.step(sim, M.TICK)
	var lying_crystals: int = 0
	var lying_gold: int = 0
	for n in sim.pickups.alive.size():
		if sim.pickups.alive[n] == 1:
			lying_crystals += 1 if sim.pickups.kind[n] == Pickups.CRYSTAL else 0
			lying_gold += 1 if sim.pickups.kind[n] == Pickups.GOLD else 0
	_check(flying and sim.crystals - crystals0 >= 20 and lying_crystals == 0 and lying_gold >= 1, "soul bell: every crystal flies home %s and arrives (%d), gold stays" % [flying, sim.crystals - crystals0])
	# The Ferryman: same offers for the same seed, prices, buy, too dear, leave.
	var offers: Array = []
	for n in 2:
		var s := _quiet_sim(9)
		for o: MapObject in s.objects:
			if o is Ferryman:
				o.interact(s)
				offers.append(Array((o as Ferryman).offer))
	var same: bool = offers.size() == 2 and offers[0] == offers[1] and (offers[0] as Array).size() == PD.FERRY_RELICS
	sim.gold = 0
	ferry.interact(sim)
	sim.step(PlayerInput.new())
	var shop: Array[Dictionary] = sim.level_ups.cards
	var priced: bool = shop.size() == PD.FERRY_RELICS + 2 and shop[-1]["type"] == "leave"
	for n in PD.FERRY_RELICS:
		priced = priced and int(shop[n]["price"]) == int(round(float(PD.FERRY_RELIC_PRICE[int(RD.ROWS[ferry.offer[n]]["rarity"])])))
	priced = priced and int(shop[PD.FERRY_RELICS]["price"]) == PD.FERRY_HEAL_PRICE
	sim.pick(0)  # no gold: nothing happens, the shop reopens
	var dear: bool = sim.state == Sim.State.CARDS and ferry.bought == 0 and sim.level_ups.cards.size() == PD.FERRY_RELICS + 2
	sim.gold = 500
	var r0: int = sim.relics.total
	var price: int = int(sim.level_ups.cards[0]["price"])
	sim.pick(0)
	var bought: bool = ferry.bought == 1 and sim.gold == 500 - price and sim.relics.total == r0 + 1 and sim.state == Sim.State.CARDS \
			and sim.level_ups.cards.size() == PD.FERRY_RELICS + 1
	sim.pick(sim.level_ups.cards.size() - 1)
	var left_ok: bool = not ferry.alive and not sim.level_ups.cards.any(func(c: Dictionary) -> bool: return c["type"] == "leave")
	_check(same and priced and dear and bought and left_ok and Ferryman.relic_price(ferry.offer[0], 3) == int(round(float(PD.FERRY_RELIC_PRICE[int(RD.ROWS[ferry.offer[0]]["rarity"])]) * 2.0)),
			"ferryman: same offers for the same seed %s, priced by rarity %s, too dear does nothing %s, a buy pays and grants %s, Leave sends him away %s" % [same, priced, dear, bought, left_ok])


static func _world_relics() -> void:
	var RD := preload("res://scripts/data/relic_data.gd")
	var PD := preload("res://scripts/data/poi_data.gd")
	var S := preload("res://scripts/data/stat_data.gd")
	var sim := _quiet_sim()
	var r: Relics = sim.relics
	var give := func(id: String, n: int) -> void:
		for c in n:
			r.grant(sim, Relics.index_of(id))
	_check(RD.ROWS.size() == 40, "relics: 40 rows (%d)" % RD.ROWS.size())
	var ids: Dictionary = {}
	for row: Dictionary in RD.ROWS:
		ids[row["id"]] = true
		if not ResourceLoader.exists(row["icon"]):
			_check(false, "relics: icon of %s exists" % row["id"])
	_check(ids.size() == 40, "relics: ids are unique")
	give.call("potters_glove", 2)
	give.call("font_water", 2)
	give.call("barrow_dirt", 1)
	give.call("portal_shard", 2)
	_check(r.jar_extra() == 2 and is_equal_approx(r.font_rate(), 1.5) and is_equal_approx(r.mound_mult(), 1.5) and is_equal_approx(r.portal_heal_add(), 0.3),
			"relics: Potter's Glove, Font Water, Barrow Dirt and Portal Shard scale with copies")
	give.call("altar_ember", 1)
	var one: float = r.altar_time(PD.ALTAR_CHALLENGE_TIME)
	give.call("altar_ember", 9)
	_check(is_equal_approx(one, PD.ALTAR_CHALLENGE_TIME - RD.EMBER_CUT) and is_equal_approx(r.altar_time(PD.ALTAR_CHALLENGE_TIME), RD.EMBER_MIN_TIME), "relics: Altar Ember shortens a challenge, never under its floor")
	sim.hp = 50.0
	give.call("coffin_nail", 2)
	r.on_coffin(sim)
	_check(is_equal_approx(sim.hp, 50.0 + 2.0 * RD.NAIL_HEAL), "relics: Coffin Nail heals per copy on a coffin")
	# Damage share: Cursed Tooth with curses, Miser's Skull capped, Martyr's Ember below its HP share.
	give.call("cursed_tooth", 2)
	sim.curses = 3
	var d1: float = r.damage_share(sim)
	give.call("miser_skull", 1)
	sim.gold = 100000
	var d2: float = r.damage_share(sim) - d1
	sim.gold = 0
	sim.hp = sim.max_hp * 0.2
	give.call("martyrs_ember", 1)
	var d3: float = r.damage_share(sim) - d1
	sim.hp = sim.max_hp
	_check(is_equal_approx(d1, 2.0 * 3.0 * RD.TOOTH_DAMAGE) and is_equal_approx(d2, RD.MISER_CAP) and is_equal_approx(d3, RD.MARTYR_DAMAGE),
			"relics: Cursed Tooth per curse per copy, Miser's Skull capped, Martyr's Ember while low")
	var dmg0: float = sim.stats.value(S.Stat.DAMAGE)
	sim.curses = 3
	r.step(sim, M.TICK)
	var on: bool = is_equal_approx(float(r.held["damage"]), d1) and sim.stats.value(S.Stat.DAMAGE) > dmg0
	sim.curses = 0
	r.step(sim, M.TICK)
	var off: bool = is_equal_approx(float(r.held["damage"]), 0.0) and is_equal_approx(sim.stats.value(S.Stat.DAMAGE), dmg0)
	_check(on and off, "relics: the dynamic Damage share goes on %s and comes off %s through RunStats" % [on, off])
	# Trophy Hook on an elite only; Featherbone only airborne, soft-capped; the Ouroboros chain.
	give.call("trophy_hook", 2)
	var ek: int = sim.spawner.kind_index("elite_footman")
	var pk: int = sim.spawner.kind_index("recruit")
	var p: Vector3 = sim.motor.pos
	var e: int = sim.spawner.spawn_at(sim, ek, Vector2(p.x + 20.0, p.z))
	var f: int = sim.spawner.spawn_at(sim, pk, Vector2(p.x - 20.0, p.z))
	_check(is_equal_approx(r.hit_mult(sim, e), 1.0 + 2.0 * RD.HOOK_DAMAGE) and is_equal_approx(r.hit_mult(sim, f), 1.0), "relics: Trophy Hook raises hits on elites only")
	give.call("featherbone", 1)
	var ground_m: float = r.taken_mult(sim)
	sim.motor.pos.y += 2.0
	var air_m: float = r.taken_mult(sim)
	give.call("featherbone", 20)
	var floor_m: float = r.taken_mult(sim)
	sim.motor.pos.y -= 2.0
	_check(is_equal_approx(ground_m, 1.0) and is_equal_approx(air_m, RD.FEATHER_MULT) and is_equal_approx(floor_m, RD.FEATHER_FLOOR), "relics: Featherbone only in the air, soft-capped")
	var sim2 := _quiet_sim()
	sim2.relics.grant(sim2, Relics.index_of("ouroboros"))
	var a: int = sim2.spawner.spawn_at(sim2, pk, Vector2(p.x + 20.0, p.z))
	var b: int = sim2.spawner.spawn_at(sim2, pk, Vector2(p.x + 22.0, p.z))
	var far: int = sim2.spawner.spawn_at(sim2, pk, Vector2(p.x + 40.0, p.z))
	sim2.swarm.grid.build(sim2.swarm.xs, sim2.swarm.zs, sim2.swarm.alive)  # the swarm's grid, as after its step
	var hb: float = sim2.swarm.hp[b]
	var hf: float = sim2.swarm.hp[far]
	sim2.damage_enemy(a, 10.0, "shadow_bolt")
	_check(is_equal_approx(hb - sim2.swarm.hp[b], 10.0 * RD.CHAIN_SHARE) and sim2.swarm.hp[far] == hf and sim2.relics.chains == 1,
			"relics: the Ouroboros chains once to the nearest enemy for its share, not farther, not again")
	# Movement and count relics in a stepped Sim: Gravel Heel on a hop, Drummer's Femur on ghost attacks, the Tally,
	# Bloodied Spur after a step, Slide Salve while sliding, Racing Heart at speed, Last Rites in the Reckoning.
	var sim3 := _quiet_sim()
	var r3: Relics = sim3.relics
	for id: String in ["gravel_heel", "drummers_femur", "reapers_tally", "bloodied_spur", "slide_salve", "racing_heart", "last_rites", "alchemists_dregs", "twin_bones"]:
		r3.grant(sim3, Relics.index_of(id))
	sim3.motor.hops_total += 1
	sim3.host.attacks += RD.FEMUR_EVERY
	sim3.kills = RD.TALLY_EVERY * 3
	sim3.motor.steps_used += 1
	sim3.motor.sliding = true
	sim3.hp = 10.0
	r3.step(sim3, M.TICK)
	var spur: bool = sim3.t < r3.spur_until
	var tally: float = r3.damage_share(sim3)
	_check(r3.quakes == 1 and r3.femur_novas == 1 and spur and is_equal_approx(tally, 3.0 * RD.TALLY_DAMAGE + RD.SPUR_DAMAGE) and r3.salve_healed > 0.0,
			"relics: Gravel Heel cracks on a hop, Drummer's Femur on its 15th ghost attack, the Tally per %d kills, the Spur after a step, the Salve while sliding" % RD.TALLY_EVERY)
	sim3.motor.vel = Vector3(RD.HEART_MIN_SPEED + 1.0, 0.0, 0.0)
	r3.step(sim3, M.TICK)
	var heart: bool = is_equal_approx(float(r3.held["haste"]), RD.HEART_HASTE)
	sim3.motor.vel = Vector3.ZERO
	sim3.reckoning.active = true
	var rites: float = r3.damage_share(sim3) - tally
	_check(heart and is_equal_approx(rites, RD.RITES_DAMAGE), "relics: Racing Heart's haste above its speed, Last Rites in the Reckoning")
# --- The last five summon classes (GDD §15.0 "The last five summon classes") ---

## Their ids, in WeaponData order.
const LAST_CLASSES: Array[String] = ["banshee", "spawn_of_the_deep", "powder_wraith", "bound_succubus", "grave_mender"]


## A Sim with the necromancer's feet at the origin, its swarm replaced by `sw`, and class `id` added and laid out.
static func _class_sim(seed_value: int, sw: EnemySwarm, id: String) -> Array:
	var sim := Sim.new(seed_value)
	sim.swarm = sw
	sim.motor.pos = Vector3.ZERO
	var w: Weapon = sim.arsenal.add_weapon(id)
	sim.host.sync(sim)
	return [sim, w]


static func _class2_rows() -> void:
	var UD := preload("res://scripts/data/unlock_data.gd")
	var ok: bool = true
	var tomes: Dictionary = {}
	for id: String in LAST_CLASSES:
		var row: Dictionary = Arsenal.weapon_row(id)
		var cyc: Array = row.get("beyond", [])
		ok = ok and row.get("kind", "") == "summon" and (row["levels"] as Array).size() == 7 and not cyc.is_empty() \
				and (cyc[0] as Dictionary).has("damage") and not Arsenal.evolution_row(id).is_empty() \
				and not Arsenal.tome_row(String(row["tome"])).is_empty() and not String(row["tome"]) in ["move_speed", "luck", "curse"] \
				and not Unlocks.row_for(id, UD.ROWS).is_empty() and not UD.ORIGINAL_WEAPONS.has(id) and ResourceLoader.exists(row["sprite"]) \
				and ResourceLoader.exists(row["icon"]) and ResourceLoader.exists(Arsenal.evolution_row(id)["sprite"])
		tomes[row["tome"]] = true
	var sim := Sim.new(41)
	var caps_ok: bool = true
	for id: String in LAST_CLASSES:
		var w: Weapon = sim.arsenal.add_weapon(id)
		while w.level_up(3.0):
			pass
		caps_ok = caps_ok and int(w.stats["ghosts"]) <= 3 and int(w.stats.get("charms", 0)) <= 3
		if id == "powder_wraith":  # the bomber can never fly again before it re-formed
			caps_ok = caps_ok and float(w.stats["interval"]) > float(w.stats["travel"]) + float(w.stats["reform"])
		if id == "spawn_of_the_deep":  # a grab never holds as long as a stuck check
			caps_ok = caps_ok and float(w.stats["hold_cap"]) < preload("res://scripts/data/combat_data.gd").STUCK_CHECK_INTERVAL
	_check(ok and caps_ok and tomes.size() == 5, "the last five classes have 7 levels, a damage-first beyond cycle, an evolution, five different unlocked paired tomes, an unlock row and art (%s); squads and charms stay at 3 or fewer at Lv 50, the bomber re-forms before it flies, a grab is shorter than a stuck check (%s)" % [ok, caps_ok])


static func _banshee_weak() -> void:
	var r: Array = _class_sim(43, _kind_swarm([Vector2(2.0, 0.0), Vector2(30.0, 0.0)], [0, 0]), "banshee")
	var sim: Sim = r[0]
	var b := r[1] as Banshee
	var sw: EnemySwarm = sim.swarm
	b.step(sim, MovementData.TICK)  # the timer starts at 0: the first banshee wails at once
	var wail_ok: bool = b.wail_count == 1 and sw.hp[0] < 100.0 and sw.hp[1] == 100.0 and is_equal_approx(sw.speed[0], 4.0 * 0.65) and sw.speed[1] == 4.0
	var m: float = float(sim.stage["damage_mult"])
	var hp0: float = sim.hp
	sim.damage_player(10.0, 0, sw.gen[0])
	var weak_hit: float = hp0 - sim.hp
	b.wails.slow(sim, 0, 0.35, 2.5)  # a second wail only refreshes it
	hp0 = sim.hp
	sim.damage_player(10.0, 0, sw.gen[0])
	var again: float = hp0 - sim.hp
	hp0 = sim.hp
	sim.damage_player(10.0, 1, sw.gen[1])
	var plain: float = hp0 - sim.hp
	hp0 = sim.hp
	sim.damage_player(10.0, 0, sw.gen[0] + 1)  # a reused slot is someone else
	var other: float = hp0 - sim.hp
	hp0 = sim.hp
	sim.hostile_shots.fire(sim.motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0), Vector3.ZERO, 1.0, 10.0, 0.3, 0, sw.gen[0])
	sim.hostile_shots.step(sim, MovementData.TICK)
	var bolt: float = hp0 - sim.hp
	var w: float = float(b.stats["weak"])
	var weak_ok: bool = is_equal_approx(weak_hit, 10.0 * m * (1.0 - w)) and is_equal_approx(again, weak_hit) and is_equal_approx(plain, 10.0 * m) \
			and is_equal_approx(other, 10.0 * m) and is_equal_approx(bolt, weak_hit)
	b.wails.step(sim, 5.0)
	hp0 = sim.hp
	sim.damage_player(10.0, 0, sw.gen[0])
	var over_ok: bool = is_equal_approx(hp0 - sim.hp, 10.0 * m) and sw.speed[0] == 4.0
	_check(wail_ok and weak_ok and over_ok, "banshee wail hits and slows the ring only (%s); a weakened enemy's contact and bolt hit %.0f%% less, once, never stacking, only from that enemy (%s); it wears off (%s)" % [wail_ok, w * 100.0, weak_ok, over_ok])


static func _spawn_hold() -> void:
	var boss: int = -1
	for k in E_KINDS().size():
		if E_KINDS()[k].get("boss", false):
			boss = k
			break
	var r: Array = _class_sim(47, _kind_swarm([Vector2(4.0, 0.0), Vector2(4.6, 0.0), Vector2(4.0, 0.7), Vector2(20.0, 0.0)], [0, 0, boss, 0]), "spawn_of_the_deep")
	var sim: Sim = r[0]
	var sp := r[1] as SpawnOfTheDeep
	var sw: EnemySwarm = sim.swarm
	sp.step(sim, MovementData.TICK)
	var hold_ok: bool = sp.grabs == 1 and sw.speed[0] < 0.2 and sw.speed[1] < 0.2 and is_equal_approx(sw.speed[2], 4.0 * 0.6) and sw.speed[3] == 4.0
	var guard_ok: bool = not sim.holds.can_hold(sim, 0) and sim.holds.can_hold(sim, 3)
	var fw := sim.arsenal.add_weapon("frost_wraith") as FrostWraith  # the freeze honours the same guard
	sim.host.sync(sim)
	fw.immune_until.resize(preload("res://scripts/data/combat_data.gd").ALIVE_CAP)
	fw.immune_gen.resize(preload("res://scripts/data/combat_data.gd").ALIVE_CAP)
	fw.immune_gen.fill(-1)
	fw.attack(sim, fw.first)
	var shared_ok: bool = fw.freezes.slot.find(0) < 0
	var hp_held: float = sw.hp[0]  # after the freeze's own hit
	var t: float = 0.0
	while t < sp.hold_for(sim) + 0.3:
		sp.holds.step(sim, MovementData.TICK)
		sp.squeeze_t -= MovementData.TICK
		if sp.squeeze_t <= 0.0:
			sp.squeeze_t += float(sp.stats["squeeze_tick"])
			sp.squeeze(sim)
		t += MovementData.TICK
	var squeezed: float = hp_held - sw.hp[0]
	var want: float = sp.hit_damage(sim) * float(sp.stats["hold_time"]) / float(sp.stats["hold_time"])
	var free_ok: bool = sp.holds.slot.is_empty() and is_equal_approx(sw.speed[0], 4.0) and is_equal_approx(sw.speed[2], 4.0) and sw.hp[3] == 100.0
	var squeeze_ok: bool = squeezed >= want * 0.8 and squeezed <= want * 1.25
	sim.t += t + float(sp.stats["thaw_grace"])  # the hold and its grace are over
	_check(hold_ok and guard_ok and shared_ok and free_ok and squeeze_ok and sim.holds.can_hold(sim, 0),
			"spawn grab holds the pack fast, a boss only slowed (%s); no class may hold it again yet (%s, the freeze too %s); the hold releases (%s) after squeezing %.1f of %.1f (%s), and it may be held again after the grace" % [hold_ok, guard_ok, shared_ok, free_ok, squeezed, want, squeeze_ok])


static func _powder_bomber() -> void:
	var r: Array = _class_sim(53, _kind_swarm([Vector2(9.0, 0.0), Vector2(9.6, 0.0), Vector2(9.0, 0.6), Vector2(-12.0, 0.0)], [0, 0, 0, 0]), "powder_wraith")
	var sim: Sim = r[0]
	var pw := r[1] as PowderWraith
	var sw: EnemySwarm = sim.swarm
	var k: int = pw.first
	var travel: float = float(pw.stats["travel"])
	var reform: float = float(pw.stats["reform"])
	var left_ok: bool = false
	var gone_ok: bool = false
	var launches := PackedInt32Array()
	for n in int((travel + reform + 0.2) / MovementData.TICK):
		sim.ticks += 1
		sim.t += MovementData.TICK
		sim.host.begin_tick()
		pw.step(sim, MovementData.TICK)
		if launches.is_empty() or launches[launches.size() - 1] != sim.host.pounce_tick[k]:
			launches.append(sim.host.pounce_tick[k])
		var age: float = float(sim.ticks - sim.host.pounce_tick[k]) * MovementData.TICK
		if launches.size() == 1 and age < travel * 0.5:
			left_ok = left_ok or (pw.ghost_visible(sim, k) and pw.bursts == 0)
		elif launches.size() == 1 and age > travel + 0.05 and age < travel + reform - 0.05:
			gone_ok = not pw.ghost_visible(sim, k) and pw.bursts == 1
			sim.host.timer[k] = 0.0  # its timer is up, but it has not re-formed: it must not fly
	var again: int = 0 if launches.size() == 2 and float(launches[1] - launches[0]) * MovementData.TICK >= travel + reform - 1e-4 else 1
	var back_ok: bool = launches.size() == 2 and pw.ghost_visible(sim, k)
	var hit_ok: bool = sw.hp[0] < 100.0 and sw.hp[1] < 100.0 and sw.hp[2] < 100.0 and sw.hp[3] == 100.0
	var mid: Vector3 = BoneHounds.pounce_pos(Vector3.ZERO, Vector3(9.0, 0.9, 0.0), 0.25, 3.0)
	var arc_ok: bool = mid.y > 2.0
	_check(left_ok and gone_ok and back_ok and again == 0 and hit_ok and arc_ok,
			"powder wraith flies out on its arc (%s, %s), bursts once on the pack and not the lone one (%s), is gone until it re-forms and cannot fly before (%s), then is back at its post (%s)" % [left_ok, arc_ok, hit_ok, gone_ok, back_ok])


static func _succubus_charm() -> void:
	var boss: int = -1
	var elite: int = -1
	for k in E_KINDS().size():
		var row: Dictionary = E_KINDS()[k]
		if boss < 0 and row.get("boss", false):
			boss = k
		if elite < 0 and row.get("elite", false) and String(row.get("behaviour", "")) == "":
			elite = k
	# slot 0: a boss right by her; slot 1: an elite; slot 2: a recruit (the one charmed); slot 3: its victim, touching.
	var sw: EnemySwarm = _kind_swarm([Vector2(0.9, 0.0), Vector2(1.0, 0.5), Vector2(1.6, 0.0), Vector2(2.6, 0.0)], [boss, elite, 0, 0])
	sw.dps[2] = 8.0
	var r: Array = _class_sim(59, sw, "bound_succubus")
	var sim: Sim = r[0]
	var bs := r[1] as BoundSuccubus
	var pick_ok: bool = not BoundSuccubus.charmable(sim, 0, true) and not BoundSuccubus.charmable(sim, 1, false) and BoundSuccubus.charmable(sim, 1, true) and BoundSuccubus.charmable(sim, 2, false)
	var post: Vector3 = bs.ghost_pos(sim, bs.first, sim.motor.pos, sim.motor.facing)
	var spots: Array[Vector2] = [Vector2(-0.6, 0.0), Vector2(0.0, -0.9), Vector2(0.2, 0.0), Vector2(0.7, 0.0)]  # boss and elite near her post; the recruit nearest it; its victim touching it
	for j in 4:
		sw.xs[j] = post.x + spots[j].x
		sw.zs[j] = post.z + spots[j].y
	sw.grid.build(sw.xs, sw.zs, sw.alive)
	bs.step(sim, MovementData.TICK)
	var charm_ok: bool = bs.charmed.size() == 1 and bs.charmed[0] == 2 and sw.lure[2] == 3 and sw.dps[2] == 0.0
	var hp0: float = sim.hp
	sim._contact(1.0)
	var calm_ok: bool = sim.hp >= hp0 or sim.hp == sim.max_hp
	for n in 60:  # 1 s
		bs._charmed_step(sim, MovementData.TICK)
	var bite_ok: bool = bs.bites >= 2 and sw.hp[3] < 100.0 and float(sim.damage_by.get("bound_succubus", 0.0)) > 0.0 and sw.hp[0] == 100.0
	var x0: float = sw.xs[2]
	sw.xs[3] = sw.xs[2] + 4.0  # the victim steps away: the charmed one walks at it, not at the necromancer
	sw.step(Vector3(-20.0, 0.0, 0.0), MovementData.TICK, Ground.plane(Vector2.ZERO), sim.rng)
	var walk_ok: bool = sw.xs[2] > x0
	sim.damage_enemy(3, 1e6, "selfcheck")  # its victim dies: the next nearest (the elite) is taken
	bs._charmed_step(sim, MovementData.TICK)
	var retarget_ok: bool = sw.lure[2] == 1 or sw.lure[2] == 0
	for n in int(8.0 / MovementData.TICK):
		bs._charmed_step(sim, MovementData.TICK)
	var release_ok: bool = bs.charmed.is_empty() and sw.lure[2] == -1 and sw.dps[2] == 8.0 and bs.released == 1
	var sw2: EnemySwarm = _swarm([Vector2(5.0, 0.0), Vector2(4.0, 0.0), Vector2(6.5, 0.0)])  # charmed at 5 m; one nearer him, one farther out
	var out_ok: bool = BoundSuccubus.victim_for(sw2, 0, 9.0, PackedInt32Array(), Vector3.ZERO) == 2 \
			and BoundSuccubus.victim_for(sw2, 0, 9.0, PackedInt32Array([2]), Vector3.ZERO) == 1
	release_ok = release_ok and out_ok
	_check(pick_ok and charm_ok and calm_ok and bite_ok and walk_ok and retarget_ok and release_ok,
			"succubus charms a plain enemy, never a boss, an elite only evolved (%s, %s); the charmed one does no contact damage (%s), bites its victim for this weapon (%s), walks at it (%s), takes another when it dies (%s), and is released with its damage back, a victim farther out chosen first (%s)" % [pick_ok, charm_ok, calm_ok, bite_ok, walk_ok, retarget_ok, release_ok])


static func _mender_heal() -> void:
	var C := preload("res://scripts/data/combat_data.gd")
	var SPD := preload("res://scripts/data/spell_data.gd")
	var r: Array = _class_sim(61, _kind_swarm([Vector2(1.5, 0.0), Vector2(9.0, 0.0)], [0, 0]), "grave_mender")
	var sim: Sim = r[0]
	var gm := r[1] as GraveMender
	var sip := sim.arsenal.add_weapon("soul_siphon") as SoulSiphonSpell
	sim.host.sync(sim)
	gm.stats["heal"] = 100.0  # a huge heal: the shared ceiling must hold it
	sim.max_hp = 10000.0
	sim.hp = 1.0
	var t: float = 0.0
	var siphoned: float = 0.0
	while t < 2.0:
		sim.heal_room = SoulSiphonSpell.heal_budget(sim.heal_room, C.WEAPON_HEAL_CAP, MovementData.TICK)
		gm.attack(sim, gm.first)
		siphoned += sim.weapon_heal(50.0)  # the siphon's share comes out of the same room
		t += MovementData.TICK
	var total: float = sim.hp - 1.0
	var cap_ok: bool = total <= C.WEAPON_HEAL_CAP * (t + SPD.HEAL_BUCKET_S) + 1e-3 and total > C.WEAPON_HEAL_CAP * (t - 0.1)
	var ring_ok: bool = sim.swarm.hp[0] < 100.0 and sim.swarm.hp[1] == 100.0 and sip != null
	var m: float = float(sim.stage["damage_mult"])
	var hp0: float = sim.hp
	sim.damage_player(10.0)
	var unwarded_ok: bool = is_equal_approx(hp0 - sim.hp, 10.0 * m)
	sim.arsenal.evolve("grave_mender", 0.0, "selfcheck", true)
	gm.attack(sim, gm.first)
	hp0 = sim.hp
	sim.damage_player(10.0)
	var ward_ok: bool = is_equal_approx(hp0 - sim.hp, 10.0 * m * (1.0 - float(gm.stats["ward"])))
	gm.attack(sim, gm.first)  # a second pulse refreshes, never stacks
	hp0 = sim.hp
	sim.damage_player(10.0)
	var once_ok: bool = is_equal_approx(hp0 - sim.hp, 10.0 * m * (1.0 - float(gm.stats["ward"])))
	sim.t += float(gm.stats["ward_time"]) + 0.01
	hp0 = sim.hp
	sim.damage_player(10.0)
	var off_ok: bool = is_equal_approx(hp0 - sim.hp, 10.0 * m)
	_check(cap_ok and ring_ok and unwarded_ok and ward_ok and once_ok and off_ok,
			"mender and siphon together heal %.1f HP in %.1f s, held to the shared %.0f HP/s ceiling (%s); its ring nips the near enemy only (%s); the Profane Bishop's ward cuts a hit once (%s, %s, %s) and lapses (%s)" % [total, t, C.WEAPON_HEAL_CAP, cap_ok, ring_ok, unwarded_ok, ward_ok, once_ok, off_ok])


static func _release_point() -> void:
	var sw: EnemySwarm = _swarm([Vector2(5.5, 0.0), Vector2(7.0, 0.0), Vector2(7.5, 0.5), Vector2(20.0, 0.0)])
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	var mark := Vector3(5.0, 0.9, 0.0)
	var follow: Vector3 = GhostAim.release_point(sw, mark, 0, sw.gen[0], 2.0, a, b)
	var g0: int = sw.gen[0]
	sw.kill(0)
	sw.grid.build(sw.xs, sw.zs, sw.alive)
	var mates: Vector3 = GhostAim.release_point(sw, mark, 0, g0, 2.0, a, b)
	var none: Vector3 = GhostAim.release_point(sw, Vector3(-10.0, 0.9, 0.0), -1, 0, 2.0, a, b)
	var far_target: Vector3 = GhostAim.release_point(sw, mark, 3, sw.gen[3], 2.0, a, b)  # walked too far: not chased
	var ok: bool = follow.is_equal_approx(sw.centre(0)) and (mates.x == 7.0 or mates.x == 7.5) and none.is_equal_approx(Vector3(-10.0, 0.9, 0.0)) and far_target.x != 20.0
	_check(ok, "a leap, dive or bomb lands on its target where it walked to, on its pack-mates if it died, on the mark if nobody is near, and never chases a target far from the mark")


static func _synergies2() -> void:
	var sim := Sim.new(67)
	var ok: bool = true
	for pair: Array in [["banshee", "frost_wraith", "dirge_of_winter"], ["grave_mender", "corpse_abomination", "flesh_and_faith"], ["spawn_of_the_deep", "powder_wraith", "depth_charge"]]:
		var a: Weapon = sim.arsenal.weapon(pair[0])
		if a == null:
			a = sim.arsenal.add_weapon(pair[0])
		var b: Weapon = sim.arsenal.weapon(pair[1])
		if b == null:
			b = sim.arsenal.add_weapon(pair[1])
		var before: int = Synergies.active(sim.arsenal).size()
		if a.level < 2:
			a.level_up(1.0)
		var half: bool = Synergies.active(sim.arsenal).size() == before
		if b.level < 2:
			b.level_up(1.0)
		var on: bool = false
		for row: Dictionary in Synergies.active(sim.arsenal):
			on = on or row["id"] == pair[2]
		ok = ok and half and on
	var iv: float = Synergies.mult(sim.arsenal, "banshee", "interval")
	var dm: float = Synergies.mult(sim.arsenal, "powder_wraith", "damage")
	_check(ok and is_equal_approx(iv, 0.85) and is_equal_approx(dm, 1.2), "the three new synergies switch on at Lv 2 of both classes (%s); Dirge of Winter x%.2f interval, Depth Charge x%.2f damage" % [ok, iv, dm])

# --- The last six spells (GDD §15.0 "The last six spells") ---------------------------------

## A test Sim holding weapon `id`, with no spawns; the swarm grid rebuilt by _grid().
static func _spell_sim(seed_value: int, id: String) -> Sim:
	var sim := Sim.new(seed_value)
	sim.arsenal.add_weapon(id)
	return sim


## Spawns a still enemy of kind k at offset (dx, dz) from the necromancer with `hp` HP; returns its slot.
static func _put_enemy(sim: Sim, k: int, dx: float, dz: float, hp: float) -> int:
	var p: Vector3 = sim.motor.pos
	return sim.swarm.spawn(k, p.x + dx, p.z + dz, hp, 0.0, 0.0, 0.5, 0.9, sim.ground)


## Rebuilds the swarm's grid (as EnemySwarm.step() does each tick).
static func _grid(sim: Sim) -> void:
	sim.swarm.grid.build(sim.swarm.xs, sim.swarm.zs, sim.swarm.alive)


## The kind index of the miniboss (a big enemy: never thrown, held or knocked).
static func _big_kind() -> int:
	const EK := preload("res://scripts/data/enemy_data.gd")
	for k in EK.KINDS.size():
		if EK.KINDS[k].get("miniboss", false):
			return k
	return 0


static func _last_six_spells() -> void:
	const SPD := preload("res://scripts/data/spell_data.gd")
	var dt: float = MovementData.TICK
	# Corpse Explosion: the feed, the burst test, and the chain bounds (per tick, per second, depth).
	var cs := _spell_sim(11, "corpse_explosion")
	var ce := cs.arsenal.weapon("corpse_explosion") as CorpseExplosionSpell
	ce.step(cs, dt)  # starts reading the feed from now
	var near_e: int = _put_enemy(cs, 0, 3.0, 0.0, 1.0)
	var far_e: int = _put_enemy(cs, 0, 40.0, 0.0, 1.0)
	_grid(cs)
	cs.damage_enemy(near_e, 10.0, "shadow_bolt")
	cs.damage_enemy(far_e, 10.0, "shadow_bolt")
	ce._read_feed(cs)
	var feed_ok: bool = ce.fresh_at.size() == 1 and absf(ce.fresh_at[0].x - (cs.motor.pos.x + 3.0)) < 0.01
	var g := Vector3(0.0, 0.0, 0.0)
	var burst_ok: bool = CorpseExplosionSpell.in_burst(g, 2.2, Vector3(1.5, 0.9, 1.5)) and not CorpseExplosionSpell.in_burst(g, 2.2, Vector3(2.5, 0.9, 0.0))
	ce.fresh_at.clear()
	ce.fresh_t.clear()
	ce.stats["chain"] = 3
	ce.stats["damage"] = 1000.0
	ce.stats["radius"] = 1.6
	for x in 12:  # a packed field of weak enemies: every burst kills, so the chain would run away unbounded
		for z in 12:
			_put_enemy(cs, 0, 2.0 + float(x) * 0.9, -5.0 + float(z) * 0.9, 1.0)
	_grid(cs)
	ce._charge(cs.motor.pos + Vector3(2.0, 0.0, 0.0), 0.1, 0)
	var ticks_seen: int = 0
	for i in 300:
		_grid(cs)
		cs.ticks += 1
		cs.t += dt
		ce.step(cs, dt)
		ticks_seen += 1
	var chain_ok: bool = ce.chained > 0 and ce.deepest <= 3 and ce.peak_tick <= SPD.CORPSE_PER_TICK and ce.peak_second <= SPD.CORPSE_PER_SECOND and ce.at.size() <= SPD.CORPSE_CAP
	_check(feed_ok and burst_ok and chain_ok, "corpse explosion: a kill near him leaves a corpse, a far one none (%s); burst test (%s); a chain runs (%d links, %d deep of 3) but at most %d bursts a tick (%d) and %d a second (%d)"
			% [feed_ok, burst_ok, ce.chained, ce.deepest, SPD.CORPSE_PER_TICK, ce.peak_tick, SPD.CORPSE_PER_SECOND, ce.peak_second])

	# Undertow: the lane test; a wave hits and shoves what is ahead; a big enemy resists.
	var o2 := Vector2.ZERO
	var d2 := Vector2(1.0, 0.0)
	var lane_ok: bool = UndertowSpell.in_lane(o2, d2, 2.0, 4.0, 1.5, Vector2(3.0, 1.0), 0.5) and not UndertowSpell.in_lane(o2, d2, 2.0, 4.0, 1.5, Vector2(6.0, 0.0), 0.5) \
			and not UndertowSpell.in_lane(o2, d2, 2.0, 4.0, 1.5, Vector2(3.0, 2.5), 0.5) and not UndertowSpell.in_lane(o2, d2, 2.0, 4.0, 1.5, Vector2(-3.0, 0.0), 0.5)
	var us := _spell_sim(12, "undertow")
	var ut := us.arsenal.weapon("undertow") as UndertowSpell
	us.motor.facing = Vector2(1.0, 0.0)
	var ahead: int = _put_enemy(us, 0, 5.0, 0.0, 1000.0)
	var big: int = _put_enemy(us, _big_kind(), 6.0, 0.5, 5000.0)
	var x0: float = us.swarm.xs[ahead]
	var bx0: float = us.swarm.xs[big]
	for i in 90:
		_grid(us)
		us.swarm.step(us.motor.pos, dt, us.ground, us.rng)
		ut.step(us, dt)
	var wave_ok: bool = ut.rolled >= 1 and ut.shoved >= 1 and ut.resisted >= 1 and us.swarm.hp[ahead] < 1000.0 and us.swarm.xs[ahead] > x0 + 1.5 \
			and us.swarm.hp[big] < 5000.0 and absf(us.swarm.xs[big] - bx0) < 0.3
	_check(lane_ok and wave_ok, "undertow: lane test (%s); a wave hits and shoves the enemy ahead %.1f m back, a miniboss is hit but not moved (%.2f m) (%s)" % [lane_ok, us.swarm.xs[ahead] - x0, us.swarm.xs[big] - bx0, wave_ok])

	# Bone Mines: laid per distance (standing lays none), capped, armed only after MINE_ARM_TIME.
	var ms := _spell_sim(13, "bone_mines")
	var bm := ms.arsenal.weapon("bone_mines") as BoneMinesSpell
	for i in 120:  # standing still
		bm.step(ms, dt)
	var still_ok: bool = bm.dropped == 0
	for i in 100:  # 0.2 m a tick = 20 m: one mine every 4.5 m
		ms.motor.pos.x += 0.2
		bm.step(ms, dt)
	var paced: int = bm.dropped
	var pace_ok: bool = paced == int(20.0 / float(bm.stats["spacing"]))
	for i in 2000:
		ms.motor.pos.x += 0.2
		bm.step(ms, dt)
	var cap_ok: bool = bm.at.size() <= int(bm.stats["mines"]) and bm.at.size() > 0
	var newest: Vector3 = bm.at[bm.at.size() - 1]
	var age0: float = bm.age[bm.age.size() - 1]
	var sitter: int = ms.swarm.spawn(0, newest.x, newest.z, 1000.0, 0.0, 0.0, 0.5, 0.9, ms.ground)
	_grid(ms)
	var early: bool = false
	var t_left: float = SPD.MINE_ARM_TIME - age0 - 2.0 * dt
	while t_left > 0.0:
		bm.step(ms, dt)  # standing on it (he no longer moves): too soon
		t_left -= dt
		early = early or ms.swarm.hp[sitter] < 1000.0
	for i in 10:
		bm.step(ms, dt)
	var arm_ok: bool = not early and ms.swarm.hp[sitter] < 1000.0 and bm.burst_n == 1
	var touch_ok: bool = BoneMinesSpell.touches(g, Vector3(0.9, 0.9, 0.0), 0.5) and not BoneMinesSpell.touches(g, Vector3(1.5, 0.9, 0.0), 0.5) and not BoneMinesSpell.touches(g, Vector3(0.2, 5.0, 0.0), 0.5)
	_check(still_ok and pace_ok and cap_ok and arm_ok and touch_ok, "bone mines: none standing (%s), one per %.1f m travelled (%d in 20 m, %s), at most %d down (%s), set off only once armed (%s), touch test (%s)"
			% [still_ok, float(bm.stats["spacing"]), paced, pace_ok, int(bm.stats["mines"]), cap_ok, arm_ok, touch_ok])

	# Wheel of Eyes: rebounds off a wall-steep grade and the rim, not off rideable ground; rolls on the ground.
	var steep := Vector2(MovementData.WALL_GRADE_LO + 0.3, 0.0)
	var r1: Vector2 = WheelOfEyesSpell.bounce(Vector2(1.0, 0.0), steep, Vector2.ZERO, 0.0)
	var r2: Vector2 = WheelOfEyesSpell.bounce(Vector2(1.0, 0.0), Vector2(0.5, 0.0), Vector2.ZERO, 0.0)
	var r3: Vector2 = WheelOfEyesSpell.bounce(Vector2(-1.0, 0.0), steep, Vector2.ZERO, 0.0)
	var r4: Vector2 = WheelOfEyesSpell.bounce(Vector2(0.6, 0.8), Vector2.ZERO, Vector2(100.0, 0.0), 90.0)
	var r5: Vector2 = WheelOfEyesSpell.bounce(Vector2(-1.0, 0.0), Vector2.ZERO, Vector2(100.0, 0.0), 90.0)
	var oblique: Vector2 = WheelOfEyesSpell.bounce(Vector2(0.6, 0.8), Vector2(2.0, 0.0), Vector2.ZERO, 0.0)
	var reflect_ok: bool = r1.is_equal_approx(Vector2(-1.0, 0.0)) and r2 == Vector2(1.0, 0.0) and r3 == Vector2(-1.0, 0.0) \
			and r4.is_equal_approx(Vector2(-0.6, 0.8)) and r5 == Vector2(-1.0, 0.0) and oblique.is_equal_approx(Vector2(-0.6, 0.8))
	var ws := _spell_sim(14, "wheel_of_eyes")
	var we := ws.arsenal.weapon("wheel_of_eyes") as WheelOfEyesSpell
	var target: int = _put_enemy(ws, 0, 8.0, 0.0, 5000.0)
	var on_ground: bool = true
	for i in 60:
		_grid(ws)
		we.step(ws, dt)
		for c: Vector3 in we.at:
			on_ground = on_ground and absf(c.y - ws.ground.height(c.x, c.z)) < 0.001
	var roll_ok: bool = we.rolled >= 1 and ws.swarm.hp[target] < 5000.0 and on_ground
	_check(reflect_ok and roll_ok, "wheel of eyes: reflects off a wall-steep slope and the rim, not off rideable ground or heading away (%s); rolls on the ground and hits (%s)" % [reflect_ok, roll_ok])

	# Bone Wall: the touch test; an enemy that reaches it is held, then let go and not held again for the grace; a
	# big enemy is only slowed.
	var wall_touch: bool = BoneWallSpell.touches(g, Vector2(0.0, 1.0), 2.0, Vector3(0.8, 0.9, 1.5), 0.5) and not BoneWallSpell.touches(g, Vector2(0.0, 1.0), 2.0, Vector3(1.5, 0.9, 0.0), 0.5) \
			and not BoneWallSpell.touches(g, Vector2(0.0, 1.0), 2.0, Vector3(0.0, 0.9, 3.5), 0.5)
	var bs := _spell_sim(15, "bone_wall")
	var bw := bs.arsenal.weapon("bone_wall") as BoneWallSpell
	bw.cooldown = 1e9  # no cast of its own: the test raises one wall by hand
	var wp: Vector3 = bs.motor.pos + Vector3(4.0, 0.0, 0.0)
	bw.at.append(wp)
	bw.along.append(Vector2(0.0, 1.0))
	bw.half.append(2.0)
	bw.left.append(30.0)
	bw.life.append(30.0)
	var walker: int = bs.swarm.spawn(0, wp.x + 0.3, wp.z, 1e6, 0.0, 3.0, 0.5, 0.9, bs.ground)
	var brute: int = bs.swarm.spawn(_big_kind(), wp.x + 0.3, wp.z + 1.0, 1e6, 0.0, 3.0, 0.5, 0.9, bs.ground)
	var hold: float = minf(float(bw.stats["hold_time"]), SPD.WALL_HOLD_CAP)
	var held_ok: bool = true
	var big_ok: bool = true
	var released: bool = false
	var reheld: bool = false
	var t2: float = 0.0
	for i in roundi((hold + SPD.WALL_GRACE - 0.1) / dt):
		_grid(bs)
		bs.t += dt
		bw.step(bs, dt)
		t2 += dt
		if t2 < hold - dt:
			held_ok = held_ok and bs.swarm.speed[walker] <= 3.0 * (1.0 - SPD.WALL_HOLD) + 1e-4
		elif t2 > hold + 3.0 * dt:
			released = released or is_equal_approx(bs.swarm.speed[walker], 3.0)
			reheld = reheld or bs.swarm.speed[walker] < 3.0 - 1e-4
		big_ok = big_ok and bs.swarm.speed[brute] >= 3.0 * (1.0 - SPD.WALL_BOSS_SLOW) - 1e-4
	var torn: bool = bs.swarm.hp[walker] < 1e6 and bw.tears > 0
	_check(wall_touch and held_ok and released and not reheld and big_ok and torn, "bone wall: touch test (%s); held %.1f s (%s), then let go (%s) and not held again in the grace (%s); a miniboss only slowed (%s); torn (%s)"
			% [wall_touch, hold, held_ok, released, not reheld, big_ok, torn])

	# Hero's Fist: the line test; the strongest is thrown along a straight line onto its landing, striking the bodies
	# on the line and not beside it; a big enemy is struck hard, not thrown.
	var line_ok: bool = HerosFistSpell.on_line(Vector2.ZERO, Vector2(8.0, 0.0), 1.0, Vector2(4.0, 1.2), 0.5) and not HerosFistSpell.on_line(Vector2.ZERO, Vector2(8.0, 0.0), 1.0, Vector2(4.0, 2.0), 0.5) \
			and not HerosFistSpell.on_line(Vector2.ZERO, Vector2(8.0, 0.0), 1.0, Vector2(10.0, 0.0), 0.5)
	var fs := _spell_sim(16, "heros_fist")
	var hf := fs.arsenal.weapon("heros_fist") as HerosFistSpell
	var champ: int = _put_enemy(fs, 0, 3.0, 0.0, 5000.0)
	var in_line: int = _put_enemy(fs, 0, 7.0, 0.2, 1000.0)
	var aside: int = _put_enemy(fs, 0, 7.0, 4.0, 1000.0)
	var start := Vector2(fs.swarm.xs[champ], fs.swarm.zs[champ])
	var want_land: Vector2 = fs.ground.clamp_floor(start + Vector2(1.0, 0.0) * float(hf.stats["throw"]), WorldData.SPAWN_FLOOR_MARGIN)
	var straight: bool = true
	for i in 60:
		_grid(fs)
		fs.ticks += 1
		hf.step(fs, dt)
		straight = straight and absf(fs.swarm.zs[champ] - start.y) < 0.001
		if i == 0:
			hf.cooldown = 1e9  # one punch only
	var landed: bool = Vector2(fs.swarm.xs[champ], fs.swarm.zs[champ]).distance_to(want_land) < 0.01 and absf(fs.swarm.ys[champ] - fs.ground.height(want_land.x, want_land.y)) < 0.01
	var d0: float = float(hf.stats["damage"])
	var champ_ok: bool = is_equal_approx(5000.0 - fs.swarm.hp[champ], d0 * float(hf.stats["land"]))
	var throw_ok: bool = hf.throws == 1 and straight and landed and champ_ok and fs.swarm.hp[in_line] < 1000.0 and fs.swarm.hp[aside] == 1000.0
	var fb := _spell_sim(17, "heros_fist")
	var hb := fb.arsenal.weapon("heros_fist") as HerosFistSpell
	var boss: int = _put_enemy(fb, _big_kind(), 3.0, 0.0, 1e6)
	var bpos := Vector2(fb.swarm.xs[boss], fb.swarm.zs[boss])
	for i in 30:
		_grid(fb)
		hb.step(fb, dt)
		if i == 0:
			hb.cooldown = 1e9
	var boss_ok: bool = hb.throws == 0 and hb.heavy == 1 and Vector2(fb.swarm.xs[boss], fb.swarm.zs[boss]) == bpos \
			and is_equal_approx(1e6 - fb.swarm.hp[boss], float(hb.stats["damage"]) * SPD.FIST_BOSS_HIT)
	_check(line_ok and throw_ok and boss_ok, "hero's fist: line test (%s); the strongest flies a straight line onto its landing, its blow landing with it, the body on the line struck, the one beside not (%s); a miniboss struck x%.0f, never thrown (%s)"
			% [line_ok, throw_ok, SPD.FIST_BOSS_HIT, boss_ok])


## Flaming Sword at speed: with nothing in the forward arc it swings at the densest group in reach behind him.
static func _sword_turns() -> void:
	var sim := _spell_sim(18, "flaming_sword")
	var sword := sim.arsenal.weapon("flaming_sword") as FlamingSwordSpell
	sim.motor.facing = Vector2(1.0, 0.0)
	var behind: int = _put_enemy(sim, 0, -3.0, 0.0, 1000.0)
	var behind2: int = _put_enemy(sim, 0, -3.2, 0.6, 1000.0)
	var lone: int = _put_enemy(sim, 0, 0.0, 3.0, 1000.0)
	_grid(sim)
	var fired: bool = sword.cast(sim)
	var ok: bool = fired and sword.turned == 1 and sim.swarm.hp[behind] < 1000.0 and sim.swarm.hp[behind2] < 1000.0 and sim.swarm.hp[lone] == 1000.0
	var sim2 := _spell_sim(19, "flaming_sword")
	var s2 := sim2.arsenal.weapon("flaming_sword") as FlamingSwordSpell
	sim2.motor.facing = Vector2(1.0, 0.0)
	_put_enemy(sim2, 0, 3.0, 0.0, 1000.0)
	_put_enemy(sim2, 0, -3.0, 0.0, 1000.0)
	_put_enemy(sim2, 0, -3.2, 0.5, 1000.0)
	_grid(sim2)
	var ahead_ok: bool = s2.cast(sim2) and s2.turned == 0 and is_equal_approx(s2.swing_yaw, 0.0)
	_check(ok and ahead_ok, "flaming sword: nothing ahead -> it swings at the pack behind, not the lone one beside (%s); something ahead -> it cuts ahead as before (%s)" % [ok, ahead_ok])


## The one knockback path (EnemySwarm.knock()): carries an enemy, never past the floor's edge, and a big enemy resists.
static func _knockback() -> void:
	var sim := Sim.new(20)
	var dt: float = MovementData.TICK
	var rim: float = sim.ground.rim_start - WorldData.SPAWN_FLOOR_MARGIN
	var dir := Vector2(1.0, 0.0)
	var edge: Vector2 = dir * (rim - 1.0)
	sim.motor.pos = Vector3(edge.x - 8.0, sim.ground.height(edge.x - 8.0, 0.0), 0.0)  # near him, so it is not recycled
	var p: Vector3 = sim.motor.pos
	var e: int = sim.swarm.spawn(0, edge.x, edge.y, 100.0, 0.0, 0.0, 0.5, 0.9, sim.ground)
	var big: int = sim.swarm.spawn(_big_kind(), p.x + 6.0, p.z, 1000.0, 0.0, 0.0, 0.5, 0.9, sim.ground)
	var knocked: bool = sim.swarm.knock(e, dir * 40.0, 1.0)
	var resisted: bool = not sim.swarm.knock(big, Vector2(40.0, 0.0), 1.0)
	var b0 := Vector2(sim.swarm.xs[big], sim.swarm.zs[big])
	var inside: bool = true
	for i in 90:
		sim.swarm.step(sim.motor.pos, dt, sim.ground, sim.rng)
		inside = inside and Vector2(sim.swarm.xs[e], sim.swarm.zs[e]).length() <= rim + 1e-3
	var moved: float = Vector2(sim.swarm.xs[e], sim.swarm.zs[e]).length() - (rim - 1.0)
	var ok: bool = knocked and resisted and inside and moved > 0.5 and Vector2(sim.swarm.xs[big], sim.swarm.zs[big]).distance_to(b0) < 0.01 and sim.swarm.knocked == 0
	_check(ok, "knockback: carries an enemy (%.2f m out) but never past the floor's edge (%s); a miniboss resists (%s); all knocks run out (%d left)" % [moved, inside, resisted, sim.swarm.knocked])


## Wired weapons tell a Shieldbearer where they hit from: the Abomination's stomp (static, at its landing) and an
## area hit with an origin take the blocked share from its front and full damage from behind; the Gargoyle's dive
## (no origin) always takes full.
static func _shield_origins() -> void:
	var E := preload("res://scripts/data/enemy_data.gd")
	var sim := _quiet_sim()
	var sk: int = sim.spawner.kind_index("shieldbearer")
	var block: float = float(E.KINDS[sk]["shield"]["block"])
	var q: Vector3 = sim.motor.pos + Vector3(10.0, 0.0, 0.0)
	var s: int = sim.spawner.spawn_at(sim, sk, Vector2(q.x, q.z))  # faces the necromancer: -x
	var w := Weapon.new()
	w.id = "corpse_abomination"
	var out := PackedInt32Array()
	var c: Vector3 = sim.swarm.centre(s)
	var ok: Array[bool] = []
	for case: Array in [[q + Vector3(-2.0, 0.0, 0.0), block], [q + Vector3(2.0, 0.0, 0.0), 1.0], [Vector3.INF, 1.0]]:
		var hp0: float = sim.swarm.hp[s]
		_grid(sim)
		CorpseAbomination.stomp(sim, w, SlowList.new(), c, 3.0, 10.0, out, case[0])
		ok.append(is_equal_approx(hp0 - sim.swarm.hp[s], 10.0 * float(case[1])))
		var hp1: float = sim.swarm.hp[s]
		sim.damage_area(c, 3.0, 10.0, "shadow_blast", case[0])
		ok.append(is_equal_approx(hp1 - sim.swarm.hp[s], 10.0 * float(case[1])))
	_check(not ok.has(false), "shield origins: a stomp and an area hit from the front take x%.1f, from behind or with no origin full %s" % [block, str(ok)])
## Acts: the rows, the composed stage rows, the timelines.
static func _act_rows() -> void:
	var ok: bool = true
	var bad := PackedStringArray()
	for ai in ActData.ACTS.size():
		var a: Dictionary = ActData.ACTS[ai]
		var c: Dictionary = (load(a["timeline"]) as GDScript).get_script_constant_map()
		ok = ok and c.has("STREAMS") and c.has("WAVES") and (a["stages"] as Array).size() == ActData.POSITIONS.size()
		for pos in (a["stages"] as Array).size():
			var st: Dictionary = Sim.stage_row(ai, pos + 1)
			var p: Dictionary = ActData.POSITIONS[pos]
			ok = ok and st.has("id") and is_equal_approx(float(st["hp_mult"]), float(p["hp_mult"]) * float(a["hp_mult"])) \
					and is_equal_approx(float(st["damage_mult"]), float(p["damage_mult"]) * float(a["damage_mult"])) and float(st["timeline_shift"]) == float(p["timeline_shift"])
			if Codex._kind(st["boss"]).get("boss", false) != true:
				bad.append(String(st["boss"]))
			if st.has("miniboss") and Codex._kind(st["miniboss"]).get("miniboss", false) != true:
				bad.append(String(st["miniboss"]))
			for rows: Array in [c["STREAMS"], c["WAVES"], c.get("RECKONING_STREAMS", [])]:
				for r: Dictionary in rows:
					var k: String = String(st.get("miniboss", "")) if r["kind"] == SpawnData.MINIBOSS_KIND else String(r["kind"])
					if Codex._kind(k).is_empty():
						bad.append(k)
	ok = ok and bad.is_empty()
	# Act I as it was: same row values and stage seeds; Act II on its own timeline and seeds.
	var one := Sim.new(3, 2)
	var tide := Sim.new(3, 2, {}, 1)
	var same_seed: bool = one._stage_seed() == hash([3, 2]) and tide._stage_seed() != one._stage_seed()
	var timeline_ok: bool = one.spawner.streams == SpawnData.STREAMS and tide.spawner.streams == SpawnTideData.STREAMS \
			and tide.spawner.reckoning_streams == SpawnTideData.RECKONING_STREAMS and tide.stage["id"] == "fleet" and tide.last_stage == 3
	var mini_ok: bool = Spawner.row_kind(tide, {"kind": SpawnData.MINIBOSS_KIND}) == "hollow_eye" and Spawner.row_kind(one, {"kind": "recruit"}) == "recruit"
	var boss_kit: bool = tide.stage_boss() is MarrecKit and one.stage_boss() is VaelKit
	_check(ok and same_seed and timeline_ok and mini_ok and boss_kit, "acts: %d acts, rows and multipliers %s (unknown kinds: %s), Act I seeds kept / Act II its own %s, timelines %s, @miniboss %s, own boss kit %s" % [
			ActData.ACTS.size(), ok, ",".join(bad) if not bad.is_empty() else "none", same_seed, timeline_ok, mini_ok, boss_kit])


## Acts: Act II's unlock, and the quest conditions that must not fire on the wrong act.
static func _act_unlock_and_quests() -> void:
	var locked: bool = not Quests.act_open(1, {}) and Quests.act_open(1, {"q_victory": true}) and Quests.act_open(0, {})
	var victory: Dictionary = Quests.row("q_victory")
	var won1 := Sim.new(1)
	won1.state = Sim.State.CLEARED
	var won2 := Sim.new(1, 1, {}, 1)
	won2.state = Sim.State.CLEARED
	var c1: Dictionary = Quests.counters(won1)
	var c2: Dictionary = Quests.counters(won2)
	var unlock_ok: bool = Quests.newly_met([victory], c1, {}, {}).size() == 1 and Quests.newly_met([victory], c2, {}, {}).is_empty() \
			and c2["won_black_tide"] == 1 and c2["won"] == 1 and c2["act_n"] == 2
	var alaric: Dictionary = Quests.row("ach_alaric")
	var crow := Sim.new(1, 1, {}, 1)
	crow.spawner.killed[crow.spawner.kind_index("crow")] = 1
	var kill_al := Sim.new(1)
	kill_al.spawner.killed[kill_al.spawner.kind_index("alaric")] = 1
	var boss_ok: bool = Quests.newly_met([alaric], Quests.counters(crow), {}, {}).is_empty() and Quests.newly_met([alaric], Quests.counters(kill_al), {}, {}).size() == 1 \
			and int(Quests.counters(crow)["boss_kills"]) == 1  # the generic boss counters still count Act II's
	var ash1: int = SoulAsh.total(SoulAsh.breakdown({"kills": 400, "stages_cleared": 1, "act_n": 1}, false))
	var ash2: int = SoulAsh.total(SoulAsh.breakdown({"kills": 400, "stages_cleared": 1, "act_n": 2}, false))
	var ash_ok: bool = ash2 == ash1 + int(floor(float(ash1) * (float(ActData.ACTS[1]["ash_mult"]) - 1.0)))
	_check(locked and unlock_ok and boss_ok and ash_ok, "act unlock and quests: Act II locked until Act I Ended %s, only an Act I victory meets it %s, Defeat Sir Alaric ignores Captain Crow %s, Act II Soul Ash x%.2f (%d -> %d) %s" % [
			locked, unlock_ok, boss_ok, float(ActData.ACTS[1]["ash_mult"]), ash1, ash2, ash_ok])


## Acts: the version-3 save keeps the chosen act; a version-2 file migrates with everything and Act I chosen.
static func _act_save() -> void:
	var p: String = OS.get_cache_dir().path_join("necropathy2_act_save.cfg")
	var s := SaveGame.load_from(p)
	s.act = "black_tide"
	s.earned["q_victory"] = true
	s.ash = 77
	s.save()
	var back := SaveGame.load_from(p)
	var round_ok: bool = back.act == "black_tide" and back.act_index() == 1 and back.ash == 77
	back.earned.erase("q_victory")
	var lock_ok: bool = back.act_index() == 0  # a locked act plays Act I
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", 2)
	cf.set_value("earned", "ach_kills", true)
	cf.set_value("best", "kills", 900)
	cf.set_value("ash", "held", 40)
	cf.set_value("prefs", "character", "bone_oracle")
	cf.save(p)
	var v2 := SaveGame.load_from(p)
	var mig_ok: bool = v2.act == "covenant" and v2.earned.has("ach_kills") and v2.best["kills"] == 900 and v2.ash == 40 and v2.character == "bone_oracle"
	v2.save()
	var cf3 := ConfigFile.new()
	cf3.load(p)
	var written_ok: bool = int(cf3.get_value("meta", "version", 0)) == UnlockData.SAVE_VERSION and UnlockData.SAVE_VERSION == 3
	SaveGame.erase(p)
	_check(round_ok and lock_ok and mig_ok and written_ok, "act save: round trip %s, a locked act plays Act I %s, version 2 migrates (act covenant, all kept) %s, written as version 3 %s" % [round_ok, lock_ok, mig_ok, written_ok])


## Acts: the Act II maps' rules: the Maelstrom's gate and start, the Cove's cliff lines, no wall on a rideable face.
static func _act_maps() -> void:
	var m := Sim.new(2, 3, {}, 1)
	var gate_pos := Vector2.INF
	for o: MapObject in m.objects:
		if o is BossGate:
			gate_pos = Vector2(o.pos.x, o.pos.z)
	var pool: Dictionary = {}
	for f: Dictionary in m.ground.features:
		if f["kind"] == "whirlpool":
			pool = f
	var start_ok: bool = gate_pos.length() < 0.01 and Vector2(m.motor.pos.x, m.motor.pos.z).distance_to(m.stage["start"]) < 0.01 \
			and not pool.is_empty() and (pool["top"] as Vector2).length() < 0.01
	var cove := Sim.new(2, 1, {}, 1)
	var lines: int = 0
	var inward: bool = true
	for f: Dictionary in cove.ground.features:
		if f["kind"] == "line":
			lines += 1
			var a: Vector2 = f["a"]
			inward = inward and a.length() > cove.ground.rim_start - 50.0 and (f["dir"] as Vector2).dot(-a.normalized()) > cos(MapGen.MD.INWARD_TURN + 0.05)
	# No wall on the whirlpool (its basin, ridges and lanes are all ground) nor along a trench's centre line.
	var worst: float = 0.0
	var g := Ground.new()
	g.hills = []
	g.features = [pool]
	g.build_index()
	for zi in 61:
		for xi in 61:
			var x: float = -140.0 + 280.0 * float(xi) / 60.0
			var z: float = -140.0 + 280.0 * float(zi) / 60.0
			worst = maxf(worst, g.gradient(x, z).length())
	var gt: Ground = _feature_ground("trench")
	var ft: Dictionary = gt.features[0]
	var axis: float = 0.0
	for i in 200:
		axis = maxf(axis, absf(gt.gradient(float(ft["length"]) * float(i) / 199.0, 0.0).x))
	var grade_ok: bool = worst < MapGen.MD.RIDE_GRADE + 0.05 and axis <= MapGen.MD.RIDE_GRADE + 0.01
	_check(start_ok and lines >= 1 and inward and grade_ok, "act maps: Maelstrom gate at its whirlpool's heart, start on the ring %s; Cove %d cliff lines heading in %s; steepest whirlpool grade %.2f, trench ends %.2f (ride grade %.2f) %s" % [
			start_ok, lines, inward, worst, axis, MapGen.MD.RIDE_GRADE, grade_ok])


## Acts: the new feature kinds ride (the "feature rides" way: a hill-free ground, the motor sliding).
static func _act_rides() -> void:
	var lines := PackedStringArray()
	# Trench, along: in from the flat at 24 m/s, down the end ramp, along the flat floor (the slide's own
	# friction), up and out of the far end, still moving (a trench is flat: it is carved and hopped, not descended;
	# 18 m/s stalls on the far ramp of an 80 m one, as a slide on any flat 80 m would nearly stall).
	var gt: Ground = _feature_ground("trench")
	var ft: Dictionary = gt.features[0]
	var ra: Dictionary = _ride(gt, -8.0, 0.0, 0.0, 24.0, (float(ft["length"]) + 20.0) / 15.0)
	var along_ok: bool = (ra["end"] as Vector3).x > float(ft["length"]) and ra["exit"] > 4.0
	lines.append("trench along %.1f -> %.1f m/s (peak %.1f)%s" % [ra["entry"], ra["exit"], ra["peak"], "" if along_ok else " FAIL"])
	# Trench, across: from the floor's middle at 10 m/s straight at a wall: up its curve, the slide stalls and he
	# stands on its rideable lower part (as on a quarter-pipe); at 14 m/s up and out over the lip onto the ground beside.
	var rx: Dictionary = _ride(gt, float(ft["length"]) * 0.5, 0.0, PI * 0.5, 10.0, 2.0)
	var ry: Dictionary = _ride(gt, float(ft["length"]) * 0.5, 0.0, PI * 0.5, 14.0, 2.0)
	var across_ok: bool = rx["top"] > float(ft["depth"]) * 0.3 - float(ft["depth"]) and (rx["end"] as Vector3).z < float(ft["r"]) and (ry["end"] as Vector3).z > float(ft["r"])
	lines.append("trench across %.1f in, up %.1f m of %.1f and stands on the curve; %.1f in, out over the lip (%.1f m/s)%s" % [rx["entry"], rx["top"] + float(ft["depth"]), float(ft["depth"]), ry["entry"], ry["exit"], "" if across_ok else " FAIL"])
	# Whirlpool: dropped in from its lip at 8 m/s straight down a ridged side (rollers) and down a clear lane.
	var gw: Ground = _feature_ground("whirlpool")
	var fw: Dictionary = gw.features[0]
	var rad: float = float(fw["radius"])
	var lane: float = float(fw["heading"])
	var ridged: float = lane + PI / float(fw["lanes"])
	var rr: Dictionary = _ride(gw, cos(ridged) * (rad - 2.0), sin(ridged) * (rad - 2.0), ridged + PI, 8.0, 7.0)
	var rl: Dictionary = _ride(gw, cos(lane) * (rad - 2.0), sin(lane) * (rad - 2.0), lane + PI, 8.0, 7.0)
	var down_ok: bool = rr["peak"] > 14.0 and rl["peak"] > 14.0
	lines.append("whirlpool down a ridged side 8.0 -> peak %.1f m/s (air %.2f s), down a lane peak %.1f%s" % [rr["peak"], rr["air"], rl["peak"], "" if down_ok else " FAIL"])
	# Round and down the spiral: from mid-basin, sliding round the bank; the basin's fall keeps it above what flat
	# ground leaves after the same time (SLIDE_FRICTION 1.5 m/s² for 6 s: 12 -> ~3 m/s).
	var rs: Dictionary = _ride(gw, cos(ridged) * rad * 0.6, sin(ridged) * rad * 0.6, ridged + PI * 0.5, 12.0, 6.0)
	var spiral_ok: bool = rs["exit"] > 4.5
	lines.append("whirlpool round the bank 12.0 -> %.1f m/s%s" % [rs["exit"], "" if spiral_ok else " FAIL"])
	# Out: from the floor, running (no slide) up a lane, the lip is reached (nothing is trapped).
	var m := NecroMotor.new(gw, Vector3(cos(lane) * float(fw["floor"]), 0.0, sin(lane) * float(fw["floor"])))
	var inp := PlayerInput.new()
	inp.move = Vector2(0.0, 1.0)
	inp.yaw = atan2(-cos(lane), -sin(lane))
	var t_out: float = -1.0
	for i in int(40.0 / M.TICK):
		m.step(inp)
		if Vector2(m.pos.x, m.pos.z).length() >= rad:
			t_out = float(i) * M.TICK
			break
	var out_ok: bool = t_out > 0.0
	lines.append("whirlpool run out up a lane in %.1f s%s" % [t_out, "" if out_ok else " FAIL"])
	print("act rides: " + "; ".join(lines))
	_check(along_ok and across_ok and down_ok and spiral_ok and out_ok, "the trench and the whirlpool ride: through and out of the trench, up its wall and back, down the basin fast, round its banks, out by a lane")


## The Black Tide kinds (GDD §15.0 "Black Tide kinds"): the Powder Runner's keg, the minibosses' barrages, and every
## Act II kind id the timeline names being a real row.
static func _tide_kinds() -> void:
	var E := preload("res://scripts/data/enemy_data.gd")
	var T := preload("res://scripts/data/spawn_tide_data.gd")
	var ids: Dictionary = {}  # kind id -> true (a lookup; never iterated)
	for r: Dictionary in E.KINDS:
		ids[r["id"]] = true
	var missing := PackedStringArray()
	for list: Array in [T.STREAMS, T.WAVES, T.RECKONING_STREAMS]:
		for r: Dictionary in list:
			if String(r["kind"]) != "@miniboss" and not ids.has(r["kind"]):
				missing.append(String(r["kind"]))
	var covenant := PackedStringArray()
	for list: Array in [T.STREAMS, T.WAVES]:
		for r: Dictionary in list:
			if String(r["kind"]) != "@miniboss" and String(E.KINDS[_kind_of(r["kind"])].get("act", "")) != "black_tide":
				covenant.append(String(r["kind"]))
	_check(missing.is_empty() and covenant.is_empty(), "tide kinds: every Act II timeline kind is a Black Tide row (missing %s, Covenant %s)" % [missing, covenant])
	# The keg's blast test: inside on the ground hits, outside or high misses.
	var g: float = 0.0
	_check(KegKit.blast_hits(Vector3(2.0, g, 0.0), g, 0.0, 0.0, 3.0, 1.2) and not KegKit.blast_hits(Vector3(4.0, g, 0.0), g, 0.0, 0.0, 3.0, 1.2)
			and not KegKit.blast_hits(Vector3(1.0, g + 1.5, 0.0), g, 0.0, 0.0, 3.0, 1.2), "powder runner: its blast hits inside on the ground, not outside or high above")
	# A runner beside a still necromancer lights, blows, hurts him and the crowd, and is gone; one he runs from misses him.
	for runs: bool in [false, true]:
		var sim := _quiet_sim()
		var k: int = sim.spawner.kind_index("powder_runner")
		var p: Vector3 = sim.motor.pos
		var i: int = sim.spawner.spawn_at(sim, k, Vector2(p.x + 1.5, p.z))
		var d: int = sim.spawner.spawn_at(sim, sim.spawner.kind_index("deckhand"), Vector2(p.x + 2.5, p.z + 1.0))
		sim.swarm.hp[i] = 1e9  # the starting Shadow Bolt must not kill it first
		sim.swarm.hp[d] = 1e9
		var kit := sim.spawner.behaviours[k] as KegKit
		var inp := PlayerInput.new()
		var lit_slow: bool = false
		for t in 120:
			sim.step(inp)
			sim.motor.pos = p + (Vector3(12.0, 0.0, 0.0) if runs and kit.lit > 0 else Vector3.ZERO)
			sim.motor.pos.y = sim.ground.height(sim.motor.pos.x, sim.motor.pos.z)
			sim.motor.vel = Vector3.ZERO
			if kit.lit > 0 and kit.blasts == 0 and sim.swarm.alive[i] == 1:
				lit_slow = sim.swarm.speed[i] < float(E.KINDS[k]["speed"]) * 0.5
		var gone: bool = sim.swarm.alive[i] == 0 and sim.spawner.killed[k] == 0
		if runs:
			_check(kit.blasts == 1 and kit.dealt == 0.0 and gone, "powder runner: a necromancer who runs on is clear of the blast (blasts %d, dmg %.1f)" % [kit.blasts, kit.dealt])
		else:
			_check(kit.lit == 1 and lit_slow and kit.blasts == 1 and kit.dealt > 0.0 and kit.crowd_dealt > 0.0 and gone,
					"powder runner: lights beside him %s, slows %s, blows once %s, hurts him %.1f and the crowd %.1f, blown apart unrewarded %s" % [kit.lit == 1, lit_slow, kit.blasts == 1, kit.dealt, kit.crowd_dealt, gone])
	# The minibosses' marks.
	_check(TideMinibossKit.in_disc(Vector3(1.0, 0.0, 1.0), 0.0, 0.0, 0.0, 2.0, 1.0) and not TideMinibossKit.in_disc(Vector3(3.0, 0.0, 0.0), 0.0, 0.0, 0.0, 2.0, 1.0)
			and TideMinibossKit.in_lane(Vector3(10.0, 0.0, 1.0), 0.0, 0.0, 0.0, 1.0, 0.0, 28.0, 3.0, 99.0)
			and not TideMinibossKit.in_lane(Vector3(10.0, 0.0, 3.0), 0.0, 0.0, 0.0, 1.0, 0.0, 28.0, 3.0, 99.0)
			and not TideMinibossKit.in_lane(Vector3(-2.0, 0.0, 0.0), 0.0, 0.0, 0.0, 1.0, 0.0, 28.0, 3.0, 99.0), "tide minibosses: the disc and lane tests")
	# Each miniboss throws its own barrage at a still necromancer; one who steps 6 m aside of a lane is missed.
	for case: Array in [["gorran", false], ["hollow_eye", false], ["hollow_eye", true], ["ghost_bosun", false]]:
		var sim := _quiet_sim()
		var k: int = sim.spawner.kind_index(case[0])
		var b: Dictionary = E.KINDS[k]["barrage"]
		var p: Vector3 = sim.motor.pos
		var i: int = sim.spawner.spawn_at(sim, k, Vector2(p.x + 12.0, p.z))
		var kit := sim.spawner.behaviours[k] as TideMinibossKit
		kit.cd_barrage[i] = 0.0
		kit.cd_charge[i] = 1e9
		kit.cd_slam[i] = 1e9
		sim.swarm.hp[i] = 1e9
		var inp := PlayerInput.new()
		var stood: bool = not b.get("stand", false)
		for t in 100:
			sim.step(inp)
			var off := Vector3(0.0, 0.0, 6.0) if case[1] and kit.barrages > 0 else Vector3.ZERO
			sim.motor.pos = p + off
			sim.motor.pos.y = sim.ground.height(sim.motor.pos.x, sim.motor.pos.z)
			sim.motor.vel = Vector3.ZERO
			if kit.barrages > 0 and kit.st.size() > 0 and b.get("stand", false):
				stood = stood or (kit.mode[i] == TideMinibossKit.BARRAGE and sim.swarm.speed[i] == 0.0)
		var want_raise: int = int(b["count"]) * int(b.get("spawn_count", 0)) if b.has("spawn") else 0
		if case[1]:
			_check(kit.barrages >= 1 and kit.dealt == 0.0, "%s: a necromancer who steps out of the lane is missed (dmg %.1f)" % [case[0], kit.dealt])
		else:
			_check(kit.barrages >= 1 and kit.dealt > 0.0 and stood and kit.raised >= want_raise and kit.st.is_empty(),
					"%s: throws its %s barrage %s, it lands on him %.1f, stands while it shows %s, raises %d/%d" % [case[0], b["shape"], kit.barrages >= 1, kit.dealt, stood, kit.raised, want_raise])


## Index of the EnemyData row of kind `id` (-1 if none).
static func _kind_of(id: String) -> int:
	var E := preload("res://scripts/data/enemy_data.gd")
	for k in E.KINDS.size():
		if E.KINDS[k]["id"] == id:
			return k
	return -1

## A stage-`pos` Act II Sim with its boss spawned (its kit's slot set).
static func _tide_boss_sim(pos: int) -> Sim:
	var sim := Sim.new(5, pos, {}, 1)
	sim.stage_boss()._arrive(sim)
	return sim


## Act II's three bosses (GDD §15.0 "Act II bosses"): one check per move's hit test or rule.
static func _tide_bosses() -> void:
	var CB := preload("res://scripts/data/crow_data.gd")
	var MB := preload("res://scripts/data/marrec_data.gd")
	var VB := preload("res://scripts/data/vandermere_data.gd")
	# --- Captain Crow ---
	var sim: Sim = _tide_boss_sim(1)
	var crow := sim.stage_boss() as CrowKit
	var i: int = crow.boss_slot(sim)
	var p: Vector3 = sim.motor.pos
	var gy: float = sim.ground.height(p.x, p.z)
	crow._leap(sim)
	var hp0: float = sim.hp
	var in_circle: bool = BossKit.covers(crow.strikes[0], p, gy)
	for t in int(CB.LEAP_WARN / M.TICK) + 3:
		crow._strikes(sim, M.TICK)
	var landed: bool = Vector2(sim.swarm.xs[i] - p.x, sim.swarm.zs[i] - p.z).length() < 0.5 and crow.ring_r.size() == 1 and not crow.leaping
	_check(in_circle and landed and is_equal_approx(hp0 - sim.hp, CB.LEAP_DAMAGE * float(sim.stage["damage_mult"])),
			"Crow: the Leap's circle is where the necromancer stood; he lands in it, hurting once, and starts his shockwave")
	sim = _tide_boss_sim(1)
	crow = sim.stage_boss() as CrowKit
	i = crow.boss_slot(sim)
	p = sim.motor.pos
	gy = sim.ground.height(p.x, p.z)
	crow._barrels(sim, i)
	var ax := Vector2(p.x - sim.swarm.xs[i], p.z - sim.swarm.zs[i]).normalized()
	var side: Vector2 = ax.orthogonal() * (CB.BARREL_RADIUS + 1.5)
	var on_line: bool = false
	var beside: bool = false
	for s: Dictionary in crow.strikes:
		on_line = on_line or BossKit.covers(s, p, gy)
		var q := Vector3(p.x + side.x, 0.0, p.z + side.y)
		beside = beside or BossKit.covers(s, Vector3(q.x, sim.ground.height(q.x, q.z), q.z), sim.ground.height(q.x, q.z))
	_check(crow.strings == 1 and crow.strikes.size() == int(CB.BARREL_COUNT[0]) and on_line and not beside,
			"Crow: Powder Barrels cover his line through the necromancer and not the ground beside it")
	crow.strikes.clear()
	crow._fire_ship(sim)
	var f: Dictionary = crow.strikes[0]
	var on_fire: bool = BossKit.covers(f, p, gy)
	var hop: bool = BossKit.covers(f, p + Vector3(0.0, CB.FIRE_CLEAR + 0.1, 0.0), gy)
	_check(crow.strikes.size() == CB.FIRE_LINES and on_fire and not hop and float(f["burn"]) == CB.FIRE_BURN and float(f["dps"]) > 0.0,
			"Crow: the Fire Ship's lines burn grounded feet at the necromancer's spot for a while; a hop clears them")
	sim.swarm.hp[i] = sim.swarm.hp_max[i] * (CB.PHASE2_AT - 0.01)
	crow.strikes.clear()
	crow.fight(sim, i, M.TICK)
	_check(crow.phase == 2 and crow.fire_ships == 2, "Crow: below half his HP the Fire Ship burns at once")
	# --- Admiral Marrec ---
	sim = _tide_boss_sim(2)
	var mar := sim.stage_boss() as MarrecKit
	i = mar.boss_slot(sim)
	p = sim.motor.pos
	gy = sim.ground.height(p.x, p.z)
	var gap := Vector3(p.x + MB.BROADSIDE_SPACING * 0.5, p.y, p.z)
	var ggy: float = sim.ground.height(gap.x, gap.z)
	gap.y = ggy
	mar.volley(sim, Vector2(p.x, p.z), Vector2(0.0, 1.0), 0.0, MB.BROADSIDE_WARN)
	var hit_mid: bool = false
	var hit_gap: bool = false
	for s: Dictionary in mar.strikes:
		hit_mid = hit_mid or BossKit.covers(s, p, gy)
		hit_gap = hit_gap or BossKit.covers(s, gap, ggy)
	mar.strikes.clear()
	mar.volley(sim, Vector2(p.x, p.z), Vector2(0.0, 1.0), MB.BROADSIDE_SPACING * 0.5, MB.BROADSIDE_SECOND)
	var second_gap: bool = false
	for s: Dictionary in mar.strikes:
		second_gap = second_gap or BossKit.covers(s, gap, ggy)
	_check(hit_mid and not hit_gap and second_gap and mar.strikes.size() == MB.BROADSIDE_LANES,
			"Marrec: a broadside's lanes hit the necromancer's lane, not the gap beside it; the phase-2 second volley covers the gaps")
	mar.strikes.clear()
	mar._mortars(sim)
	_check(mar.strikes.size() == int(MB.MORTAR_SHELLS[0]) and BossKit.covers(mar.strikes[0], p, gy) and float(mar.strikes[1]["warn"]) > float(mar.strikes[0]["warn"]),
			"Marrec: a mortar barrage's first shell falls at the necromancer's feet, the rest one after another")
	mar.strikes.clear()
	mar._chain(sim, i)
	var ch: Dictionary = mar.strikes[0]
	_check(BossKit.covers(ch, p, gy) and not BossKit.covers(ch, p + Vector3(0.0, MB.CHAIN_CLEAR + 0.1, 0.0), gy),
			"Marrec: the chain shot hits grounded feet in its lane; a hop clears it")
	sim.swarm.hp[i] = sim.swarm.hp_max[i] * (MB.PHASE2_AT - 0.01)
	var alive0: int = sim.swarm.count
	mar.fight(sim, i, M.TICK)
	_check(mar.phase == 2 and mar.boardings == 1 and sim.swarm.count > alive0, "Marrec: Gold Fever brings her marines at once")
	# --- Captain Vandermere ---
	sim = _tide_boss_sim(3)
	var van := sim.stage_boss() as VandermereKit
	i = van.boss_slot(sim)
	p = sim.motor.pos
	var far_heart: bool = van.heart(sim, i) == Vector2(sim.swarm.xs[i], sim.swarm.zs[i])
	sim.motor.pos = Vector3(10.0, sim.ground.height(10.0, 0.0), 0.0)
	var near_heart: bool = van.heart(sim, i) == Vector2.ZERO
	_check(far_heart and near_heart, "Vandermere: the Heave turns round the whirlpool's heart near it, round him far from it")
	p = sim.motor.pos
	gy = p.y
	van._heave(sim, i)
	var wv: Dictionary = van.strikes[0]
	_check(van.strikes.size() == int(VB.HEAVE_WAVES[0]) and BossKit.covers(wv, p, gy) and not BossKit.covers(wv, p + Vector3(0.0, VB.HEAVE_CLEAR + 0.1, 0.0), gy)
			and float(wv["spin"]) != 0.0, "Vandermere: the Heave's first wave runs through the necromancer and turns; a hop clears it")
	van.strikes.clear()
	van._anchor(sim)
	sim.motor.pos = Vector3(20.0, sim.ground.height(20.0, 5.0), 5.0)
	van._anchor(sim)
	_check(Vector2(van.strikes[0]["x"], van.strikes[0]["z"]).distance_to(Vector2(10.0, 0.0)) < 0.5
			and Vector2(van.strikes[1]["x"], van.strikes[1]["z"]).distance_to(Vector2(20.0, 5.0)) < 0.5, "Vandermere: each anchor falls where the necromancer stands when it is cast")
	van.strikes.clear()
	van._crew(sim)
	var oath: bool = van.crewmen > 0 and is_equal_approx(van.damage_taken_mult(sim, i), VB.OATH_TAKEN)
	for j in range(0, van.crew.size(), 2):
		sim.damage_enemy(van.crew[j], 1.0e9, "test")
	_check(oath and is_equal_approx(van.damage_taken_mult(sim, i), 1.0), "Vandermere: his Oath halves hits while his crew stands, and breaks when it is cut down")
	sim.swarm.hp[i] = sim.swarm.hp_max[i] * (float(VB.PHASES[1]) - 0.01)
	van.fight(sim, i, M.TICK)
	var c := Vector2(van.wall["x"], van.wall["z"])
	var out_p := Vector3(c.x + VB.WALL_START + 1.0, 0.0, c.y)
	_check(van.phase == 3 and not van.wall.is_empty() and BossKit.outside_wall(out_p, 0.0, c.x, c.y, float(van.wall["r"]), VB.WALL_CLEAR)
			and not BossKit.outside_wall(out_p + Vector3(0.0, VB.WALL_CLEAR + 0.1, 0.0), 0.0, c.x, c.y, float(van.wall["r"]), VB.WALL_CLEAR),
			"Vandermere: the Maelstrom's wall rises in phase 3 and drowns grounded feet outside it; a hop clears its edge")
