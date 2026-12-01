"""Renders a contact sheet of the rigged Necromancer's walk: docs/models/necromancer_walk.png.

Run:  ./run.sh render_walk_sheet.py
Imports assets/models/necromancer_tripo_rigged.glb (so it also proves the export loads and plays), steps the "walk"
action through FRAMES evenly spaced frames, renders each with a camera that follows the hips (following the hips, since the walk moves forward) and stitches
them side by side (top row from the front three-quarter, bottom row from the side).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_previews as rp  # noqa: E402
from common import *  # noqa: E402,F401

# Number of walk frames in the sheet.
FRAMES: int = 6
# Camera azimuths (degrees from the model's front) of the two rows.
AZIMUTHS: tuple = (35, 90)
# Size of each cell (pixels).
CELL: int = 400
# Model file stem.
NAME: str = "necromancer_tripo_rigged"


def main() -> None:
    from PIL import Image
    rp.reset_scene()
    rp._import(NAME)
    rp._setup(CELL, CELL)
    bpy.context.scene.display.shading.color_type = "TEXTURE"
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    act = bpy.data.actions[0]
    arm.animation_data.action = act
    f0, f1 = act.frame_range
    print("animation", act.name, f0, f1, "fps", bpy.context.scene.render.fps)
    tgt = Vector((0, 0, 1.0))
    sheet = Image.new("RGB", (CELL * FRAMES, CELL * len(AZIMUTHS)))
    tmp = os.path.join(rp.OUT_DIR, "_walk_cell.png")
    for r, az in enumerate(AZIMUTHS):
        for i in range(FRAMES):
            bpy.context.scene.frame_set(int(round(f0 + (f1 - f0) * i / FRAMES)))
            hip = arm.matrix_world @ arm.pose.bones["Hip"].head  # the walk has root motion: follow the hips
            rp._shoot(tmp, Vector((hip.x, hip.y, 1.0)), 5.2, az, 10, 28)
            sheet.paste(Image.open(tmp), (i * CELL, r * CELL))
    os.remove(tmp)
    sheet.save(os.path.join(rp.OUT_DIR, "necromancer_walk.png"))


main()
