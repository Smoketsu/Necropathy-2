## Autotest: runs one depth headless with the Bot at the 60 Hz tick (as fast as the
## machine allows, no view): the bot moves, and picks a card whenever an offer is on
## screen. The run ends at `seconds` of play (default the full DEPTH_TIME), or when
## the necromancer dies or the depth is cleared. Prints one summary line per system;
## the lines between "summary begin" and "summary end" must be identical for the
## same seed and options; the "perf" line after them is wall time and varies.
## Before the run, EvolutionCheck asserts the evolution rule; `--evolve-at=T` evolves
## every eligible weapon at T s (until coffins exist).
## Returns the exit code: 0 = completed with no NaN, no stuck unit and a passing
## evolution check, 1 = otherwise.
class_name Autotest
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## Length of the autotest run, s of game time (the whole depth clock).
const RUN_SECONDS: float = R.DEPTH_TIME  # GDD §8


## `weapons` / `tomes`: the only new weapons / tomes the bot takes (also always offered while a slot is free).
## `evolve_at`: at this many seconds of play every eligible weapon evolves (stands in for coffins; < 0 = never).
static func run(seed_value: int, seconds: float, weapons: PackedStringArray, tomes: PackedStringArray, evolve_at: float = -1.0) -> int:
	var evo_ok: bool = EvolutionCheck.run()
	var evolved_at: Dictionary = {}  # weapon id -> s of play it evolved at (read back in slot order)
	var sim := Sim.new(seed_value)
	var bot := Bot.new()
	bot.allowed_weapons = weapons
	bot.allowed_tomes = tomes
	sim.level_ups.forced_weapons = weapons
	sim.level_ups.forced_tomes = tomes
	var n: int = int(round(seconds / MovementData.TICK))
	var t0: int = Time.get_ticks_usec()  # perf report only, never gameplay
	while sim.ticks < n:
		if sim.state == Sim.State.CARDS:
			sim.pick(bot.choose(sim))
		elif sim.state == Sim.State.PLAYING:
			sim.step(bot.think(sim))
			if evolve_at >= 0.0 and sim.t >= evolve_at:
				for wid: String in sim.arsenal.eligible_evolutions():
					if sim.arsenal.evolve(wid):
						evolved_at[wid] = sim.t
		else:
			break
	var usec: int = Time.get_ticks_usec() - t0
	print("summary begin seed=%d seconds=%.0f ticks=%d weapons=%s tomes=%s evolve_at=%.0f" % [seed_value, seconds, sim.ticks, ",".join(weapons), ",".join(tomes), evolve_at])
	var result: String = ["survived", "survived", "dead", "cleared"][sim.state]
	print("run: result=%s time=%.1f s clock_left=%.1f s reckoning=%s" % [result, sim.t, sim.clock(), sim.reckoning.active])
	print("level: level=%d first_level_up=%.1f s xp=%.1f/%.1f offers=%d picks_by_rarity=%s" % [sim.level, sim.first_level_at, sim.xp, sim.xp_needed(), sim.level_ups.offers, sim.level_ups.picked_rarity])
	var wl := PackedStringArray()
	for w: Weapon in sim.arsenal.weapons:
		wl.append("%s Lv%d dmg=%.0f kills=%d%s" % [w.id, w.level, float(sim.damage_by.get(w.id, 0.0)), int(sim.kills_by.get(w.id, 0)), (" evo=" + String(w.row["evolution"])) if w.evolved else ""])
	print("weapons: %s" % " | ".join(wl))
	var el := PackedStringArray()
	for w: Weapon in sim.arsenal.weapons:
		if w.evolved:
			el.append("%s->%s@%.1f s" % [w.id, w.row["evolution"], float(evolved_at.get(w.id, -1.0))])
	print("evolutions: %s eligible_left=%s check=%s" % [" | ".join(el) if not el.is_empty() else "none", ",".join(sim.arsenal.eligible_evolutions()), "PASS" if evo_ok else "FAIL"])
	var tl := PackedStringArray()
	for i in sim.arsenal.tomes.size():
		tl.append("%s Lv%d" % [sim.arsenal.tomes[i], sim.arsenal.tome_levels[i]])
	print("tomes: %s" % (" | ".join(tl) if not tl.is_empty() else "none"))
	var sl := PackedStringArray()
	for s in S.COUNT:
		if sim.stats.value(s) != S.BASE[s]:
			sl.append("%s=%.2f" % [S.NAMES[s], sim.stats.value(s)])
	print("stats: %s" % (" ".join(sl) if not sl.is_empty() else "base"))
	print("host: ghosts=%d attacks=%d ring_radius=%.2f m" % [sim.host.size(), sim.host.attacks, sim.host.radius])
	print("shots: fired=%d" % sim.shots.fired)
	print("pickups: crystals=%d xp=%.1f gold=%d gold_held=%d lying=%d" % [sim.crystals, sim.xp_total, sim.gold_picked, sim.gold, sim.pickups.count])
	var kl := PackedStringArray()
	var spawned: int = 0
	for k in E.KINDS.size():
		spawned += sim.spawner.spawned[k]
		kl.append("%s %d/%d" % [E.KINDS[k]["id"], sim.spawner.killed[k], sim.spawner.spawned[k]])
	print("enemies: spawned=%d killed=%d peak_alive=%d alive_end=%d killed/spawned: %s" % [spawned, sim.kills, sim.peak_alive, sim.swarm.count, ", ".join(kl)])
	print("player: hp_end=%.1f/%.0f damage_taken=%.1f deaths=%d pos=(%.2f, %.2f, %.2f)" % [maxf(sim.hp, 0.0), sim.max_hp, sim.damage_taken, 1 if sim.state == Sim.State.DEAD else 0, sim.motor.pos.x, sim.motor.pos.y, sim.motor.pos.z])
	print("speed: top=%.2f m/s avg=%.2f m/s" % [sim.top_speed, sim.avg_speed()])
	print("hops: chained=%d best_chain=%d grave_steps=%d ramps_slid=%d bot_farm=%.0f s" % [sim.motor.hops_total, sim.motor.chain_best, sim.grave_steps(), bot.ramps_done, bot.farm_ticks * MovementData.TICK])
	print("grave_step_slide: carries=%d peak=%.2f m/s last_after_2s=%.2f m/s" % [sim.motor.carries, sim.carry_top, sim.carry_2s])
	print("health: stuck_units=%d nan_ticks=%d" % [sim.stuck_max, sim.nan_ticks])
	print("summary end")
	print("perf: %.3f ms/tick (wall time, not part of the summary)" % [float(usec) / 1000.0 / float(maxi(1, sim.ticks))])
	return 0 if sim.nan_ticks == 0 and sim.stuck_max == 0 and evo_ok else 1
