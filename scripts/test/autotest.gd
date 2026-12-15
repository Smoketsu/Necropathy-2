## Autotest: runs stage 1 (or `--stages=N` stages, taking each portal; `--stage=N` starts on stage N
## with a plausible mid-run build, START_LEVELS_PER_STAGE levels and START_GOLD_PER_STAGE gold per
## stage before it) headless with the Bot at the 60 Hz tick (as fast as the
## machine allows, no view): the bot moves, and picks a card whenever an offer is on
## screen. The run ends at `seconds` of play (default the full DEPTH_TIME plus up to
## RECKONING_SECONDS, per stage played), or when the necromancer dies or the last stage's portal is taken. Prints one summary line per system;
## the lines between "summary begin" and "summary end" must be identical for the
## same seed and options; the "perf" line after them is wall time and varies.
## Before the run, EvolutionCheck asserts the evolution rule; `--evolve-at=T` evolves
## every eligible weapon at T s (testing; coffins and the miniboss do it in play);
## `--boss-at=T` opens each stage's Boss Gate T s into the stage; `--curses=N` activates N Curse Skulls (the bot ignores
## them), the first at AUTOTEST_CURSE_FIRST and then every AUTOTEST_CURSE_GAP s; `--god` makes the necromancer unkillable (Sim.god),
## to measure a whole run's level and card pacing (the bot's survival is only a crash check);
## `--altar-at=T` starts an Evolution Altar's challenge T s into each stage (the nearest altar; the
## necromancer is put down at it, standing in for the walk; Ready weapon or not) for the crash check;
## `--cairn-at=T` / `--bell-at=T` / `--ferry-at=T` use the nearest Challenge Cairn / Soul Bell / Ferryman T s into each
## stage (no walk; the bot shops the Ferryman's offer), for their crash checks.
## Returns the exit code: 0 = completed with no NaN, no stuck unit and a passing
## evolution check, 1 = otherwise.
class_name Autotest
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")
const MD := preload("res://scripts/data/map_data.gd")
const PD := preload("res://scripts/data/poi_data.gd")

## Length of the autotest run, s of game time: the whole depth clock, then up to
## RECKONING_SECONDS of the Reckoning (it should end the run well before that).
const RUN_SECONDS: float = R.DEPTH_TIME + RECKONING_SECONDS  # GDD §8
## Most seconds of the Reckoning the default autotest plays before it stops, s.
const RECKONING_SECONDS: float = 240.0  # TUNING (not in GDD), autotest only
## Run times at which the `pacing:` line records the level reached, s (5:00, 7:00, 10:00 of play).
const PACING_MARKS: Array[float] = [300.0, 420.0, 600.0]  # TUNING (not in GDD), autotest only
## `--stage=N`: levels granted for each stage before N (the bot picks the cards), count.
const START_LEVELS_PER_STAGE: int = 22  # TUNING (not in GDD), autotest only (a stage-1 run reaches ~21-30)
## `--stage=N`: gold granted for each stage before N, gold.
const START_GOLD_PER_STAGE: int = 120  # TUNING (not in GDD), autotest only


