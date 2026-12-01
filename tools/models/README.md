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
