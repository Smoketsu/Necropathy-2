## Run with --headless --script res://scripts/test/roadmap_check.gd.
## Validate actual interactions and ride the launch geometry with the regular motor.
extends SceneTree

## Stage layout and rewards.
const PD := preload("res://scripts/data/poi_data.gd")
## Number of failed assertions across both acts.
var failures: int = 0
## Number of launches that left the ground.
var airborne: int = 0
## Number of slopes tried.
var attempts: int = 0


func _initialize() -> void:
	for a in 2:
		for stage in range(1, 4):
			_test(Sim.new(51, stage, {}, a))
	print("Sites: six stages, %d/%d airborne, %d failures" % [airborne, attempts, failures])
	quit(int(failures > 0))


func _expect(ok: bool, why: String) -> void:
	if not ok:
		push_error(why)
		failures += 1


func _test(sim: Sim) -> void:
	var sites: Array[PactAltar] = []
	var ramps: Array[RibVault] = []
	for o: MapObject in sim.objects:
		if o is PactAltar:
			sites.append(o)
		if o is RibVault:
			ramps.append(o)
	_expect(sites.size() == PD.PACTS_PER_DEPTH and not ramps.is_empty(), "site count on " + str(sim.stage.id))
	var inp := PlayerInput.new()
	sim.god = true
	sim.kills = 2500
	var base: int = SoulAsh.total(SoulAsh.breakdown(Quests.counters(sim), false))
	for site in sites:
		sim.motor.pos = site.pos
		var before: int = sim.curses
		inp.interact_pressed = false
		sim.step(inp)
		_expect(sim.curses == before and site.prompt(sim).contains("Soul Ash"), "passive approach")
		inp.interact_pressed = true
		sim.step(inp)
		sim.step(inp)
		_expect(site.used and not CompassStrip.pending(sim, site) and sim.curses == before + PD.PACT_STACKS, "one pact per site")
	var c := Quests.counters(sim)
	_expect(c.pacts == sites.size() and c.skulls == 0, "separate discoveries")
	_expect(SoulAsh.total(SoulAsh.breakdown(c, false)) > base, "more Soul Ash")
	var xp: float = sim.xp_total
	sim.collect(Pickups.CRYSTAL, 1)
	sim.collect(Pickups.GOLD, 100)
	_expect(is_equal_approx(sim.xp_total - xp, CurseSkull.reward_mult(sim.curses)) and sim.gold == roundi(100 * CurseSkull.reward_mult(sim.curses)), "pact rewards")
	for ramp in ramps:
		var d := Vector3(ramp.axis.x, 0, ramp.axis.y)
		var start := ramp.pos - d * (ramp.length + 3)
		sim.motor = NecroMotor.new(sim.ground, start)
		sim.motor.vel = d * 24
		inp = PlayerInput.new()
		inp.slide_held = true
		inp.yaw = atan2(-d.x, -d.z)
		var air: int = 0
		for i in 80:
			sim.motor.step(inp)
			ramp.step(sim, MovementData.TICK)
			air += int(not sim.motor.on_ground and ramp.ridden)
		attempts += 1
		airborne += int(air > 0)
		_expect(ramp.ridden and air > 0, "launch " + str(sim.stage.id))
	_expect(sim.vaults == ramps.size(), "one credit per ramp")
	if sim.depth < sim.last_stage:
		var stacks: int = sim.curses
		sim._next_stage()
		_expect(sim.curses == stacks and sim.pacts == sites.size() and sim.vaults == ramps.size(), "portal persistence")
