# Extending the M1 core

How to add content to the M1 foundation without touching shared code. Each recipe is **new files
plus a small additive registration** (a data row, one line). Conventions from `CLAUDE.md` apply to
every file: a header comment, every variable and constant commented with units, tunables only in
`scripts/data/*.gd` tagged `# GDD §N` or `# TUNING (not in GDD)`, static typing, data classes
aliased with `preload(...)`, determinism per seed.

## How a tick flows

`Sim.step()` (scripts/sim/sim.gd), only while `state == PLAYING`:

1. `stats` changed? → `_apply_stats()` pushes Max HP and run speed.
2. `motor.step()` (movement; never edit for content).
3. `spawner.step()` (timeline) → `reckoning` at 0:00 → `swarm.step()` (move, separate) →
   every kind's `EnemyBehavior.step()` → `hostile_shots.step()` (the enemies' bolts).
4. `arsenal.step()`: lays out the ghost ring, then `Weapon.step()` for every held weapon.
5. `shots.step()`, `pickups.step()`, map objects (`MapObject.step()`, Interact), contact damage.
6. Death → `DEAD`. An owed or queued card offer → `CARDS` (paused until `Sim.pick(i)`).

The single paths: **`Sim.damage_enemy(i, amount, source)`** for every hit and kill (drops and
per-weapon tallies happen there; `Sim.damage_area()` wraps it), **`Sim.damage_player(amount)`** for
damage to the necromancer, **`RunStats.add()`** for every stat modifier, **`Sim.collect()`** for XP
and gold, **`Spawner.spawn_ring()` / `spawn_at()`** to put an enemy down.

## Add a spell

1. `scripts/sim/weapons/<id>.gd`: `class_name <Name>Spell extends Spell`, override
   `cast(sim) -> bool` (return false if there was nothing to hit; it retries next tick). Read your
   numbers from `stats["key"]`; use `hit_damage(sim)` (× Damage stat) and `origin(sim)`. Fire
   projectiles with `sim.shots.fire(id, sim.shots.sprite_id(row["sprite"]), ...)` (homing, pierce
   and burst are built in), or hit directly with `sim.damage_enemy(i, dmg, id)` /
   `sim.damage_area(c, r, dmg, id)`. Scale radii by `sim.stats.value(S.Stat.AREA)` and lifetimes by
   `DURATION` if your shape has them.
2. One row in `WeaponData.ROWS` (`scripts/data/weapon_data.gd`): id, name, desc, `"kind": "spell"`,
   script, icon (`assets/icons/`, 32×32), sprite, tome, evolution, `base` numbers and 7 `levels`
   gain dictionaries (float gains scale with rarity, int gains do not). New number keys get a
   `LABELS` entry for card text. Levels 9-50 come from two more keys (GDD §15.0 "Levels to 50 and 99"):
   `beyond`, a short cycle of gain dictionaries (level L takes `beyond[(L - 9) % size]`; **its first entry
   must be a damage step**, given instead of any step whose stat is at its limit), and `beyond_limit`,
   key → the furthest a beyond step takes that stat (a ceiling for a rising stat, a floor for interval).
   Aim for Lv 50 at about ×3.5 the Lv 8 damage per second: mostly flat damage steps, one small interval
   step and one count / reach step per cycle, counts held small. Work the Lv 8 / 20 / 35 / 50 DPS out on
   paper and put it in the row's comment.
