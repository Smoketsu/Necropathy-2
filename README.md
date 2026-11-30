# Necropathy 2

A 3D third-person horde survivor in Godot 4.3 (GDScript, GL Compatibility). The design is in
[`docs/GDD.md`](docs/GDD.md). This repository currently holds **M0, the movement toy** (GDD §14):
a grey-box world with ramps, the necromancer's momentum simulation, a ring of 10 Warrior ghosts,
Shadow Bolt, fodder enemies and a bot. It answers two questions: are bunny-hopping and ramp slides
fun, and does a ghost host that only strikes near you feel like an army?

![The bot mid-run in the Web build](docs/m0/web_bot_run.png)

## Running

Godot 4.3-stable is expected at `godot` on the path (cloud sessions:
`/home/user/tools/godot/Godot_v4.3-stable_linux.x86_64`).

```bash
godot --headless --import                          # parse / import check: must print no errors
godot                                              # play (opens scenes/main.tscn)
godot -- --bot                                     # watch the autotest bot play in the 3D view
godot --headless -- --selfcheck                    # movement asserts; exit code 1 on any failure
godot --headless --fixed-fps 60 -- --autotest --seed=1 [--seconds=180]
```

Death resets the run (M0 has no menus).

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move (camera-relative) | WASD | Left stick |
| Camera | Mouse (click to capture, Esc frees it) | Right stick |
| Jump; hold to bunny-hop | Space | A |
| Slide (gains speed downhill) | Ctrl or C | B |
| Grave Step (dash, i-frames) | Shift | RB |
| Dash-slide: keep Grave Step's speed | Hold slide as the dash ends (or press it within 0.1 s) | Hold B |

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
  host_data.gd                      GDD §4 ghost host and the Warrior
  combat_data.gd                    Shadow Bolt, fodder, spawning, stuck check
  world_data.gd                     hills and the six ramps
  view_data.gd                      camera, sprite scale, colours, fog
scripts/sim/                        the simulation (headless)
  ground.gd                         height(x, z) / normal(x, z): the world as a pure function
  necro_motor.gd                    the necromancer's momentum simulation
  player_input.gd                   one tick of intent (from the view or the bot)
  enemy_swarm.gd                    fodder as arrays: spawn ring, seek, separation, recycling
  spatial_hash.gd                   grid on the ground plane, rebuilt every tick
  ghost_host.gd                     ring posts and strike timers; ghosts have no position of their own
  shadow_bolt.gd                    the homing auto-cast bolt
  sim.gd                            owns all of it; damage_enemy() is the one damage path; run stats
  bot.gd                            visits the ramps: hop-chains up (dash-sliding when far), slides down, jumps off
scripts/test/autotest.gd            fixed-length headless run, summary lines, exit code
scripts/test/selfcheck.gd           asserts the GDD §3 movement claims
scripts/view/main.gd                terrain mesh, orbit camera and its speed effects, MultiMesh billboards, HUD
scripts/view/clutter.gd             hashed ground clutter (one MultiMesh per sprite), decoration only
scripts/view/speed_streaks.gd       additive wind lines at the screen edges
scripts/view/input_setup.gd         the input map, added at startup
shaders/                            upright billboard, additive soul-teal ghost and terrain (checker + fine detail) shaders
assets/sprites/                     N1 sprites: necromancer, Warrior, Covenant recruit, Shadow Bolt; clutter/ grass, bones, graves
```

## The autotest

`--autotest` runs the bot for 180 s of game time (no view, as fast as the machine allows) and
prints a summary between `summary begin` and `summary end`. The same seed prints the same summary;
the `perf` line after it is wall time and varies. Exit code 0 means no NaN position and no stuck
unit (an enemy far from the necromancer that walked under 1 m in 3 s, or the necromancer itself
standing still).

```
summary begin seed=1 seconds=180 ticks=10800
speed: top=… avg=…                       horizontal m/s (Grave Step's fixed dash speed excluded; a dash-slide's carried speed counts)
hops: chained=… best_chain=… grave_steps=… ramps_slid=…
grave_step_slide: carries=… peak=… last_after_2s=…   dash-slides, top speed in the 3 s after one, speed 2 s after the latest
kills: ghosts=… shadow_bolt=… total=… ghost_strikes=… bolts_cast=…
player: damage_taken=… deaths=… hp_end=… pos=(…)
enemies: peak_alive=… alive_end=…
health: stuck_units=… nan_ticks=…
summary end
```

## Web build

```bash
mkdir -p build/web
godot --headless --export-release "Web" build/web/index.html   # needs the 4.3 web_nothreads templates
cd build/web && python3 -m http.server 8765                      # then open http://localhost:8765/?bot
```

`?bot` in the URL lets the bot play. `build/` is git-ignored; nothing is published.

## Known limitations (M0)

- Enemies seek in a straight line; the GDD §13 flow field waits for obstacles.
- The ramps (14-20 m high) top a dash-slide out near 42 m/s; the 55-60 m/s lines the GDD's speed
  curve allows need taller or chained ramps.
- Running ignores slope steepness, so the steep backs of the ramps can be run straight up.
- No level-ups, XP, menus, audio, saves or map generation (out of scope for M0).
- The clutter is built once for the whole 300 m map at startup (~8,000 quads); a bigger map would
  want it built per chunk around the player.