## `weapons` / `tomes`: the only new weapons / tomes the bot takes (also always offered while a slot is free).
## `evolve_at`: at this many seconds of play every eligible weapon evolves (stands in for coffins; < 0 = never).
## `boss_at`: run time at which the autotest opens the Boss Gate (sets Sim.boss_requested), s (< 0 = never).
static func run(seed_value: int, seconds: float, weapons: PackedStringArray, tomes: PackedStringArray, evolve_at: float = -1.0, boss_at: float = -1.0) -> int:
	var evo_ok: bool = EvolutionCheck.run()
	var start_stage: int = 1
	var stages: int = 1
	var act: int = 0  # --act=N: the act played, 1-based (default Act I); --stage / --stages are positions within it
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--act="):
			act = clampi(int(a.get_slice("=", 1)) - 1, 0, ActData.ACTS.size() - 1)
	var act_len: int = (ActData.ACTS[act]["stages"] as Array).size()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--stage="):
			start_stage = clampi(int(a.get_slice("=", 1)), 1, act_len)
		elif a.begins_with("--stages="):
			stages = clampi(int(a.get_slice("=", 1)), 1, act_len)
	var character: String = CharacterData.DEFAULT  # --character=ID: the run's character (default the Gravecaller, the baseline)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--character="):
			character = a.get_slice("=", 1)
	var sim := Sim.new(seed_value, start_stage, Loadout.build(character, {}), act)  # nothing bought: the autotest never reads the save
	sim.last_stage = clampi(start_stage + stages - 1, start_stage, act_len)
	if is_equal_approx(seconds, RUN_SECONDS):
		seconds *= float(sim.last_stage - start_stage + 1)  # the default length covers every stage played
	if start_stage > 1:
		var need: int = START_LEVELS_PER_STAGE * (start_stage - 1)
		while sim.level - 1 < need:
			sim.collect(Pickups.CRYSTAL, sim.xp_needed() - sim.xp)  # one level's XP, through the one XP path
		sim.gold += START_GOLD_PER_STAGE * (start_stage - 1)
	var bot := Bot.new()
	bot.allowed_weapons = weapons
	bot.allowed_tomes = tomes
	sim.level_ups.forced_weapons = weapons
	sim.level_ups.forced_tomes = tomes
	var n: int = int(round(seconds / MovementData.TICK))
	var first_max: float = -1.0  # sim time the first weapon reached WEAPON_TABLE_LEVEL (Lv 8), s (-1 = never)
	sim.god = OS.get_cmdline_user_args().has("--god")
	var curses_wanted: int = 0  # --curses=N: Curse Skulls the autotest activates (in map order)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--curses="):
			curses_wanted = int(a.trim_prefix("--curses="))
	var altar_at: float = -1.0  # --altar-at=T: stage time of each stage's forced altar challenge, s (< 0 = never)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--altar-at="):
			altar_at = float(a.get_slice("=", 1))
	var poi_at: Dictionary = {"cairn": -1.0, "bell": -1.0, "ferry": -1.0}  # --cairn-at / --bell-at / --ferry-at=T: stage time each is forced, s (< 0 = never)
	for a: String in OS.get_cmdline_user_args():
		for key: String in ["cairn", "bell", "ferry"]:
			if a.begins_with("--%s-at=" % key):
				poi_at[key] = float(a.get_slice("=", 1))
	var poi_done: Dictionary = {"cairn": 0, "bell": 0, "ferry": 0}  # the last stage each forced object was used on (0 = none)
	var altar_done: int = 0  # the last stage whose forced challenge was started (0 = none)
	var altars := PackedInt32Array([0, 0, 0])  # challenges started, won, failed on the stages already left
	var altar_seen := PackedInt32Array([0, 0, 0])  # the same on the current stage, as of the tick before
	var stage_levels := PackedInt32Array()  # level when each stage ended (filled as portals are taken)
	var mastered_at: Dictionary = {}  # weapon id -> sim time it was first Mastered, s
	var eligible_at: Dictionary = {}  # weapon id -> sim time its evolution recipe was first met, s
	var level_at := PackedInt32Array()  # level reached at each PACING_MARKS time (filled as they pass)
	var t0: int = Time.get_ticks_usec()  # perf report only, never gameplay
	while sim.ticks < n:
		if boss_at >= 0.0 and sim.stage_t() >= boss_at:
			sim.boss_requested = true
		if sim.state == Sim.State.CARDS:
			sim.pick(bot.choose(sim))
			for w: Weapon in sim.arsenal.weapons:
				if first_max < 0.0 and w.level >= R.WEAPON_TABLE_LEVEL:
					first_max = sim.t
		elif sim.state == Sim.State.PLAYING:
			if altar_at >= 0.0 and altar_done < sim.depth and sim.stage_t() >= altar_at:
				altar_done = sim.depth
				var near: EvoAltar = null
				for o: MapObject in sim.objects:
					if o is EvoAltar and (near == null or o.distance_to_player(sim) < near.distance_to_player(sim)):
						near = o
				if near != null:
					sim.motor.pos = near.pos  # stands in for walking there and pressing E
					sim.motor.vel = Vector3.ZERO
					near.start(sim)
			for key: String in ["cairn", "bell", "ferry"]:  # fixed order: deterministic
				if float(poi_at[key]) >= 0.0 and int(poi_done[key]) < sim.depth and sim.stage_t() >= float(poi_at[key]):
					poi_done[key] = sim.depth
					_force_poi(sim, key)
			var depth_before: int = sim.depth
			altar_seen = _altar_counts(sim)
			sim.step(bot.think(sim))
			if sim.depth != depth_before:
				stage_levels.append(sim.level)
				for j in 3:  # the old stage's altars are gone: keep their counts
					altars[j] += altar_seen[j]
			if sim.curses < curses_wanted and sim.t >= PD.AUTOTEST_CURSE_FIRST + PD.AUTOTEST_CURSE_GAP * float(sim.curses):
				for o: MapObject in sim.objects:
					if o is CurseSkull and not (o as CurseSkull).used:
						o.interact(sim)  # stands in for walking there and pressing E
						break
			if level_at.size() < PACING_MARKS.size() and sim.t >= PACING_MARKS[level_at.size()]:
				level_at.append(sim.level)
			for wid: String in sim.arsenal.eligible_evolutions():
				if not eligible_at.has(wid):
					eligible_at[wid] = sim.t
			for wid: String in sim.arsenal.mastered_evolutions():
				if not mastered_at.has(wid):
					mastered_at[wid] = sim.t
			if evolve_at >= 0.0 and sim.t >= evolve_at:
				for wid: String in sim.arsenal.eligible_evolutions():
					sim.arsenal.evolve(wid, sim.t, "autotest")
		else:
			break
	var usec: int = Time.get_ticks_usec() - t0
	if level_at.size() < PACING_MARKS.size() and sim.t >= PACING_MARKS[level_at.size()] - MovementData.TICK:
		level_at.append(sim.level)  # the run stopped right on a mark
	for w: Weapon in sim.arsenal.weapons:  # evolved ones were eligible when they evolved, if not seen before
		if w.evolved and not eligible_at.has(w.id):
			eligible_at[w.id] = float(sim.arsenal.evolved_at.get(w.id, -1.0))
	print("summary begin seed=%d seconds=%.0f ticks=%d weapons=%s tomes=%s evolve_at=%.0f boss_at=%.0f stages=%d..%d" % [seed_value, seconds, sim.ticks, ",".join(weapons), ",".join(tomes), evolve_at, boss_at, start_stage, sim.last_stage])
	var result: String = ["survived", "survived", "dead", "cleared"][sim.state]
	print("run: result=%s time=%.1f s stage=%d clock_left=%.1f s reckoning=%s" % [result, sim.t, sim.depth, sim.clock(), sim.reckoning.active])
	if sim.act > 0:  # the act line (Act I prints none, so its summaries stay as they were)
		var ar: Dictionary = ActData.ACTS[sim.act]
		print("act: %s (%s, %s) stages=%s hp_x=%.2f damage_x=%.2f timeline=%s" % [ar["id"], ar["name"], ar["title"], ",".join(ar["stages"]),
				float(sim.stage["hp_mult"]), float(sim.stage["damage_mult"]), String(ar["timeline"]).get_file()])
	for e: Dictionary in sim.stage_log:  # one line per stage reached (times in s of that stage; -1 = never)
		print("stage: %s entered=%.1f s boss_at=%.1f killed_at=%.1f portal_open=%.1f portal_at=%.1f kills=%d reckoning=%.1f s" % [e["stage"], e["entered"],
				e["boss_at"], e["killed_at"], e["portal_open"], e["portal_at"], e["kills"] if e["portal_at"] >= 0.0 else sim.kills - sim.stage_kills0, e["reckoning"] if e["portal_at"] >= 0.0 else sim.reckoning.lasted(sim)])
	print("level: level=%d first_level_up=%.1f s xp=%.1f/%.1f offers=%d picks_by_rarity=%s" % [sim.level, sim.first_level_at, sim.xp, sim.xp_needed(), sim.level_ups.offers, sim.level_ups.picked_rarity])
	var o: PackedInt32Array = sim.level_ups.offered
	print("cards_offered: new_weapon=%d weapon_up=%d new_tome=%d tome_up=%d gold_heal=%d evolve=%d first_weapon_lv8=%.1f s" % [o[0], o[1], o[2], o[3], o[4], o[5], first_max])
	var el0 := PackedStringArray()
	var first_elig: float = -1.0
	for w: Weapon in sim.arsenal.weapons:  # slot order: deterministic
		if eligible_at.has(w.id):
			var at: float = eligible_at[w.id]
			el0.append("%s@%.1f" % [w.id, at])
			first_elig = at if first_elig < 0.0 else minf(first_elig, at)
	var ml := PackedStringArray()
	var top_w: int = 0
	var top_t: int = 0
	for w: Weapon in sim.arsenal.weapons:
		top_w = maxi(top_w, w.level)
		if mastered_at.has(w.id):
			ml.append("%s@%.1f" % [w.id, float(mastered_at[w.id])])
	for lv: int in sim.arsenal.tome_levels:
		top_t = maxi(top_t, lv)
	print("pacing: god=%s level_at_5_7_10min=%s level_at_stage_ends=%s top_weapon_lv=%d top_tome_lv=%d first_eligible=%.1f s eligible=%s mastered=%s" % [sim.god, level_at,
			stage_levels, top_w, top_t, first_elig, ",".join(el0) if not el0.is_empty() else "none", ",".join(ml) if not ml.is_empty() else "none"])
	var wl := PackedStringArray()
	for w: Weapon in sim.arsenal.weapons:
		wl.append("%s Lv%d dmg=%.0f kills=%d%s" % [w.id, w.level, float(sim.damage_by.get(w.id, 0.0)), int(sim.kills_by.get(w.id, 0)), (" evo=" + String(w.row["evolution"])) if w.evolved else ""])
	print("weapons: %s" % " | ".join(wl))
	var el := PackedStringArray()
	for w: Weapon in sim.arsenal.weapons:
		if w.evolved:
			el.append("%s->%s@%.1f s (stage %.1f s) by %s" % [w.id, w.row["evolution"], float(sim.arsenal.evolved_at.get(w.id, -1.0)),
					float(sim.arsenal.evolved_at.get(w.id, -1.0)) - _stage_start_at(sim, float(sim.arsenal.evolved_at.get(w.id, -1.0))), sim.arsenal.evolved_by.get(w.id, "")])
	print("evolutions: %s eligible_left=%s mastered_left=%s check=%s" % [" | ".join(el) if not el.is_empty() else "none", ",".join(sim.arsenal.eligible_evolutions()),
			",".join(sim.arsenal.mastered_evolutions()), "PASS" if evo_ok else "FAIL"])
	altar_seen = _altar_counts(sim)
	for j in 3:
		altars[j] += altar_seen[j]
	var free_n := PackedInt32Array([0, 0])  # free coffins on the current stage: opened, placed
	for ob: MapObject in sim.objects:
		if ob is Coffin and (ob as Coffin).free:
			free_n[0] += 0 if ob.alive else 1
			free_n[1] += 1
	print("altars: challenges=%d won=%d failed=%d forced_at=%.0f s free_coffins_this_stage=%d/%d" % [altars[0], altars[1], altars[2], altar_at, free_n[0], free_n[1]])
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
	var orbs := sim.arsenal.weapon("orb_shield") as OrbShieldSpell
	print("orb_shield: %s" % ("not held" if orbs == null else "caught_bolts=%d" % orbs.caught))
	var chains := sim.arsenal.weapon("soul_chains") as SoulChainsSpell
	print("soul_chains: %s" % ("not held" if chains == null else "casts=%d links=%d avg_chain=%.2f" % [chains.casts, chains.links, float(chains.links) / float(maxi(1, chains.casts))]))
	var spl := PackedStringArray()  # the six M2 spells (GDD §15.0 "Six more spells"): each one's own counts
	for sid: String in ["flaming_sword", "death_ray", "meteor_call", "plague_cloud", "wither", "soul_siphon", "corpse_explosion", "undertow", "bone_mines", "wheel_of_eyes", "bone_wall", "heros_fist"]:
		var sp: Weapon = sim.arsenal.weapon(sid)
		if sp != null:
			spl.append("%s %s" % [sid, sp.call("report")])
	print("spells: %s" % (" | ".join(spl) if not spl.is_empty() else "none held"))
	var cl := PackedStringArray()  # the later summon classes (GDD §15.0 "Five more summon classes"), slot order
	for w: Weapon in sim.arsenal.weapons:
		if w.has_method("report"):
			cl.append("%s %s" % [w.id, w.call("report")])
	print("classes: %s" % (" | ".join(cl) if not cl.is_empty() else "none held"))
	var syn := PackedStringArray()
	for row: Dictionary in Synergies.active(sim.arsenal):
		syn.append(String(row["id"]))
	print("synergies: active=%s" % (",".join(syn) if not syn.is_empty() else "none"))
	print("pickups: crystals=%d xp=%.1f gold=%d gold_held=%d lying=%d" % [sim.crystals, sim.xp_total, sim.gold_picked, sim.gold, sim.pickups.count])
	var kl := PackedStringArray()
	var spawned: int = 0
	for k in E.KINDS.size():
		if not _tallied(sim, k):
			continue
		spawned += sim.spawner.spawned[k]
		kl.append("%s %d/%d" % [E.KINDS[k]["id"], sim.spawner.killed[k], sim.spawner.spawned[k]])
	print("enemies: spawned=%d killed=%d peak_alive=%d alive_end=%d killed/spawned: %s" % [spawned, sim.kills, sim.peak_alive, sim.swarm.count, ", ".join(kl)])
	print("player: hp_end=%.1f/%.0f damage_taken=%.1f deaths=%d pos=(%.2f, %.2f, %.2f)" % [maxf(sim.hp, 0.0), sim.max_hp, sim.damage_taken, 1 if sim.state == Sim.State.DEAD else 0, sim.motor.pos.x, sim.motor.pos.y, sim.motor.pos.z])
	print("speed: top=%.2f m/s avg=%.2f m/s" % [sim.top_speed, sim.avg_speed()])
	print("hops: chained=%d best_chain=%d grave_steps=%d ramps_slid=%d bot_farm=%.0f s" % [sim.motor.hops_total, sim.motor.chain_best, sim.grave_steps(), bot.ramps_done, bot.farm_ticks * MovementData.TICK])
	print("grave_step_slide: carries=%d peak=%.2f m/s last_after_2s=%.2f m/s" % [sim.motor.carries, sim.carry_top, sim.carry_2s])
	_map_lines(sim, bot)
	_enemy_lines(sim)
	_unlock_line(sim)
	_meta_line(sim)
	print("health: stuck_units=%d nan_ticks=%d" % [sim.stuck_max, sim.nan_ticks])
	print("summary end")
	print("perf: %.3f ms/tick (wall time, not part of the summary)" % [float(usec) / 1000.0 / float(maxi(1, sim.ticks))])
	return 0 if sim.nan_ticks == 0 and sim.stuck_max == 0 and evo_ok else 1


