## Sim: one run on plain data, stepped at a fixed 60 Hz (GDD §2, §8, §13). A run is the stages of
## StageData played one after another (owner Dec 4, 2026): each has its own map (from the run seed and
## the stage number), its own 10:00 clock and Reckoning and its boss; killing the boss opens a portal
## at the Boss Gate (clear_depth()), and stepping into it takes the run to the next stage with the
## whole build kept (_next_stage()), or ends it in victory after the last one.
## It owns the ground, the necromancer's motor and health, the run stats (RunStats,
## the one stat path), what the run holds (Arsenal: weapons and tomes), the ghost
## host, the shots (both sides), the enemies and their spawner, the pickups, the map objects, the
## level-up cards, the depth clock and the Reckoning, plus the numbers the autotest
## prints. damage_enemy() is the one path for every hit on an enemy and every kill
## (drops and per-weapon tallies happen there); damage_player() is the one path for
## damage to the necromancer. The view and the bot only read it and hand it a
## PlayerInput, or pick a card with pick(). Deterministic per seed: one seeded
## RandomNumberGenerator, no clock, no instance IDs, no dictionary-order dependence.
class_name Sim
extends RefCounted

const R := preload("res://scripts/data/run_data.gd")
const S := preload("res://scripts/data/stat_data.gd")
const E := preload("res://scripts/data/enemy_data.gd")
const C := preload("res://scripts/data/combat_data.gd")
const RD := preload("res://scripts/data/relic_data.gd")
const PD := preload("res://scripts/data/poi_data.gd")
const SP := preload("res://scripts/data/spell_data.gd")

## Run state.
enum State {
	PLAYING,  ## the simulation steps
	CARDS,    ## a card offer is on screen; step() does nothing until pick()
	DEAD,     ## the necromancer died; the run is over (defeat)
	CLEARED,  ## the last stage's portal was taken: the run is over (victory)
}

