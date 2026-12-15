# Necropathy 2

A 3D third-person horde survivor in Godot 4.3 (GDScript, GL Compatibility). The design is in
[`docs/GDD.md`](docs/GDD.md). **M0, the movement toy**, was accepted by the owner (Nov 30, 2026).
This repository now holds **M1** (GDD §14): one 10:00 depth with the run loop (clock, death,
results, restart), soul crystals and gold, levels and the level-up card screen with rarities, eight
weapons (Shadow Bolt, Bone Spear, Shadow Blast, Orb Shield, Soul Chains and the Skeleton Warrior, Archer
and Bone Hounds) with their evolutions, ten more summon classes (Skeleton Mage, Corpse Abomination, Grave Rogue,
Crypt Gargoyle, Frost Wraith, Banshee, Spawn of the Deep, Powder Wraith, Bound Succubus, Grave Mender; unlockable) with
their evolutions, six army synergies, twelve tomes through one run-stat path, a seeded Graveyard layout
on a ~500 m disc with a bowl rim (half-pipes, quarter-pipes, bowls, rollers, gaps, ramps, slide lines and a
landmark hill; walls are not ground), Soul Fonts, coffins, grave mounds, Curse Skulls, Coin Jars, Challenge Cairns, Soul
Bells, the Ferryman, the Boss Gate and 40 relics, a compass strip and a full map on Tab,
the Covenant's enemy kinds on a spawn timeline (fodder in dense Zealot packs, ranged with the Acolyte's bursts, the
flying Censer Angel, the Shieldbearer's front, heavy, the Radiant Inquisitor's holy ground, the
Banner Bearer's aura, elites, the Cathedral Guardian miniboss),
Sir Alaric, the Reckoning, the HUD and the bot, and a second act, **Act II, the Black Tide** (the Smugglers' Cove,
the Wrecked Fleet, the Maelstrom; unlocked by clearing Act I, chosen on the character screen; see "Acts" below). More content plugs in as described in
[`docs/m1/EXTENDING.md`](docs/m1/EXTENDING.md).

