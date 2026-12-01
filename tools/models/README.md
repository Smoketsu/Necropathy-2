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
