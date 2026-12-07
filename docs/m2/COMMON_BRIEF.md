# M2 content waves: rules every agent follows

The owner (Dec 5, 2026): "Alright, start adding all the content that we decided on at the beginning, even
without models, we can do a huge model gen job at the end". "The beginning" is this GDD's version 1 scope
(sections 5-10 and the M2 / M3 rows of section 14). Several agents work at once, each in its own git worktree
on its own local branch; the lead merges. Read this file, then `CLAUDE.md`, `README.md`, `docs/GDD.md`
(the sections for your area and all of §15.0, which overrides the rest) and `docs/m1/EXTENDING.md`.

## Setup
- Make your worktree from `claude/vigilant-tesla-eri77r` as your brief says, run `godot --headless --import`
  there once (Godot: `/home/user/tools/godot/Godot_v4.3-stable_linux.x86_64`), and work only there.
- **At most ONE Godot process at a time** (three agents share four cores). Autotests take 1-2 minutes each:
  run the few that matter, not batches.
- **Do not run `git commit`** (wave 2 rule: in wave 1 the permission system refused agents' commits). Leave
  your finished work uncommitted in your worktree; the lead reviews, commits and merges it. **Do not push, do
  not merge, do not touch the main checkout or another worktree.** Never run `rm` on a path built from a shell
  variable. Send nothing to outside services.
- Wave 1 is merged: 19 weapons now (the six M2 spells and five M2 classes are in `weapon_data.gd`), three army
  synergies (`synergy_data.gd`), and the meta layer (Soul Ash, 65+ quests in `quest_data.gd`, the Ossuary,
  four characters, the Codex, save version 2). Read their §15.0 rows and reuse their helpers (`PackFinder`,
  `GhostAim`, `BleedList`, `SlowList`, `Weapon.marks()`, `SummonClass.ghost_pos()`, `Quests.counters()`).

## Conventions (non-negotiable, from CLAUDE.md)
Header comment per script; EVERY variable and constant commented with units and ranges; all numbers in
`scripts/data/*.gd` tagged `# GDD §N` or `# TUNING (not in GDD)`; static typing with preload aliases;
deterministic sim on the seeded RNG (no wall clock, no unseeded RNG, no dictionary-order dependence); sim
(`scripts/sim/`, plain data, 60 Hz) separate from view; single paths (`Sim.damage_enemy()`,
`Sim.damage_player()`, `RunStats.add()`, `Arsenal.step()`, `Arsenal.evolve()`, `Ground.height()`,
`Unlocks.offerable()`, `SaveGame` alone touches `user://`); walls are not ground; clamp with
`Ground.clamp_inside()` / `clamp_floor()`; place map things through `MapGen._spot()` / `PoiGen`.

## Merge-friendliness (three branches will be merged by hand)
- New content = **new files plus rows appended at the END of data tables**. Do not reorder, reformat or
  rename existing rows, constants or functions in shared files. Keep edits to shared logic files small and local.
- In `selfcheck.gd` add your checks as new functions at the end and one call line each at the end of `run()`.
- In `README.md` and `docs/GDD.md` append (a §15.0 row per decision, at the end of the table); do not rewrite
  existing paragraphs unless they are now false, and then change only the false words.
- Report every shared file you touched and how.

## Owner decisions that bind all content
- **Never tune game numbers to the bot.** Its survival is a crash check. Balance on paper against existing
  content (read the data comments: damage per second at Lv 1 / mid / Lv 8) and say what you aimed at.
- **The eight current weapons are the originals** (always offered, never switchable). **Every weapon added
  now is unlockable (a row in `unlock_data.gd`) and switchable in the Arsenal.** Give each new weapon an unlock
  condition from the condition types that exist (add a simple new counter type only if needed); keep the
  conditions varied and reachable. The autotest and self-check play with everything unlocked. The debug menu's
  "Unlock all" exists for the owner's testing.
- **One weapon per shape**: each weapon's attack must read as one clear motion (the owner's praise went to the
  warriors' slash and the hounds' pounce). Ghost classes: a small squad that holds its posts (a ghost is a post
  offset and a timer, never a free body; ghosts cannot be hurt and block nothing), bounded counts.
- Weapons level to 50 (hand-written Lv 2-8 table, then a `beyond` list with limits); every weapon has an
  evolution (Ready at Lv 8 + its paired tome Lv 5; Mastered at Lv 15 + tome Lv 10) and a paired tome among the
  existing twelve (never the Tome of the Shade unless the design demands it). Recipes are discovered: the
  evolved form is not named on cards before it is reached.
- Movement and the camera are owner-accepted: do not change them. Enemies always advance on the player.
- **Art: billboards and icons from the first game's pixel art** at `/home/user/Vampire-Survivors-Clone-Lol/assets/`
  (same owner; it has sprites and icons for almost everything in the GDD's tables). Copy unchanged, list each
  source in the README. 3D models come later in one batch: do not make models. Effects through the existing
  pooled single-draw-call `WorldFx` (add shapes there if needed); sounds from the existing samples
  (`sound_data.gd` rows). No screen-reading shaders, no GPUParticles, no engine physics.
- Everything headless-safe; an autotest summary line or entries per new system; cards, HUD icons, the Arsenal,
  the debug menu lists (built from data) and the Codex-facing names all show the new content.

## Done means (in your worktree)
1. `godot --headless --import` prints no SCRIPT ERROR / ERROR: / WARNING:.
2. `godot --headless -- --selfcheck` passes, with assert-based checks for each new hit test or rule.
3. `godot --headless --fixed-fps 60 -- --autotest --seed=1` exits 0 with `stuck_units=0 nan_ticks=0`, twice
   with the same summary (ignore `perf`); plus one run per new weapon (`--weapons=<id> --seconds=240`) and one
   evolved (`--weapons=<id> --tomes=<pair> --evolve-at=120 --seconds=300`), or the equivalent for your area.
4. A screenshot per new thing under `xvfb-run` (staged with the debug cheats / `shot_tool.gd`), saved in
   `docs/models/` with a prefix your brief names; LOOK at each and fix what is plainly wrong (invisible, wrong
   height or scale, unreadable).
5. README, GDD and EXTENDING updated as above; the work left uncommitted for the lead.

## Report back
What you added (names, shapes, numbers, pairs, unlock conditions), the on-paper damage next to the existing
weapons', where each sprite came from, how each looks in its screenshot (honestly), the checks, the shared files
touched, what you left out.