![The HUD in the Web build](docs/m1/hud.png)
![The level-up card screen](docs/m1/level_up.png)
![The whole disc from above: rim, features, flat arenas](docs/models/map_overview.png)
![Riding up a half-pipe's wall](docs/models/map_pipe_ride.png)
![Sir Alaric: a Hammerfall ring, a charge lane and his guard](docs/m1/alaric.png)
![A level-up offering two new weapons](docs/m1/level_up_new_weapon.png)
![The relic row and a coffin's reward line](docs/m1/relic_row.png)
![Sir Alaric with his bar and a Hammerfall ring, in the Web build](docs/m1/alaric_bar.png)
![Soul Chains leaping enemy to enemy](docs/models/content_soul_chains.png)
![A Radiant Inquisitor's telegraph and burning holy ground](docs/models/content_radiant_inquisitor.png)
![Skeleton Mages lobbing orbs, one burst ring](docs/models/class_skeleton_mage.png)
![A level-up card with its synergy line](docs/models/class_synergy_card.png)
![A Corpse Abomination's stomp ring](docs/models/class_corpse_abomination.png)
![Grave Rogues dashing their lanes; the Shadow Reaper's violet streak](docs/models/class_shadow_reaper.png)
![Crypt Gargoyles diving on a marked pack](docs/models/class_crypt_gargoyle.png)
![Frost Wraiths' chill rings and a frozen pack](docs/models/class_frost_wraith.png)
![Winter Revenants: shatter rings where frozen enemies died](docs/models/class_winter_revenant.png)
![A Banshee's wail ring and the weakened pack](docs/models/class2_banshee.png)
![Spawn of the Deep: tentacles holding a pack](docs/models/class2_spawn_of_the_deep.png)
![A Powder Wraith's mark and burst](docs/models/class2_powder_wraith.png)
![Charmed enemies (pink) turning on their own](docs/models/class2_bound_succubus.png)
![Grave Menders' pulse ring](docs/models/class2_grave_mender.png)
![The Keening Lady's wider violet wail](docs/models/class2_keening_lady.png)
![Leviathans' wider grabs](docs/models/class2_leviathan.png)
![A Lilim Matriarch's charmed enemies and the line to a victim](docs/models/class2_lilim_matriarch.png)
![The Profane Bishop's gold pulse](docs/models/class2_profane_bishop.png)

## Finding a route

Look for paired markers at the crest and follow the marks along the ground. Paving,
cart tracks and limestone distinguish the three stages of Act I. Act II uses rippled
sand, deck boards and rings of foam. The Maelstrom marks all three ways out of the basin.
Hold **Tab** for a shaded height map with 5 m contours and gold arrows pointing along
the same runs. At a gap the marks end at takeoff.

The view derives these cues from the seeded terrain in `scripts/view/trail_art.gd`.
Stage colours and widths live in `scripts/data/trail_data.gd`. After import, run
`godot --headless --script res://scripts/test/trail_check.gd` to check both acts on three seeds.

## Riding the reshaped terrain

Slide down a marked line from a running start. The road now sits on a broader slope,
so you can turn off toward nearby hills. The Graveyard has rounded mounds, the March
has earthworks and the Sanctum has terraces. The Cove has crescent dunes, the Fleet
has diagonal sandbars and the Maelstrom has rolling banks around the spiral basin.

The ground, Tab map and terrain mesh share the same elevations. Each seed keeps its
landmark layout. A different slope can change where objects settle and how a fight unfolds.
Movement values, enemy settings and the outer rim are unchanged.

Run `godot --headless --script res://scripts/test/relief_check.gd -- --extended` for
17 seeds across both acts. The check starts each downhill run at normal running speed
and holds slide without steering, jumping or dashing. It also checks the start and
gate areas and the heights of placed objects.

## Stage landmarks

| Stage | Landmark | Smaller scenery |
|---|---|---|
| Desecrated Graveyard | Mausoleum | Headstones and grave crosses in rows |
| Crimson March | Command pavilion | Supply carts and braziers |
| Sanctum of Judgment | Sun arch | Broken columns and votive candles |
| Smugglers’ Cove | Stilt house | Cargo and wooden skiffs |
| Wrecked Fleet | Stranded stern | Ship wheels and exposed timbers |
| Maelstrom | Leviathan skull | Swept ribs and coral |

Each group is scenery. Walk or slide through it freely. Large silhouettes fade when
they cross the camera’s view of the player. Each map draws the three mesh types
in three MultiMesh batches. The generator uses an independent seed and avoids
ride lines, arena floors, items and the entire vortex. Gameplay still uses the
same terrain and object positions as the terrain update.

Open `assets/models/landmarks/stages.glb` to inspect the 18 named meshes. Each row
in the gallery contains a large landmark and its two companion meshes. Rebuild with
`python art_source/landmarks/build.py` using NumPy and SciPy. No Python packages are
needed to play. Adjust the stage sets in `scripts/data/landmark_data.gd`. After
Godot import, run `godot --headless --script res://scripts/test/landmark_check.gd -- --extended`
to check scene placement, clearance, mesh bounds, batching and seed isolation.

### Small stage props

Both scattered clutter and the rows around terrain features follow the Models
setting. All 35 sprite types have 3D coverage. Four use the original grave and
tree models. Six entries use existing landmark meshes, including the two hull
sizes. The remaining 25 have their own meshes in `assets/models/landmarks/clutter.glb`.
Rebuild that gallery with `python art_source/landmarks/clutter.py`.

Tune size, tilt, clearance and draw distance in `scripts/data/clutter_data.gd`.
The two placement passes use the same positions for models and sprites. Grass,
bones and shells follow the ground. Larger pieces fade between camera and player.
Each batch uses the distance to its farthest placement from the batch centre
to keep the group visible until the last piece fades. The models have no
collision. Run `godot --headless --script res://scripts/test/clutter_check.gd` after import to
check all six stages, including the Models switch, across three seeds.

## Character and spell previews

Run [the atelier](assets/models/atelier/README.md) with F6 in Godot to compare summon pairs. The 27 summon meshes use broader color shapes and simpler outlines. The [four redesigns](docs/models/atelier/silhouettes.jpg) include a small-scale comparison. [Watch the motion reel](docs/models/atelier/motion.mp4) for all 34 rigged characters. Keys 1–3 switch between idle, movement and attack. Key 4 previews the four hero slides. The live game uses reduced copies of all 34 figures under `assets/models/cast/`. The Web build omits the source gallery and superseded rigs. Select **3D models** in Settings to see the new figures. The optional Crypt Warder appearance replaces Grave Mender until it evolves into Profane Bishop.

To try an evolution immediately, append `?stage=1&character=bone_oracle&evolved=bone_hounds,skeleton_warrior` to the game URL. This starts a debug run with Hellhounds and Death Knights. Use the plain URL for progression. Run `godot --headless --script res://scripts/test/cast_check.gd` after import to exercise all heroes, both forms of every summon, the alternate skin, enemy poses and a 40-slot view update.

[Watch the spell comparison](docs/models/atelier/spells.mp4). The reel samples the shader on staged quads with an overlap study at the end. In combat, WorldFx uses the existing instance buffer for all 17 spells and their evolutions. The low three bits of the shape field retain the original quad type. Higher bits select a motif from `FxData.SPELL_MOTIFS`. Zero preserves the original rendering for other sources, including enemy attacks. Use `godot --headless --script res://scripts/test/spell_fx_check.gd` to check all 34 variants in simulated fights.

With Combat effects enabled, the FX batch draws projectile cores and trails, orbiting orbs, wheels, wave fronts and thrown fist effects. Switching effects off restores their sprite versions independently of the Models setting. Mines, corpses and wall spikes keep their physical markers in both modes. Run `godot --headless --script res://scripts/test/projectile_check.gd` to verify the switch and full projectile pools.

## Running

Godot 4.3-stable is expected at `godot` on the path (cloud sessions:
`/home/user/tools/godot/Godot_v4.3-stable_linux.x86_64`).

```bash
godot --headless --import                          # parse / import check: must print no errors
godot                                              # play (opens scenes/main.tscn)
godot -- --bot                                     # watch the autotest bot play in the 3D view
godot --headless -- --selfcheck                    # movement asserts; exit code 1 on any failure
godot --headless --fixed-fps 60 -- --autotest --seed=1 [--seconds=600] [--weapons=a,b] [--tomes=a,b] [--evolve-at=T]
godot --headless --fixed-fps 60 -- --autotest --seed=1 [--seconds=840] [--weapons=a,b] [--tomes=a,b] [--evolve-at=T] [--boss-at=T] [--god] [--stages=3] [--stage=N] [--act=N] [--curses=N] [--character=ID]
```

The game opens on a small **title screen** (Play, Arsenal, Ossuary, Quests, Codex, Settings, the Soul Ash held, the seed
of the next run; GDD §15.0 "Save, title screen, Arsenal and unlocks" and "Meta: Soul Ash, quests, the Ossuary,
characters, the Codex"); Play opens the character choice, then the run. `-- --bot`, `?bot` on the Web and the autotest go
straight into a run.
A run is **Act I of the first game, three stages played one after another** (GDD §15.0 "Act I in one run"): the
Desecrated Graveyard, the Crimson March, the Sanctum of Judgment, each on its own generated map with its own 10:00
clock. The Boss Gate brings the stage's boss (Sir Alaric, Marshal Vael, Grand Inquisitor Seraphine; GDD §7, §15.0
"Marshal Vael and Seraphine"); killing it opens a
**portal** at the gate (a tall soul-teal column of light, a teal HUD marker). Walking into it collects every crystal
and coin left lying, heals 25% of max HP and takes the run to the next stage with the whole build kept; the clock
resets, the enemies are cleared. At a stage's 0:00 the Reckoning floods the map with escalating, near-unbeatable
enemies; going through the portal escapes it. Stage 3's portal ends the run in victory. Death ends it with a results
panel (the stage reached, time, level, kills, gold, any quests completed and unlocks, the Soul Ash earned line by line and
the quests advanced); Restart (or R) starts a new run on the next
seed, Title goes back to the title screen. `--boss-at=T` opens each stage's gate T s into it, `--stage=N` starts the
view's run on stage N and `--portal` opens its portal at once (testing). Stages get harder through one path
(`act_data.gd` `POSITIONS`, composed into the played row by `Sim.stage_row()`): enemy and boss HP ×1 / ×2.5 / ×6 (GDD §8), all damage to the necromancer ×1 / ×1.3 / ×1.6, spawn
rates ×1 / ×1.15 / ×1.3, and the spawn timeline read 0 / 2:00 / 3:30 further on (a harder mix, earlier elites and
miniboss); the Curse stacks on top through its own path.

### Acts (GDD §15.0 "Acts: Act II, the Black Tide")

A run plays one **act**: three stages, its own spawn timeline and bosses (`scripts/data/act_data.gd`). **Act I, the
Crimson Covenant** (the Graveyard, the Crimson March, the Sanctum) is always open; **Act II, the Black Tide** opens
once "Act I Ended" is earned (the Sanctum's portal) and is a step tougher at each position (HP ×1.15, damage ×1.1)
and pays Soul Ash ×1.25. The act is chosen with the buttons above the character cards and remembered in the save.
Act II's three maps reimagine the first game's ship decks as open places to ride:

- **The Smugglers' Cove**: dusk on a beach ringed by 55 m sea cliffs; dunes (low hills and wide rollers), the beached
  hull (a short deep half-pipe with its ribs along the lips), three tide channels (shallow trenches) and two long
  slide lines coming down from the cliffs' foot; sea fog, lanterns, barrels, nets, anchors, a rowboat.
- **The Wrecked Fleet**: a storm-dark shore of broken galleons; tilted decks as wide crisp-sided ramps and
  quarter-pipes (guns and plating along them), the split hull as one long deep trench lined with ribs, cannon
  craters as small deep bowls; rain, lightning in the sky and on the ground, gold glinting on the sand (view only).
- **The Maelstrom**: the sea floor laid bare round a whirlpool 270 m across and 17 m deep, its two spiral banks to
  ride round and down (straight down they are rollers) and three clear lanes up its sides; the Boss Gate stands at
  its heart and the run starts on the outer ring; a wall of standing water on the rim, a vortex sky.

Act II's timeline (`spawn_tide_data.gd`) fields the Black Tide's own kinds, one per role, each set beside the Act I kind
whose role it takes (GDD §15.0 "Black Tide kinds"): Deckhands (fodder), packs of Reef Sharks (fast fodder), Powder
Runners (`KegKit`: a keg lit 2.5 m from the necromancer blows 1 s later on him and its own crowd; keep moving),
Musketeers (one fast ball after a long aim), Gunnery Mates (a short-range grapeshot fan), Boarding Bruisers (the heavy,
and the Reckoning's crowd with Deckhands and Powder Runners), Swashbucklers (a short quick lunge), Ghost Longboats
(the flier: sails 4 m up, swoops down a lane), Hull Crabs (a slow-turning armoured front: circle them), Boatswains
(a haste aura), Voodoo Navigators (cursed ground) and two gold-outlined elites, the Iron-Shod Bruiser (a stamp ring to
jump) and the Powder Hauler (spills four Powder Runners). The minibosses (`TideMinibossKit`) each add one telegraphed
move to the Cathedral Guardian's charge or slam: Bosun Gorran's Keg Toss (five discs on and around the necromancer),
Old Hollow-Eye's Tentacle Lash (a 28 m lane from him through the necromancer) and the Ghost Bosun's Whistle (seven
marks round the necromancer, a drowned deckhand climbing out of each). Captain Crow, Admiral Marrec and Captain
Vandermere each have their own boss fight.

With Models enabled, all 19 Black Tide enemies appear as animated figures. The 13 crew and creature
types share a joint pose texture per kind. The three minibosses and three captains use independent
skeletons. Turn Models off to use the original sprites. Attack timing and facing come from the
existing warning and shield data. The simulation and progression are unchanged.

For an immediate Web playtest use `?act=2&stage=1`, `?act=2&stage=2` or `?act=2&stage=3`.
Use the plain URL for normal progression. To rebuild the meshes, install NumPy, SciPy and Pillow,
then run `python3 tools/models/build_tide.py` and `godot --headless --import`. Run
`godot --headless --script res://scripts/test/tide_check.gd` to check all clips, near and distant
crowds, boss attacks and deaths at the enemy cap. Its timing covers CPU view submission only.

## Sound

`Sfx` (`scripts/view/sfx.gd`, numbers and the whole event-to-sound table in `scripts/data/sound_data.gd`; GDD §15.0
"Sound") lives only in the view: the autotest and the self-check never make it, and nothing under `scripts/sim/`
changed (same-seed summaries identical).

- **Buses** Master / Music / SFX, the two extra ones appended with `AudioServer.set_bus_count()` (never `add_bus()`:
  on Godot 4.3's Web player it inserts the bus before Master and mutes everything, N1's lesson).
- **One-shots** through a pool of 24 players; each sound has its own cooldown (ms), voice cap and priority, a random
  take and a small random pitch (the view's own RNG, never the sim's); far sounds are quieter and culled past 60 m from
  the necromancer. Fed by the sim's `FxEvents` (read before `WorldFx` drains them): casts (Shadow Bolt and others
  `bolt_cast`, Bone Spear `spear_cast`), hits (per weapon: `bolt_hit`, `spear_hit`, `orb_hit`, else `enemy_hit`),
  deaths, blasts (Shadow Blast, a Bone Hound's bite, Orb Shield / Eclipse bursts, the Shroud of the Step, holy
  ground, banner pulses), Soul Chains links. Detected from the sim's plain data: a warrior's slash, an archer's
  arrow, hops (a pitch ladder up the hop chain, GDD §12), hard landings, Grave Step, crystals and gold collected,
  level-up, damage taken, Sir Alaric's arrival, a new charge lane or slam disc (telegraph), the Reckoning, death,
  the clear. Main adds the unlock banner and the card pick; every Button and Slider gets hover / click / back
  sounds by itself (`SceneTree.node_added`); the debug menu and Settings open / close with a panel sound.
- **Movement loops**, generated at startup from filtered noise (fixed seed, no file): **wind** whose volume
  (-34 → -6 dB) and pitch (×0.6 → ×1.8) follow horizontal speed from 6 to 30 m/s, +4 dB during a Grave Step; and a
  **slide scrape** while sliding on the ground, rising with speed.
- **Music**: the title plays N1's "Barrow Frost" quietly; a run plays N1's graveyard song "Where the Bells Rot"; it
  crossfades (1.5 s) to N1's "The Crimson March" while Sir Alaric lives or the Reckoning runs; each loops from the end
  of its intro and ducks 9 dB under the card screen, the debug menu and Settings.
- **Web**: nothing plays before the first click or key (the browser's audio gesture); `?bot` with no click stays
  silent without errors. `-- --sfx-log` prints, every 30 s and on exit, each sound's starts / drops and its most
  voices at once against its cap; `--quit-at=S` quits after S real seconds, stopping the audio first (a playback
  alive at quit is reported as a leak).

**Audio files** (copied unchanged from Necropathy 1, `Vampire-Survivors-Clone-Lol/assets/audio/`, same owner): the
sound effects in `assets/audio/sfx/` were built by N1's `tools/audio/build_sfx.py` from Kenney's packs (Impact Sounds,
Sci-Fi Sounds, Interface Sounds, RPG Audio, Digital Audio, Foley Sounds, Music Jingles; https://kenney.nl, CC0 1.0):
`abom_stomp` (+`_2`), `boss_arrive`, `boss_impact`, `boss_telegraph`, `bolt_cast` (+`_2`, `_3`), `bolt_hit` (+`_2`,
`_3`), `card_select`, `chest_open`, `corpse_burst` (+`_2`), `death_nova`, `enemy_death` (+`_2`..`_4`), `enemy_hit`
(+`_2`..`_4`), `frost_bolt` (+`_2`), `level_up`, `orb_block`, `orb_hit` (+`_2`, `_3`), `panel_close`, `panel_open`,
`player_death`, `player_hurt` (+`_2`), `priest_ward`, `reckoning`, `rogue_dash` (+`_2`), `shadow_blast`, `siphon_hit`
(+`_2`), `spear_cast` (+`_2`), `spear_hit` (+`_2`, `_3`), `ui_back`, `ui_confirm`, `ui_hover`, `ult_decree`,
`warrior_bash` (+`_2`), `xp_pickup` (+`_2`, `_3`). The songs in `assets/audio/music/` (`graveyard.ogg`,
`crimson_march.ogg`, `barrow_fields.ogg`, and Act II's `cutter.ogg` "Fog on the Cutter", `galleon.ogg` "Broadside",
`maelstrom.ogg` "Dead Men's Oath", one per Act II stage through `SoundData.STAGE_MUSIC`) were composed by N1's `tools/audio/compose.py` and rendered with the
GeneralUser GS soundfont (free licence, as in N1). Loop points from N1's `SongData.LOOPS`.

## Settings

**Settings** on the title screen, and in a run from the debug menu's *View* tab (there is no pause menu; the debug menu
pauses the run). Saved by `SaveGame` in its own versioned `[settings]` section (`scripts/data/settings_data.gd`:
defaults, ranges; a missing, corrupt or other-version section gives the defaults, a wrong type its default, a number out
of range is clamped), applied at launch and live while the screen is open, saved when it closes. The autotest never
reads them.

| Setting | Range (default) |
|---|---|
| Master volume / Music / Sound effects | 0-100% (100 / 70 / 80) |
| Mouse sensitivity | ×0.25-×3 of `MOUSE_SENSITIVITY` (×1) |
| Invert look up / down | mouse and stick (off) |
| Field of view | 60-85° resting (70); the speed widening and the Grave Step kick go on top |
| Fullscreen | desktop: restored at launch; Web: follows the browser's real state, never restored (needs a click) |
| Combat effects, 3D models | moved here from the debug menu (on) |
| Grave Mender uses Crypt Warder skin | cosmetic only, base form (off) |
| Atmosphere | Full adds moving light, mist, motes, contact shadows, scenery shade and pools of light. Low keeps the sky, fog and stage colours. Full is the default. |

![Settings](docs/models/menu_settings.png)

## Save, Arsenal and unlocks

One small class, `SaveGame` (`scripts/meta/save_game.gd`), owns the save: a ConfigFile at
`user://necropathy2_save.cfg` (the browser's storage on the Web) with a version number, holding the
achievements earned, the best value each condition counter reached in one run and which unlockable weapons are
switched off; a missing, corrupt or other-version file gives the defaults. Nothing else touches `user://`; the
autotest and the self-check never read or write it and play with everything unlocked and on.

- **Originals:** the eight weapons (Shadow Bolt, Skeleton Warrior, Bone Spear, Shadow Blast, Skeleton Archer, Bone
  Hounds, Orb Shield, Soul Chains) are always in the pool and cannot be switched off (owner). Every weapon added later
  gets a row in `scripts/data/unlock_data.gd` and an on / off switch in the Arsenal once unlocked.
- **Locked today** (`UnlockData.ROWS`; each condition is met in one normal run): Leaper's Skull (evolve any weapon),
  Sled of Ribs (kill 1,000 enemies), Gravedigger's Lodestone (reach level 30), Tome of the Pact (defeat Sir Alaric),
  Tome of Fate (survive 1:00 of the Reckoning). Neither tome is any weapon's evolution pair. The six M2 spells
  (GDD §15.0 "Six more spells"): Soul Siphon (kill 500 enemies), Plague Cloud (reach level 15), Wither (survive 0:30
  of the Reckoning), Death Ray (evolve two weapons), Meteor Call (pick up 150 gold, was 200: the new `gold` counter) and Flaming
  Sword (defeat two stage bosses), all in one run. The last six spells (GDD §15.0 "The last six spells"): Corpse
  Explosion (kill 3 elites in one run), Undertow (open 2 coffins in one run), Bone Mines (reach 25 m/s), Wheel of Eyes
  (chain 10 bunny-hops), Bone Wall (take 2 grave mounds in one run), Hero's Fist (defeat the Cathedral Guardian); these
  read `Quests.counters()` keys, which the game checks unlock rows with.
- **One path:** `Unlocks.offerable(sim.blocked, id)`, read by the card draw (`LevelUps`) and the relic roll
  (`Relics.roll()`). `Sim.blocked` is plain data built from the save once, before the run (`SaveGame.blocked()`),
  so a seed with the same set always plays the same run.
- **Earning:** Main checks the run's counters (`Unlocks.counters()`) after every tick and at the end: a newly met
  condition is earned and saved at once, shows a gold banner in the run (`UnlockBanner`) and is listed on the results
  panel; the best counters are recorded when the run ends. A run that used any debug cheat (the DEBUG tag) earns
  nothing and records nothing. The debug menu's Run tab has Unlock all and Reset save (asks first).
- **Arsenal** (from the title screen): Weapons, Tomes and Relics tabs with icons and names; originals say
  "Original", unlocked extra weapons have a switch (saved), locked items show a dark silhouette, a dimmed name and the
  condition with progress for counters (e.g. "640 / 1,000").

## Meta: Soul Ash, quests, the Ossuary, characters, the Codex (M3)

GDD §9, §15.0 "Meta: Soul Ash, quests, the Ossuary, characters, the Codex". Everything here is meta, view or save:
a run receives only plain data fixed at its start (`Loadout.build()`: the character, its starting weapon, every stat
modifier through `RunStats.add()`, the innate's id, the Reroll / Banish / Skip charges; plus `Sim.blocked`), so a seed
with the same loadout plays the same run. The autotest and the self-check never read the save and play the Gravecaller
with nothing bought and everything unlocked: today's summaries are unchanged apart from the new `meta:` line.

- **Soul Ash** (`MetaData`, `SoulAsh`): banked when a run ends, kept on death: 0.04 per kill, 60 per stage boss, 15
  per miniboss, 50 per stage cleared, 150 for the victory, then +5% of that per curse stack. A cheated (DEBUG) run earns
  none. A good run (Act I cleared, ~13,600 kills in the god-mode autotest) earns ~1,000; a death at 5:00 ~70-80.
- **Quests** (`QuestData`, `Quests`; 65 in all): the five old achievements are quests unchanged (their reward is their
  unlock), and every row a later weapon adds to `UnlockData.ROWS` becomes a quest by itself; then 60 named goals ordered
  from the first hour to the long term, each a counter (in one run, or summed over every run: `"scope": "life"`) and a
  reward (Soul Ash, a character, or an item into the pool). Counters (`Quests.counters()`) cover kills, level, top speed,
  hop chains, Grave Steps, coffins, fonts, mounds, jars, altars won, curses, relics, gold, weapon / tome levels, stages
  cleared (also with no spell held), elites, minibosses, each enemy kind, flawless boss kills, Evolve-card evolutions,
  victories (also per character and with curses) and runs. A completed quest shows the unlock banner in the run and is
  listed on the results panel, which also lists the open quests the run advanced. The **Quests** screen lists them all
  with progress bars, rewards and an All / Open / Done filter. The quests pay ~6,300 Soul Ash in all.
- **The Ossuary** (`MetaData.UPGRADES`, `Ossuary`): six flat upgrades of five levels (Max HP +8, Damage +4%, Attack
  Speed +3%, XP Gain +4%, Pickup Radius +0.4 m, Luck +0.04 per level; nothing touches movement) and three charges of
  three levels (Reroll, Banish, Skip: one per run per level); each next level costs ×1.5 (charges ×1.8). The whole shop
  costs 23,298 Soul Ash: about 17 good runs plus the quests. Refund all (asks first) returns every Soul Ash spent. On the
  level-up screen the charges show under the cards (R, B, S): Reroll redraws the offer with the run's RNG, Banish arms a
  mode where the next new-weapon or new-tome card clicked leaves this run's pool (and the offer redraws), Skip passes.
  They act only on level-up offers (`Sim.use_charge()` → `LevelUps.use_charge()`); the bot uses none.
- **Characters** (`CharacterData`, `Loadout`, `Innates`, the one path): the **Gravecaller** (Shadow Bolt, no innate: the
  baseline), the **Bone Oracle** (Bone Spear; +1% damage per m/s above 10, up to +30%, through RunStats; 10 less Max HP;
  quest: reach 35 m/s), the **Wither Witch** (Plague Cloud, Soul Chains while that weapon is not in the table; +25%
  Duration, so rot and slows last longer either way; quest: 3 curses in one run), the **Houndmaster** (Bone Hounds; one
  extra hound; +10% Strike Range; quest: Bone Hounds Lv 8). The choice is remembered. Each character has a separate animated model.
  Portraits and billboard fallback use the first game's sprites.
- **Codex** (`Codex`, `CodexData`): weapons, evolutions, tomes, relics, enemy kinds, bosses and points of interest,
  built from the data tables; recorded at a run's end (not a cheated one); unmet entries are dark silhouettes named
  "???", an evolution stays "Undiscovered" (no name, no recipe) until obtained; counts per entry (kills per kind).
- **Save version 2:** adds the lifetime totals, Soul Ash, the Ossuary's levels, the chosen character and the Codex; a
  version-1 file migrates with its achievements, bests, weapon switches and settings kept. The debug menu's Run tab
  adds +1000 Soul Ash and Complete all quests (no Soul Ash paid); like Unlock all, neither marks the save.

![The title screen](docs/models/meta_title.png)
![The character choice](docs/models/meta_characters.png)
![The Ossuary](docs/models/meta_ossuary.png)
![The quests](docs/models/meta_quests.png)
![The Codex](docs/models/meta_codex.png)
![Reroll / Banish / Skip under a level-up offer, a quest banner](docs/models/meta_cards.png)
![The results panel with Soul Ash and quests](docs/models/meta_results.png)
![Earlier Houndmaster prototype (three hounds at Lv 1)](docs/models/meta_houndmaster_run.png)
![The Wither Witch (Soul Chains while Plague Cloud is missing)](docs/models/meta_wither_witch_run.png)

Character portraits copied unchanged from the first game (`Vampire-Survivors-Clone-Lol/assets/sprites/`):
`player/bone_oracle.png`, `player/wither_witch.png`, `player/moon_huntress.png` (the Houndmaster) to
`assets/sprites/player/`; `icons/soul_ash.png` to `assets/icons/soul_ash.png`.

![The old title screen](docs/models/menu_title.png)
![The Arsenal's relics, three locked](docs/models/menu_arsenal_relics.png)
![An unlock banner in a run](docs/models/menu_unlock_banner.png)

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move (camera-relative) | WASD | Left stick |
| Camera | Mouse (click to capture, Esc frees it) | Right stick |
| Jump; hold to bunny-hop | Space | A |
| Slide (gains speed downhill) | Ctrl or C | B |
| Grave Step (dash, i-frames) | Shift | RB |
| Dash-slide: keep Grave Step's speed | Hold slide as the dash ends (or press it within 0.1 s) | Hold B |
| Interact (wake a Soul Font, open a coffin or the Boss Gate, wake a Challenge Cairn, ring a Soul Bell, visit the Ferryman) | E | X |
| Full map (held) | Tab | |
| Pick a level-up card (or a Ferryman item) | Click it, or its number key (the mouse is freed while the cards show) | |
| Menus (title, Arsenal, Settings, results) | Mouse, or Tab / arrows and Enter (left / right moves a slider); Esc leaves the Arsenal and Settings | D-pad and A; B leaves the Arsenal and Settings |
| Debug menu (testing; pauses the run, frees the mouse) | F1 or ` (backquote; F1 may open the browser's help on the Web) | |

**Debug menu** (every build, the live Web build too; GDD §15.0 "Debug menu"): a paused overlay in
tabs. *Weapons*: take a weapon (slot free) or +1 level, +10 levels, Evolve (raises it to Lv 8 and evolves it,
recipe or not), Evolve all eligible (the normal recipe). *Tomes*: take / +1, +10. *Relics*: take one copy.
*Run*: +1 / +10 levels (one card offer each when play resumes), heal to full, god mode (no damage
taken), +100 gold, skip the clock 1:00, start the Reckoning now, open the Boss Gate, open the portal,
next stage, restart on a
typed seed. *Enemies*: spawn 1 / 10 / 50 of any kind 7-11 m around you (Sir Alaric's row opens the
Boss Gate), kill all, stop / resume the spawn timeline. *View*: opens the Settings screen over the run
(volumes, look, field of view, and the combat effects and 3D models switches that used to be here). The top line reads FPS, frame time, enemies, shots, effects and the seed. Any
cheat puts an orange DEBUG tag beside the level on the HUD (nothing is saved, so there is no record
to protect). Actions run between ticks through the sim's own paths (`scripts/sim/debug_cheats.gd`);
a run that never opens the menu is unchanged.

Air strafing: in the air, hold A or D while turning the camera the same way; each hop can add up
to 1 m/s. In a browser, Ctrl+W closes the tab, so slide with **C** there.

**Dash-slide** (GDD §3): a Grave Step that ends into a slide keeps the dash's 40 m/s as the slide's
start; slide friction and the speed drag bring it to ~36 m/s after 1 s and ~33 after 2 s, and a
jump carries it into a hop chain. There is no speed cap (GDD §3, §15.0): a speed-squared drag in the
air and while sliding makes speed harder to gain the faster you go, so a clean strafed hop chain
settles near 28 m/s and Grave Step slides on every cooldown hold ~35-40. Without slide the dash ends at your earlier speed.

## Sense of speed (view only)

Driven by the necromancer's horizontal speed, numbers in `view_data.gd`, none of it touches the
simulation: the field of view widens (70° → 86°, +8° during a Grave Step), the camera falls back
1.2 m and trails a little, rolls up to ~3° when moving across the view and dips on hard landings;
wind streaks fly out from the motion's vanishing point above 11 m/s (additive 2D lines, no
screen-reading shader); the ground gets a fine 0.5 m hashed pattern near the camera; and ~8,000
billboard grass tufts, bones, gravestones and dead trees (N1 sprites) are scattered by a pure hash
of their 2 m cell, decoration only. Before (12 m/s) and after (28 m/s, just after a dash-slide):

![Before](docs/m0/speed_before.png)
![After](docs/m0/speed_after.png)

## How it works

The simulation runs on plain data at a fixed 60 Hz and never touches nodes or the engine's
physics; the 3D view only reads it and hands it one `PlayerInput` per tick (GDD §13).

```
project.godot, export_presets.cfg   project settings (GL Compatibility, 60 Hz ticks), Web preset
scenes/main.tscn                    one node running scripts/view/main.gd
scripts/data/                       every tunable number, no logic
  movement_data.gd                  GDD §3 movement variables
  run_data.gd                       depth clock, XP curve, slots, cards and rarity, pickups
  stat_data.gd                      the twelve run stats: ids, base values, names
  weapon_data.gd                    the weapon registry: one row per spell / summon class
  tome_data.gd                      the tomes: one row each (its step, and its share of it past Lv 5)
  evolution_data.gd                 the evolved form of each weapon: one row each (Lv 8 + paired tome Lv 5)
  enemy_data.gd                     the enemy kinds: one row each
  spawn_data.gd                     the depth's spawn timeline, HP / damage growth, the placeholder Reckoning
  enemy_data.gd                     the enemy kinds: one row each (their shot / charge / slam / split keys)
  spawn_data.gd                     the depth's spawn timeline, HP / damage growth, the Reckoning
  hostile_data.gd                   hostile shot pool, the necromancer's body for hostile hits, telegraph look
  boss_data.gd                      the three bosses' own numbers (Alaric's Call to Arms and Wrath; Vael's Arrow Storm, Phalanx,
                                    Holy Standard, Last Stand, Templar Charge; Seraphine's beams, Judgment, blink, phases, ring)
  crow_data.gd, marrec_data.gd, vandermere_data.gd   Act II's three captains' own numbers
  host_data.gd                      GDD §4 ghost host: cap, ring shape
  combat_data.gd                    enemy pool and contact, spawn ring, shot pool, stuck check
  world_data.gd                     the hill waves, the bounding square, flat arenas, the terrain mesh's resolution
  stage_data.gd                     one row per stage: the disc and rim, feature counts, ground colours
  act_data.gd                       the acts: three stages each, timeline, unlock quest, per-position and per-act multipliers
  spawn_tide_data.gd                Act II's spawn timeline (the Black Tide's kinds, one row per role)
  atmosphere_data.gd                one row per stage id: fog, sky, light, ground tones, hollow mist, motes (view only)
  relief_data.gd                    stage landforms, slope widths and interpolation settings
  map_data.gd                       map generation (feature shapes, flow chains, placement) and the points of interest's numbers
  relic_data.gd                     the 40 relics: one row each, rarity odds, triggered-relic numbers
  view_data.gd, ui_data.gd          camera, sprite scale, colours; HUD fonts, sizes, colours
  model_data.gd                     which figures are 3D models, bake frames, walk rate, turn rate, ghost look
  debug_data.gd                     the debug menu's keys, spawn counts, cheat amounts, panel size
  spell_data.gd                     the M2 spells' fixed rules: tick times, caps, heights, the pack search, the heal bucket
  fx_data.gd                        the combat effects: slash arc, warrior swing, bursts, trails, rings, puffs, colours per weapon, caps (view only)
scripts/sim/                        the simulation (headless)
  sim.gd                            one run: state, clock, damage_enemy() / damage_player() single paths, XP, tallies
  run_stats.gd                      the one stat path: add() in, value() out
  arsenal.gd                        weapons and tomes held; the one weapon dispatch; eligible_evolutions() / evolve()
  weapons/weapon.gd, spell.gd, summon_class.gd   weapon bases (levels, rarity gains; cast; ghost strikes / shots)
  weapons/shadow_bolt.gd, bone_spear.gd, shadow_blast.gd   the spells (homing bolt, piercing line, blast)
  weapons/orb_shield.gd, soul_chains.gd   the orbit (orbs that hit on contact, catch bolts) and the lightning chain
  weapons/slow_list.gd              the slows one weapon puts on enemies (Shadow Blast, Soul Chains, Necrotic Blight)
  weapons/flaming_sword.gd, death_ray.gd, meteor_call.gd   the M2 spells: his flaming slash, the sweeping beam, the sky strike
  weapons/plague_cloud.gd, wither.gd, soul_siphon.gd       the lingering cloud, the aura (its shred read in damage_enemy()), the drain tether
  weapons/pack_finder.gd            "where is the densest pack?" for Meteor Call and Plague Cloud
  weapons/corpse_explosion.gd, undertow.gd, bone_mines.gd   the last spells: the kill burst (reads Sim's kill feed), the pushing
                                    wave (EnemySwarm.knock(), the one knockback path), the trail of mines laid per metre travelled
  weapons/wheel_of_eyes.gd, bone_wall.gd, heros_fist.gd     the bouncer (rebounds off wall-steep ground and the rim), the wall of
                                    spikes (holds through a SlowList, then a grace), the launch (the thrown body on a fixed path)
  weapons/skeleton_warrior.gd, skeleton_archer.gd, bone_hounds.gd   the summon classes (slash from the post, aimed arrows, pounce)
  weapons/skeleton_mage.gd, corpse_abomination.gd, grave_rogue.gd, crypt_gargoyle.gd, frost_wraith.gd   the later classes (lobbed orb,
                                    leap and stomp, lane dash, orbit and dive, chill and freeze)
  weapons/banshee.gd, spawn_of_the_deep.gd, powder_wraith.gd, bound_succubus.gd, grave_mender.gd   the last five classes
                                    (wail that weakens, grab and squeeze, bomber, charm, heal pulse and ward)
  weapons/hold_guard.gd             the one "may this enemy be held again yet?" rule (freeze and grab), Sim.holds
  weapons/ghost_aim.gd, bleed_list.gd   the densest pack in reach and the boss cap on slows; the Grave Rogue's bleeds
  synergies.gd                      the army synergies: which are active, mult() (the one place a bonus applies), card hints
  debug_cheats.gd                   the debug menu's actions, each through the sim's own single paths; god / stop-spawning flags
  fx_events.gd                      append-only fight events (hit, death, blast, cast) for the view's effects; filled only when a view attaches it
  ghost_host.gd                     the Bone Ring for every class: posts, per-ghost state, ARMY_CAP
  shots.gd                          every projectile on the necromancer's side (homing, pierce, burst)
  enemy_swarm.gd                    enemies as arrays: kinds, seek, separation, recycling
  spawner.gd, enemy_behavior.gd     the spawn timeline and scaling; the hook for per-kind behaviour
  reckoning.gd                      what happens at 0:00: the escalating flood
  hostile_shots.gd                  every projectile on the enemies' side; the one body test for hostile hits
  enemies/covenant_kit.gd           the kinds' kit: aimed volleys, telegraphed charges, slam shockwaves, splitting
  enemies/boss_kit.gd               what every stage boss shares: arrival on boss_requested, the held timeline, melee,
                                    telegraphed strikes (lane / disc / judge / wall; static hit tests), clear_depth(), bar()
  enemies/alaric_kit.gd             Sir Alaric: Call to Arms, Wrath (charge and slam from CovenantKit)
  enemies/vael_kit.gd               Marshal Vael: Arrow Storm, Phalanx, Holy Standard, Last Stand, Templar Charge
  enemies/seraphine_kit.gd          Grand Inquisitor Seraphine: Lance of Dawn, Judgment, Blink and nova, 3 phases, the Last Light
  enemies/holy_ground_kit.gd        the Radiant Inquisitor: a telegraphed throw, burning ground that hurts grounded feet
  enemies/banner_kit.gd             the Banner Bearer: every other enemy in its aura closes faster
  boss_bot.gd                       how the bot fights the stage's boss (circle it, step out of charge lanes and strike marks)
  pickups.gd                        soul crystals and gold: lie, fly in, collect
  level_ups.gd                      card offers: draw, rarity, apply, queue
  map_object.gd                     the base of points of interest
  portal.gd                         the portal the stage's boss leaves: walk in for the next stage (or victory)
  relief.gd                         builds the physical slopes between seeded features before placing objects
  map_gen.gd                        the seeded layout: hill phases, arenas, landmarks, flow chains, point-of-interest placement
  features.gd                       the height of one terrain feature (ramp, line, half-pipe, rollers, quarter, bowl, gap, hill,
                                    trench, whirlpool)
  enemies/placeholder_boss_kit.gd   TEMPORARY: Act II's three bosses on Sir Alaric's kit until their own kits land
  enemies/keg_kit.gd                the Powder Runner: a fuse lit near the necromancer, a blast on him and the crowd
  enemies/tide_miniboss_kit.gd      the Black Tide minibosses: CovenantKit plus one barrage (ring of discs or a lane)
  enemies/crow_kit.gd               Captain Crow: Cutlass Lunge, pistol, the Leap and its shockwave, Powder Barrels, the Fire Ship
  enemies/marrec_kit.gd             Admiral Marrec: Broadside (doubled in phase 2), Mortar Barrage, Chain Shot, Rapier Lunge, Gold Fever
  enemies/vandermere_kit.gd         Captain Vandermere: the Crew and Dead Men's Oath, Lantern Volley, the Heave, Anchor Drop, the Maelstrom
  soul_font.gd, coffin.gd, grave_mound.gd, boss_gate.gd   the points of interest
  poi_gen.gd                        places the later points of interest from its own seeded stream (MapGen's _spot() rules)
  evo_altar.gd                      Evolution Altar: E with a Ready weapon starts the challenge; a win evolves one
  curse_skull.gd                    Curse Skull: E adds a curse stack (Sim.curses); the curse's factors
  challenge_cairn.gd                Challenge Cairn: E wakes an elite pack; killing all of it gives a relic
  soul_bell.gd                      Soul Bell: E sets every lying crystal flying home (the magnet path)
  ferryman.gd                       the Ferryman: a shop of 3 relics, a heal and Leave as a card offer, once a stage
  enemies/flier_kit.gd              the Censer Angel: hovers (EnemySwarm.lift), swoops down its lane, climbs; a ground shadow
  enemies/shield_kit.gd             the Shieldbearer: a turning shield; hits from its front (by origin) take `block`
  coin_jars.gd                      Coin Jars as plain arrays: broken by passing through, spill gold pickups
  relics.gd                         relics held: grant / roll, triggered effects
  ground.gd                         height(x, z) / normal(x, z): the world as a pure function (disc, rim, hills, indexed features)
  necro_motor.gd                    the necromancer's momentum simulation
  spatial_hash.gd                   wrapping grid on the ground plane, rebuilt every tick
  player_input.gd                   one tick of intent (from the view or the bot)
  bot.gd                            farms crystals, hops to and slides the ramps, visits points of interest, picks cards
scripts/data/unlock_data.gd         the original weapons, the locks (achievement, target, condition, text), save path and version
scripts/sim/unlocks.gd              the one "is this offered?" answer, the run's blocked set, the run counters the conditions read
scripts/meta/save_game.gd           the save file's one owner: achievements, best counters, weapon switches
scripts/view/title_screen.gd        Play, Arsenal, Ossuary, Quests, Codex, Settings, Soul Ash, seed
scripts/data/quest_data.gd          the quests after the unlock rows (name, counter, value, scope, reward)
scripts/data/meta_data.gd           Soul Ash numbers, the Ossuary's upgrades and charges
scripts/data/character_data.gd      the four characters (weapon, fallback, innate, stats, tint, sprite)
scripts/data/codex_data.gd          the Codex's points of interest
scripts/meta/quests.gd              the quest list (unlock rows + quests), counters, progress, newly met, rewards
scripts/meta/soul_ash.gd            a run's Soul Ash line by line
scripts/meta/ossuary.gd             prices, buy, refund all
scripts/meta/loadout.gd             character + Ossuary levels -> the plain data a run starts with
scripts/meta/codex.gd               records a run into the Codex; the sections from the data tables
scripts/sim/innates.gd              the characters' innate hook (Houndmaster's hound, Bone Oracle's speed damage)
scripts/view/meta_screen.gd         the meta screens' shared frame
scripts/view/character_select.gd    the character choice after Play
scripts/view/ossuary_menu.gd        the Ossuary
scripts/view/quests_menu.gd         the Quests screen
scripts/view/codex_menu.gd          the Codex screen
scripts/view/settings_menu.gd       the Settings screen (rows from SettingsData)
scripts/view/sfx.gd                 the sound: buses, pooled one-shots with caps, events and detected moments, wind / slide loops, music
scripts/data/sound_data.gd          the sample table, event-to-sound maps, music tracks, loop numbers
scripts/data/settings_data.gd       settings defaults, ranges, labels, version
scripts/view/arsenal_menu.gd        the Arsenal: Weapons / Tomes / Relics, originals, switches, locked rows with progress
scripts/view/unlock_banner.gd       the in-run "Unlocked: ..." line
scripts/test/autotest.gd            full-depth headless run, summary lines, exit code
scripts/test/relief_check.gd        checks crouch slides on the generated stages
scripts/test/selfcheck.gd           asserts the GDD §3 movement claims
scripts/test/evolution_check.gd     asserts the evolution rule (run by the autotest before its run)
scripts/view/main.gd                entry point, terrain, orbit camera and its speed effects, run state UI
scripts/view/world_sprites.gd       every billboard: one MultiMesh per sprite, made on first use; hands model figures to WorldModels
scripts/view/crowd_lod.gd           the crowds' far level of detail: vertex clustering at bake time (pure functions)
scripts/view/world_models.gd        hero and boss AnimationTrees, baked enemy crowds, props and summon slots
scripts/view/summon_rig.gd         one skinned figure per active post, sampled at melee contact, casting and flight phases
assets/models/cast/                reduced runtime GLBs, built with tools/models/reduce_atelier.py
scripts/view/debug_menu.gd         the debug overlay (F1 / backquote): tabs of actions built from the data tables, readouts
scripts/view/world_fx.gd           the combat effects (slash arcs, impact bursts, shot trails, Shadow Blast rings, death puffs,
                                    cast flashes): one additive MultiMesh, shapes drawn procedurally (shaders/fx.gdshader)
scripts/view/hud.gd                 XP, HP, clock, gold, weapon and tome slots, speedometer, interact prompt
scripts/view/hurt_vignette.gd       the red screen edge that pulses when the necromancer is hurt
scripts/view/map_hud.gd             Boss Gate (or portal) marker, altar marker and challenge countdown, relic row, new-relic line
scripts/view/portal_beacon.gd       the open portal's column of light and ring (not fogged)
scripts/view/atmosphere.gd          the stage's depth fog, sky, moon / sun and ambient, the motes around the camera, the
                                    mist sheets in the hollows, the arrival fade and title card; the Atmosphere setting
scripts/view/altar_beacons.gd       the altars' gold columns, the challenge's ring and its marked enemies
scripts/view/shot_tool.gd           --shot screenshots for documentation
scripts/view/boss_bar.gd            the boss's (or miniboss's) health bar
scripts/view/hazard_marks.gd        the enemies' telegraphs: charge lanes, slam discs, shockwave rings, aim lines
scripts/view/card_screen.gd         the level-up cards
scripts/view/results_panel.gd       the end-of-run panel
scripts/view/clutter.gd             hashed ground clutter (one MultiMesh per sprite), decoration only; its gravestones, standing
                                    stones and dead trees also as 3D props (one MultiMesh per model and 50 m square)
scripts/view/feature_props.gd       billboards along a feature kind's lips (StageData "lip_props": hull ribs, crater lips); Atmosphere also
                                    builds the Maelstrom's wall of standing water (shaders/water_wall.gdshader)
scripts/view/speed_streaks.gd       additive wind lines at the screen edges
scripts/view/input_setup.gd         the input map, added at startup
shaders/                            upright billboard, additive soul-teal ghost, ghost model (teal rim), crowd model / corpse
                                    (lit, per-instance tint, flash, rim, dithered fade), terrain (slope / rim / noise tones,
                                    hollow mist), sky, motes and mist shaders; none reads the screen or the depth buffer
assets/models/                      the rigged models (`*_rigged.glb`: `walk`, `idle`, `attack` each) and the earlier model tests
assets/sprites/, assets/icons/      N1 sprites (necromancer, the summons, the Covenant kinds, Sir Alaric, bolts, crystal; objects/:
                                    font, coffin, grave mound, crypt door as the gate) and icons (relic_*: the first 19 relics); the Dec 3
                                    content batch copied from N1 (`Vampire-Survivors-Clone-Lol/assets/sprites/`), unchanged:
                                    orb.png, eclipse_orb.png (projectiles/), radiant_inquisitor.png, banner_bearer.png (enemies/),
                                    icons orb_shield, eclipse_ward, soul_chains, chains_of_the_damned (icons/, same names) and the
                                    relic icons relic_leapers_skull (N1 pack_leap), relic_step_shroud (grave_step), relic_sled_ribs
                                    (sharpened_bones), relic_lodestone (powerup_magnet); the Dec 4 bosses, unchanged from N1's
                                    `assets/sprites/bosses/`: vael.png (120 px, 4.3 m) and seraphine.png (130 px, 4.7 m); the
                                    Dec 5 M2 spells, unchanged from N1: icons flaming_sword, sword_at_the_gate, death_ray,
                                    event_horizon, meteor_call, extinction_event, plague_cloud, pestilence, wither,
                                    necrotic_blight, soul_siphon, soul_rapture (`sprites/icons/`, same names) and the falling
                                    meteor corpse_boulder_burning.png (`sprites/projectiles/`); the Dec 7 last six spells,
                                    unchanged from N1: icons corpse_explosion, grave_eruption, undertow, maelstrom, bone_mines,
                                    killing_ground, wheel_of_eyes, ophanim, bone_wall, charnel_bastion, heros_fist, doomsday
                                    (`sprites/icons/`, same names) and the props in `assets/sprites/spells/`: corpse_charge.png
                                    (N1 `sprites/decals/corpse.png`), undertow_crest.png (`sprites/overlays/`), bone_mine.png (`sprites/spells/`), ophan.png (`sprites/host/`, N1's
                                    Ophan enemy as the wheel), bone_wall_segment.png and bone_wall_bastion.png
                                    (`sprites/structures/`), guardian_fist.png (`sprites/holy/`)
                                    `assets/sprites/bosses/`: vael.png (120 px, 4.3 m) and seraphine.png (130 px, 4.7 m); the Dec 5
                                    summon classes, unchanged from N1's `assets/sprites/summons/` (ghost billboards) and
                                    `assets/sprites/icons/` (same names): mage, lich, abomination, bone_colossus, rogue,
                                    shadow_reaper, gargoyle, cathedral_horror, frost_wraith, winter_revenant; the Dec 7 world
                                    content, unchanged from N1 (`Vampire-Survivors-Clone-Lol/assets/sprites/`): zealot.png
                                    (enemies/battle_sister), acolyte.png (enemies/chaplain), censer_angel.png (host/choir_angel),
                                    shieldbearer.png (enemies/shieldbearer); objects/challenge_cairn.png (structures/hex_stone),
                                    challenge_cairn_spent.png (structures/hex_stone_broken), soul_bell.png (structures/bell_buoy),
                                    ferryman.png (player/ferrywoman); icons/heal.png (icons/heal) and the 21 relic icons
                                    relic_gravel_heel (grounded_bones), relic_potters_glove (ach_no_jars_left), relic_cursed_tooth
                                    (dark_tithe), relic_coffin_nail (ach_coffin_nails), relic_drummers_femur (offering_war_horn),
                                    relic_portal_shard (seventh_seal), relic_bloodied_spur (shade_stride), relic_slide_salve
                                    (necrotic_vigor), relic_reapers_tally (grim_ledger), relic_font_water (soul_conduit),
                                    relic_barrow_dirt (barrow_grasp), relic_last_rites (last_rites), relic_racing_heart
                                    (blood_scent), relic_alchemists_dregs (echo_weaving), relic_twin_bones (syn_unholy_host),
                                    relic_altar_ember (furnace_heart), relic_martyrs_ember (undying_will), relic_trophy_hook
                                    (trophy_rack), relic_featherbone (fallen_grace), relic_miser_skull (hoarders_bones),
                                    relic_ouroboros (turning_bones)
                                    shadow_reaper, gargoyle, cathedral_horror, frost_wraith, winter_revenant; the Dec 7
                                    classes, unchanged from the same two folders (same names): banshee, keening_lady,
                                    spawn_of_the_deep, leviathan, powder_wraith, magazine_lord, bound_succubus,
                                    lilim_matriarch, mender; and the Profane Bishop, `summons/bishop.png` copied as
                                    `sprites/profane_bishop.png` (its icon `icons/profane_bishop.png`, same name)
                                    Act II (Dec 7), unchanged from N1 (`Vampire-Survivors-Clone-Lol/assets/sprites/`):
                                    `sprites/tide/` crow, marrec, vandermere, bosun_gorran, old_hollow_eye, ghost_bosun,
                                    deckhand, reef_shark, powder_runner, musketeer, gunnery_mate, boarding_bruiser,
                                    swashbuckler, ghost_longboat, hull_crab, boatswain, voodoo_navigator (corsair/);
                                    `tide/elite_bruiser.png` and `tide/elite_runner.png` are boarding_bruiser and
                                    powder_runner with a 2 px gold outline added (as Act I's elites); `sprites/clutter/tide_<name>.png` from obstacles/ (deck_barrels_s,
                                    crates_s, net_pile_s, anchor_monument_s, deck_cannon_l,
                                    wreck_plate_s, crate_stack_s, wreck_ribs_s, wreck_ribs_l,
                                    coral_pillar_s, crater_rim_s, sea_rock_l, stone_lantern_lit,
                                    barnacle_pillar_s, drowned_idol_s, skull_pillar_s), structures/
                                    smuggler_cache, decals/harbour_mudflats_kelp, harbour_mudflats_shells
assets/fonts/                       Jersey 10 (OFL, licence beside it)
assets/audio/sfx/, assets/audio/music/  N1's sound effects (Kenney CC0) and six of its songs (see Sound)
```

### The run (M1)

- **Clock:** 10:00 (`DEPTH_TIME`). At 0:00 the Reckoning starts (`reckoning.gd`): Inquisitors of
  the End (fans of bolts, faster every second) and footmen, more and tougher every second, until
  the necromancer dies. The stage boss's death calls `Sim.clear_depth()`, which opens the stage's portal.
- **XP:** each kill drops a soul crystal (and sometimes gold); inside the Pickup Radius (3 m) they
  fly to the necromancer. Level `L` → `L+1` needs `4 + 3(L-1) + 0.05(L-1)²` XP (`XP_STEP_SQUARED`, was 0.15;
  GDD §15.0 "Evolutions within reach").
- **Cards:** 3 per level-up, from a new weapon (slot free), a new tome (slot free) and +1 level of
  anything held; a new tome and every +1 roll a rarity (70 / 22 / 7 / 1 %, Luck raises the rare
  ones) that multiplies the gain ×1 / 1.5 / 2 / 3. The sim pauses; level-ups queue. Once a weapon is
  Lv 5+, its own +1 card and its paired tome's card (new or +1) are drawn as 4 cards each
  (`PAIR_TOME_FROM_LEVEL`, `PAIR_TOME_COPIES`, `PAIR_BOOSTS_WEAPON` in `run_data.gd`; copies 1 = off),
  so a pairing in progress completes.
- **Levels to 50 and 99** (owner Dec 4, 2026; GDD §15.0 "Levels to 50 and 99"): weapons level to 50, tomes to 99.
  Levels 1-8 of a weapon and 1-5 of a tome are as before; past them a weapon cycles through its row's short
  `beyond` list (mostly damage, now and then an interval, reach or count step, each held to the row's
  `beyond_limit`: e.g. 5 warriors, 4 archers, 6 hounds, 5 bolts) for roughly linear growth, about ×3.5 its Lv 8
  damage per second at Lv 50; a tome gives a share of its step (`beyond`: 10-25%), and every stat has a ceiling
  (`StatData.CAP`: Attack Speed ×2.5, Area and Duration ×3, Pickup Radius 20 m, Luck 4, XP Gain ×3, Ghost Count +8,
  Strike Range ×2.5, Curse 2). The Tome of the Shade stops at Lv 5 (movement). A tome whose stat is at its cap is
  not offered. Rarity scales these gains as before; the card shows the exact gain.
- **Weapons:** 4 slots, levels 1-50 (8 hand-written, then the `beyond` cycle); the run starts with Shadow Bolt, the others are cards.
  **Orb Shield** (GDD §15.0 "Orb Shield and Soul Chains"): 2-5 soul orbs ride a ring 1.4 m (× Area) around
  the necromancer at chest height, turning at 3.2-4.0 rad/s; each hits every enemy it touches (one enemy at
  most every 0.5 s ÷ Attack Speed) and catches enemy bolts; paired with the Tome of Flesh, it evolves into
  **Eclipse Ward** (7 orbs, ×1.5 damage, faster, a caught bolt bursts). **Soul Chains**: every 1.3 s (1.1 from
  Lv 5) a bolt of soul lightning leaps from the staff to the nearest enemy within 14 m, then to the nearest
  unstruck one within 4 m (× Area), 3-7 enemies, each hit and slowed 25% for 1 s (× Duration); paired with
  the Tome of Lingering, it evolves into **Chains of the Damned** (10 enemies, longer leaps, 40% slow, ×1.4,
  faster).
  **The M2 spells** (GDD §15.0 "Six more spells"; all unlockable, see Save, Arsenal and unlocks): **Flaming Sword**
  (Tome of Ruin): every 1.4 s (1.2 from Lv 5) he swings a great flaming blade, cutting every enemy within 4 m (× Area)
  and 57° either side of the way he faces (72° from Lv 6), forehand then backhand (with nothing in that arc, the arc
  turns to the densest group within reach, on the same beat: at speed the crowd is behind him); from Lv 4 the flame lingers in the
  arc for 1.5 s (× Duration), burning what stands in it; **Sword at the Gate** cuts ahead and behind at once, farther
  and hotter. **Death Ray** (Tome of Insight): a beam from the staff turns a full circle in 1 s, 11-14 m long, and
  sears each enemy it passes once a turn; **Event Horizon** turns twice a cast, farther. **Meteor Call** (Tome of
  Reach): a circle (2.8-3.6 m, × Area) marks the densest pack within 18 m, led a little toward him, and 1 s later a
  meteor falls on it (two packs from Lv 6); **Extinction Event** rings each meteor with four smaller strikes. **Plague
  Cloud** (Tome of Lingering): a cloud settles on the densest pack within 14 m for 4-5 s (× Duration) and hits all
  inside every 0.5 s, 2-3 clouds alive; **Pestilence** makes the touched rot, and the rot leaps enemy to enemy (24 at
  most). **Wither** (Tome of Flesh): a 3.2-4.0 m field (× Area) around him ticks every 0.5 s, and enemies inside take
  +15-30% from every other weapon (one multiplier in `Sim.damage_enemy()`, never stacked, +80% at most); **Necrotic
  Blight** is wider, deeper (+45%) and slows. **Soul Siphon** (Tome of Hunger): 2-4 soul tethers bind the strongest
  enemies within 9-10.5 m and drain them every 0.5 s, healing him by 10-15% of the drain but never more than 2-4 HP/s
  (6 as **Soul Rapture**, whose bound enemies burst when they die); a tether breaks out of range.
  **The last six spells** (GDD §15.0 "The last six spells"; all unlockable): **Corpse Explosion** (Tome of the Legion):
  enemies killed within 9 m of him leave fresh corpses (the Sim's kill feed); every 1.0 s (0.85 from Lv 6) 1-3 of the
  newest swell and burst 0.5 s later on everything within 2.2-2.7 m (× Area), and an enemy a burst kills bursts once more;
  at most 16 charges, 3 bursts a tick and 10 a second; **Grave Eruption** chains three deep, wider and harder.
  **Undertow** (Tome of Command): every 2.0 s (1.7 from Lv 7) a wave 3.2-3.8 m wide (× Area) rolls 10-12 m ahead of him
  along the ground at 14 m/s (toward the densest pack if nothing is ahead), lightly hits every enemy it passes and
  shoves it 3-3.8 m back (`EnemySwarm.knock()`, kept on the floor; bosses and the miniboss resist), two fanned waves
  from Lv 6; **Maelstrom** ends each wave in a 3 m whirlpool that drags the pack into its eye and holds it 2.5 s.
  **Bone Mines** (Tome of Haste): a mine at his feet every 4.5 m he travels (3.5 m at Lv 8; never twice in 0.2 s), armed
  after 0.6 s, bursting on the first enemy to touch it (2.0-2.3 m, × Area), 5-8 down for 10 s (× Duration); standing
  lays none, speed lays more; **Killing Ground** links them: one burst sets off every armed mine within 6 m, down the
  trail. **Wheel of Eyes** (Tome of Insight): every 1.6 s (1.4 at Lv 8) a burning wheel rolls from his feet toward the
  nearest enemy within 14 m at 11 m/s for 2.6-3.2 s (× Duration), following the ground, scorching what it rolls
  through, and rebounding 2-3 times off ground too steep to ride (grade along its heading past 0.8, the wall line) and
  off the rim; two wheels from Lv 6; **Ophanim** rolls four, wider, rebounding longer. **Bone Wall** (Tome of Reach):
  every 3.0 s (2.6 at Lv 8) a 4-5 m line of spikes (× Area) rises 2 m in front of the densest pack within 12 m, square
  to its path, for 3-4 s (× Duration); enemies that reach it are held 0.8-1.0 s (bosses only slowed 40%), then walk on
  through (1.5 s before the same one is held again), and it tears everything touching it every 0.25 s; **Charnel
  Bastion** raises a third, longer wall that bursts into bone when it falls. **Hero's Fist** (Tome of Ruin): every
  2.0 s (1.7 at Lv 8) a fist punches the strongest enemy within 6-7 m and hurls it 8-9.5 m straight away from him, a
  fixed-path projectile striking every body on the line, and its blow lands with it; a boss or the miniboss takes a
  triple punch instead; two punches from Lv 6; **Doomsday** throws farther and every landing bursts.
  Ghost classes share the Bone Ring (melee on it, ranged and support inside and above), up to 40.
  The Skeleton Warrior is a small squad (1 ghost, 4 at Lv 8, 5 as the Death Knight) that never leaves
  its posts: each slashes every enemy in a cone in front of itself (reach 2.6 m × Strike Range, ±52°).
  The Skeleton Archer is 1-3 archers (4 as the Gravebow) on the inner ring that turn and loose one heavy
  arrow each at the nearest enemy within 18 m of the necromancer. The Bone Hounds are 2-5 hounds that
  pounce from their posts on an enemy within 5 m (× Strike Range): out on an arc in 0.25 s, one bite on
  everything within 1.0 m (× Area) of the landing point, back in 0.25 s.
  **The five later classes** (GDD §15.0 "Five more summon classes"; each unlockable, on / off in the Arsenal):
  the **Skeleton Mage** (1-3 on the inner ring, paired with the Tome of Insight; Lich) lobs a slow glowing orb at
  the densest pack within 16 m, led toward you by that pack's walk; 0.6 s later it bursts for 36 on everything in
  2.0 m (× Area). The **Corpse Abomination** (1-2 big ghosts, Tome of Flesh; Bone Colossus) leaps from its post
  onto the densest pack within 6 m (0.3 s out, 0.3 s back, a high arc) and stomps: 60 on everything in 2.2 m,
  staggered 60% for 0.8 s (bosses at most 30%). The **Grave Rogue** (1-3, Tome of Fate; Shadow Reaper) dashes a
  straight 6 m lane from its post through the nearest enemy and back (0.15 s each way), cutting everything within
  0.7 m of the lane for 30 and leaving a bleed of 60% of the cut over 3 s. The **Crypt Gargoyle** (1-3, Tome of
  Hunger; Cathedral Horror) circles 3.5 m above you on a 3 m orbit and dives on the densest pack within 14 m (a
  ring marks it while it drops, 0.45 s each way): 50 on everything in 1.8 m. The **Frost Wraith** (1-3, Tome of
  Lingering; Winter Revenant) chills everything within 2.4 m of its post 30% and every 3 s locks the densest pack
  within 5 m in ice (24 damage, a 95% slow for 1.2 s × Duration; bosses only 35%); as the Winter Revenant an enemy
  that dies frozen shatters into the ones around it.
  **The last five classes** (GDD §15.0 "The last five summon classes"; each unlockable, on / off in the Arsenal):
  the **Banshee** (1-3 on the inner ring, Tome of Command; Keening Lady) wails when an enemy is within 4 m of her
  post: a spreading ring, 14 on everything inside, slowed 35% and weakened for 2.5 s × Duration (its contact and
  its bolts hurt you 25% less, 30% at Lv 3; never stacking). The **Spawn of the Deep** (1-2 on the ring, Tome of the
  Legion; Leviathan) raises tentacles under the densest pack within 7 m of its post: everything within 1.8 m is held
  fast for 1.2 s (never more than 1.6 s, then 1 s free before any class may hold it again; bosses only slowed 40%)
  and squeezed for 40 over the hold. The **Powder Wraith** (1-2 on the inner ring, Tome of Ruin; Magazine Lord) flies
  a high arc into the densest pack within 15 m and bursts for 130 on everything in 2.8 m (the biggest single hit of
  the classes), then is gone and re-forms at its post 2.5 s later (every 5.5 s at Lv 1). The **Bound Succubus**
  (1-2, Tome of Haste; Lilim Matriarch) charms the nearest plain enemy near her post for 4 s (1-3 at once; never a
  boss, the miniboss, a kind with its own attacks, or an elite before the evolution): it stops advancing on you,
  does you no contact damage, and walks at the nearest other enemy, biting it for 18 every 0.5 s (credited to the
  Succubus). The **Grave Mender** (1-3, Tome of Insight; Profane Bishop) pulses every 4.5 s while you are hurt or an
  enemy is close: 5 HP to you and 8 to everything within 2.5 m; all weapon healing (Mender and Soul Siphon) shares
  one 8 HP/s ceiling. The Profane Bishop's pulses also ward you: hits cut 30% for 1 s after each.
  The Corpse Abomination's landing, the Crypt Gargoyle's dive and the Powder Wraith's burst re-aim at the moment
  they land (their target where it walked to, else its pack-mates near the mark).
  **Army synergies** (GDD §6, §15.0 "Army synergies"; both classes at Lv 2, named on their cards, listed on the HUD
  above the weapon slots): **Steel and Sorcery** (Warriors + Mages: +15% damage to both), **Hunting Party**
  (Archers + Hounds: both attack 12% sooner), **Earth and Sky** (Abomination + Gargoyle: +20% damage to both),
  **Dirge of Winter** (Banshee + Frost Wraith: both 15% sooner), **Flesh and Faith** (Mender + Abomination: both 12%
  sooner), **Depth Charge** (Spawn of the Deep + Powder Wraith: +20% damage to both).
- **Tomes:** 4 slots, 5 levels, all twelve GDD §6 lines. Every modifier goes through `RunStats`:
  `(base + flat) × (1 + pct) × mult`. Move Speed multiplies `RUN_SPEED` only.
- **Map:** a disc (owner, Dec 4, 2026): a 436 m floor inside a rim that curves up like a bowl's edge to 40 m
  at ~503 m across; size, rim and feature counts are a `stage_data.gd` row. Generated from the seed
  (`map_gen.gd`, `features.gd`, `map_data.gd`): broad slopes from `relief.gd` with seeded waves, levelled around
  the start (34 m) and the Boss Gate (28 m); landmarks first (2 slide lines 26-30 m tall ending in a kicker, a
  hill), then flow chains of half-pipes (down a descent, ending in a kicker), roller lines, ramps, gaps
  (kicker, pit, landing), bowls (dug, with an exit lane) and quarter-pipes, each entry 14-34 m past the
  last one's exit. Measured with a slide and no other input (self-check "feature rides"): ramp 12 → 16 m/s,
  line 12 → 19 (0.8 s air off its kicker), half-pipe 12 → 12 straight and 14 → 17 carving wall to wall,
  rollers 12 → 13.5, hill 6 → 17, gap 22 m/s clears it (1.2 s air), a quarter-pipe sends 13-15 m/s back
  out and lets 25+ m/s over its lip, a bowl is left through its exit lane.
- **Walls** (GDD §15.0 "Walls are not ground"): ground steeper than grade 0.8 (39°) starts to be a wall,
  fully one from 0.95 (43.5°). There the necromancer slides whatever is held (gravity pulls back down,
  nothing holds him), cannot jump, re-jump or coyote-jump, and rising speed above 12 m/s bleeds off as in
  the air: carried speed rides up as far as that allows. Every face meant to be ridden up stays under
  grade 0.55. The upper sections of pipes, steep banks and the rim use wall physics. The rim stops
  even a 48 m/s slide at ~24 m of its 40 (a clamp at its top is only a safety net and never acts).
- **Points of interest:** the **Boss Gate** (E opens it and the stage's boss arrives; a crimson marker shows where it is), 12 **Soul Fonts** (E wakes one, then stay 8 s in its 4 m
  circle, drawn on the ground in soul-teal and filling as it charges; 1 of 3 small stat boosts), 18
  **coffins** (30 gold, ×1.25 per coffin opened; an evolution if a weapon is ready, else a relic) and
  15 **grave mounds** (run over one: +1 ghost per summon class for 45 s), 15 **Curse Skulls** (E curses the
  run for good: each stack gives enemies spawned after it +12% HP and +8% contact damage, the spawn timeline
  +10%, and XP and gold collected +15%; stacks add; the HUD shows a lit skull ×N under the gold); the **portal** once the boss is dead.
  Since Dec 7: 3 **Challenge Cairns** (E wakes a pack of 6 elites and heavies, +2 per later stage, ×1.3 HP and damage;
  killing all of it gives a relic), 2 **Soul Bells** (E: every crystal lying on the map flies to you) and the
  **Ferryman** (E: 3 relics at 40 / 70 / 120 / 220 gold by rarity and a heal of half your HP at 25 gold, ×1.5 on stage 2
  and ×2 on stage 3, as cards with a Leave card; buy as many as you can pay for, then he leaves the stage).
- **Compass and map** (GDD §10): a strip under the clock shows the nearest point of interest of each kind still to
  visit (its own sprite by bearing, its distance under it; gold = an affordable coffin or a usable altar, crimson = the
  Boss Gate or a woken cairn's pack count, soul-teal = the portal); holding **Tab** shows the whole disc, its terrain
  shaded from the heightfield (rendered once per stage), every point of interest (dim once used), a running altar's
  ring, the boss and you as an arrow.
- **Enemy kinds added Dec 7** (GDD §7): the **Zealot** (12 HP, 5.6 m/s, in packs of 8-15), the **Acolyte** (bursts of
  three slow 9 m/s bolts at chest height while it keeps walking: hop, step aside or slide under), the **Censer Angel**
  (hovers 4.5 m up with a shadow under it, out of reach of ground strikes and contact; shows a lane and swoops down it
  low enough to hit and be hit, then climbs; shots, beams, lightning, blasts and the Gargoyle's dive reach it in the
  air) and the **Shieldbearer** (140 HP, 3 m/s; its shield, turning at 1.5 rad/s, lets only 20% through from its front
  126° when the hit has a direction: flank it, hit it from behind, or use blasts and clouds).
- **Coin Jars:** ~90 clay jars in 30 small clusters (2-4 each) per stage. Run, slide, Grave-Step or land through one and it
  breaks with a shard burst, spilling 1-3 gold (a rare rich jar: 8) as ordinary coins; a hop clean over it misses.
  Attacks do not break them.
- **Stage maps** (`stage_data.gd` rows: features, size overrides, hills kept, ground / feature colours, clutter):
  the Graveyard as above; the **Crimson March** in trampled earth and crimson clay under a smoky sky, three long
  slide lines, three long trenches (half-pipes), rollers, ramps, quarter-pipes and gaps, N1's stakes, crimson
  standards, barricades and braziers as clutter; the **Sanctum** in pale and gilded stone, nearly flat (a fifth of
  the hills), a great bowl, wide ramps and quarter-pipes with crisp sides, gaps, N1's pillars, gargoyles and bronze
  braziers. (Real stairs and terraces would be walls in a heightfield; wide ramps stand in for them.)
- **Atmosphere** (GDD §15.0). The first 23–34 m stay clear of distance fog, depending on stage.
  Each sky grades into its own horizon colour. The stage title appears over the live world on Web.
  Full adds the following effects to the terrain under the normal gameplay camera.

  | Stage | Light on the terrain | Local light sources |
  | --- | --- | --- |
  | Desecrated Graveyard | Moonlit patches in blue-violet shade | Teal wisps over scattered crosses |
  | Crimson March | Broken strips of sunset through smoke | Orange braziers and campfires |
  | Sanctum | Gold window light with violet edges | Candles and votives |
  | Smugglers' Cove | Peach dusk and ripples in wet sand | Harbour lanterns |
  | Wrecked Fleet | Cool wet reflections and subdued lightning | Salvage caches |
  | Maelstrom | Moving caustics over the seabed | Bioluminescent coral |

  The view builds a single-channel shade texture from static prop locations on the first Full frame.
  Contact shadows, lamp pools and halos use at most three batches. Ground projections use the terrain's
  existing height samples and triangle split. Fliers retain their own gameplay marks. Desktop Full also
  uses directional shadows. Web leaves the directional shadow map off. The Lite URL skips the new passes.
  Run `godot --headless --script res://scripts/test/light_check.gd` for the six-stage quality and
  contact checks. Its timing covers CPU updates of the shadow batch at the 400-enemy cap.
- **Relics:** 19, rarity 60 / 28 / 10 / 2 %, unlimited stacking; shown as icons under the gold line. Four play
  off movement (GDD §15.0 "Movement relics"): **Leaper's Skull** (every 5th chained hop fires 4 homing soul
  bolts per copy, GDD §6), **Shroud of the Step** (each Grave Step leaves a 40-damage soul burst, 3.5 m, where it
  began), **Sled of Ribs** (sliding at 12+ m/s cuts every enemy within 1.4 m for 25, each at most every 0.5 s)
  and **Gravedigger's Lodestone** (×3 Pickup Radius while sliding).
- **Enemies:** Covenant Recruit, Crimson Footman (slow, tough), Purifier (fast, fragile), the
  Crossbowman (aims, then a slow bolt: move, jump or slide under it) and the Templar Knight
  (a lane, then a charge) on a timeline of streams and waves; HP grows 15% and contact damage 8% per
  minute. Two kinds ask something of the movement (GDD §15.0 "Radiant Inquisitor and Banner Bearer"): the
  **Radiant Inquisitor** (from 2:30) raises its censer for 1.1 s while a crimson disc fills where the
  necromancer stood, then that spot burns as gold holy ground for 6 s (2.4 m, 14 HP/s to feet on the ground:
  hop it, Grave Step through it or go around; a slide burns); the **Banner Bearer** (from 4:30, and two and
  three with the 5:30 and 9:00 footman waves) drives every other enemy within 7 m (a dashed circle) 40% faster
  at the necromancer until it dies. **Elites** (gold outline, always drop gold): the Shielded Footman and the Splitting
  Purifier; each has a 15% chance to give a relic. **The miniboss**, the Cathedral Guardian, arrives
  at 4:00 elapsed (charge and slam); killing it drops a free coffin where it fell. The HUD line under the
  clock names the reward (`Relic: …` or `Evolved: …`).
- **Evolutions** (owner Dec 4, 2026; GDD §15.0 "Evolutions: Ready and Mastered"): a weapon is **Ready** at Lv 8
  with its paired tome at Lv 5 (its level number on the HUD turns gold) and **Mastered** at Lv 15 with the tome
  at Lv 10 (the Tome of the Shade counts at its own top, Lv 5). Three ways, one function (`Arsenal.evolve()`):
  a **coffin** (bought, or free) evolves the first Ready weapon, else gives a relic; an **Evolution Altar**
  (two per stage, gold columns of light; the HUD marks the nearest usable one while a weapon is Ready): E starts
  a 25 s challenge, three elite-heavy waves, and the necromancer must stay within 27 m (4 s outside fails: the
  altar goes cold for 90 s); a win evolves one Ready weapon (a card screen of them when several are), then the
  altar rests 30 s; a **Mastered** weapon puts one gold Evolve card on every level-up offer until taken. The
  miniboss drops a **free coffin** where it falls, and a stage's boss one beside the portal. Upgrade cards of a
  weapon or its paired tome show the progress (levels and the tome's name, never the evolved form's name).
  `evolution_data.gd` has the recipes.
- **Sir Alaric** (when `Sim.boss_requested` turns true): Divine Charge (a lane, then a dash),
  Hammerfall (a shockwave ring along the ground: jump it), Call to Arms (a guard), his melee, and
  Wrath below half HP. His bar shows at the top of the HUD.
- **Marshal Vael** (stage 2, 22,000 × 2.5 HP): holds his ground within 12 m. Arrow Storm (five 60 m lanes sweeping across
  the necromancer, each landing 1.4 s after it shows: move across, not away), Phalanx (a shield line forms between them),
  Holy Standard (planted 6 s: nearby enemies close 70% faster, he takes ×1.5 damage), Last Stand below half HP (crossed
  storms, Templar Charges down marked lanes).
- **Grand Inquisitor Seraphine** (stage 3, 30,000 × 6 HP, three phases at 66% / 33%): Lance of Dawn (1 / 2 / 3 beams that
  show 1.4 s, then burn 3 s turning round her: hop them), Judgment (20 m round the necromancer burns but for three safe
  discs), Blink (her destination shows, then a nova ring: jump it; Radiant Inquisitors from phase 2), and the Last Light
  (a ring of holy fire closing to 16 m). Numbers in `boss_data.gd`; every hit through `Sim.damage_player()`.
- **Act II's captains** (numbers in `crow_data.gd`, `marrec_data.gd`, `vandermere_data.gd`; HP as Act I's three, × Act II's
  ×1.15; no outside push on the necromancer, so the whirlpool's pull is a hazard):
  - **Captain Crow** (the Cove, 22,000 HP, phase 2 at 50%): Cutlass Lunge (a 0.9 s lane, a 30 m/s dash), a pistol ball, the
    Leap (a 3.5 m circle where you stand for 1.2 s, then he lands in it and a shockwave runs out: leave, then hop), Powder
    Barrels (4 / 6 blasts along his line through you, fused from his end: step sideways), the Fire Ship (phase 2: two 90 m
    lines crossing at your spot burn 7 s low: get off, hop over).
  - **Admiral Marrec** (the Fleet, 22,000 × 2.5 HP, holds at 14 m, Gold Fever at 50%): Broadside (seven 4 m lanes along her line,
    4 m gaps, all at once after 1.6 s: stand in a gap; in Gold Fever a second volley over the gaps shows as the first lands, 1.1 s: step back into a
    fired lane), Mortar Barrage (5 / 8 shells, the first at your feet), Chain Shot (a low lane through you: hop it), Rapier
    Lunge, and her marines (at once and every 24 s in Gold Fever).
  - **Captain Vandermere** (the Maelstrom, 30,000 × 6 HP, phases at 66% / 33%): the Crew (12 drowned rise 14 m round you every
    20 s) and Dead Men's Oath (he takes half while any stands; an aura shows it), a Lantern Volley fan, the Heave (2 / 3 / 4 waves
    from the whirlpool's heart, the first through you, rolling 5 s round it: hop them), Anchor Drop (three anchors, each where you
    stand when cast), the Maelstrom (phase 3: a wall of water round the heart closing 60 -> 22 m; hop its edge to get back in).
  Their adds use placeholder Covenant kind ids (`MARINES`, `CREW`) until the pirate kinds land.

## The autotest

`--autotest` runs the bot through the full 10:00 depth and up to 4:00 of the Reckoning (no view,
as fast as the machine allows, ~60-90 s wall time) or `--seconds=S`, and prints a summary between `summary begin` and `summary
end`. The same seed and options print the same summary; the `perf` line after it is wall time and
varies. Exit code 0 means no NaN position and no stuck unit (an enemy far from the necromancer that
walked under 1 m in 3 s, or the necromancer itself moving under 1 m of path in 3 s). The run ends
early if the necromancer dies or the last stage's portal is taken. It plays stage 1 only unless
`--stages=N` (N stages from the start one; the default length becomes N × 14:00; the bot walks into each portal);
`--stage=N` starts on stage N with a mid-run build (22 levels and 120 gold per earlier stage, the bot picking the
cards). `--act=N` plays act N (1 = Act I, the default; 2 = Act II, the Black Tide), with `--stage` / `--stages` as
positions within it; an Act II summary has an `act:` line and its kinds in the tallies (Act I's summaries are as
before: they print no act line and leave Act II's kinds out). `--boss-at=T` opens each stage's Boss Gate T s into the stage (the bot then fights the boss: it circles
it, steps out of charge lanes and out of any strike mark it stands in, toward the nearest uncovered point or a
Judgment's safe disc). `--stage=2 --boss-at=30 --seconds=240` and `--stage=3 --boss-at=30 --seconds=300` exercise
Marshal Vael's and Seraphine's fights. One `stage:` line per stage reached: `stage: <id> entered=… boss_at=…
killed_at=… portal_open=… portal_at=… kills=… reckoning=…` (times in s of that stage, -1 = never).

`--weapons=a,b` / `--tomes=a,b`: those are always on an offer while a slot is free, no other new
weapon / tome is offered (offers fill with upgrades, then gold and heal), and the bot takes no other
(for testing content). `--evolve-at=T`: from T s of play, every weapon that becomes Ready evolves
at once (testing; in play coffins, altars and Evolve cards evolve). `--altar-at=T`: T s into each stage the
necromancer is put down at the nearest Evolution Altar and its challenge starts (Ready weapon or not; the bot then
holds the ring): the crash check of the challenge (`altars:` line: challenges, wins, failures, free coffins).
The `evolutions:` line names how each evolution happened (`card`, `altar`, `coffin`, `free_coffin`) and when (run
and stage time); the `pacing:` line adds the level at each stage's end, the top weapon and tome levels and when
each weapon was Mastered. `--god`: the necromancer cannot be hurt, to
measure a whole run's level and card pacing (`pacing:` line). Before the run the evolution check asserts
the rule on a fresh Sim; a failure makes the exit code 1. `--curses=N`: the bot ignores Curse Skulls; this
activates N of them (map order), the first at 60 s and then every 45 s (`curses:` line). `--cairn-at=T`,
`--bell-at=T`, `--ferry-at=T`: T s into each stage the nearest Challenge Cairn is woken / Soul Bell rung / Ferryman
visited (no walk; the bot shops his offer: whatever it can afford, then Leave), the crash checks of the new points of
interest (`world_pois:` line). The `world_kinds:` line counts the Dec 7 kinds' own moves (ground strikes that passed
under a high Censer Angel, its swoops and their damage, the Shieldbearer's blocked and flanked hits, the Acolyte's
bursts); `relics2:` the Dec 7 relics' effects. `tide_kinds:` (printed once any Black Tide kind spawned, so never in an
Act I summary) gives each Black Tide kind killed/spawned and its kit's counts: kegs lit and blown with their damage to
the necromancer and the crowd, swoops, blocked hits, cursed zones, hurried enemy-seconds, volleys / charges / slams, and
each miniboss's barrages and the crew it raised.

The bot commits to a build: it fills its weapon slots, takes only the held weapons' paired tomes
(another tome only into a slot no paired tome will need), then levels the held weapons (the highest
first) and their paired tomes; it buys coffins when it has the gold (any distance once a weapon is
ready to evolve) and opens free coffins at any distance (the boss's before the portal); with a Ready weapon and
no coffin it can pay for, it starts the nearest usable altar within 130 m and loops 9 m around it until the
challenge ends; it always takes an Evolve card, and raises a paired tome ahead of weapon upgrades until its
weapon could be Mastered. Its survival is a crash check, not a balance target (owner decision).

```
evolution_check: PASS|FAIL (eligible before=…)    (before the summary)
summary begin seed=… seconds=840 ticks=… weapons=… tomes=… evolve_at=… boss_at=…
run: result=survived|dead|cleared time=… stage=… clock_left=… reckoning=…
stage: <id> entered=… boss_at=… killed_at=… portal_open=… portal_at=… kills=… reckoning=…   one per stage reached
level: level=… first_level_up=… xp=…/… offers=… picks_by_rarity=[common, rare, epic, legendary]
cards_offered: new_weapon=… weapon_up=… new_tome=… tome_up=… gold_heal=… first_weapon_lv8=…   cards on rolled level-up offers
pacing: god=… level_at_5_7_10min=[…] first_eligible=… eligible=<id>@… s,…   levels at 5:00 / 7:00 / 10:00, when recipes were met
weapons: <id> Lv… dmg=… kills=… [evo=<id>] | …   damage dealt and kills per weapon
evolutions: <weapon>-><evolution>@… s by coffin|miniboss|autotest | … eligible_left=… check=PASS|FAIL
tomes: <id> Lv… | …
stats: <stat>=… …                                 every run stat that is not at its base
host: ghosts=… attacks=… ring_radius=…
shots: fired=…
orb_shield: not held | caught_bolts=…              enemy bolts the orbs caught
soul_chains: not held | casts=… links=… avg_chain=…
spells: none held | <id> <counts> | …             each held M2 spell: flaming_sword swings / cuts / burns, death_ray sweeps /
                                                 struck, meteor_call meteors / landed_on_enemies / struck, plague_cloud clouds /
                                                 enemy_ticks / rotted / spread, wither pulses / touched / shred_bonus (HP the shred
                                                 added to other weapons), soul_siphon drains / drained / healed / bursts;
                                                 the last six: corpse_explosion laid / bursts / struck / chained / deepest /
                                                 peak_tick / peak_s, undertow waves / shoved / resisted / vortices / swirl_ticks,
                                                 bone_mines dropped / burst / struck / linked, wheel_of_eyes wheels / hits /
                                                 rebounds, bone_wall walls / holds / tears / bursts / holding_now, heros_fist
                                                 punches / throws / struck / heavy / bursts; flaming_sword also turned (swings
                                                 aimed at the densest group in reach because nothing was ahead)
classes: none held | <id> <counts> | …            the later classes: mage bursts / hits, abomination stomps / hits / staggered_now,
                                                  rogue dashes / cuts / bleed_dmg, gargoyle dives / hits, wraith freezes / frozen /
                                                  chilled_now / shatters, banshee wails / hits / weakened_now, spawn_of_the_deep grabs /
                                                  held / squeezes / held_now, powder_wraith bursts / hits, bound_succubus charms /
                                                  bites / released / charmed_now, grave_mender pulses / healed / hits / warded
synergies: active=<ids>|none
pickups: crystals=… xp=… gold=… gold_held=… lying=…
enemies: spawned=… killed=… peak_alive=… alive_end=… killed/spawned: <kind> k/s, …
player: hp_end=…/max damage_taken=… deaths=… pos=(…)
speed: top=… avg=…                               horizontal m/s (Grave Step's fixed dash speed excluded)
hops: chained=… best_chain=… grave_steps=… ramps_slid=… bot_farm=…
grave_step_slide: carries=… peak=… last_after_2s=…
map: stage=… disc=… rim=…..… features=N (hill=… line=… …) tallest=… shape=… objects=… edge_clamps=…   shape = a ground checksum
objects: fonts=claimed/placed coffins=opened/placed next_coffin=… mounds=taken/placed gate=… boss_requested=… bot_poi=…
curses: stacks=… skulls=… enemy_hp_x=… damage_x=… spawn_add=… reward_x=…
jars: placed=… broken=… rich=… gold_on_map=… gold_from_jars=…   gold_from_jars = coins spilled (before the curse's step)
relics: total=… banner_novas=… banner_dmg=… healed=… skull_volleys=… skull_dmg=… step_bursts=… step_dmg=… sled_cuts=… sled_dmg=… held: <id> x…, …
boss: none | spawned_at=… killed_at=… fight=… hp_left=… damage_to_player=… (fight total …) <the stage boss's counts>
      Sir Alaric: charges=… slams=… calls=… wrath_at=…
      Marshal Vael: storms=… phalanxes=… rallies=… hurried_enemy_s=… cavalry=… last_stand_at=… strike_dmg: vael_volley=…
      Seraphine: phase=… phase2_at=… phase3_at=… lances=… beams=… judgments=… blinks=… ring_r=… strike_dmg: seraphine_beam=… seraphine_judgment=… seraphine_ring=…
elites: spawned=… killed=… killed/spawned: <elite or miniboss kind> k/s, …
hostile_shots: fired=… hits=… damage=… dropped=… | attacks: <kind> v<volleys> c<charges> s<slams> dmg=<charge + slam + melee damage>, …
holy_ground: zones=… dmg=… burning_end=…            Radiant Inquisitors' zones and their damage to the necromancer
banners: hurried_enemy_s=… peak=…                  enemy-seconds hurried by Banner Bearers, most at once
reckoning: not reached | started_at=… lasted=… spawned=… mult_end=…
unlocks: offerable=…/… locked_on_fresh_save=… would_earn=<ids>|none counters={…}   never reads the save
meta: character=… innate=… ash=… (<breakdown>) quests_done=…/… [<ids>] quests_advanced=… charges_used={…}   against a fresh save
health: stuck_units=… nan_ticks=…
summary end
```

## Web build

```bash
mkdir -p build/web
godot --headless --export-release "Web" build/web/index.html   # needs the 4.3 web_nothreads templates
cd build/web && python3 -m http.server 8765                      # then open http://localhost:8765/?bot
```

On Web the stage name fades on a real-time clock without covering the world. Crowd poses
are prepared on first use. The 3D render budget is 1280 × 720 pixels before the minimum
scale applies. Add `?lite` to the game URL for a lower resolution, simple terrain shading
and no fog, mist or motes. The HUD, landmarks, model selection and movement stay intact.
The option applies only to the current URL. Combine it with a stage as `?lite&stage=1`.

`?bot` in the URL lets the bot play (it picks its own cards). The desktop view also takes `-- --bot`,
`--seed=N`, `--weapons=` / `--tomes=`, `--boss-at=T` and `--gold=N` (start with N gold), for testing. `build/` is git-ignored; the playable
build can be served directly. For this Pages release, run `python3 tools/pages.py build/web ../web`
from the project root with the Pages checkout at `../web`. Publish the generated HTML and all
content-addressed parts together. The loader assembles the original pack in memory.
Keep the engine files in sync with the export if the Godot version or Web template changes.

## Combat, menus and the two remaining landmarks

The title and the character picker use portraits rendered from the gameplay cast. Begin run opens act and hero selection. The upgrade panel supports pointer, number keys and focus navigation. Unlock messages wait while a choice is open. During combat the teal caret identifies the player in a large army. Recent hits leave a short trail on health bars. Up to five overhead cues show at once, with attack warnings first. Enemy bolts have diamond tips. The ground tells still show when spell effects are disabled.

- **Pact Altar** — Approach the floating red seal and press E to accept two curse stacks. Each site is single-use. Future spawns gain 24% health and 16% contact damage, and spawn rate rises by 20 percentage points. Gain 30% more XP and gold from pickups and 10% more base Soul Ash on settlement. All increments add to the existing curse bonuses. The pact lasts through portals for the rest of the run.
- **Rib Vault** — Approach down the marked side of the gap with speed and hold slide up the ivory ramp. Follow the arrow on Tab. The existing launch surface provides lift. The ribs are visual guides and have no blocking collision. Crossing a lip in the intended direction records that vault once. Both kinds of site have individual Codex discoveries.

### Repeating the checks with Godot 4.3

Run the self-check and autotests above. For targeted checks run `godot --headless --script res://scripts/test/NAME.gd` with one of the following names.

- `roadmap_check` tests signing, rewards, portal carryover and slide launches on seed 51 in both acts.
- `card_layout_check` measures 130 cards at normal and shop widths.
- `late_run_check` simulates two evolved builds for 180 warm frames each against 400 shielded enemies, including a 40-summon host. Timings cover simulation, model submission, effects, warnings and cues. They exclude GPU work, browser overhead, loading and the rest of the scene.
- `projectile_check`, `spell_fx_check`, `cast_check` and `tide_check` cover projectile ownership, the 34 spell motifs and the animated rosters. The autotest also runs the evolution damage checks.

To inspect the new sites in a test run, open the Web build with `?stage=1&shot-world=vault` or `?stage=2&shot-world=pact`. These staged runs disable normal spawns and rewards. Use the plain URL for progression.

## Known limitations (M1)

- The full map opens on Tab and cannot yet be rebound. The bot ignores the cairns, bells, Pact Altars and the Ferryman. Every directional hit carries its origin (for the
  Shieldbearer's front): shots, ghosts' bites, bursts and blasts, waves, walls, mines, chains, the Death Ray, the Flaming
  Sword and the relics' pulses; only hits from above or below and damage over time are directionless (unblocked).
  Relics are granted at once (no relic pickup). Marshal Vael and Seraphine are billboards with one pose each (N1's walk,
  windup and cast poses are not used yet); their numbers are a first pass (a `--stages=3 --god` bot run on seed 1 kills
  Sir Alaric in 72 s, Vael in 80 s, Seraphine in 91 s).
- With four weapons a full build (4 weapons to Lv 8 and 4 paired tomes to Lv 5) is about 52
  level-ups, more than a 10:00 run gives (the bot reaches level 17-20 by 4-6 min); an evolution needs
  one weapon focused. Until the tome slots are full, up to 8 unwanted new tomes sit in the card pool
  beside at most 4 weapon upgrades, so a picker that waits for its paired tomes sees many tome cards
  (offer counts: GDD §15.0 "M1 integration").
- The bot never sets out for a slide line, so its `speed: top` mostly reflects ordinary ramps and
  dash-slides. It does not dodge bolts on purpose. With all six weapons on offer it dies at 4-6 min
  in seeds 1-3 and 7; with `--weapons=shadow_bolt,skeleton_warrior --tomes=attack_speed,strike_range`
  it clears seeds 2, 3 and 7 (Sir Alaric killed). Its survival is not a balance target (owner).
- The Reckoning ends a worn-down bot in ~15 s.
- Headless runs of the 3D view (`--bot` without a window) print a dummy-renderer
  `mesh_get_surface_count` error; the autotest and the real renderer do not.
- Props (GDD §15.0 "Props in the game"): gravestones, standing stones and dead trees in the clutter, the Soul Font,
  coffins, grave mounds, the Boss Gate (its door turned toward the start), soul crystals (bob and turn) and gold coins
  (spin on edge) are the scripted models from `assets/models/props/`; grass, skulls and bones stay billboards. Clutter
  props are grouped in 50 m squares and not drawn past 100 m (fog). In a start-of-run scene with 60 enemies and 150
  pickups (xvfb + llvmpipe, sim paused): 179k → 230k primitives, 88 → 122 draw calls, 84 → 71 ms/frame (the
  alpha-tested billboards cost llvmpipe more than the opaque props). The models switch in the debug menu covers them.
- Dec 2026: the Act I roster is mostly 3D models too (docs/GDD.md §15.0, Dec 8 row; `tools/models/README.md`). Earlier: only six figures were 3D models (the necromancer, the Covenant Recruit, the Crimson Footman and its Shielded elite,
  the Skeleton Warrior's ghosts and Death Knights, Sir Alaric; GDD §15.0); the newer cast is described above. The models walk, idle and attack
  (GDD §15.0 "Attack and idle animations in the game"): the necromancer and Sir Alaric through an AnimationTree (idle /
  walk cross-faded over 0.12 s; the necromancer's cast on his upper body only, at most every 0.45 s, so his legs keep
  walking; Sir Alaric's slam started 0.708 s before his Hammerfall goes off, read from his kit's windup timer, so the
  hammer lands on the sim's hit); the crowds as baked frames (8 attack, 4 idle beside the 12 walk frames, the far LOD
  for enemies too). Summon animations follow their individual attack timers and pounce progress.
  A recruit or footman touching the necromancer plays its attack every 0.55 s from the moment it touched. The
  procedural lunge, twist, jab lean and standing breath are gone for the models (warrior billboards keep their lunge).
  No hit or death animation: hits flash white, deaths fall over and sink. In a busy scene (250 recruits and footmen
  around the necromancer, xvfb + llvmpipe, 1280×720): 111 → 121 draw calls, 555k → 631k primitives, ~94-99 ms/frame
  both (empty pose MultiMeshes draw nothing); startup ~70 ms longer for the extra bakes. Screenshots:
  `docs/models/anim_ingame_*.png`. Models stand upright on
  slopes. The baked crowds have one far level of detail beyond 25 m of the camera (`CrowdLod`, vertex clustering,
  ~30% of the triangles; GDD §15.0 "Crowd level of detail"): 260 recruits and footmen spread 12-60 m ahead went
  from 508k to 273k primitives a frame and 132 to 100 ms/frame (xvfb + llvmpipe, 1280×720, sim paused; it adds 12
  draw calls per crowd model). Earlier, before the LOD: ~250 recruits added ~340k triangles. Measured under
  xvfb with Mesa llvmpipe (software GL, 1280×720, so CPU-bound and pessimistic): 256 recruits alive,
  131 on screen: 124 ms/frame, 107 draw calls, 403k primitives with the models against 71 ms,
  96 draw calls, 65k primitives with billboards. Not yet measured on a real GPU or the Web build.
  Sir Alaric's 3.0 m model is drawn at ×1.333 (his `ModelData.ENEMY_MODELS` row's scale): 4.0 m, twice the necromancer.
  The Shielded Footman elite is the Footman's model ×1.2 with a gold tint and rim; the Death Knight has its own skinned mesh.
- Combat effects (GDD §15.0 "Cheap combat effects") are one additive MultiMesh (≤ 660 quads: 40 slash arcs,
  320 pooled bursts / puffs / rings / flashes, 300 trails), one draw call, no textures. Measured under xvfb +
  llvmpipe at 1280×720 with ~300 enemies: ~0.2 ms of script per frame; 104 ms/frame with effects against 93 ms
  without (software blending, so pessimistic). Not measured on a real GPU or the Web build. Enemy bolts add up to 200
  trails and a burst each where they end (same MultiMesh). Left out: Bone Hounds' flight trails, per-instance randomness.
- The M2 spells' effects (GDD §15.0 "Six more spells") are up to 160 more quads in the same MultiMesh, described by
  each weapon's view-only `Weapon.marks()` (the sword's crescents and burning arcs, the beam with three after-images,
  the meteor's filling circles, the clouds' discs and drifting puffs, the aura rings, the tethers as jagged soul lines)
  and drawn by `WorldFx._weapon_marks()`; the beam is a new procedural shape (5 in `shaders/fx.gdshader`). Not
  measured on a real GPU. Flaming Sword cut only ahead of where he last moved, so at speed with the crowd behind
  him it swung rarely; since Dec 7 it turns to the densest group in reach when nothing is ahead (GDD §15.0 "Flaming
  Sword at speed").
  Screenshots (xvfb, `--shot-spell=ID[:evo]` stages it at Lv 8 with a ring of tough, nearly still footmen):
  `docs/models/spell_*.png`; the last six spells' `docs/models/spell2_*.png` (Bone Mines staged with a trail of armed
  mines, Corpse Explosion with a few ordinary footmen to kill). Their props are one MultiMesh per sprite (64 each at most,
  `ViewData.PROP_CAP`).
- Model reactions (GDD §15.0 "Reactions on the models") are read from the sim's plain data between frames (a slot's HP
  dropping, a slot emptying, the contact reach, `damage_taken` rising); nothing new is recorded by the sim. Corpses: at
  most 64 baked ones at once (oldest dropped), one extra draw call per crowd model, dithered fade (no blending); Sir
  Alaric's body is his own instance and fades with plain blending. The red HUD edge is a gradient texture with alpha.
  A Bone Hound's bite reuses the blast ring.
- The Dec 3 content batch (GDD §15.0 "Orb Shield and Soul Chains", "Radiant Inquisitor and Banner Bearer",
  "Movement relics") is all billboards and procedural effects, no models yet. Orb Shield's orbs are drawn through
  `Weapon.bodies()` around the necromancer's drawn (interpolated) position with a glow and a short orbit streak;
  a Soul Chains link is one FxEvents `ARC` drawn as a jagged procedural bolt (shape 4 in `shaders/fx.gdshader`,
  the same MultiMesh, 0.18 s, re-jagged once); holy ground and the banner's aura are HazardMarks types (`zone`,
  `aura`); ignitions, banner pulses, Eclipse Ward's bursts and the Shroud's bursts reuse the blast ring.
  Screenshots (xvfb, staged with the debug cheats, the enemies made tough so they live to be seen):
  `docs/models/content_orb_shield.png`, `content_eclipse_ward.png`, `content_soul_chains.png`,
  `content_chains_of_the_damned.png`, `content_radiant_inquisitor.png`, `content_holy_ground.png`,
  `content_banner_bearer.png`, `content_card.png`. Known: the Banner Bearer's haste is an extra step toward the
  necromancer, not a speed change, so it stacks with slows; Radiant Inquisitors often die to a strong Shadow
  Bolt (20 m) before they come within their 16 m throw (a forced Shadow Bolt run on seed 1 saw 29 and no zone);
  the orbs pass over enemies while the necromancer is near a hop's apex (they ride his height).
- Enemies seek in a straight line; the GDD §13 flow field waits for obstacles.
- The slide lines top out near 48 m/s (horizontal); taller lines barely help against the speed drag,
  so 55-60 m/s would need a Grave Step boost mid-line or a movement change (not done: movement is frozen).
- The generator places 16-18 of the stage row's 19 features on most seeds (the long ones crowd the
  disc); it skips what does not fit. A half-pipe's speed comes from its descent: the motor has no pumping.
- Atmosphere costs (GDD §15.0 "Atmosphere and a finished world"; xvfb + Mesa llvmpipe, 1280×720, bot run, wall-clock
  frame times, software rendering so pessimistic and fill-bound): empty scene 75 ms before → 81-83 ms on Low → 107-116
  ms on Full (84 → 83 → 113 draw calls); 250 enemies 124-126 → 129-134 → 155-167 ms (124 → 123 → 168 draw calls).
  Almost all of Full's cost is the directional shadow map (2048 px over 45 m; the motes and mist sheets are within
  noise), so the Web build has no shadow map even on Full (`AtmosphereData.SHADOWS_WEB`, not measured on a real GPU).
  The Web export runs in headless Chromium (SwiftShader) with no console errors. The fog is clearer near the camera
  than the old exponential fog (none to 55 m), so clutter props, still cut at 100 m (`MD.PROP_RANGE`), can pop in the
  distance. The sky's clouds drift very slowly; there are no worn paths along the flow lines, no world-space light
  shafts and no cloud shadows. The half-pipes' mist is mostly the ground tint (their floors are wide and on a
  descent); the sheets gather in bowls and at the features' feet.
- `--shot=FILE.png [--shot-cam=x,y,z,tx,ty,tz] [--shot-nofog] [--shot-ride=x,z,heading,speed] [--shot-after=S]`
  saves one rendered frame and quits (documentation screenshots, `scripts/view/shot_tool.gd`). `--shot-every=S` saves a
  frame every S s while the stage boss lives (named by stage time and the newest strike), `--shot-boss-hp=F` drops the
  arriving boss to F of its HP (a later phase), `--shot-god` keeps the necromancer alive; the `docs/models/boss_*.png`
  frames came from `-- --stage=2 --boss-at=1 --shot-god --shot-boss-hp=0.45 --shot=v.png --shot-every=0.3 --shot-after=30`.
- `--character=ID` plays that character (autotest and view runs; locks ignored). `--shot-menu=title|characters|ossuary|
  quests|codex|cards|results` (with `--shot=FILE.png`) stages an in-memory save (never written) and shoots that screen.
  Codex entries and lifetime totals are recorded only when a run ends (quitting mid-run through the debug menu records
  nothing). The Bone Oracle's portrait is used as is; the Houndmaster's is the first game's Moon Huntress.
- Menus are the title screen, the Arsenal, the Ossuary, Quests, Codex, the character choice, Settings, the results panel and the debug overlay; no pause menu (Settings in
  a run is reached through the debug menu). The save holds the unlock and quest state, Soul Ash, the Ossuary, the Codex, the character and the settings. Sounds are not panned
  (only quieter with distance); a sound's choice of sample is a first pick made without listening (every value is a
  row in `sound_data.gd`). The corrupt-settings self-check prints a second expected ConfigFile parse ERROR. The title screen has a plain background (no 3D scene behind it). The corrupt-save
  self-check makes the engine print one expected ConfigFile parse ERROR (labelled in the output).
- The clutter is built once for the whole disc at startup (none on faces steeper than grade 0.55, no props on
  features). Terrain: 119k triangles at 2 m quads over the disc and a 24 m skirt (45k on the old square);
  terrain + clutter build in ~0.5-0.8 s under xvfb (0.88 s before, normals now come from the samples).
- The ten later summon classes (Dec 5, Dec 7) are billboards only (no models yet: the model batch comes later). A
  mage's orb lands where it was aimed (led by the pack's walk); a leap, dive or bomb re-aims at the landing, but
  only near its mark, so a pack that fled or died there wastes it (the freeze is instant). The Crypt Gargoyle's dive tests 3D distance, so it would reach fliers at height,
  but no flier exists yet. The Frost Wraith's ice is the SlowList's 95% slow (never a full stop, so the speed can be
  given back), and frozen enemies still hurt on contact. Synergy bonuses are damage and interval multipliers only.
  The Banshee's weakness covers an enemy's contact and its bolts only (a boss's slams and the holy ground are not
  weakened). Charmed enemies walk straight at their victim (no flow field, like every enemy) and may still be hit by
  your other weapons; the Bound Succubus never charms a kind with its own behaviour kit. The shared weapon-heal
  ceiling is spent even when a heal finds you at full health.