## Current run state.
var state: State = State.PLAYING
## The stage being played (a StageData row composed by stage_row(): its map's size, features and look,
## with its position's and act's multipliers filled in).
var stage: Dictionary = {}
## The act being played (index into ActData.ACTS; fixed at run start).
var act: int = 0
## The world surface.
var ground: Ground = Ground.new()
## The necromancer's momentum simulation.
var motor: NecroMotor
## The run stats: every modifier goes in here, every reader reads here.
var stats: RunStats = RunStats.new()
## The weapons and tomes held, and the one weapon dispatch.
var arsenal: Arsenal = Arsenal.new()
## The ghosts of every summon class.
var host: GhostHost = GhostHost.new()
## Every projectile on the necromancer's side.
var shots: Shots = Shots.new()
## The enemies.
var swarm: EnemySwarm = EnemySwarm.new()
## Puts enemies on the map (the depth's timeline) and owns the kinds' behaviours.
var spawner: Spawner = Spawner.new()
## What happens at 0:00 (the Reckoning).
var reckoning: Reckoning = Reckoning.new()
## Every projectile on the enemies' side.
var hostile_shots: HostileShots = HostileShots.new()
## True once the Boss Gate has been opened: the boss system spawns the depth's boss when it sees it.
## Set only by the Boss Gate (or the autotest's --boss-at).
var boss_requested: bool = false
## Soul crystals and gold on the map.
var pickups: Pickups = Pickups.new()
## The clay jars of coins (PoiGen fills them; broken by running through).
var jars: CoinJars = CoinJars.new()
## Level-up and other card offers.
var level_ups: LevelUps = LevelUps.new()
## Points of interest on the map (MapGen fills it at the start of the run).
var objects: Array[MapObject] = []
## The relics held (GDD §6): stat relics live in `stats`, triggered ones step here.
var relics: Relics = Relics.new()
## The only random source in gameplay, seeded once.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The current stage's map generator (MapGen; seeded from the run seed and the stage number, used only
## while a stage's map and its objects are placed).
var map_rng: RandomNumberGenerator = null
## Current stage, 1..last_stage (the act's stage at that position: stage_row(act, depth)).
var depth: int = 1
## The run's last stage: its portal ends the run in victory (the act's stage count, 3; the autotest
## plays fewer unless asked), 1..3.
var last_stage: int = 3
## Run time the current stage began, s (its clock and its spawn timeline count from here).
var stage_start: float = 0.0
## The run's seed (each stage's map is generated from it and the stage number).
var run_seed: int = 0
## True from the tick the stage's boss died until the portal stands (it opens at the end of that tick).
var portal_pending: bool = false
## The open portal (null while the stage's boss lives).
var portal: Portal = null
## True on the tick the necromancer stepped into the portal (handled at the end of the tick).
var portal_entered: bool = false
## One entry per stage reached: {"stage": id, "entered": run s, "boss_at": stage s or -1, "killed_at":
## stage s or -1, "portal_at": stage s or -1, "kills": kills in the stage, "reckoning": s of it lived}.
var stage_log: Array[Dictionary] = []
## Run kills when the current stage began.
var stage_kills0: int = 0
## Seconds of play elapsed in the run (stops while cards are shown or the run is over).
var t: float = 0.0
## Ticks stepped (only while playing).
var ticks: int = 0
## The necromancer's health, HP (0..max_hp).
var hp: float = 0.0
## The necromancer's maximum health right now, HP (the Max HP stat).
var max_hp: float = 0.0
## Current level (starts at 1).
var level: int = 1
## XP toward the next level.
var xp: float = 0.0
## Gold held.
var gold: int = 0
## Pacts signed and distinct vaults ridden during this run, counts.
var pacts: int = 0
var vaults: int = 0
## Curse stacks taken this run (Curse Skulls and Pact Altars), 0+: the one count Spawner and collect() read.
var curses: int = 0
## Fraction of a gold coin owed by the curse's reward step, 0..1 (paid once it reaches a whole coin).
var gold_carry: float = 0.0
## RunStats.version last pushed into max_hp and the motor (-1 = never).
var stats_seen: int = -1
## Seconds until the next stuck check.
var stuck_timer: float = C.STUCK_CHECK_INTERVAL
## Path length the necromancer moved since the last stuck check, m (a path, not a displacement:
## farming a crystal field in loops is moving).
var player_travel: float = 0.0
## What just happened in the fight, for the view's effects (null = nobody draws them: the autotest,
## the self-check). Write-only for the sim: it never reads it back.
var fx: FxEvents = null
## Debug menu (DebugCheats): the necromancer takes no damage (checked once, in damage_player()). Default off;
## the autotest never sets it.
var god: bool = false
## Debug menu (DebugCheats): the spawn timeline is stopped (checked once, in Spawner.step()). Default off.
var spawns_off: bool = false
## True once any debug cheat was used this run (the HUD shows a DEBUG tag; such a run earns no unlocks).
var cheated: bool = false
## Weapon, tome and relic ids this run never offers (Unlocks.offerable()), as keys; set by the view
## from the save before the first tick and never changed after. Empty (everything offered) in the
## autotest and the self-check.
var blocked: Dictionary = {}
## The playable character's id (CharacterData; from the run's loadout, fixed at run start).
var character: String = "gravecaller"
## The character's innate id (CharacterData "innate"; "" = none), stepped by Innates.
var innate: String = ""
## The share of a speed-driven innate currently added to its stat through RunStats, pct (Innates).
var innate_applied: float = 0.0
## Points of interest used on the stages already left this run, by tally key (see used()): their
## objects are cleared at a portal, so their counts are kept here.
var banked: Dictionary = {}
## Stage bosses killed with no damage taken since they arrived (quests).
var flawless_bosses: int = 0
## Scratch list for area damage (kept apart from the swarm's own scratch list).
var area_hits: PackedInt32Array = PackedInt32Array()
## Wither's field around the necromancer's body centre (GDD §5, §15.0 "Six more spells"): its radius, m
## (0 = no Wither held), and the extra damage share enemies inside take from every other weapon, 0..0.8.
## Set by WitherSpell each tick; read once per hit in damage_enemy() through WitherSpell.vulnerable_mult().
var vuln_radius: float = 0.0
## See vuln_radius.
var vuln_share: float = 0.0
## Extra damage that field gave other weapons this run, HP, only HP actually removed (the autotest's spells line).
var vuln_bonus: float = 0.0
## Ground strikes that passed under a flier high in the air this run (EnemyData.GROUND_ONLY_SOURCES; the autotest).
var air_misses: int = 0
## The kill feed (GDD §5 Corpse Explosion "kill burst"): where the latest kills fell (feet, m), a ring of
## SpellData.KILL_FEED_CAP entries written by damage_enemy(); entry n % cap is the n-th kill this run.
var kill_at: PackedVector3Array = PackedVector3Array()
## The source id of each kill-feed entry (the weapon that dealt the killing hit).
var kill_src: PackedStringArray = PackedStringArray()

