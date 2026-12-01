"""Renders a contact sheet of a rigged character's walk: docs/models/<NAME>_walk.png.

Run:  NAME=necromancer HEIGHT_M=2.0 ./run.sh render_walk_sheet.py     (imports assets/models/<NAME>_rigged.glb)
Steps the `walk` action through FRAMES evenly spaced frames and renders each (top row: three-quarter front; bottom row:
from behind, like the game camera), stitching them side by side.  The camera follows the hips so any drift would show.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_previews as rp  # noqa: E402
from common import *  # noqa: E402,F401

# Character name (file stem is <NAME>_rigged).
NAME: str = os.environ.get("NAME", "necromancer")
# Figure height (metres), sets the camera distance and target.
HEIGHT_M: float = float(os.environ.get("HEIGHT_M", "2.0"))
# Action to render (env ACTION; `walk` or `slash`) and the output suffix (the file is <NAME>_<SUFFIX>.png, default the action name).
ACTION: str = os.environ.get("ACTION", "walk")
SUFFIX: str = os.environ.get("SUFFIX", "walk" if ACTION == "walk" else ACTION)
# Number of frames in the sheet.
FRAMES: int = 6
# Camera azimuths (degrees from the model's front) of the two rows: three-quarter front, back.
AZIMUTHS: tuple = (35, 180)
# Size of each cell (pixels).
CELL: int = 400


def main() -> None:
    from PIL import Image
    rp.reset_scene()
    rp._import(NAME + "_rigged")
    rp._setup(CELL, CELL)
    bpy.context.scene.display.shading.color_type = "TEXTURE"
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    act = bpy.data.actions[ACTION]
    arm.animation_data.action = act
    f0, f1 = act.frame_range
    print("animation", act.name, f0, f1, "fps", bpy.context.scene.render.fps)
    sheet = Image.new("RGB", (CELL * FRAMES, CELL * len(AZIMUTHS)))
    tmp = os.path.join(rp.OUT_DIR, f"_walk_{NAME}.png")
    dist = (HEIGHT_M * 0.62 + 0.2) / math.tan(math.radians(28 / 2)) + 0.5
    for r, az in enumerate(AZIMUTHS):
        for i in range(FRAMES):
            bpy.context.scene.frame_set(int(round(f0 + (f1 - f0) * i / FRAMES)))
            hip = arm.matrix_world @ arm.pose.bones["Hip"].head
            rp._shoot(tmp, Vector((hip.x, hip.y, HEIGHT_M * 0.5)), dist, az, 10, 28)
            sheet.paste(Image.open(tmp), (i * CELL, r * CELL))
    os.remove(tmp)
    sheet.save(os.path.join(rp.OUT_DIR, f"{NAME}_{SUFFIX}.png"))


main()
