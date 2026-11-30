## Autotest: runs a fixed-length headless run with the Bot at the 60 Hz tick (as
## fast as the machine allows, no view) and prints the summary lines. The lines
## between "summary begin" and "summary end" must be identical for the same seed;
## the "perf" line after them is wall time and varies. Returns the exit code:
## 0 = completed with no NaN and no stuck unit, 1 = otherwise.
class_name Autotest
extends RefCounted

## Length of the autotest run, s of game time.
const RUN_SECONDS: float = 180.0  # TUNING (not in GDD)


static func run(seed_value: int, seconds: float) -> int:
	var sim := Sim.new(seed_value)
	var bot := Bot.new()
	var n: int = int(round(seconds / MovementData.TICK))
	var t0: int = Time.get_ticks_usec()  # perf report only, never gameplay
	for i in n:
		sim.step(bot.think(sim))
	var usec: int = Time.get_ticks_usec() - t0
	print("summary begin seed=%d seconds=%.0f ticks=%d" % [seed_value, seconds, sim.ticks])
	print("speed: top=%.2f m/s avg=%.2f m/s" % [sim.top_speed, sim.avg_speed()])
	print("hops: chained=%d best_chain=%d grave_steps=%d ramps_slid=%d" % [sim.hops_chained(), sim.chain_best, sim.grave_steps(), bot.ramps_done])
	print("grave_step_slide: carries=%d peak=%.2f m/s last_after_2s=%.2f m/s" % [sim.grave_step_slides(), sim.carry_top, sim.carry_2s])
	print("kills: ghosts=%d shadow_bolt=%d total=%d ghost_strikes=%d bolts_cast=%d" % [sim.kills_ghost, sim.kills_bolt, sim.kills_ghost + sim.kills_bolt, sim.ghost_strikes, sim.bolts_cast])
	print("player: damage_taken=%.1f deaths=%d hp_end=%.1f pos=(%.2f, %.2f, %.2f)" % [sim.damage_taken, sim.deaths, sim.hp, sim.motor.pos.x, sim.motor.pos.y, sim.motor.pos.z])
	print("enemies: peak_alive=%d alive_end=%d" % [sim.peak_alive, sim.swarm.count])
	print("health: stuck_units=%d nan_ticks=%d" % [sim.stuck_max, sim.nan_ticks])
	print("summary end")
	print("perf: %.3f ms/tick (wall time, not part of the summary)" % [float(usec) / 1000.0 / float(maxi(1, n))])
	return 0 if sim.nan_ticks == 0 and sim.stuck_max == 0 else 1