# --- Run tallies (the autotest and the results panel read these) ----------------------

## Enemies killed this run.
var kills: int = 0
## Damage dealt per source id (weapon id), HP (only HP actually removed counts).
var damage_by: Dictionary = {}
## Kills per source id (weapon id).
var kills_by: Dictionary = {}
## Soul crystals collected.
var crystals: int = 0
## XP collected (after XP Gain).
var xp_total: float = 0.0
## Gold collected from pickups.
var gold_picked: int = 0
## Run time of the first level-up, s (-1 = none yet).
var first_level_at: float = -1.0
## Fastest horizontal speed seen outside a Grave Step (the dash's fixed 40 m/s is not momentum), m/s.
var top_speed: float = 0.0
## Sum of horizontal speed over all ticks, m/s·ticks (average = speed_sum / ticks).
var speed_sum: float = 0.0
## Damage the necromancer took, HP.
var damage_taken: float = 0.0
## Most enemies alive at once.
var peak_alive: int = 0
## Most units found stuck at one stuck check.
var stuck_max: int = 0
## Ticks on which any position was NaN or infinite.
var nan_ticks: int = 0
## Fastest horizontal speed seen in the 3 s after a Grave Step slide began, m/s (the carry peak).
var carry_top: float = 0.0
## Horizontal speed 2 s after the latest Grave Step slide, m/s (how much the decay left; -1 = none yet).
var carry_2s: float = -1.0
## Seconds since the latest Grave Step slide began (counts up; large = none recent).
var carry_age: float = 1e9
## The one "may this enemy be held fast again yet?" rule shared by the Frost Wraith's freeze and the Spawn of the
## Deep's grab (HoldGuard; GDD §15.0 "The last five summon classes").
var holds: HoldGuard = HoldGuard.new()
## The Banshee's wail list: an enemy in it (same gen) is weakened (Banshee.weak_mult(), read once in damage_player()
## for its contact and its bolts); null while no Banshee is held. Set by the Banshee each tick.
var weak_list: SlowList = null
## Share of damage a weakened enemy's hits lose, 0..1 (the Banshee's `weak`; one list, so it never stacks).
var weak_share: float = 0.0
## Sim time until which the Profane Bishop's ward holds, s (read once in damage_player()).
var ward_until: float = -1.0
## Share of damage the ward takes off while it holds, 0..1 (the Profane Bishop's `ward`).
var ward_share: float = 0.0
## Healing the weapons (Soul Siphon, Grave Mender) may still give now, HP (0..WEAPON_HEAL_CAP × HEAL_BUCKET_S):
## one shared per-second ceiling, refilled each tick (weapon_heal()).
var heal_room: float = C.WEAPON_HEAL_CAP * SP.HEAL_BUCKET_S