## Uses the nearest unused object of `key` ("cairn", "bell", "ferry") on the current stage, standing in for walking
## there and pressing E (the cairn's pack still has to be killed; the Ferryman's shop is shopped by the bot).
static func _force_poi(sim: Sim, key: String) -> void:
	var best: MapObject = null
	for o: MapObject in sim.objects:
		var ok: bool = (key == "cairn" and o is ChallengeCairn and not (o as ChallengeCairn).active and not (o as ChallengeCairn).won) \
				or (key == "bell" and o is SoulBell and not (o as SoulBell).rung) or (key == "ferry" and o is Ferryman and o.alive)
		if ok and (best == null or o.distance_to_player(sim) < best.distance_to_player(sim)):
			best = o
	if best is ChallengeCairn:
		(best as ChallengeCairn).start(sim)
	elif best != null:
		best.interact(sim)


## Altar challenges [started, won, failed] at the current stage's altars.
static func _altar_counts(sim: Sim) -> PackedInt32Array:
	var n := PackedInt32Array([0, 0, 0])
	for o: MapObject in sim.objects:
		if o is EvoAltar:
			n[0] += (o as EvoAltar).starts
			n[1] += (o as EvoAltar).wins
			n[2] += (o as EvoAltar).fails
	return n


## Run time the stage that was being played at run time `at` began, s (from Sim.stage_log).
static func _stage_start_at(sim: Sim, at: float) -> float:
	var start: float = 0.0
	for e: Dictionary in sim.stage_log:
		if float(e["entered"]) <= at:
			start = float(e["entered"])
	return start


