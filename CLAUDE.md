# CLAUDE.md: Necropathy 2

Guidance for Claude Code (and any agent) working in this repo. Read this first, then `README.md`
(how to run, the architecture, the autotest) and `docs/GDD.md` (the design).

## What this is

**Necropathy 2** is a 3D third-person horde survivor with momentum movement, the sequel-in-spirit
to Necropathy ("N1", the 2D game). Godot **4.3**, **GDScript**, GL Compatibility renderer,
billboard pixel sprites in a 3D world, desktop and desktop Web. M0 (the movement toy) is accepted;
the repository holds **M1** (GDD §14, §15.0): the run on a ~500 m disc of skate-park terrain, pickups, level-up cards, 30 weapons, eight of them originals (levels to 50, tomes to 99) and
their evolutions (Ready: a coffin or an Evolution Altar; Mastered: a gold Evolve card), tomes through one stat path, the seeded map with its points of interest (Soul
Fonts, coffins, grave mounds, the Boss Gate) and 40 relics, three stages played one after another (Act I:
the Graveyard, the Crimson March, the Sanctum; a portal after each boss; `StageData` rows), the Covenant's kinds (the Radiant Inquisitor's holy ground, the Banner Bearer's aura) with elites, the
Cathedral Guardian miniboss, Sir Alaric, the Reckoning, the HUD and the bot, plus a title screen, the
Arsenal and a save of achievement unlocks (`SaveGame` is the only thing that touches `user://`; the sim
sees only the plain `Sim.blocked` set). The eight current weapons are the originals (owner: no more
originals); every weapon added later is unlockable and switchable (a row in `unlock_data.gd`). Add content as described
in `docs/m1/EXTENDING.md` (new files plus a data row, no shared-file rewrites). The bot's survival
is a crash check: never tune game numbers to it (owner decision, GDD §15.0).

## Sources of truth

- `docs/GDD.md` is the design doc. **Section 15.0, "Resolved Decisions", overrides everything
  else in it.** When you make a design decision the GDD does not cover, append a row to §15.0
  and mark any open question it answers as resolved.
- `README.md` covers running, controls, the architecture tree, the autotest and known limitations.
  Keep both in sync with changes.

## Non-negotiable conventions (carried over from N1)

1. **Document everything.** Every script starts with a header comment explaining its role. **Every**
   member variable, constant and exported field has a comment saying what it is, with units and
   ranges. This is a standing requirement from the project owner. Non-obvious logic gets comments.
2. **Data-driven numbers.** All tunable values live in `scripts/data/*.gd`, with no logic there.
   Tag each one `# GDD §N` (taken from the GDD) or `# TUNING (not in GDD)`. Never hard-code
   balance numbers in logic scripts. When you change a GDD value, say so in its comment.
3. **Static typing** in all GDScript. Alias data classes with `preload(...)`, not the class name
   (a class-name constant fails on a fresh import).
4. **Single paths.** `Sim.damage_enemy()` is the one path for damage to enemies and for kills;
   `Sim.damage_player()` for damage to the necromancer; `RunStats.add()` for every stat modifier;
   `Arsenal.step()` is the one weapon dispatch; `Ground.height()` / `normal()` is the one answer to
   "where is the ground". Movement (`movement_data.gd`, `necro_motor.gd`) is owner-accepted, walls
   included (see the pillars): do not change how it feels.
5. **Determinism.** The simulation is deterministic per seed: one seeded `RandomNumberGenerator`
   in `Sim`, no wall-clock time, no unseeded RNG, no instance IDs, no dictionary-order dependence
   in gameplay. Pooled slots carry a `gen` counter; check it on stored references.
6. **Simulation separate from view.** `scripts/sim/` ticks at a fixed 60 Hz on plain data and
   never reads `Input` or nodes; the view (`scripts/view/`) only reads it and hands it a
   `PlayerInput`. **No engine physics** for the player or enemies (GDD §13, §15.0).
7. **Autotest friendliness.** New systems must run headless and must not break `--autotest`. Add a
   summary line for each new system.
8. **Commits** must not mention model identifiers.

## Commands

```bash
godot --headless --import                                  # must print no SCRIPT ERROR / ERROR: / WARNING:
godot --headless -- --selfcheck                            # movement asserts, exit 1 on failure
godot --headless --fixed-fps 60 -- --autotest --seed=N     # the 10:00 depth + up to 4:00 of the Reckoning, ~60-90 s
#   options: --seconds=S (shorter run), --weapons=a,b / --tomes=a,b (always offered, no others; the bot takes only these)
#            --evolve-at=T (evolves every Ready weapon from T s; in play coffins, altars and Evolve cards do it)
#            --altar-at=T (starts an Evolution Altar's challenge T s into each stage: its crash check)
#            --boss-at=T (opens the Boss Gate at T s: Sir Alaric arrives, the bot fights him)
#            --god (the necromancer cannot be hurt: measures a whole run's level and card pacing)
#            --stages=N (play N stages, taking each portal; default 1) / --stage=N (start on stage N with a mid-run build)
```

**"Done" means:** the import is clean; the self-check passes; the autotest exits 0 with
`stuck_units=0 nan_ticks=0`; the same seed prints the same summary twice (ignore the `perf` line).
The machine usually has 4 cores: run at most 4 Godot processes at once.

## Design pillars to preserve (GDD §1, §15.0)

- **Speed comes out of the physics** (owner decision): bunny-hops and ramp slides emerge from
  `NecroMotor`, never from scripted boosts. A Grave Step ending into a slide keeps the dash's own
  velocity (owner decision Nov 30, 2026); that is conservation, not a boost.
- **Walls are not ground** (owner decision Dec 4, 2026): past grade 0.8 ground blends into a wall
  (fully at 0.95). There the necromancer slides whatever is held, cannot jump (or re-jump, or coyote
  jump), and rising speed above `RISE_SOFT_CAP` bleeds off as in the air: momentum carries him up, a
  wall never holds him. Build every face meant to be ridden up under `MapData.RIDE_GRADE` 0.55. The map
  is a disc from a `StageData` row; place things through `MapGen._spot()` and clamp with
  `Ground.clamp_inside()` / `clamp_floor()`, never a square bound.
- **Speed effects are view-only** (FOV, camera, streaks, ground detail, clutter in `scripts/view/`,
  numbers in `view_data.gd`): they must never change a seed's autotest summary. No shader may read
  the screen (it crashed phone browsers in N1).
- **Ghosts track with the player**: a ghost is a post offset and a timer, not a body. Ghosts cannot
  be hurt and block nothing; range is measured from the necromancer. The follow lag is view-only.
- **Enemies always advance** on the player.
- **One weapon per shape**; billboard art for now.