## `loadout`: the plain data a run starts with (Loadout.build(): character, starting weapons, stat
## modifiers, innate, level-up charges); {} = the Gravecaller with nothing bought (the baseline).
## `act_index`: the act played (ActData.ACTS index; 0 = Act I).
func _init(seed_value: int, start_stage: int = 1, loadout: Dictionary = {}, act_index: int = 0) -> void:
	rng.seed = seed_value
	run_seed = seed_value
	act = clampi(act_index, 0, ActData.ACTS.size() - 1)
	last_stage = (ActData.ACTS[act]["stages"] as Array).size()
	depth = clampi(start_stage, 1, last_stage)
	stage = stage_row(act, depth)
	spawner.use_timeline(ActData.ACTS[act]["timeline"])
	MapGen.generate(self, _map_rng())  # shapes the ground and places the points of interest; before anything reads the ground
	PoiGen.generate(self, _stage_seed())  # the later points of interest, from their own seeded stream
	motor = NecroMotor.new(ground, Vector3(ground.start.x, 0.0, ground.start.y))
	_log_stage()
	character = String(loadout.get("character", character))
	innate = String(loadout.get("innate", ""))
	for id: String in loadout.get("weapons", R.START_WEAPONS):
		arsenal.add_weapon(id)
	for m: Array in loadout.get("stats", []):
		stats.add(int(m[0]), float(m[1]), float(m[2]))
	level_ups.charges.merge(loadout.get("charges", {}), true)
	Innates.start(self)
	_apply_stats()
	hp = max_hp


## Seconds left on the stage's clock (0 once the Reckoning has begun).
func clock() -> float:
	return maxf(0.0, R.DEPTH_TIME - stage_t())


## Seconds of play elapsed on the current stage.
func stage_t() -> float:
	return t - stage_start


## The kit of the current stage's boss (its kind id is the stage row's "boss"), or null.
func stage_boss() -> BossKit:
	var k: int = spawner.kind_index(stage["boss"])
	return spawner.behaviours[k] as BossKit if k >= 0 else null


## XP needed to go from the current level to the next.
func xp_needed() -> float:
	var n: float = float(level - 1)
	return R.XP_FIRST + R.XP_STEP * n + R.XP_STEP_SQUARED * n * n


## Advances the whole simulation one fixed tick (does nothing unless PLAYING).
func step(inp: PlayerInput) -> void:
	if state != State.PLAYING:
		return
	var dt: float = MovementData.TICK
	ticks += 1
	t += dt
	if stats.version != stats_seen:
		_apply_stats()
	var carries_before: int = motor.carries
	var before: Vector3 = motor.pos
	motor.step(inp, dt)
	if innate != "":
		Innates.step(self)
	heal_room = SoulSiphonSpell.heal_budget(heal_room, C.WEAPON_HEAL_CAP, dt)
	player_travel += before.distance_to(motor.pos)
	if motor.carries != carries_before:
		carry_age = 0.0
	spawner.step(self, dt)
	if not reckoning.active and stage_t() >= R.DEPTH_TIME:
		reckoning.start(self)
	reckoning.step(self, dt)
	swarm.step(motor.pos, dt, ground, rng)
	for b: EnemyBehavior in spawner.behaviours:
		if b != null:
			b.step(self, dt)
	hostile_shots.step(self, dt)
	arsenal.step(self, dt)
	shots.step(self, dt)
	jars.step(self)
	pickups.step(self, dt)
	_objects(inp, dt)
	relics.step(self, dt)
	_contact(dt)

	var s: float = motor.speed()
	if motor.step_left <= 0.0:
		top_speed = maxf(top_speed, s)
	speed_sum += s
	if carry_age < 3.0:
		carry_top = maxf(carry_top, s)
		if carry_age < 2.0 and carry_age + dt >= 2.0:
			carry_2s = s
	carry_age += dt
	peak_alive = maxi(peak_alive, swarm.count)
	if not (motor.pos.is_finite() and motor.vel.is_finite()):
		nan_ticks += 1
	stuck_timer -= dt
	if stuck_timer <= 0.0:
		stuck_timer += C.STUCK_CHECK_INTERVAL
		_stuck_check()
	if portal_pending:
		_open_portal()
	if portal_entered:
		_through_portal()
		if state == State.CLEARED:
			return  # the last portal: no death, no card offer after the clear
		return
	if hp <= 0.0:
		state = State.DEAD
		return
	level_ups.next(self)
	if not level_ups.cards.is_empty():
		state = State.CARDS


