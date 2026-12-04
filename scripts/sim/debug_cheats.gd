## DebugCheats: the debug menu's actions on a Sim (GDD §15.0 "Debug menu"), each one
## explicit call the view makes between ticks while the menu is open. Every action goes
## through the sim's own single paths (Arsenal for weapons, tomes and evolutions,
## RunStats through Relics.grant / Arsenal.add_tome, Spawner.spawn_at for enemies,
## Sim.damage_enemy for kills, the level-up queue for levels) and marks the run as
## cheated (Sim.cheated; the HUD shows DEBUG). Two flags the sim checks at one place each:
## Sim.god (damage_player) and Sim.spawns_off (Spawner.step). Nothing here runs unless
## the menu is used, so a run that never opens it is unchanged.
class_name DebugCheats
extends RefCounted

const D := preload("res://scripts/data/debug_data.gd")
const R := preload("res://scripts/data/run_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")

## Debug spawns made since the game started (places the next one on the spiral around the necromancer).
static var spawns: int = 0


## Takes weapon `id` if a slot is free (that counts as one level), else raises it up to n levels (to
## WEAPON_MAX_LEVEL at most, through Weapon.level_up()). True if anything changed.
static func weapon_up(sim: Sim, id: String, n: int = 1) -> bool:
	sim.cheated = true
	var w: Weapon = sim.arsenal.weapon(id)
	if w == null:
		if sim.arsenal.weapons.size() >= R.WEAPON_SLOTS:
			return false
		sim.arsenal.add_weapon(id)
		return true
	var changed: bool = false
	for i in n:
		changed = w.level_up(1.0) or changed
	return changed


## Evolves every weapon that meets the recipe (Arsenal.evolve). Returns how many evolved.
static func evolve_eligible(sim: Sim) -> int:
	sim.cheated = true
	var n: int = 0
	for id: String in sim.arsenal.eligible_evolutions():
		n += 1 if sim.arsenal.evolve(id, sim.t, "debug") else 0
	return n


## Evolves held weapon `id` now, recipe or not: raised to EVO_READY_WEAPON if below, then Arsenal.evolve(force).
static func force_evolve(sim: Sim, id: String) -> bool:
	sim.cheated = true
	var w: Weapon = sim.arsenal.weapon(id)
	if w == null:
		return false
	while w.level < R.EVO_READY_WEAPON:
		w.level_up(1.0)
	return sim.arsenal.evolve(id, sim.t, "debug", true)


## Takes tome `id` if a slot is free, or raises it up to n levels (to its top level at most, through
## Arsenal.add_tome()). True if anything changed.
static func tome_up(sim: Sim, id: String, n: int = 1) -> bool:
	sim.cheated = true
	if sim.arsenal.tome_level(id) == 0 and sim.arsenal.tomes.size() >= R.TOME_SLOTS:
		return false
	var changed: bool = false
	for i in n:
		changed = sim.arsenal.add_tome(id, 1.0, sim.stats) or changed
	return changed


## Grants one copy of the relic at RelicData row i.
static func give_relic(sim: Sim, i: int) -> void:
	sim.cheated = true
	sim.relics.grant(sim, i)


## Gives n levels through the normal level-up queue (one card offer each, shown when play resumes).
static func levels(sim: Sim, n: int) -> void:
	sim.cheated = true
	sim.level += n
	sim.level_ups.pending += n


## Heals the necromancer to full.
static func heal_full(sim: Sim) -> void:
	sim.cheated = true
	sim.heal(sim.max_hp)


## Switches god mode (no damage taken) on or off.
static func set_god(sim: Sim, on: bool) -> void:
	sim.cheated = true
	sim.god = on


## Gives DebugData.GOLD gold.
static func add_gold(sim: Sim) -> void:
	sim.cheated = true
	sim.gold += D.GOLD


## Adds one curse stack, as a Curse Skull does (no skull is used up).
static func add_curse(sim: Sim) -> void:
	sim.cheated = true
	sim.curses += 1


## Spawns n enemies of kind `kind_id` around the necromancer (an even spiral, no RNG). A boss kind
## opens the Boss Gate instead (its own kit brings it, once). Returns how many appeared.
static func spawn(sim: Sim, kind_id: String, n: int) -> int:
	sim.cheated = true
	var k: int = sim.spawner.kind_index(kind_id)
	if k < 0:
		return 0
	if E.KINDS[k].get("boss", false):
		sim.boss_requested = true
		return 1
	var made: int = 0
	for j in n:
		var a: float = float(spawns) * D.SPAWN_ANGLE_STEP
		var d: float = D.SPAWN_DISTANCE + D.SPAWN_RING_STEP * float((spawns / D.SPAWN_RING) % 4)
		spawns += 1
		var q: Vector2 = sim.ground.clamp_floor(Vector2(sim.motor.pos.x + cos(a) * d, sim.motor.pos.z + sin(a) * d), WorldData.SPAWN_FLOOR_MARGIN)
		if sim.spawner.spawn_at(sim, k, q) < 0:
			break  # the pool is full
		made += 1
	return made


## Kills every living enemy through Sim.damage_enemy() (drops and tallies as usual; a killed boss clears the depth).
static func kill_all(sim: Sim) -> void:
	sim.cheated = true
	var sw: EnemySwarm = sim.swarm
	for pass_n in D.KILL_PASSES:  # a splitting kind leaves children: sweep again
		if sw.count == 0:
			break
		for i in sw.alive.size():
			if sw.alive[i] == 1:
				sim.damage_enemy(i, sw.hp[i] + 1.0, "debug")


## Stops or resumes the spawn timeline.
static func set_spawns_off(sim: Sim, off: bool) -> void:
	sim.cheated = true
	sim.spawns_off = off


## Moves the run clock forward DebugData.SKIP_SECONDS (waves whose time passed spawn next tick;
## past 0:00 the Reckoning starts).
static func skip_clock(sim: Sim) -> void:
	sim.cheated = true
	sim.t += D.SKIP_SECONDS


## Opens the Boss Gate now (Sir Alaric arrives).
static func open_gate(sim: Sim) -> void:
	sim.cheated = true
	sim.boss_requested = true


## Starts the Reckoning now: the clock goes to 0:00 and the sim starts it on the next tick.
static func reckoning_now(sim: Sim) -> void:
	sim.cheated = true
	sim.t = maxf(sim.t, sim.stage_start + R.DEPTH_TIME)


## Opens the stage's portal at the Boss Gate (as if its boss had died) at the end of the next tick.
static func open_portal(sim: Sim) -> void:
	sim.cheated = true
	sim.clear_depth()


## Takes the run through a portal at the end of the next tick: the next stage (or the victory after the last).
static func next_stage(sim: Sim) -> void:
	sim.cheated = true
	sim.portal_entered = true
