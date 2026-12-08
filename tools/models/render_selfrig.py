"""Contact sheets for the self-rig test (docs/models/selfrig/): walk_compare.png, attack.png, idle.png.

Run:  ./run.sh render_selfrig.py [walk_compare|attack|idle|metric ...]     (default: all three sheets)
 * walk_compare: Tripo's own rig of the same mesh (assets/models/<REF>.glb) and ours (docs/models/selfrig/<SELF>.glb), the same
   walk phases, three-quarter front and from behind (rows: Tripo front, ours front, Tripo back, ours back).
 * attack / idle: ours only, front and back rows, frames spread over the clip (the attack's frames include every key).
 * metric: the tear metric (worst / 99.5th percentile stretch of neighbouring vertices over the walk) for both rigs.
The camera follows the hips so drift would show.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_previews as rp  # noqa: E402
from common import *  # noqa: E402,F401
import numpy as np  # noqa: E402

# Tripo's rigged reference (file stem in assets/models) and our self-rigged test file (file stem in docs/models/selfrig).
REF: str = os.environ.get("REF", "covenant_recruit_rigged")
SELF: str = os.environ.get("SELF", "covenant_recruit_selfrig")
# Output folder.
OUT: str = os.path.join(ROOT, "docs", "models", "selfrig")
# Figure height (m), cell size (px), frames per row.
HEIGHT_M: float = 2.0
CELL: int = 360
FRAMES: int = 6


def load(path: str):
    rp.reset_scene()
    bpy.ops.import_scene.gltf(filepath=path)
    rp._setup(CELL, CELL)
    bpy.context.scene.display.shading.color_type = "TEXTURE"
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o)
    return arm


def actions_of(arm) -> dict:
    """name -> action, whether it is the active one or sits in an NLA strip (the importer makes strips for extra actions)."""
    return {a.name.split(".")[0]: a for a in bpy.data.actions}


def play(arm, name: str):
    act = actions_of(arm)[name]
    arm.animation_data.action = act
    for t in arm.animation_data.nla_tracks:
        t.mute = True
    return act


def rows(path: str, name: str, azimuths: tuple, frames: list = None) -> list:
    """Renders len(azimuths) rows of FRAMES cells of action `name` of the model at `path`; returns a list of PIL rows."""
    from PIL import Image
    arm = load(path)
    act = play(arm, name)
    f0, f1 = act.frame_range
    if frames is None:
        loop = name in ("walk", "idle")
        frames = [f0 + (f1 - f0) * i / (FRAMES if loop else FRAMES - 1) for i in range(FRAMES)]
    out = []
    tmp = os.path.join(OUT, "_tmp.png")
    dist = (HEIGHT_M * 0.62 + 0.2) / math.tan(math.radians(28 / 2)) + 0.5
    for az in azimuths:
        row = Image.new("RGB", (CELL * len(frames), CELL))
        for i, f in enumerate(frames):
            bpy.context.scene.frame_set(int(round(f)))
            hip = arm.matrix_world @ arm.pose.bones["Hip"].head
            rp._shoot(tmp, Vector((hip.x, hip.y, HEIGHT_M * 0.5)), dist, az, 10, 28)
            row.paste(Image.open(tmp), (i * CELL, 0))
        out.append(row)
    os.remove(tmp)
    return out


def stack(rows_: list, path: str) -> None:
    from PIL import Image
    w = max(r.size[0] for r in rows_)
    sheet = Image.new("RGB", (w, sum(r.size[1] for r in rows_)))
    y = 0
    for r in rows_:
        sheet.paste(r, (0, y))
        y += r.size[1]
    sheet.save(path)
    print("wrote", path)


def metric(path: str) -> None:
    from mathutils import kdtree
    arm = load(path)
    body = max([o for o in bpy.context.scene.objects if o.type == "MESH"], key=lambda o: len(o.data.polygons))
    act = play(arm, "walk")
    bpy.context.scene.frame_set(0)
    P = np.array([tuple(body.matrix_world @ v.co) for v in body.data.vertices])
    kd = kdtree.KDTree(len(P))
    for i, p in enumerate(P):
        kd.insert(tuple(p), i)
    kd.balance()
    pairs = np.array([(i, j) for i in range(len(P)) for (_, j, d) in kd.find_range(tuple(P[i]), 0.022) if j > i and d > 0.004])
    rest = np.linalg.norm(P[pairs[:, 0]] - P[pairs[:, 1]], axis=1)
    f0, f1 = act.frame_range
    worst = 0.0
    p = []
    for f in range(int(f0), int(f1) + 1, max(1, int(f1 - f0) // 8)):
        bpy.context.scene.frame_set(f)
        ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m = ev.to_mesh()
        Q = np.array([tuple(body.matrix_world @ v.co) for v in m.vertices])
        ev.to_mesh_clear()
        r = np.linalg.norm(Q[pairs[:, 0]] - Q[pairs[:, 1]], axis=1) / rest
        worst = max(worst, r.max())
        p.append(np.percentile(r, 99.5))
    print("METRIC", os.path.basename(path), "pairs", len(pairs), "worst stretch %.2f  p99.5 %.2f" % (worst, max(p)))


def main() -> None:
    what = [a for a in sys.argv[1:] if not a.startswith("-") and not a.endswith(".py")] or ["walk_compare", "attack", "idle"]
    ref = os.path.join(MODEL_DIR, REF + ".glb")
    mine = os.path.join(OUT, SELF + ".glb")
    os.makedirs(OUT, exist_ok=True)
    if "metric" in what:
        metric(ref)
        metric(mine)
    if "walk_compare" in what:
        a = rows(ref, "walk", (35, 180))
        b = rows(mine, "walk", (35, 180))
        stack([a[0], b[0], a[1], b[1]], os.path.join(OUT, "walk_compare.png"))
    if "attack" in what:
        stack(rows(mine, "attack", (35, 180, 90)), os.path.join(OUT, "attack.png"))
    if "idle" in what:
        r = rows(mine, "idle", (35, 180))
        stack(r, os.path.join(OUT, "idle.png"))


if __name__ == "__main__":
    main()
