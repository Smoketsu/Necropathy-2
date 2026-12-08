# Necropathy 2 procedural 3D models

Six models (necromancer, skeleton_warrior, covenant_recruit, sir_alaric, gravestone, coffin), each built by a Python script with Blender's `bpy` module (bmesh primitives, no hand-made
sources). Exports go to `assets/models/*.glb`, previews to `docs/models/*.png`. Not wired into the game yet.

Setup once (Python 3.13 or 3.11 has a wheel; 3.12 does not):

    python3.13 -m venv /home/user/tools/bpyenv3.13 && /home/user/tools/bpyenv3.13/bin/pip install bpy

Rebuild:

    cd tools/models
    python necromancer.py          # one model -> assets/models/necromancer.glb (also skeleton_warrior, covenant_recruit, sir_alaric, gravestone, coffin)
    xvfb-run -a python build_all.py            # every model + previews (previews need a GL context; xvfb-run gives one on a headless box)
    xvfb-run -a python render_previews.py sir_alaric lineup   # only some previews (Blender Workbench)

Files: `common.py` (primitives, materials, export), one script per model (palette and dimensions at the top,
every constant commented with units), `render_previews.py`, `build_all.py`.

Conventions: metres, feet at z=0, faces -Z in Godot (+Y in Blender), +Y up in the .glb, applied transforms. Each body part is its
own mesh node named after the part with its origin at the joint (shoulder, hip, knee...), flat-shaded with a few
flat materials, so the models can be rigged later. No rig or animation yet. The Skeleton Warrior is plain bone:
its in-game soul-teal translucent ghost look is a shader on top.

Primitives in `common.py`: `lathe` (surface of revolution with folds / ragged-hem `wobble`; limbs, robes, helmets, shields),
`limb`, `fist` (mitten hand), `box(bevel=)`, `prism` (extruded profiles: blades, boots, crests, hexagonal coffin), `cloth`
(folded hanging sheets: capes), `tube`, `sphere`, `place`. Previews: `<name>_front/_back/_side.png`, `lineup.png` (true scale),
`lineup_small.png` (game-like view from above and behind, a 1.8 m figure about 110 px tall, green ground).
`run.sh script.py` wraps a script in `xvfb-run` with the venv python path used here.

## Tripo route (characters, Dec 2026)

The four characters are also made with Tripo from painted concept images (see GDD §15.0, the models row). Raw downloads
(40-80 MB) stay untracked in `art_source/tripo/`; the concept PNGs and the reduced `assets/models/*_tripo*.glb` are committed.

    python3 tripo_generate.py ../../art_source/tripo/<name>_concept.png ../../art_source/tripo/<name>_raw.glb   # one generation, 40 credits
    RAW=<name>_raw.glb OUT=<name>_tripo.glb HEIGHT_M=1.85 TARGET_TRIS=3500 TEX_PX=512 ./run.sh reduce_tripo.py   # Blender reduction
    ./run.sh render_tripo_lineup.py      # front/back/side of the new ones, lineup_tripo.png, lineup_tripo_small.png
    ./run.sh render_tripo_compare.py     # Necromancer: scripted vs pixel-fed vs concept-fed (necromancer_compare*.png)

Animation-ready (rigged, walking in place): `tripo_rig.py <generation_task_id> art_source/tripo/<name>_walk_raw.glb` runs
`POST /v3/animations/rig` {input: task id, model: v3.0-20260909, rig_type: biped, spec: tripo} (25 credits; the free
`POST /v3/animations/rig-check` answers {riggable, rig_type} first), then `POST /v3/animations/retarget` {input: rig task id,
animation: "preset:walk", animate_in_place: true} (10 credits; the price of a multi-animation call is not stated, so one
animation per call). `reduce_tripo_rigged.py` (env RAW / OUT / HEIGHT_M / TARGET_TRIS / TEX_PX / WELD_M) then reduces it:
staged collapse decimation (vertex groups = skin weights survive), twist / share / face bones folded into their parent
(78 -> 53 bones; fingers are kept because the held weapon is skinned to them), one clean looping `walk` action (the last key
repeats the first, 56 frames at 24 fps = 2.333 s, hip sway under 2 mm), exported as `assets/models/<name>_rigged.glb`.
`render_walk_sheet.py` (env NAME, HEIGHT_M) writes `docs/models/<name>_walk.png` (three-quarter front on top, from behind below).
Raw rigged downloads are 50-80 MB and stay untracked in `art_source/tripo/`. Tripo's front is +X in Blender, so the reduction yaws
90 degrees to face -Z in Godot. Gotcha: the weld distance matters (the Recruit stalls at 2,200 triangles with 0.0003, reaches
1,500 with 0.00025).