## Picks card i of the offer on screen; play resumes when no other offer is owed.
func pick(i: int) -> void:
	if state != State.CARDS:
		return
	level_ups.pick(self, i)
	_apply_stats()
	level_ups.next(self)
	state = State.PLAYING if level_ups.cards.is_empty() else State.CARDS


## Uses `kind` 0 reroll / 1 banish card i / 2 skip on the offer on screen (a level-up offer with a
## charge left; anything else does nothing); play resumes when no other offer is owed.
func use_charge(kind: int, i: int = 0) -> void:
	if state != State.CARDS or not level_ups.use_charge(self, kind, i):
		return
	level_ups.next(self)
	state = State.PLAYING if level_ups.cards.is_empty() else State.CARDS


## Points of interest used this run, by key: "coffins" (opened, free ones too), "fonts" (claimed),
## "mounds" (taken), "altars_won", "jars" (broken), "cairns" (packs beaten), "bells" (rung), "ferry_buys" (items
## bought from the Ferryman): the stages left (banked) plus this one.
func used() -> Dictionary:
	var out: Dictionary = {"coffins": 0, "fonts": 0, "mounds": 0, "altars_won": 0, "jars": jars.broken, "cairns": 0, "bells": 0, "ferry_buys": 0}
	for o: MapObject in objects:
		if o is Coffin and not o.alive:
			out["coffins"] += 1
		elif o is SoulFont and (o as SoulFont).claimed:
			out["fonts"] += 1
		elif o is GraveMound and (o as GraveMound).taken:
			out["mounds"] += 1
		elif o is EvoAltar:
			out["altars_won"] += (o as EvoAltar).wins
		elif o is ChallengeCairn and (o as ChallengeCairn).won:
			out["cairns"] += 1
		elif o is SoulBell and (o as SoulBell).rung:
			out["bells"] += 1
		elif o is Ferryman:
			out["ferry_buys"] += (o as Ferryman).bought
	for k: String in out:
		out[k] += int(banked.get(k, 0))
	return out


## The stage's boss is dead (the boss work calls this): the portal opens at the end of this tick.
func clear_depth() -> void:
	portal_pending = true


## Opens the portal at the Boss Gate with the boss's free coffin beside it (debug and autotest helpers
## call it too; once per stage).
func _open_portal() -> void:
	portal_pending = false
	if portal != null:
		return
	var at: Vector3 = motor.pos
	for o: MapObject in objects:
		if o is BossGate:
			at = o.pos
	portal = Portal.new(at)
	objects.append(portal)
	var to_start: Vector2 = ground.start - Vector2(at.x, at.z)  # the boss's free coffin: beside the portal, toward the start
	var side: Vector2 = to_start.normalized() if to_start.length() > 0.01 else Vector2(1.0, 0.0)
	var c: Vector2 = Vector2(at.x, at.z) + side * PD.FREE_COFFIN_OFFSET
	objects.append(Coffin.new(Vector3(c.x, ground.height(c.x, c.y), c.y), true))
	stage_log[-1]["portal_open"] = stage_t()


## The necromancer stepped into the portal: what lies on the map is collected, then the next stage
## (or, after the last one, the victory).
func _through_portal() -> void:
	portal_entered = false
	for i in pickups.alive.size():  # the portal sweeps up the stage's crystals and gold
		if pickups.alive[i] == 1:
			collect(pickups.kind[i], pickups.value[i])
	var e: Dictionary = stage_log[-1]
	e["portal_at"] = stage_t()
	e["kills"] = kills - stage_kills0
	e["reckoning"] = reckoning.lasted(self)
	if depth >= last_stage:
		state = State.CLEARED
		return
	_next_stage()


