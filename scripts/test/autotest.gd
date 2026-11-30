## Autotest: runs one depth headless with the Bot at the 60 Hz tick (as fast as the
## machine allows, no view): the bot moves, and picks a card whenever an offer is on
## screen. The run ends at `seconds` of play (default the full DEPTH_TIME), or when
## the necromancer dies or the depth is cleared. Prints one summary line per system;
## the lines between "summary begin" and "summary end" must be identical for the
## same seed and options; the "perf" line after them is wall time and varies.
## Returns the exit code: 0 = completed with no NaN and no stuck unit, 1 = otherwise.
class_name Autotest
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## Length of the autotest run, s of game time: the whole depth clock, then up to
## RECKONING_SECONDS of the Reckoning (it should end the run well before that).
const RUN_SECONDS: float = R.DEPTH_TIME + RECKONING_SECONDS  # GDD §8
## Most seconds of the Reckoning the default autotest plays before it stops, s.
const RECKONING_SECONDS: float = 240.0  # TUNING (not in GDD), autotest only


## `weapons` / `tomes`: the only new weapons / tomes the bot takes (also always offered while a slot is free).
## `boss_at`: run time at which the autotest opens the Boss Gate (sets Sim.boss_requested), s (< 0 = never).
static func run(seed_value: int, seconds: float, weapons: PackedStringArray, tomes: PackedStringArray, boss_at: float = -1.0) -> int:
	var sim := Sim.new(seed_value)
	var bot := Bot.new()
	bot.allowed_weapons = weapons
	bot.allowed_tomes = tomes
	sim.level_ups.forced_weapons = weapons
	sim.level_ups.forced_tomes = tomes
	var n: int = int(round(seconds / MovementData.TICK))
	var t0: int = Time.get_ticks_usec()  # perf report only, never gameplay
	while sim.ticks < n:
		if boss_at >= 0.0 and sim.t >= boss_at:
			sim.boss_requested = true
		if sim.state == Sim.State.CARDS:
			sim.pick(bot.choose(sim))
		elif sim.state == Sim.State.PLAYING:
			sim.step(bot.think(sim))
		else:
			break
	var usec: int = Time.get_ticks_usec() - t0
	print("summary begin seed=%d seconds=%.0f ticks=%d weapons=%s tomes=%s boss_at=%.0f" % [seed_value, seconds, sim.ticks, ",".join(weapons), ",".join(tomes), boss_at])
	var result: String = ["survived", "survived", "dead", "cleared"][sim.state]
	print("run: result=%s time=%.1f s clock_left=%.1f s reckoning=%s" % [result, sim.t, sim.clock(), sim.reckoning.active])
	print("level: level=%d first_level_up=%.1f s xp=%.1f/%.1f offers=%d picks_by_rarity=%s" % [sim.level, sim.first_level_at, sim.xp, sim.xp_needed(), sim.level_ups.offers, sim.level_ups.picked_rarity])
	var wl := PackedStringArray()
	for w: Weapon in sim.arsenal.weapons:
		wl.append("%s Lv%d dmg=%.0f kills=%d" % [w.id, w.level, float(sim.damage_by.get(w.id, 0.0)), int(sim.kills_by.get(w.id, 0))])
	print("weapons: %s" % " | ".join(wl))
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
	_enemy_lines(sim)
	print("health: stuck_units=%d nan_ticks=%d" % [sim.stuck_max, sim.nan_ticks])
	print("summary end")
	print("perf: %.3f ms/tick (wall time, not part of the summary)" % [float(usec) / 1000.0 / float(maxi(1, sim.ticks))])
	return 0 if sim.nan_ticks == 0 and sim.stuck_max == 0 else 1


## The boss, elite / miniboss, hostile shot and Reckoning summary lines.
static func _enemy_lines(sim: Sim) -> void:
	var boss: AlaricKit = null
	for b: EnemyBehavior in sim.spawner.behaviours:
		if b is AlaricKit:
			boss = b
	if boss == null or boss.spawned_at < 0.0:
		print("boss: none")
	else:
		var end: float = boss.killed_at if boss.killed_at >= 0.0 else sim.t
		var i: int = boss.boss_slot(sim)
		print("boss: spawned_at=%.1f s killed_at=%.1f s fight=%.1f s hp_left=%.0f damage_to_player=%.1f (fight total %.1f) charges=%d slams=%d calls=%d wrath_at=%.1f s" % [
			boss.spawned_at, boss.killed_at, end - boss.spawned_at, sim.swarm.hp[i] if i >= 0 else 0.0,
			boss.dealt, sim.damage_taken - boss.taken_at_spawn, boss.charges, boss.slams, boss.calls, boss.wrath_at])
	var el := PackedStringArray()
	var es: int = 0
	var ek: int = 0
	for k in E.KINDS.size():
		var row: Dictionary = E.KINDS[k]
		if row.get("elite", false) or row.get("miniboss", false):
			el.append("%s %d/%d" % [row["id"], sim.spawner.killed[k], sim.spawner.spawned[k]])
			if row.get("elite", false):
				es += sim.spawner.spawned[k]
				ek += sim.spawner.killed[k]
	print("elites: spawned=%d killed=%d killed/spawned: %s" % [es, ek, ", ".join(el)])
	var att := PackedStringArray()
	for b: EnemyBehavior in sim.spawner.behaviours:
		var kit := b as CovenantKit
		if kit != null and kit.volleys + kit.charges + kit.slams > 0:
			att.append("%s v%d c%d s%d dmg=%.0f" % [E.KINDS[kit.kind]["id"], kit.volleys, kit.charges, kit.slams, kit.dealt])
	print("hostile_shots: fired=%d hits=%d damage=%.1f dropped=%d | attacks: %s" % [sim.hostile_shots.fired, sim.hostile_shots.hits, sim.hostile_shots.dealt, sim.hostile_shots.dropped, ", ".join(att) if not att.is_empty() else "none"])
	if sim.reckoning.active:
		print("reckoning: started_at=%.1f s lasted=%.1f s spawned=%d mult_end=%.1f" % [sim.reckoning.started_at, sim.reckoning.lasted(sim), sim.reckoning.spawned, sim.reckoning.mult])
	else:
		print("reckoning: not reached")