## The map, points-of-interest and relic summary lines (MapGen, the map objects, Relics).
static func _map_lines(sim: Sim, bot: Bot) -> void:
	var kinds: Dictionary = {}  # kind -> count (printed in MapData.FEATURE_ORDER, never in dictionary order)
	var tallest: float = 0.0
	for r: Dictionary in sim.ground.features:
		kinds[r["kind"]] = int(kinds.get(r["kind"], 0)) + 1
		tallest = maxf(tallest, float(r.get("height", 0.0)))
	var mix := PackedStringArray()
	for n_k in MD.FEATURE_ORDER.size():
		var k: String = MD.FEATURE_ORDER[n_k]
		if n_k < 8 or int(kinds.get(k, 0)) > 0:  # the eight first kinds always (Act I's summaries), later kinds where placed
			mix.append("%s=%d" % [k, int(kinds.get(k, 0))])
	var shape: float = 0.0  # a checksum of the ground: different seeds give different maps
	for zi in 15:
		for xi in 15:
			shape += sim.ground.height(-210.0 + 30.0 * float(xi), -210.0 + 30.0 * float(zi))
	print("map: stage=%s disc=%.0f m rim=%.0f..%.0f m features=%d (%s) tallest=%.1f m shape=%.3f objects=%d edge_clamps=%d" % [sim.stage["id"],
			sim.ground.edge_radius * 2.0, sim.ground.rim_start, sim.ground.edge_radius, sim.ground.features.size(), " ".join(mix), tallest, shape, sim.objects.size(), sim.motor.clamps])
	var n := PackedInt32Array([0, 0, 0, 0, 0, 0])  # fonts claimed / placed, coffins opened / placed, mounds taken / placed
	var gate: String = "none"
	for o: MapObject in sim.objects:
		if o is SoulFont:
			n[0] += 1 if (o as SoulFont).claimed else 0
			n[1] += 1
		elif o is Coffin:
			n[2] += 0 if o.alive else 1
			n[3] += 1
		elif o is GraveMound:
			n[4] += 1 if (o as GraveMound).taken else 0
			n[5] += 1
		elif o is BossGate:
			var g := o as BossGate
			gate = "opened@%.1f s" % g.opened_at if g.opened_at >= 0.0 else "shut (%.0f m from start)" % Vector2(g.pos.x, g.pos.z).distance_to(sim.ground.start)
	print("objects: fonts=%d/%d coffins=%d/%d next_coffin=%d gold mounds=%d/%d gate=%s boss_requested=%s bot_poi=%.0f s" % [n[0], n[1], n[2], n[3], Coffin.price(sim), n[4], n[5], gate, sim.boss_requested, bot.poi_ticks * MovementData.TICK])
	var vault_count: int = 0
	for obj: MapObject in sim.objects:
		vault_count += int(obj is RibVault)
	print("landmarks: pacts_signed=%d vaults_ridden=%d stage_vaults=%d" % [sim.pacts, sim.vaults, vault_count])
	var skulls: int = 0
	for o: MapObject in sim.objects:
		skulls += 1 if o is CurseSkull else 0
	print("curses: stacks=%d skulls=%d enemy_hp_x=%.2f damage_x=%.2f spawn_add=%.2f reward_x=%.2f" % [sim.curses, skulls,
			CurseSkull.hp_mult(sim.curses), CurseSkull.damage_mult(sim.curses), CurseSkull.spawn_add(sim.curses), CurseSkull.reward_mult(sim.curses)])
	var jg: int = 0
	var rich: int = 0
	for g: int in sim.jars.gold:
		jg += g
		rich += 1 if g == PD.JAR_RICH_GOLD else 0
	print("jars: placed=%d broken=%d rich=%d gold_on_map=%d gold_from_jars=%d" % [sim.jars.placed(), sim.jars.broken, rich, jg, sim.jars.gold_spilled])
	var rl := PackedStringArray()
	for i in RD.ROWS.size():
		if sim.relics.counts[i] > 0:
			rl.append("%s x%d" % [RD.ROWS[i]["id"], sim.relics.counts[i]])
	var r: Relics = sim.relics
	var pl := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])  # this stage: cairns placed / woken / pack left, bells placed / rung / crystals pulled, ferry visits / gold spent
	for ob: MapObject in sim.objects:
		if ob is ChallengeCairn:
			pl[0] += 1
			pl[1] += 1 if (ob as ChallengeCairn).active or (ob as ChallengeCairn).won else 0
			pl[2] += (ob as ChallengeCairn).left if (ob as ChallengeCairn).active else 0
		elif ob is SoulBell:
			pl[3] += 1
			pl[4] += 1 if (ob as SoulBell).rung else 0
			pl[5] += (ob as SoulBell).pulled
		elif ob is Ferryman:
			pl[6] += 0 if (ob as Ferryman).offer.is_empty() else 1
			pl[7] += (ob as Ferryman).spent
	var u: Dictionary = sim.used()
	print("world_pois: cairns_won=%d bells_rung=%d ferry_buys=%d | this stage: cairns=%d woken=%d pack_left=%d bells=%d rung=%d pulled=%d ferry_visits=%d ferry_spent=%d" % [
		u["cairns"], u["bells"], u["ferry_buys"], pl[0], pl[1], pl[2], pl[3], pl[4], pl[5], pl[6], pl[7]])
	print("relics: total=%d banner_novas=%d banner_dmg=%.0f healed=%.1f skull_volleys=%d skull_dmg=%.0f step_bursts=%d step_dmg=%.0f sled_cuts=%d sled_dmg=%.0f held: %s" % [
		r.total, r.novas, float(sim.damage_by.get("relic_black_banner", 0.0)), r.healed,
		r.volleys, float(sim.damage_by.get("relic_leapers_skull", 0.0)), r.step_bursts, float(sim.damage_by.get("relic_step_shroud", 0.0)),
		r.sled_cuts, float(sim.damage_by.get("relic_sled_ribs", 0.0)), ", ".join(rl) if not rl.is_empty() else "none"])
	print("relics2: quakes=%d quake_dmg=%.0f femur_novas=%d femur_dmg=%.0f chains=%d chain_dmg=%.0f salve_healed=%.1f nail_healed=%.1f damage_held=%.2f haste_held=%.2f" % [
		r.quakes, float(sim.damage_by.get("relic_gravel_heel", 0.0)), r.femur_novas, float(sim.damage_by.get("relic_drummers_femur", 0.0)),
		r.chains, float(sim.damage_by.get(Relics.CHAIN_SOURCE, 0.0)), r.salve_healed, r.nail_healed, float(r.held["damage"]), float(r.held["haste"])])