## Takes the run to stage depth + 1: a new map, the clock back to 10:00, the enemies, shots, pickups,
## Reckoning and boss cleared; the whole build (level, XP, weapons, tomes, relics, gold, stats) kept and
## PORTAL_HEAL of max HP healed.
func _next_stage() -> void:
	banked = used()  # the old stage's objects and jars go below: keep their counts
	depth += 1
	stage = stage_row(act, depth)
	stage_start = t
	ground = Ground.new()
	objects.clear()
	portal = null
	MapGen.generate(self, _map_rng())
	jars = CoinJars.new()  # the old stage's jars go; last = INF, so the jump to the start breaks none
	PoiGen.generate(self, _stage_seed())
	motor.ground = ground
	motor.pos = Vector3(ground.start.x, ground.height(ground.start.x, ground.start.y), ground.start.y)
	motor.vel = Vector3.ZERO
	motor.on_ground = true
	motor.sliding = false
	for i in C.ALIVE_CAP:
		if swarm.alive[i] == 1:
			swarm.kill(i)  # cleared, not killed: no tallies, drops or rewards
	shots.clear()
	hostile_shots.life.fill(0.0)
	pickups = Pickups.new()
	spawner.new_stage(self)
	reckoning = Reckoning.new()
	boss_requested = false
	hp = minf(max_hp, hp + max_hp * (StageData.PORTAL_HEAL + relics.portal_heal_add()))
	_log_stage()


## Starts the current stage's entry in stage_log.
func _log_stage() -> void:
	stage_kills0 = kills
	stage_log.append({"stage": stage["id"], "entered": t, "boss_at": -1.0, "killed_at": -1.0, "portal_open": -1.0,
			"portal_at": -1.0, "kills": 0, "reckoning": 0.0})


## The generator of the current stage's map: seeded from the run seed and the stage number only, so
## a stage's map is the same however the run got there.
func _map_rng() -> RandomNumberGenerator:
	var m := RandomNumberGenerator.new()
	m.seed = _stage_seed()
	return m


## The current stage's own seed: from the run seed and the stage number (Act I, as it always was) and the
## act (every later act), so a stage's map is the same however the run got there and no two acts share one.
func _stage_seed() -> int:
	return hash([run_seed, depth]) if act == 0 else hash([run_seed, depth, act])


## The StageData row of act `act_i`'s stage at position `pos` (1..3), copied, with the position's
## multipliers (ActData.POSITIONS) times the act's filled in: the one place a stage row is composed.
static func stage_row(act_i: int, pos: int) -> Dictionary:
	var a: Dictionary = ActData.ACTS[act_i]
	var id: String = (a["stages"] as Array)[pos - 1]
	var row: Dictionary = {}
	for r: Dictionary in StageData.STAGES:
		if r["id"] == id:
			row = r.duplicate()
			break
	var p: Dictionary = ActData.POSITIONS[pos - 1]
	row["hp_mult"] = float(p["hp_mult"]) * float(a["hp_mult"])
	row["damage_mult"] = float(p["damage_mult"]) * float(a["damage_mult"])
	row["spawn_mult"] = float(p["spawn_mult"])
	row["timeline_shift"] = float(p["timeline_shift"])
	return row