3. Anything the view must draw beyond shots: shots are drawn automatically by sprite. A weapon with
   bodies that stay around the necromancer (Orb Shield's orbs) overrides `bodies(sim, out)` with their
   offsets from his feet; the view draws the row's `sprite` there around his drawn position, with a glow and
   an orbit streak. A spell that does not fire projectiles still gets its hit bursts (from `damage_enemy()`)
   and cast flash; a lightning-like link is one `sim.fx.add(FxEvents.Kind.ARC, from, 0.0, id, to)` per link.
   A weapon that slows keeps a `SlowList` (`weapons/slow_list.gd`) and calls `slow()` / `step()`. Effect
   colours per id (base, evolved) are one row in `FxData.WEAPON_COLORS`.
   Anything else the spell must show (a swing, a beam, a telegraph circle, a cloud, an aura ring, a tether) is
   its view-only `marks(sim, out)` override (`Weapon.marks()` lists the shapes: arc, ring, disc, glow, beam,
   tether; `"anchor": true` keeps a shape on the necromancer's drawn position); WorldFx draws them in the
   weapon's colour. Fixed rules that no level changes (tick times, caps) go in a data file such as
   `spell_data.gd`; a pack search is `PackFinder.densest()`; a damage-over-time ticks every N s and calls
   `damage_enemy()` per enemy per tick (never every frame). A spell that shows its own counts on the autotest's
   `spells:` line has a `report() -> String` and its id in that line's list. Examples: the six M2 spells
   (`flaming_sword.gd` … `soul_siphon.gd`). A "take more damage" effect is never stored on the enemy: it is
   one multiplier read once per hit in `Sim.damage_enemy()` (Wither's `vulnerable_mult()`).
   The last six spells (Dec 7, `corpse_explosion.gd` … `heros_fist.gd`) add three shared pieces:
   - **The kill feed**: `Sim.kill_at` / `kill_src`, a ring of the latest `SpellData.KILL_FEED_CAP` kills (feet, source)
     written by `damage_enemy()`; entry `n % cap` is the n-th kill. A weapon that reacts to deaths keeps the `sim.kills`
     it last read and reads the entries since (Corpse Explosion's `_read_feed()`).
   - **The one knockback path**: `EnemySwarm.knock(i, velocity, time)` carries an enemy instead of letting it walk,
     clamped onto the floor (`Ground.clamp_floor()`); a boss or the miniboss resists (returns false). Use it for any
     shove or pull (Undertow, Maelstrom); never write a displacement into the swarm arrays yourself, except a fixed-path
     throw that sets the position each tick and adds the distance to `travel` (Hero's Fist).
   - **Props**: `Weapon.props(sim, out)` lists world-fixed feet positions where the view stands the row's sprite (mines,
     wheels, wall spikes); its drawn size is one `ViewData.PROP_SCALES` row by sprite path.
   A spell that holds enemies still (a wall, a vortex) caps the hold under the stuck check's 3 s window, gives a grace
   before the same enemy is held again (enemies always advance) and sets `travel[i] = INF` while it holds (standing on
   purpose, as the bosses' stands). A spell that cannot deal damage alone standing still gets a `FIGHT_NEEDS` row in
   `scripts/test/evolution_check.gd` ("kills" or "moving").

3. Its evolution: one row in `EvolutionData.ROWS` (`scripts/data/evolution_data.gd`) naming the
   weapon, the evolved name / desc / icon / sprite, and `gains` (added once) and `mult` (multiplied
   once). The recipe is the weapon row's `tome`: **Ready** at weapon Lv 8 + tome Lv 5, **Mastered** at Lv 15 +
   tome Lv 10 (`RunData.EVO_*`; a tome that stops sooner counts at its own top). `Arsenal` checks and applies
   it (`eligible_evolutions()`, `mastered_evolutions()`, `evolve()`, the one function that evolves); in play a
   coffin, bought or free (`Coffin.grant_reward()`), or an Evolution Altar's won challenge evolves a Ready
   weapon, and a Mastered one gets a gold Evolve card (`LevelUps`). Nothing else to register. An evolved weapon
   keeps levelling with its base row's `beyond` cycle. A new rule the evolution brings
   (pierce, a second hit, a wider bite) is a key your script reads with `stats.get(key, 0)`.

Test: `-- --autotest --weapons=<id>` (the bot is always offered it and takes only it); add
`--evolve-at=T` (and `--tomes=<its tome>`) to see the evolved form.

## Add a summon class

1. `scripts/sim/weapons/<id>.gd`: `class_name <Name> extends SummonClass`.
   - Role `"melee"` (strike from the ring) or `"ranged"` (shots from an inner post) work with no
     code: set `"role"` and, for ranged, `shot_sprite` plus `speed`, `life`, `hit_radius`, `turn`.
   - Another shape (stomp, dive, heal; the Skeleton Warrior's slash from its post, the Archer's
     recorded shot and the Bone Hounds' pounce, which overrides `step()`, are examples): override `attack(sim, k) -> bool` for ghost `k` (your ghosts
     are `range(first, first + count)` in `sim.host`), and `land(sim, k)` if the ghost flies out
     (set `sim.host.strike_t[k] = 0.0` and `target` / `target_gen`; the base flies it for
     `stats["travel"]` s and calls `land`). Use `reach(sim)` (× Strike Range) for targeting.
   - `"role": "support"` stands on the inner ring and does whatever `attack()` does.
2. One row in `WeaponData.ROWS` with `"kind": "summon"` and `base` keys `ghosts`, `damage`,
   `interval`, `range` (+ `travel` for melee). The ring and ARMY_CAP are handled by `GhostHost`.
   Optional keys the base reads: `pierce` (ranged shots), `speed_scale` (any weapon: damage share
   per m/s of speed).
3. Its evolution row, as for a spell.

The view draws every ghost with the row's `sprite` in the soul-teal ghost shader, flying toward
`target` while `strike_progress()` is ≥ 0; a recorded attack (`slash_tick` / `slash_yaw`) turns it
that way, and a pounce (`pounce_tick` / `pounce_at`) carries it along `BoneHounds.pounce_pos()`.

The five later classes (Dec 5) show the reusable pieces:
- **Leaving the post on a fixed path:** extend `BoneHounds`, override `attack()` (set `pounce_tick` /
  `pounce_at`) and `_bite()` (what happens at the far end): `corpse_abomination.gd` (leap and stomp),
  `grave_rogue.gd` (a flat lane dash), `crypt_gargoyle.gd` (a dive). The hump of the arc is one
  `FxData.POUNCE_HEIGHTS` row; a ring on the landing point while it travels is one `FxData.SORTIE_MARKS` row.
- **A ghost that moves while idle** (the gargoyle's orbit): override `SummonClass.ghost_pos()`; the view draws it
  there and a sortie starts from there.
- **Something that leaves a ghost that stays put** (the mage's orb): record `slash_tick` / `slash_yaw` and keep the
  point in `pounce_at` with `pounce_tick` left at -1; draw it in `WorldFx._classes()`.
- **Pack aim, boss caps, damage over time:** `GhostAim.densest()` (the densest pack in reach, claimed packs passed
  over while others are in reach), `GhostAim.slow_share()` (a boss or the miniboss is slowed, never locked),
  `BleedList` (pulsed damage over time through `Sim.damage_enemy()`), `SlowList` for slows and freezes.
- **Autotest:** a class with a `report() -> String` method gets its counts on the `classes:` line by itself.
- **Sounds:** the attack moment is `SoundData.GHOST_SOUNDS` (`slash_tick`) or `GHOST_LEAP_SOUNDS` (`pounce_tick`);
  the landing's BLAST is a `BLAST_SOUNDS` row.

The last five classes (Dec 7) add:
- **Effects without touching WorldFx:** override `Weapon.marks()` (rings, glows, beams, tethers in the class's
  colour, numbers in `FxData`): the Banshee's weakened glints, the Spawn's tentacles, the Succubus's charm marks, the
  Mender's beam and ward ring.
- **A ghost that is gone for a while** (the Powder Wraith after its burst): override `SummonClass.ghost_visible()`.
- **Holding an enemy fast:** check `sim.holds.can_hold()` and `mark()` it (`HoldGuard`), and cap the hold below
  `CombatData.STUCK_CHECK_INTERVAL` in the row.
- **Re-aiming at the landing:** `GhostAim.release_point()` in `_bite()` (or your burst), then write it back to
  `pounce_at` so the view's return arc starts there.
- **Healing the necromancer from a weapon:** `Sim.weapon_heal()` (the shared `CombatData.WEAPON_HEAL_CAP`), never
  `Sim.heal()` directly. A hit-cutting buff is one multiplier read in `Sim.damage_player()` (the Banshee's weakness
  by the hitting enemy's slot, the Bishop's ward).

## Add an army synergy

One row in `SynergyData.ROWS` (`scripts/data/synergy_data.gd`): the classes, the level each needs, and `bonus`
(`damage` and / or `interval` multipliers on every class in the row). `Synergies.mult()` is the one place a bonus
applies (from `Weapon.hit_damage()` / `attack_interval()`); the cards' synergy line, the HUD's list and the
autotest's `synergies:` line pick it up by themselves. A new kind of bonus is one more key read where it acts.

## Add a tome

One row in `TomeData.ROWS`: id, name, `stat` (a `StatData.Stat`), `flat` and / or `pct` per level,
`beyond` (the share of that step each level past Lv 5 gives, 0..1), optionally `max_level` (a tome that
must stop sooner than 99), icon. If the stat breaks the game when unbounded, give it a ceiling in
`StatData.CAP`. Card text is generated. Nothing else.

## Add a run stat or a modifier source

- A source (Soul Font boost, relic, merchant item): call
  `sim.stats.add(StatData.Stat.X, flat, pct, mult)` once per gain. Values compose as
  `(BASE + Σflat) × (1 + Σpct) × Πmult`. Max HP and run speed update on the next tick by themselves.
- A card choice (a Soul Font's "pick 1 of 3"): build cards
  `{"type": "stat", "id": ..., "stat": S.Stat.X, "flat": f, "pct": p, "rarity": 0, "mult": 1.0,
  "name": ..., "tag": ..., "desc": ..., "icon": ...}` and `sim.level_ups.queue(cards)`; the game
  pauses on the card screen after the current tick. New card types are a `match` branch in
  `LevelUps.pick()` (the only shared edit).
- A new stat: append to `StatData.Stat`, `BASE`, `CAP`, `NAMES`, bump `COUNT`, and read it where it acts.

## Add an enemy kind

1. Sprite in `assets/sprites/` (feet at the bottom edge).
2. One row in `EnemyData.KINDS` (append; the index is the kind id).
3. Its spawns: rows in `SpawnData.STREAMS` and / or `SpawnData.WAVES`.
4. Ranged shots, charges, slams or splitting: name `res://scripts/sim/enemies/covenant_kit.gd`
   in `"behaviour"` and give the row `shot` / `charge` / `slam` / `split` keys (documented at the
   top of `enemy_data.gd`); no code. Its telegraphs are drawn for you. An **elite** is its own row
   with `"elite": true`, a gold-outlined sprite and `gold_chance` 1.0; the **miniboss** a row with
   `"miniboss": true` (the HUD shows its bar) and a one-off wave.
5. Anything else: a script `extends EnemyBehavior` (or `CovenantKit`) named in `"behaviour"`. It
   gets `step(sim, dt)` once a tick, even with none of its kind alive (loop over `sim.swarm` slots
   with `swarm.kind[i] == kind`), `on_spawn(sim, i)` and `on_death(sim, i)`; for the view,
   `marks(sim, out)` (telegraphs: lane, disc, ring, line; zone for burning ground, k = life left 0..1;
   aura for a support kind's circle) and `bar(sim)` (a HUD health bar). A ground hazard that hits the
   necromancer's feet tests them like `HolyGroundKit.burns()` (feet below `jump_clear` = on the ground, so
   a hop clears it); a support kind moves other enemies only through the swarm arrays (see
   `enemies/banner_kit.gd`). Examples: `holy_ground_kit.gd`, `banner_kit.gd`.
   Change movement through the swarm arrays (`speed[i]`, positions); hurt the player with
   `sim.damage_player()`; fire bolts with `sim.hostile_shots.fire()` (not `Shots`, which is the
   necromancer's side); test a hit with `HostileShots.touches_body()`.
6. A stage boss: a script `extends BossKit` (`enemies/boss_kit.gd`) named in its row's `"behaviour"`,
   with `"boss": true`, `contact_dps` 0 and its base HP (the stage's `hp_mult` multiplies it at arrival; its
   numbers in `boss_data.gd`, before the stage's `damage_mult`, which `Sim.damage_player()` applies), and the
   stage row's `"boss"` naming its id. BossKit already does the rest: it arrives `arrive_distance` m away the
   first tick `sim.boss_requested` is true on that stage, holds the spawn timeline while it lives, hurts with
   its melee (`melee_dps`, `melee_reach`; set these in `_init()` after `super()`), logs `stage_log`, calls
   `sim.clear_depth()` on death (the portal), draws its bar and its marks. Override `on_arrive(sim, i)` (first
   cooldowns), `fight(sim, i, dt)` (its moves, each tick while it lives) and `counts()` (its part of the
   autotest's `boss:` line). A telegraphed attack is `add_strike({...})`: a `"lane"` (a strip; with `burn`
   and `spin` a turning beam), `"disc"`, `"judge"` (all but `safe` discs) or `"wall"` (all outside `r`;
   `grow` closes it) that shows for `warn` s and then hits once (`damage`) or burns (`dps`, for `burn` s);
   `clear` = how high feet pass over it (INF: a hop does not help). `on_strike(sim, s)` runs when one lands
   (spawn troops there, move the boss there). Its row's `charge` / `slam` keys still work (CovenantKit), and
   `add_ring()` starts a slam ring anywhere. `damage_taken_mult(sim, i)` makes a punish window. Every attack
   must be answerable by movement and readable at speed: a mark of at least ~1 s. The bot dodges strikes
   by itself (`BossBot`); add a self-check for any new hit test. Examples: `vael_kit.gd`, `seraphine_kit.gd`.

7. **Since Dec 7, 2026** (GDD §15.0 "World content: four enemy kinds"):
   - **Packs and stage weights:** a `SpawnData` stream or wave row may carry `"pack": n` (placed together by
     `Spawner.spawn_pack()`) and a stream `"stage_mult": [s1, s2, s3]` (one rate factor per stage).
   - **A burst** instead of a fan: a `shot` key `"gap"` (s between bolts, each aimed afresh) in CovenantKit.
   - **A flier:** name `enemies/flier_kit.gd` and give the row a `"fly"` key (and a `"charge"` for its swoop). Its
     height is `EnemySwarm.lift[i]` (one plain number; `ys = ground + lift`), so every 3D test reads it; contact and the
     sources in `EnemyData.GROUND_ONLY_SOURCES` skip it above `AIR_LOW_LIFT`. A new weapon that strikes along the
     ground (a slash from a post, a stomp, a ground cloud) should add its id to that list; every other source reaches
     fliers by default.
   - **A directional defence:** override `EnemyBehavior.hit_from_mult(sim, i, origin)` (`shield_kit.gd`). It is read
     only when the caller passes the hit's origin: `sim.damage_enemy(i, dmg, id, origin)` (optional; no origin =
     unblocked). Shots, the Flaming Sword, the Death Ray and the Skeleton Warrior pass one; a new weapon with a clear
     source point should too.
   - Marks `"shadow"` (x, z, r) and `"shield"` (x, z, dx, dz, r, arc) draw a flier's shadow and a shield's front.

Test: `-- --autotest --seconds=120` and read the `enemies:`, `elites:`, `hostile_shots:` and `world_kinds:` lines;
`-- --autotest --boss-at=T` for a boss (the `boss:` line).

## Add a map object (point of interest)

1. `scripts/sim/<name>.gd`: `extends MapObject`; set `pos`, `radius`, `sprite`. Override
   `step(sim, dt)` for walk-in objects (charge while `distance_to_player(sim) <= radius`),
   `interact(sim)` for press-E objects, `prompt(sim)` for the HUD hint. Set `alive = false` when
   used up.
2. Place instances in `MapGen.generate()` (`scripts/sim/map_gen.gd`): one loop line
   `sim.objects.append(MyObject.new(_spot(sim, spots, MD.POI_START_CLEARANCE)))` with a count in
   `map_data.gd` (scale it by `MapData.POI_DENSITY_SCALE` for the disc); `_spot()` keeps it on gentle
   ground off the features, inside the rim and apart from the others; it runs again for every stage. The
   view draws them as billboards by `sprite` (sprites in `assets/sprites/objects/`, feet at the
   bottom); the HUD shows `prompt()` in range. Examples: `soul_font.gd` (interact + stand),
   `coffin.gd` (gold), `grave_mound.gd` (walk-in, a timed stat), `boss_gate.gd` (one press).
   The autotest's `objects:` line counts each kind (add yours in `Autotest._map_lines()`).
   **Newer objects go in `PoiGen.generate()` (`scripts/sim/poi_gen.gd`) instead**, numbers in
   `scripts/data/poi_data.gd`: it places from its own seeded stream through `MapGen._spot()`'s rules, so
   older objects keep their positions and the sim's RNG is untouched (example: `curse_skull.gd`). A prop
   model for a sprite is one `ModelData.OBJECT_MODELS` row; an object that changes its look switches its
   `sprite` (a used Curse Skull's lit eyes). A burst on use is one
   `sim.fx.add(FxEvents.Kind.BLAST, at, r, "<id>")` plus a colour row in `FxData.WEAPON_COLORS` and a sound
   row in `SoundData.BLAST_SOUNDS`. Many small walk-through things (Coin Jars) are not MapObjects but
   plain parallel arrays stepped once a tick (`coin_jars.gd`: one `Sim.jars` field, one step line), drawn
   as one prop MultiMesh (`WorldModels.put_jar()`).
   **The Dec 7 objects** (`challenge_cairn.gd`, `soul_bell.gd`, `ferryman.gd`) show three more patterns: an object that
   spawns a marked pack and pays when it is gone (`ChallengeCairn.alive_count()`, checked against each slot's gen); an
   object that acts on a whole pool once (`SoulBell.pull()` wakes every crystal; the magnet path does the rest); an
   object that opens a shop as cards (`Ferryman.cards()` queued through `LevelUps.queue()`, card types `buy` / `leave`
   handed back to `Ferryman.pick()` by `LevelUps.pick()`). A new kind of object also wants a `CompassStrip.kind_of()` /
   `pending()` case to show on the compass and the full map, a `Sim.used()` key if a quest or the Codex counts it, and
   a `CodexData.PLACES` row; force it in the autotest like `--cairn-at=T` (`Autotest._force_poi()`).
3. Boss Gate: opening it sets `sim.boss_requested = true`; the boss's behaviour (`alaric_kit.gd`)
   spawns him and calls `sim.clear_depth()` when he dies (the portal opens at the gate). The Reckoning at
   a stage's 0:00 is `scripts/sim/reckoning.gd`, its numbers in `SpawnData.RECKONING_*`.

## Add a relic

- A stat relic: one row in `RelicData.ROWS` (`scripts/data/relic_data.gd`) with `stats` lines
  `[StatData.Stat, flat, pct, mult]` and its icon (`assets/icons/relic_*.png`, 32×32). Every copy
  applies them again through `RunStats.add()`.
- A triggered relic: a row with an `effect` name, its numbers as constants in `relic_data.gd`, and
  one block in `Relics.step()` (or a reader such as `Relics.coffin_cost_mult()`) that uses
  `count(id)` as its strength and acts only through the single paths (`Sim.heal()`,
  `Sim.damage_area()` / `damage_enemy()`, `RunStats.add()`). A relic that plays off movement reads the
  motor's own counters and flags (`hops_total`, `steps_used`, `sliding`, `speed()`) and never changes the
  motor (`leapers_skull`, `step_shroud`, `sled_ribs`, `lodestone` in `Relics.step()`).
- A relic whose strength depends on the run's state (curses, kills, HP, speed, evolutions) holds its share of a stat
  through `Relics._hold(sim, key, stat, want)` (only the change goes into RunStats) in `Relics._step_late()`; a relic
  that changes another system is a small reader on `Relics` that system asks once (`jar_extra()`, `font_rate()`,
  `mound_mult()`, `altar_time()`, `portal_heal_add()`, `on_coffin()`; `hit_mult()` / `chain()` from `Sim.damage_enemy()`,
  `taken_mult()` from `Sim.damage_player()`). Give each copy a linear effect or name its cap (GDD §15.0 "Relics to 40").
- Give one from anywhere (a boss drop): `sim.relics.grant_random(sim)` or
  `sim.relics.grant(sim, Relics.index_of("id"))`. A coffin's reward (an evolution if one is ready,
  else a relic) is `Coffin.grant_reward(sim, "<source>")`; the miniboss's kill uses it, an elite's
  kill rolls `RelicData.ELITE_RELIC_CHANCE` (both in `Sim.damage_enemy()`).

## Lock something behind an achievement

One row in `UnlockData.ROWS` (`scripts/data/unlock_data.gd`): an achievement id and name, `kind` ("weapon",
"tome", "relic"), `target` (its id), a condition `type` (a run counter from `Unlocks.counters()`: `boss_kills`,
`evolutions`, `level`, `kills`, `reckoning_s`; a new type is one entry there) and `value`, and the Arsenal's
`text`. The card draw and the relic roll skip it through `Unlocks.offerable()` until the save has earned it; the
Arsenal, the banner and the results panel pick it up by themselves. **Every new weapon is unlockable** (owner: the
eight in `UnlockData.ORIGINAL_WEAPONS` are the only originals): give it a row, and once unlocked it gets an on /
off switch in the Arsenal. Never lock a tome an original weapon needs to evolve. Only `SaveGame` touches
`user://`; the sim only ever sees the plain `Sim.blocked` set.

## Change the map

The layout is `MapGen.generate()` from the run seed and the stage number (`sim.map_rng`); `Ground.hills` /
`Ground.features` hold the result and `Ground.height()` stays the one answer. A stage is a `StageData` row (disc
and rim, feature counts, `shapes` overrides, hills kept, colours, clutter): a new stage is one row. A new feature
kind is a `Features.Kind` value with its height function, a `MapData.SHAPES` row and a footprint case in
`MapGen._make()`; keep every face meant to be ridden up under `MapData.RIDE_GRADE` (steeper is a wall).
MapGen runs before anything reads the ground; anything new it draws changes every seed's maps.

## Add a HUD element

A new `Control` script in `scripts/view/` with an `update(sim)` method; in `Hud._ready()` one
`add_child()` line and in `Hud.update()` one call. Sizes and colours go in
`scripts/data/ui_data.gd` (Jersey 10 at 19 / 28 / 38 / 57 px; gold / crimson / soul-teal / violet).
The view only reads the Sim.

## Do not edit (for content)

- `scripts/sim/necro_motor.gd`, `scripts/data/movement_data.gd` (owner-accepted movement), and
  `scripts/test/selfcheck.gd`.
- The single paths in `sim.gd` (`damage_enemy`, `damage_player`, `collect`) and `RunStats`: call
  them, do not fork them.
- `Arsenal`, `GhostHost`, `Shots`, `Spawner`, `WorldSprites`: they find content through the data
  rows. If one of them truly needs a hook, add it as a small, separate commit.

## Autotest

```
godot --headless --fixed-fps 60 -- --autotest --seed=N [--seconds=S] [--weapons=a,b] [--tomes=a,b] [--evolve-at=T] [--boss-at=T]
```

Runs the full 10:00 depth and up to 4:00 of the Reckoning (or S seconds) with the bot; `--boss-at`
opens the Boss Gate at T s. `--weapons` / `--tomes`: those are always on
an offer while a slot is free, no other new weapon / tome is offered, and the bot takes no other.
`--evolve-at=T` evolves every eligible weapon from T s (testing). Add a summary line
for every new system (between `summary begin` and `summary end`, deterministic).

## Add a quest, a character, an Ossuary upgrade (the meta layer)

- **A weapon's unlock** is still one row at the end of `UnlockData.ROWS`; it is a quest by itself (the Quests screen,
  the banner and the results panel read `Quests.all()` = the unlock rows + `QuestData.ROWS`).
- **A quest**: one row at the end of `QuestData.ROWS` (id, name, kind `ash` / `character` / `weapon` / `tome` / `relic`,
  target, ash, type, value, optional `"scope": "life"`, text). `type` is any key of `Quests.counters(sim)`; a new kind
  of goal is one more key there (read the Sim, never write it). Per-kind keys come for free: `kill_<enemy id>`,
  `lv_<weapon id>`, `won_<character id>`.
- **A character**: one row at the end of `CharacterData.ROWS` (starting weapon, fallback, innate id, `stats` as
  `[Stat, flat, pct]`, tint, sprite) and a quest of kind `character` naming it. A plain stat innate is a `stats` entry;
  anything else is one branch in `Innates.start()` / `step()` acting through `RunStats.add()` or the held weapon's stats.
- **An Ossuary upgrade**: one row at the end of `MetaData.UPGRADES` (a stat with flat / pct per level, or a charge).
  Never a movement stat.
- **The Codex** reads the data tables, so new weapons, evolutions, tomes, relics and enemy kinds appear by themselves;
  a new kind of point of interest is a row in `CodexData.PLACES` naming its counter.

## Add an act, a stage, a terrain feature kind (GDD §15.0 "Acts: Act II, the Black Tide")

- **An act** is a row in `scripts/data/act_data.gd` (`ACTS`): its three stage ids in run order, a spawn timeline script
  (copy `spawn_tide_data.gd`: `STREAMS`, `WAVES`, `RECKONING_STREAMS` in SpawnData's shape), the quest id that unlocks
  it (`""` = open), its own HP / damage / Soul Ash multipliers. The per-position difficulty is `ActData.POSITIONS`,
  never copied into stage rows; `Sim.stage_row()` composes the row a run plays. The act choice, the HUD, the results,
  the Codex's Stages and the debug menu's act rows build themselves from `ACTS`. A quest that only one act should meet
  reads `won_<act id>` or `kill_<boss id>`, never a generic counter.
- **A stage** is a row appended to `StageData.STAGES` (its place there means nothing; the act lists it) with its
  boss id, optional `miniboss` (what a timeline wave of kind `@miniboss` brings), `start` / `gate_at`, map features and
  shape overrides, colours, clutter, `lip_props` (billboards along a feature kind's lips, `FeatureProps`), plus an
  `AtmosphereData` row under the same id (optional `lightning`, `vortex`, `glitter`, `mote_rain`, `water_wall`) and,
  for its own song, a `SoundData.TRACKS` row and a `STAGE_MUSIC` entry.
- **An act's kinds** (the Black Tide's are in `spawn_tide_data.gd`, GDD §15.0 "Black Tide kinds"): add EnemyData rows with
  `"act": "<id>"` so the autotest leaves them out of other acts' tallies (and give their counts their own summary line
  printed only when one spawned, as `tide_kinds:`; never widen an Act I line's `is <Kit>` test to the new kinds, or Act I's
  summary changes). Reuse a kit by row keys where one fits (the Black Tide's flier, shield, aura and cursed ground are
  `FlierKit`, `ShieldKit`, `BannerKit`, `HolyGroundKit` rows); its own moves are `enemies/keg_kit.gd` (a fuse lit near
  the necromancer, then a blast that also hurts the crowd through `Sim.damage_area()`) and
  `enemies/tide_miniboss_kit.gd` (CovenantKit plus one `barrage`: a ring of discs or a lane, optionally raising a kind); a boss row keeps the id its stage row names and points its
  `behaviour` at its own `BossKit` (Act II's three still use the temporary `PlaceholderBossKit`).
- **An act's kinds** (the Black Tide's: swap the ids in `spawn_tide_data.gd`): add EnemyData rows with `"act": "<id>"`
  so the autotest leaves them out of other acts' tallies; a boss row keeps the id its stage row names and points its
  `behaviour` at its own `BossKit` (Act II's three: `crow_kit.gd`, `marrec_kit.gd`, `vandermere_kit.gd`). A boss's adds:
  `BossKit.spawn_adds()` (returns slots and gens, so a kit can test whether they still stand). An optional row key
  `codex` is a line of what the kind does on its Codex entry.
- **A feature kind**: a `Features.Kind` value and its height function in `features.gd`, a `MapData.SHAPES` row,
  its footprint in `MapGen._make()` (rideable faces at most `RIDE_GRADE`), the kind appended to `FEATURE_ORDER` and to
  `FLOW_KINDS` or `LANDMARKS` (at the end, so earlier stages draw the same), and a ride in the self-check (`_act_rides()`).