## The boss, elite / miniboss, hostile shot and Reckoning summary lines.
static func _enemy_lines(sim: Sim) -> void:
	var boss: BossKit = sim.stage_boss()  # the current stage's (each stage's times: the stage lines)
	if boss == null or boss.spawned_at < 0.0:
		print("boss: none")
	else:
		var end: float = boss.killed_at if boss.killed_at >= 0.0 else sim.t
		var i: int = boss.boss_slot(sim)
		print("boss: spawned_at=%.1f s killed_at=%.1f s fight=%.1f s hp_left=%.0f damage_to_player=%.1f (fight total %.1f) %s" % [
			boss.spawned_at, boss.killed_at, end - boss.spawned_at, sim.swarm.hp[i] if i >= 0 else 0.0,
			boss.dealt, sim.damage_taken - boss.taken_at_spawn, boss.counts()])
	var el := PackedStringArray()
	var es: int = 0
	var ek: int = 0
	for k in E.KINDS.size():
		var row: Dictionary = E.KINDS[k]
		if (row.get("elite", false) or row.get("miniboss", false)) and _tallied(sim, k):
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
	var zl := "none"
	var bl := "none"
	for b: EnemyBehavior in sim.spawner.behaviours:
		if b is HolyGroundKit and E.KINDS[b.kind]["id"] == "radiant_inquisitor":
			zl = "zones=%d dmg=%.1f burning_end=%d" % [(b as HolyGroundKit).zones, (b as HolyGroundKit).dealt, (b as HolyGroundKit).zone_x.size()]
		elif b is BannerKit and E.KINDS[b.kind]["id"] == "banner_bearer":
			bl = "hurried_enemy_s=%.0f peak=%d" % [float((b as BannerKit).hurried_ticks) * MovementData.TICK, (b as BannerKit).hurried_peak]
	var wk := PackedStringArray()  # the Dec 7, 2026 kinds' own counts (GDD §15.0 "World content: four enemy kinds")
	for b: EnemyBehavior in sim.spawner.behaviours:
		if b is FlierKit and E.KINDS[b.kind]["id"] == "censer_angel":
			wk.append("censer_angel swoops=%d swoop_dmg=%.0f" % [(b as FlierKit).charges, (b as FlierKit).dealt])
		elif b is ShieldKit and E.KINDS[b.kind]["id"] == "shieldbearer":
			wk.append("shieldbearer blocked=%d flanked=%d" % [(b as ShieldKit).blocked, (b as ShieldKit).flanked])
		elif b is CovenantKit and E.KINDS[b.kind]["id"] == "acolyte":
			wk.append("acolyte bursts=%d" % (b as CovenantKit).volleys)
	print("world_kinds: air_misses=%d %s" % [sim.air_misses, " | ".join(wk)])
	print("holy_ground: %s" % zl)
	print("banners: %s" % bl)
	_tide_kinds(sim)
	if sim.reckoning.active:
		print("reckoning: started_at=%.1f s lasted=%.1f s spawned=%d mult_end=%.1f" % [sim.reckoning.started_at, sim.reckoning.lasted(sim), sim.reckoning.spawned, sim.reckoning.mult])
	else:
		print("reckoning: not reached")