Footman and the Skeleton Warrior slash: `footman_rigged.glb` (1,487 triangles, 256 px, 1.8 m from the enemy data; the weld
distance had to be 0.0002, 0.0003 stalled at 3,100 and 0.00025 at 2,000) is the Recruit's recipe. The slash is Tripo's v3.0 biped
`preset:slash` (listed beside walk, idle, run, dive, climb, jump, shoot, hurt, fall, turn; an invalid name makes the API point to
the docs page), retargeted on the Skeleton Warrior's existing rig task (10 credits) with
`python3 tripo_rig.py rig:<rig task> skeleton_warrior_slash_raw.glb preset:slash`, then folded in as a second action by
`reduce_tripo_rigged.py` with env `EXTRA_RAW=skeleton_warrior_slash_raw.glb EXTRA_NAME=slash EXTRA_START=21 EXTRA_END=117`. The
preset is a long two-handed overhead chop (158 source frames): the trimmed clip is 4.0 s, the hit is at 1.25 s, the rest is recovery
to an upright pose. `render_walk_sheet.py` takes `ACTION=slash` (sheet `skeleton_warrior_slash.png`).

## Scripted world props (Dec 2026)

Every world object and pickup the game still drew as a billboard, except tiny ground clutter, now has a scripted model in
`assets/models/props/<name>.glb` (`props_graveyard.py`, `props_unique.py`, helpers in `props_common.py`; rebuild with
`./run.sh props_graveyard.py [name]`, `./run.sh props_unique.py [name]`, previews `./run.sh render_props.py [lineup|small|<name>]`,
or all of it with `build_all.py`). Look: hand-painted, slightly chunky, flat-faceted. Every part's colour is baked into vertex
colours (darker toward the ground, lighter on up-facing faces, a deterministic speckle), all parts are joined into ONE mesh with ONE
material (`prop`, vertex colours, no texture); parts named `glow_*` become a second mesh with an emissive material of their own (soul-teal
water and gems, the coffin's violet gem) so the game can drive the glow. Metres, origin at the middle of the footprint on the ground,
front on +Y in Blender (-Z in Godot). Sizes follow the billboards (1 sprite px = 0.036 m, pickups x1.6).

| Object | File | Triangles | Size m (w x depth x h) | Replaces |
|---|---|---|---|---|
| Gravestone, rounded with a cross | `gravestone_round.glb` | 149 | 1.30 x 1.25 x 1.17 | `clutter/gravestone_s.png` (0.86 x 1.15) |
| Grave cross (celtic ring) | `gravestone_cross.glb` | 209 | 1.18 x 1.01 x 1.57 | `clutter/grave_cross_s.png` (0.94 x 1.5) |
| Broken gravestone | `gravestone_broken.glb` | 171 | 1.25 x 1.01 x 0.99 | a third look for `gravestone_s` |
| Standing stone | `standing_stone.glb` | 126 | 0.99 x 0.90 x 1.19 | `clutter/standing_stone_s.png` (0.65 x 1.19) |
| Dead tree, two mirrored variants | `dead_tree_a.glb`, `dead_tree_b.glb` | 273 each | 1.2 x 0.75 x 2.47 | `clutter/dead_tree.png` (1.31 x 2.43) |
| Grave mound (soul-teal crystals) | `grave_mound.glb` | 251 | 1.35 x 1.26 x 0.91 | `objects/grave_mound.png` (1.4 x 1.4) |
| Coffin, closed | `coffin.glb` | 272 | 0.86 x 1.75 x 0.72 | `objects/coffin.png` (1.08 x 1.44) |
| Coffin, open (lid leaning aside) | `coffin_open.glb` | 248 | 1.54 x 1.75 x 0.78 | none (the game removes a used coffin; spare) |
| Soul Font | `soul_font.glb` | 1,144 | 3.22 x 3.03 x 2.52 | `objects/soul_font.png` (3.2 x 3.3) |
| Boss Gate | `boss_gate.glb` | 886 | 4.15 x 2.73 x 3.97 | `objects/boss_gate.png` (4.0 x 4.0) |
| Soul crystal pickup | `soul_crystal.glb` | 24 | 0.58 x 0.50 x 0.69 | `pickups/xp_crystal_s.png` |
| Gold coin pickup | `gold_coin.glb` | 52 | 0.51 x 0.50 x 0.09 | `pickups/gold.png` |

Not modelled, left as billboards: grass tufts (3 kinds, flat and tiny, ~39% of all cells), skulls and bones (flat decals under 0.7 m
that the camera sees from above). The coin lies flat (spin it in the view); the Boss Gate's door faces -Z in Godot, so rotate it
toward the approach; its back is plain rock. The first-pass `gravestone.glb` and `coffin.glb` in `assets/models/` are kept untouched.
Triangle budgets: decor under 300, set pieces under 1,200, pickups under 60.

## Self-rig test (Dec 2026): rigging a static Tripo mesh for free

`self_rig.py` gives a static Tripo mesh (default: `covenant_recruit_tripo`) the 53-bone skeleton of a rigged donor (`footman_rigged`), skin weights and the donor's `walk`, then `selfrig_anims.py` authors `attack` (0.42 s one-handed horizontal swing of the weapon hand) and `idle` (2 s loop) by script. Output (a test, not under `assets/`): `docs/models/selfrig/covenant_recruit_selfrig.glb`; sheets `walk_compare.png` (Tripo's rig on the top row of each pair, ours below), `attack.png`, `idle.png` from `render_selfrig.py`. Run: `ORACLE=covenant_recruit_rigged ./run.sh self_rig.py` (ORACLE only prints the joint error against Tripo's own rig) then `./run.sh render_selfrig.py [metric]`. About a minute, no credits.
Binding results on the Recruit: bone heat fails ("failed to find solution", every vertex unweighted: the mesh is open and split along UV seams), envelope weights leave 1,082 of 1,775 vertices unweighted, donor weight transfer works (nearest surface of the warped donor, gated by bone distance, smoothed, 4 influences). Tear metric (worst / 99.5th percentile stretch of neighbouring vertices over the walk): Tripo 3.00 / 2.75, ours 3.41 / 2.03.

## Authored `idle` and `attack` for the five characters (Dec 2026)

`author_char_anims.py NAME --write` (NAME: skeleton_warrior, covenant_recruit, footman, sir_alaric, necromancer) adds `idle` and `attack` beside `walk` in `assets/models/<NAME>_rigged.glb`. The poses come from `charanim.py` (named parameters in world axes, analytic two-bone IK for arms and legs so the feet stay planted, a weapon hand aimed along the held item's axis, a two-handed grip that blends on) and the per-character numbers in `charanim_specs.py`; every frame is keyed. `glb_splice.py` appends the two animations to the ORIGINAL file's binary chunk (source: git revision `BASE_REV`), so the mesh, skin, textures, `walk` and the Skeleton Warrior's `slash` keep their bytes; `python3 glb_splice.py check <file> <reference>` re-reads both and reports it. Sheets: `render_char_anims.py` reads the exported files back (`docs/models/anim_<name>_attack.png` / `_idle.png`).
| Character | attack | length | hit | idle |
|---|---|---|---|---|
| Skeleton Warrior | one-handed horizontal slash, right to left | 0.50 s (12 frames) | 0.208 s | 2.42 s |
| Covenant Recruit | spear thrust along the facing | 0.50 s | 0.208 s | 2.42 s |
| Footman | sword stab from behind the shield | 0.50 s | 0.208 s | 2.42 s |
| Sir Alaric | two-handed overhead hammer slam | 1.00 s (24 frames) | 0.708 s | 3.00 s |
| Necromancer | one-handed cast (free hand, staff stays planted) | 0.33 s (8 frames) | 0.167 s | 3.00 s |
All clips are 24 fps, start and end on the rest pose; the idles loop exactly (last key = first).

### Necromancer `slide` (Dec 2026)
`./run.sh author_char_anims.py necromancer --slide --write` adds a looping `slide` (1.00 s, 24 frames + the closing key) to `assets/models/necromancer_rigged.glb` beside `walk`, `idle` and `attack` (spliced from git revision `f3a8b53`; the three existing animations verify byte-identical with `glb_splice.py check`). The numbers are `SLIDE` in `charanim_specs.py`. Hips drop 0.46 m (0.88 m at rest, 0.41-0.44 m in the slide; the model origin stays at ground level and the feet stay on the ground, ankle height 0.12-0.13 m), right leg out in front, left leg folded under, torso leaned back, head up, staff trailing at the left, free hand low; the loop is a sway, a hip shudder and a few centimetres of staff bob. The staff shaft is skinned 91% to the left FOREARM (only its lower end to the hand), so the slide moves forearm + hand as one rigid piece (`rigid: forearm` in `charanim.py`; the offset parameters then move the elbow). Sheet: `render_char_anims.py --slide` -> `docs/models/anim_necromancer_slide.png` (behind-above, three-quarter front, side).

## The Act I roster batch (Dec 2026)

Concept (OpenAI image, the unit's pixel sprite + the Footman concept as style anchor: `make_concept.py`, rows and prompts in `batch_units.py`) -> one Tripo generation (40 credits each, `tripo_generate.py`; `batch_run.py gen`) -> `reduce_tripo.py` (env WELD_M now works) -> free `self_rig.py` (donor `footman_rigged`, or `sir_alaric_rigged` for the big ones; env NOITEM=1 when there is no tall held item, SMOOTH_R=0.06 for sparse 2,500+ triangle meshes) with the generic `attack` / `idle` of `selfrig_anims.py` -> `assets/models/<unit>_rigged.glb` -> `render_unit.py` sheet `docs/models/unit_<unit>.png` (walk front / back, attack, idle). `batch_run.py proc <units>` does the middle steps. Ledger: `docs/models/tripo_ledger.csv`. In-game: `--shot=FILE --shot-kinds=a,b` stages three of each enemy kind (shot_tool.gd), `--shot-class=` the summons.
| Unit | Result |
|---|---|
| purifier (+ elite_purifier reuse) crossbowman templar zealot acolyte shieldbearer banner_bearer censer_angel | made, baked crowds |
| inquisitor (also the `executioner` at x1.15 and `radiant_inquisitor`) | made; the Radiant Inquisitor's own generation reduced to shards (halo + hood), so it reuses the Inquisitor |
| cathedral_guardian, vael, seraphine | made, skinned like Sir Alaric (Seraphine rigged on the Footman donor: the Alaric donor tore her gown) |
| archer mage mender rogue abomination gargoyle frost_wraith banshee powder_wraith | made, ghosts (the evolved forms are the same model, bigger and recoloured) |
| bound_succubus, spawn_of_the_deep, leviathan, bone_colossus, cathedral_horror | not generated (budget rule); concepts exist; bone_colossus / cathedral_horror are the abomination / gargoyle models recoloured |
Learned: tall flat halos make Tripo output that decimates badly (Radiant Inquisitor); weights smoothing needs SMOOTH_R scaled up for sparse meshes (the first guardian / abomination rigs crashed on an empty neighbour list); an item hand swings a spear or banner pole rigidly with the walk. Non-humanoids (spawn_of_the_deep, leviathan) would need a rigid hip-bob rig: not built.
