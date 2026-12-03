"""Authors `idle` and `attack` for one of the five rigged characters and splices them into assets/models/<name>_rigged.glb.

Run:  ./run.sh author_char_anims.py NAME [--preview] [--write]
  NAME      skeleton_warrior | covenant_recruit | footman | sir_alaric | necromancer (specs in charanim_specs.py)
  --preview render docs/models/anim_<NAME>_idle.png / _attack.png straight from the posed scene (no files written)
  --write   export the two actions (temp GLB), splice them into the pristine model (git rev BASE_REV) and write
            assets/models/<NAME>_rigged.glb; the walk, the mesh, the skin and the textures keep their bytes
Prints, per clip: frames, seconds, the largest IK overreach (m), the item tip's path, the hit time and the tip there.
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401
import render_previews as rp  # noqa: E402
import charanim  # noqa: E402
import glb_splice  # noqa: E402
from charanim_specs import SPECS, SLIDE  # noqa: E402

# Git revision holding the five models as they were before this animation batch (the source of truth for splicing).
BASE_REV: str = "e29a9d3"
# Revision the `slide` is spliced into (the necromancer as shipped with idle and attack).
SLIDE_BASE_REV: str = "f3a8b53"
# Frame rate of the clips (frames per second; the scene's own 24).
FPS: int = 24
# Contact sheet: frames per row, cell size (px), camera azimuths (deg from the front) of the rows.
SHEET_FRAMES: int = int(os.environ.get("SHEET_FRAMES", "8"))
CELL: int = int(os.environ.get("CELL", "300"))
AZIMUTHS: tuple = (35, 180, 90)


def pristine(name: str) -> str:
    """Writes the base-revision model to a temp file and returns its path."""
    rev = SLIDE_BASE_REV if "--slide" in sys.argv else BASE_REV
    data = subprocess.check_output(["git", "show", "%s:assets/models/%s_rigged.glb" % (rev, name)], cwd=ROOT)
    p = os.path.join(tempfile.gettempdir(), "pristine_%s_rigged.glb" % name)
    open(p, "wb").write(data)
    return p


def clip(rig, arm, name: str, frames: int, fn, spec_hit: float = None) -> dict:
    """Keys `frames`+1 frames of action `name` by calling fn(t) -> params; returns the tip path."""
    charanim.new_action(arm, name)
    last: dict = {}
    rig.clamped = 0.0
    path = []
    for f in range(frames + 1):
        t = f / FPS
        res = rig.pose(fn(t), SPEC["arms"])
        charanim.key_frame(arm, f, last)
        path.append((f, res.get("tip"), res.get("hand")))
        bad = {k: round(v, 2) for k, v in res["over"].items() if v > 0.05}
        if bad:
            print("   frame %d out of reach: %s" % (f, bad))
    print("clip %s: %d frames = %.3f s, largest IK overreach %.3f m" % (name, frames, frames / FPS, rig.clamped))
    return {"path": path}


def render_sheet(arm, act_name: str, out_png: str, height: float, frames: list, views: tuple = None) -> None:
    from PIL import Image
    act = bpy.data.actions[act_name]
    arm.animation_data.action = act
    sc = bpy.context.scene
    views = views or tuple((a, 10) for a in AZIMUTHS)
    sheet = Image.new("RGB", (CELL * len(frames), CELL * len(views)))
    tmp = os.path.join(tempfile.gettempdir(), "_anim_tmp_%d.png" % os.getpid())
    dist = (height * 0.62 + 0.2) / math.tan(math.radians(28 / 2)) + 0.5
    for r, (az, el) in enumerate(views):
        for i, f in enumerate(frames):
            sc.frame_set(int(f))
            hip = arm.matrix_world @ arm.pose.bones["Hip"].head
            rp._shoot(tmp, Vector((0.0 if r != 2 else 0.0, hip.y if r != 2 else hip.y, height * 0.5)), dist, az, el, 28)
            sheet.paste(Image.open(tmp), (i * CELL, r * CELL))
    sheet.save(out_png)
    print("wrote", out_png)


def main() -> None:
    global SPEC
    name = [a for a in sys.argv[1:] if not a.startswith("-") and a in SPECS][0]
    preview, write = "--preview" in sys.argv, "--write" in sys.argv
    SPEC = SPECS[name]
    reset_scene()
    bpy.ops.import_scene.gltf(filepath=pristine(name))
    sc = bpy.context.scene
    sc.render.fps, sc.render.fps_base = FPS, 1.0
    arm = next(o for o in sc.objects if o.type == "ARMATURE")
    body = max([o for o in sc.objects if o.type == "MESH"], key=lambda o: len(o.data.polygons))
    for o in list(sc.objects):
        if o.type == "MESH" and o is not body:
            bpy.data.objects.remove(o)
    walk = bpy.data.actions.get("walk")
    arm.animation_data.action = None
    mods = [m for m in body.modifiers if m.type == "ARMATURE"]
    for m in mods:
        m.show_viewport = False  # no skinning while authoring (the rig-only depsgraph is much faster)
    bpy.context.view_layer.update()
    # rest geometry
    probe = charanim.Rig(arm, SPEC["side"], SPEC["axis"], (0, 0, 0), None, SPEC["height"])
    hand = probe.rest_head[SPEC["side"] + "_Hand"]
    axis = Vector(SPEC["axis"]).normalized()
    tip = hand + axis * SPEC["tip_len"]
    grip2 = hand - axis * SPEC["grip2"] if SPEC["grip2"] else None
    rig = charanim.Rig(arm, SPEC["side"], SPEC["axis"], tip, grip2, SPEC["height"])
    rest_aim = {s + "_" + k: v for s in SPEC["side"] for k, v in zip(("ax", "ay", "az"), axis)}
    if "--slide" in sys.argv:
        run_slide(rig, arm, walk, body, mods, rest_aim, preview, write)
        return
    # attack
    A = SPEC["attack"]
    nA = int(round(A["duration"] * FPS))
    res = clip(rig, arm, "attack", nA, lambda t: charanim.attack_params(A["keys"], t, rest_aim))
    hit_f = int(round(A["hit"] * FPS))
    for f, tp, hp in res["path"]:
        if tp is not None and (f in (0, hit_f - 2, hit_f - 1, hit_f, hit_f + 1, hit_f + 2, nA)):
            print("   frame %2d t=%.3f tip (%.2f, %.2f, %.2f) hand (%.2f, %.2f, %.2f)%s" % (f, f / FPS, *tp, *hp, "  <- hit" if f == hit_f else ""))
    # idle
    I = SPEC["idle"]
    nI = int(round(I["duration"] * FPS))
    clip(rig, arm, "idle", nI, lambda t: charanim.idle_params(I["terms"], t, nI / FPS, SPEC["height"] / 1.8, rest_aim))
    # the two clips ride in NLA strips; the walk stays the active action
    arm.animation_data.action = None
    for nm in ("idle", "attack"):
        tr = arm.animation_data.nla_tracks.new()
        tr.name = nm
        tr.strips.new(nm, 0, bpy.data.actions[nm])
    if walk:
        arm.animation_data.action = walk
    for m in mods:
        m.show_viewport = True
    rig.reset()
    if preview:
        sc.render.engine = "BLENDER_WORKBENCH"
        rp._setup(CELL, CELL)
        sc.display.shading.color_type = "TEXTURE"
        for t in arm.animation_data.nla_tracks:
            t.mute = True
        os.makedirs(os.path.join(ROOT, "docs", "models"), exist_ok=True)
        fr = sorted(set(int(round(nA * i / 7)) for i in range(8)) | {hit_f})
        render_sheet(arm, "attack", os.path.join(ROOT, "docs", "models", "anim_%s_attack.png" % name), SPEC["height"], fr)
        fi = [int(round(nI * i / SHEET_FRAMES)) for i in range(SHEET_FRAMES)]
        render_sheet(arm, "idle", os.path.join(ROOT, "docs", "models", "anim_%s_idle.png" % name), SPEC["height"], fi)
    if write:
        tmp = os.path.join(tempfile.gettempdir(), "extra_%s.glb" % name)
        arm.animation_data.action = walk
        bpy.ops.export_scene.gltf(filepath=tmp, export_format="GLB", export_yup=True, export_apply=False, export_animations=True,
                                  export_skins=True, export_image_format="JPEG", export_image_quality=85)
        out = os.path.join(MODEL_DIR, name + "_rigged.glb")
        glb_splice.splice(pristine(name), tmp, ["idle", "attack"], out)
        glb_splice.check(out, pristine(name))



# Arms for the slide: the necromancer's staff shaft is skinned to the forearm, so the weapon arm moves as one rigid forearm + hand.
SLIDE_ARMS: dict = {"L": {"frame": "chest", "weapon": True, "rigid": "forearm"}, "R": {"frame": "chest"}}


def run_slide(rig, arm, walk, body, mods, rest_aim, preview: bool, write: bool) -> None:
    """Authors the looping `slide` (necromancer only) and splices it in; reports the hip drop and the lowest points."""
    T = SLIDE["duration"]
    n = int(round(T * FPS))

    def fn(t: float) -> dict:
        P = charanim.idle_params(SLIDE["terms"], t, n / FPS, SPEC["height"] / 1.8, rest_aim)
        for k, v in SLIDE["base"].items():
            P[k] = v if k.endswith(("_ax", "_ay", "_az")) else P.get(k, 0.0) + v  # aim vectors replace the rest axis; the rest add
        return P

    rest_hip = rig.rest_head["Hip"].z
    charanim.new_action(arm, "slide")
    last: dict = {}
    rig.clamped = 0.0
    lows = []
    for f in range(n + 1):
        res = rig.pose(fn(f / FPS), SLIDE_ARMS)
        charanim.key_frame(arm, f, last)
        if f == 0:
            tp, hd = res["tip"], res["hand"]
            print("   frame 0 staff: hand (%.2f, %.2f, %.2f) tip (%.2f, %.2f, %.2f) butt (%.2f, %.2f, %.2f); hip (%.2f, %.2f, %.2f) head (%.2f, %.2f, %.2f)" % (
                *hd, *tp, *(hd - (tp - hd) * (0.73 / (tp - hd).length)), *rig.head("Hip"), *rig.head("Head")))
        lows.append((rig.head("Hip").z, rig.head("Head").z, rig.head("L_Foot").z, rig.head("R_Foot").z, res["over"]))
    print("clip slide: %d frames = %.3f s, largest IK overreach %.3f m" % (n, n / FPS, rig.clamped))
    print("   hip z rest %.3f, slide %.3f..%.3f (drop %.2f m); head z %.2f..%.2f; ankle z L %.2f..%.2f R %.2f..%.2f" % (
        rest_hip, min(l[0] for l in lows), max(l[0] for l in lows), rest_hip - sum(l[0] for l in lows) / len(lows),
        min(l[1] for l in lows), max(l[1] for l in lows), min(l[2] for l in lows), max(l[2] for l in lows), min(l[3] for l in lows), max(l[3] for l in lows)))
    over = {k: round(max(l[4].get(k, 0) for l in lows), 2) for k in ("Larm", "Rarm", "Lleg", "Rleg")}
    print("   worst IK overreach per chain (m):", over)
    arm.animation_data.action = None
    tr = arm.animation_data.nla_tracks.new()
    tr.name = "slide"
    tr.strips.new("slide", 0, bpy.data.actions["slide"])
    if walk:
        arm.animation_data.action = walk
    for m in mods:
        m.show_viewport = True
    rig.reset()
    if preview:
        sc = bpy.context.scene
        sc.render.engine = "BLENDER_WORKBENCH"
        rp._setup(CELL, CELL)
        sc.display.shading.color_type = "TEXTURE"
        for t in arm.animation_data.nla_tracks:
            t.mute = True
        fr = [int(round(n * i / SHEET_FRAMES)) for i in range(SHEET_FRAMES)]
        render_sheet(arm, "slide", os.path.join(ROOT, "docs", "models", "anim_necromancer_slide.png"), SPEC["height"], fr, ((180, 32), (35, 10), (90, 10), (0, 70)) if os.environ.get("TOP") else ((180, 32), (35, 10), (90, 10)))
    if write:
        tmp = os.path.join(tempfile.gettempdir(), "extra_slide.glb")
        arm.animation_data.action = walk
        bpy.ops.export_scene.gltf(filepath=tmp, export_format="GLB", export_yup=True, export_apply=False, export_animations=True,
                                  export_skins=True, export_image_format="JPEG", export_image_quality=85)
        out = os.path.join(MODEL_DIR, "necromancer_rigged.glb")
        glb_splice.splice(pristine("necromancer"), tmp, ["slide"], out)
        glb_splice.check(out, pristine("necromancer"))


main()