## The unlock system's line: how many weapons, tomes and relics this run could offer (the autotest
## plays with everything unlocked and on; it never reads or writes the save), how many a fresh save
## would lock, and which achievements this run's counters would have earned (not in a cheated run).
static func _unlock_line(sim: Sim) -> void:
	var W := preload("res://scripts/data/weapon_data.gd")
	var T := preload("res://scripts/data/tome_data.gd")
	var UD := preload("res://scripts/data/unlock_data.gd")
	var all: int = W.ROWS.size() + T.ROWS.size() + RD.ROWS.size()
	var n: int = 0
	for table: Array in [W.ROWS, T.ROWS, RD.ROWS]:
		for row: Dictionary in table:
			n += 1 if Unlocks.offerable(sim.blocked, row["id"]) else 0
	var would := PackedStringArray()
	if not sim.cheated:
		for row: Dictionary in Unlocks.newly_met(UD.ROWS, _unlock_counters(sim), {}):
			would.append(row["id"])
	print("unlocks: offerable=%d/%d locked_on_fresh_save=%d would_earn=%s counters=%s" % [n, all, Unlocks.blocked_set(UD.ROWS, {}, {}).size(),
			",".join(would) if not would.is_empty() else "none", Unlocks.counters(sim)])


## The meta layer's line (GDD §9): the character, the Soul Ash this run would earn (its breakdown),
## and, against a fresh save, the quests it would complete and how many more it advanced. Never reads
## or writes the save.
static func _meta_line(sim: Sim) -> void:
	var c: Dictionary = Quests.counters(sim)
	var lines: Array = SoulAsh.breakdown(c, sim.cheated)
	var parts := PackedStringArray()
	for p: Array in lines:
		parts.append("%s %d" % [String(p[0]).to_lower(), int(p[1])])
	var done := PackedStringArray()
	var advanced: int = 0
	if not sim.cheated:
		for q: Dictionary in Quests.all():
			var v: int = Quests.progress(q, c, {}, {})
			if v >= int(q["value"]):
				done.append(q["id"])
			elif v > 0:
				advanced += 1
	print("meta: character=%s innate=%s ash=%d (%s) quests_done=%d/%d [%s] quests_advanced=%d charges_used=%s" % [sim.character,
			sim.innate if sim.innate != "" else "none", SoulAsh.total(lines), ", ".join(parts), done.size(), Quests.all().size(),
			",".join(done), advanced, sim.level_ups.charges_used])