## The one path for damage to an enemy; a kill drops its crystal (and maybe gold), the
## miniboss's free coffin where it fell or an elite's chance at a relic, and is tallied for `source` (the weapon id).
## `origin`: where the hit came from (optional; INF = no direction, the default): only a directional multiplier
## reads it (the Shieldbearer's front, EnemyBehavior.hit_from_mult()). A flier high in the air takes nothing from
## the ground strikes (EnemyData.GROUND_ONLY_SOURCES). Relics' multipliers (Trophy Hook) and the Ouroboros
## Vertebra's chain act here too, once per hit.
func damage_enemy(i: int, amount: float, source: String, origin: Vector3 = Vector3.INF) -> void:
	if swarm.alive[i] == 0:
		return
	if swarm.lift[i] > E.AIR_LOW_LIFT and E.GROUND_ONLY_SOURCES.has(source):
		air_misses += 1
		return  # out of the ground strike's reach (GDD §7: melee reaches fliers only when they dive)
	var b: EnemyBehavior = spawner.behaviours[swarm.kind[i]]
	if b != null:
		amount *= b.damage_taken_mult(self, i)  # a boss's punish window (1 for everything else)
		if origin.is_finite():
			amount *= b.hit_from_mult(self, i, origin)  # a shield's front (1 for everything else)
	if relics.hits_mult_on:
		amount *= relics.hit_mult(self, i)
	if relics.chain_share > 0.0 and source != Relics.CHAIN_SOURCE:
		relics.chain(self, i, amount)
	if vuln_radius > 0.0:  # Wither's shred: one multiplier, read once per hit, never stored on the enemy
		var vm: float = WitherSpell.vulnerable_mult(motor.pos + Vector3(0.0, MovementData.BODY_CENTRE, 0.0), vuln_radius, vuln_share, source, swarm.centre(i))
		vuln_bonus += minf(amount * (vm - 1.0), maxf(0.0, swarm.hp[i] - amount))
		amount *= vm
	damage_by[source] = float(damage_by.get(source, 0.0)) + minf(amount, swarm.hp[i])
	swarm.hp[i] -= amount
	if fx != null:
		fx.add(FxEvents.Kind.HIT, swarm.centre(i), 0.0, source)
	if swarm.hp[i] > 0.0:
		return
	if fx != null:
		fx.add(FxEvents.Kind.DEATH, swarm.centre(i), swarm.radius[i], "")
	kills += 1
	kills_by[source] = int(kills_by.get(source, 0)) + 1
	var k: int = swarm.kind[i]
	spawner.killed[k] += 1
	if spawner.behaviours[k] != null:
		spawner.behaviours[k].on_death(self, i)
	var row: Dictionary = E.KINDS[k]
	var feet := Vector3(swarm.xs[i], swarm.ys[i], swarm.zs[i])
	if kill_at.is_empty():
		kill_at.resize(SpellData.KILL_FEED_CAP)
		kill_src.resize(SpellData.KILL_FEED_CAP)
	kill_at[(kills - 1) % SpellData.KILL_FEED_CAP] = feet  # the kill feed: `kills` already counts this one
	kill_src[(kills - 1) % SpellData.KILL_FEED_CAP] = source
	pickups.drop(Pickups.CRYSTAL, feet, float(row["xp"]))
	if rng.randf() < float(row["gold_chance"]) * (1.0 + stats.value(S.Stat.CURSE)):
		pickups.drop(Pickups.GOLD, feet + Vector3(0.3, 0.0, 0.0), float(row["gold"]))
	if row.get("miniboss", false):
		objects.append(Coffin.new(Vector3(feet.x, ground.height(feet.x, feet.z), feet.z), true))  # its free coffin (GDD §15.0 "Evolutions: Ready and Mastered")
	elif row.get("elite", false) and rng.randf() < RD.ELITE_RELIC_CHANCE:
		relics.grant_random(self)
	swarm.kill(i)


## Damages every enemy whose body centre is within r of point c (through damage_enemy(); `origin` is passed on to it,
## INF = no direction).
func damage_area(c: Vector3, r: float, amount: float, source: String, origin: Vector3 = Vector3.INF) -> void:
	swarm.grid.query(c.x, c.z, r, area_hits)
	var r2: float = r * r
	for i: int in area_hits.duplicate():
		if swarm.alive[i] == 1 and swarm.centre(i).distance_squared_to(c) <= r2:
			damage_enemy(i, amount, source, origin)


## The one path for damage to the necromancer (nothing while Grave Step's i-frames last, or in god mode).
## `from` / `from_gen`: the enemy slot (and its gen) the hit came from, for its contact and its bolts (-1 = none):
## a Banshee-weakened enemy hits for less (once, never stacking); the Profane Bishop's ward cuts every hit.
func damage_player(amount: float, from: int = -1, from_gen: int = -1) -> void:
	if motor.invulnerable() or god:
		return
	amount *= float(stage["damage_mult"])  # the stage's difficulty (StageData): the one damage path
	amount *= relics.taken_mult(self)  # Featherbone while airborne (1 without it)
	if from >= 0 and weak_list != null:
		amount *= Banshee.weak_mult(weak_list, from, from_gen, weak_share)
	if t < ward_until:
		amount *= 1.0 - ward_share
	hp -= amount
	damage_taken += amount


