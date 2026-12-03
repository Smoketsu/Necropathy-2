"""Contact sheets of the `idle` and `attack` actions READ BACK from assets/models/<name>_rigged.glb (so they prove the exported file).

Run:  ./run.sh render_char_anims.py [NAME ...]    (default: all five characters)
Writes docs/models/anim_<name>_attack.png and anim_<name>_idle.png: 3 rows (three-quarter front, from behind, from the side) of
frames spread over the clip, the attack's frames including its first, its hit moment and its last.
"""
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_previews as rp  # noqa: E402
from common import *  # noqa: E402,F401
from charanim_specs import SPECS  # noqa: E402

# Cell size (px), frames per row, azimuths (deg from the front) of the three rows.
CELL: int = 300
FRAMES: int = 8
AZIMUTHS: tuple = (35, 180, 90)


def sheet(name: str, action: str, frames_fn, views: tuple = None) -> None:
    from PIL import Image
    spec = SPECS[name]
    rp.reset_scene()
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODEL_DIR, spec["file"] + "_rigged.glb"))
    rp._setup(CELL, CELL)
    bpy.context.scene.display.shading.color_type = "TEXTURE"
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    act = {a.name.split(".")[0]: a for a in bpy.data.actions}[action]
    arm.animation_data.action = act
    for t in arm.animation_data.nla_tracks:
        t.mute = True
    f0, f1 = act.frame_range
    frames = frames_fn(int(round(f0)), int(round(f1)), spec)
    views = views or tuple((a, 10) for a in AZIMUTHS)
    img = Image.new("RGB", (CELL * len(frames), CELL * len(views)))
    tmp = os.path.join(tempfile.gettempdir(), "_char_anim_%d.png" % os.getpid())
    h = spec["height"]
    dist = (h * 0.62 + 0.2) / math.tan(math.radians(14)) + 0.5
    for r, (az, el) in enumerate(views):
        for i, f in enumerate(frames):
            bpy.context.scene.frame_set(f)
            hip = arm.matrix_world @ arm.pose.bones["Hip"].head
            rp._shoot(tmp, Vector((0.0, hip.y, h * 0.5)), dist, az, el, 28)
            img.paste(Image.open(tmp), (i * CELL, r * CELL))
    out = os.path.join(ROOT, "docs", "models", "anim_%s_%s.png" % (name, action))
    img.save(out)
    print("wrote", out, "frames", frames, "range", f0, f1)


def main() -> None:
    if "--slide" in sys.argv:  # the necromancer's looping slide: behind-above (the game camera), three-quarter front, side
        sheet("necromancer", "slide", lambda a, b, s: [int(round(a + (b - a) * i / FRAMES)) for i in range(FRAMES)], ((180, 32), (35, 10), (90, 10)))
        return
    names = [a for a in sys.argv[1:] if a in SPECS] or list(SPECS)
    for n in names:
        sheet(n, "attack", lambda a, b, s: sorted(set(int(round(a + (b - a) * i / 7)) for i in range(8)) | {int(round(s["attack"]["hit"] * 24))}))
        sheet(n, "idle", lambda a, b, s: [int(round(a + (b - a) * i / FRAMES)) for i in range(FRAMES)])


main()