## The Black Tide kinds' own counts (GDD §15.0 "Black Tide kinds"), printed only when one of them spawned (Act I's
## summary stays as it was): each kind's kit counters, by kind id.
static func _tide_kinds(sim: Sim) -> void:
	var any: bool = false
	var tl := PackedStringArray()
	for k in E.KINDS.size():
		var row: Dictionary = E.KINDS[k]
		if String(row.get("act", "")) != "black_tide" or row.get("boss", false):
			continue
		any = any or sim.spawner.spawned[k] > 0
		var b: EnemyBehavior = sim.spawner.behaviours[k]
		var c: String = ""
		if b is KegKit:
			c = " lit=%d blasts=%d dmg=%.0f crowd_dmg=%.0f" % [(b as KegKit).lit, (b as KegKit).blasts, (b as KegKit).dealt, (b as KegKit).crowd_dealt]
		elif b is TideMinibossKit:
			c = " " + (b as TideMinibossKit).counts()
		elif b is FlierKit:
			c = " swoops=%d dmg=%.0f" % [(b as FlierKit).charges, (b as FlierKit).dealt]
		elif b is ShieldKit:
			c = " blocked=%d flanked=%d" % [(b as ShieldKit).blocked, (b as ShieldKit).flanked]
		elif b is HolyGroundKit:
			c = " zones=%d dmg=%.1f" % [(b as HolyGroundKit).zones, (b as HolyGroundKit).dealt]
		elif b is BannerKit:
			c = " hurried_enemy_s=%.0f" % (float((b as BannerKit).hurried_ticks) * MovementData.TICK)
		elif b is CovenantKit:
			var ck := b as CovenantKit
			c = " v%d c%d s%d dmg=%.0f" % [ck.volleys, ck.charges, ck.slams, ck.dealt]
		tl.append("%s %d/%d%s" % [row["id"], sim.spawner.killed[k], sim.spawner.spawned[k], c])
	if any:
		print("tide_kinds: %s" % " | ".join(tl))


## True if kind k belongs in the summary's tallies: Act I's kinds always (their summaries stay as they were), another
## act's kinds (EnemyData "act") when that act is played or when any of them spawned.
static func _tallied(sim: Sim, k: int) -> bool:
	var a: String = String(E.KINDS[k].get("act", ""))
	return a == "" or a == String(ActData.ACTS[sim.act]["id"]) or sim.spawner.spawned[k] > 0


## Unlocks.counters() plus each stage boss's own kill count ("kill_<id>", as Quests.counters() has it): what the
## lock rows read since "Defeat Sir Alaric" names its boss (ach_alaric's "kill_alaric").
static func _unlock_counters(sim: Sim) -> Dictionary:
	var c: Dictionary = Unlocks.counters(sim)
	for k in E.KINDS.size():
		if E.KINDS[k].get("boss", false):
			c["kill_" + String(E.KINDS[k]["id"])] = sim.spawner.killed[k]
	return c