## Heals the necromancer, up to max_hp.
func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


## A weapon's heal (Soul Siphon, Grave Mender): at most what the shared ceiling still allows (heal_room), so all
## weapon healing together never passes WEAPON_HEAL_CAP HP/s. Returns the HP actually taken from the room.
func weapon_heal(amount: float) -> float:
	var a: float = clampf(amount, 0.0, heal_room)
	heal_room -= a
	heal(a)
	return a


## A pickup reached the necromancer: XP (× XP Gain, levelling up as it crosses
## thresholds) or gold; both × the curse's reward factor (CurseSkull.reward_mult()).
func collect(kind: int, value: float) -> void:
	var reward: float = CurseSkull.reward_mult(curses)
	if kind == Pickups.GOLD:
		var g: float = value * reward + gold_carry
		var whole: int = int(g + 1e-6)  # 1e-6: a sum such as 20 × 1.15 lands a hair under 23
		gold_carry = g - float(whole)
		gold += whole
		gold_picked += whole
		return
	var v: float = value * stats.value(S.Stat.XP_GAIN) * reward
	crystals += 1
	xp_total += v
	xp += v
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		level_ups.pending += 1
		if first_level_at < 0.0:
			first_level_at = t


## Grave Steps this run.
func grave_steps() -> int:
	return motor.steps_used


## Average horizontal speed so far, m/s.
func avg_speed() -> float:
	return speed_sum / float(maxi(1, ticks))


## Pushes the stats that live outside RunStats: max HP (a rise also heals by the rise)
## and the motor's run speed.
func _apply_stats() -> void:
	var new_max: float = stats.value(S.Stat.MAX_HP)
	if new_max > max_hp:
		hp += new_max - max_hp
	max_hp = new_max
	hp = minf(hp, max_hp)
	motor.run_speed_mult = stats.value(S.Stat.MOVE_SPEED)
	stats_seen = stats.version


func _objects(inp: PlayerInput, dt: float) -> void:
	var best: MapObject = null
	var best_d: float = INF
	for o: MapObject in objects:
		if not o.alive:
			continue
		o.step(self, dt)
		if inp.interact_pressed and o.alive and o.radius > 0.0:
			var d: float = o.distance_to_player(self)
			if d <= o.radius and d < best_d:
				best_d = d
				best = o
	if best != null:
		best.interact(self)


func _contact(dt: float) -> void:
	var p: Vector3 = motor.pos
	swarm.grid.query(p.x, p.z, C.CONTACT_RANGE + swarm.max_radius, area_hits)
	for i: int in area_hits:
		if swarm.alive[i] == 0 or p.y - swarm.ys[i] > C.CONTACT_HEIGHT or swarm.lift[i] > E.AIR_LOW_LIFT:
			continue
		var reach: float = C.CONTACT_RANGE + swarm.radius[i] - C.ENEMY_RADIUS
		var dx: float = swarm.xs[i] - p.x
		var dz: float = swarm.zs[i] - p.z
		if dx * dx + dz * dz <= reach * reach:
			damage_player(swarm.dps[i] * dt, i, swarm.gen[i])


func _stuck_check() -> void:
	var stuck: int = 0
	var p: Vector3 = motor.pos
	if player_travel < C.STUCK_MIN_MOVE:
		stuck += 1  # the necromancer itself (the bot never stands still)
	player_travel = 0.0
	for i in C.ALIVE_CAP:
		if swarm.alive[i] == 0:
			continue
		var x: float = swarm.xs[i]
		var z: float = swarm.zs[i]
		if is_nan(x) or is_nan(z) or is_inf(x) or is_inf(z):
			nan_ticks += 1
		var far: bool = Vector2(x - p.x, z - p.z).length() > C.STUCK_FAR
		if far and swarm.travel[i] < C.STUCK_MIN_MOVE:
			stuck += 1
		swarm.travel[i] = 0.0
	stuck_max = maxi(stuck_max, stuck)
