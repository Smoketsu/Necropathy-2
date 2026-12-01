"""Reduces a Tripo rigged + in-place-walk character GLB to game size: skeleton and weights kept, a clean looping `walk`.

Run (env RAW / OUT / HEIGHT_M / TARGET_TRIS / TEX_PX; see the parameters below):
    RAW=skeleton_warrior_walk_raw.glb OUT=skeleton_warrior_rigged.glb HEIGHT_M=1.85 TARGET_TRIS=3500 ./run.sh reduce_tripo_rigged.py
Output: assets/models/<OUT>: an Armature (about 53 bones after the twist / share / face bones are merged away; fingers kept) with one
skinned mesh and ONE action named `walk` (one full cycle, last key = first key, no root drift), feet at z=0, front on +Y
in Blender (= -Z in Godot).
Steps: import; drop Tripo's stray Icosphere; weld + collapse-decimate (vertex groups = skin weights survive); drop
degenerate faces (Godot warned about non-finite normals); sample the walk pose for every frame; fold removed bones'
weights into their nearest kept ancestor and delete them; find the loop point (the frame whose pose best matches the first)
and re-key one cycle as a new `walk` action; scale (object scale on the armature) + yaw the rig; shrink textures; export
without applying modifiers (the armature modifier must stay).
Optional second clip (env EXTRA_RAW, EXTRA_NAME, EXTRA_START, EXTRA_END): the same rig's other retarget GLB (e.g. the slash) is
sampled over frames EXTRA_START..EXTRA_END and added as a second, non-looping action (keys from frame 0), also printing the
frame of the fastest hand movement (the hit moment).
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

# Rigged + animated raw download (name inside art_source/tripo/).
RAW: str = os.path.join(ROOT, "art_source", "tripo", os.environ.get("RAW", "necromancer_walk_raw.glb"))
# Output file (name inside assets/models/).
OUT: str = os.path.join(MODEL_DIR, os.environ.get("OUT", "necromancer_rigged.glb"))
# Final height of the whole figure including hat tip / flame / spear tip / hammer head (metres).
HEIGHT_M: float = float(os.environ.get("HEIGHT_M", "2.0"))
# Triangle count to decimate to (triangles).
TARGET_TRIS: int = int(os.environ.get("TARGET_TRIS", "4500"))
# Faces smaller than this are deleted after decimation (square units in the raw 1-unit-tall space).
MIN_FACE_AREA: float = float(os.environ.get("MIN_FACE_AREA", "1e-10"))
# Optional second animation: raw GLB (name inside art_source/tripo/), action name, first and last source frame (empty = none).
EXTRA_RAW: str = os.environ.get("EXTRA_RAW", "")
EXTRA_NAME: str = os.environ.get("EXTRA_NAME", "slash")
EXTRA_START: int = int(os.environ.get("EXTRA_START", "1"))
EXTRA_END: int = int(os.environ.get("EXTRA_END", "50"))
# Largest shrink per decimate pass (fraction of the triangles kept) and the most passes tried.
PASS_RATIO: float = 0.35
MAX_PASSES: int = 30
# Longest side of the shrunken textures (pixels).
TEX_PX: int = int(os.environ.get("TEX_PX", "512"))
# Yaw (degrees about Z) so the front faces +Y: Tripo's front is +X in Blender.
YAW_DEG: float = float(os.environ.get("YAW_DEG", "90"))
# Vertex merge distance before decimating (raw 1-unit-tall space; env WELD_M). Sensitive: 0.0003 stalls the Recruit at 2,200 triangles, 0.00025 reaches 1,500.
WELD_M: float = float(os.environ.get("WELD_M", "0.0003"))
# Bones merged into their nearest kept ancestor (regex on the bone name): twist / share helpers and face bones.  Finger
# bones are KEPT: the held weapon (staff, shield, spear, hammer) is skinned to them, and folding them into the hand
# made the staff swing like a pendulum with the arm.
DROP_BONES: str = os.environ.get("DROP_BONES", r"Twist\d*$|ShareBone$|FacialBone$|_Eye$")
# Bones whose world positions decide the loop point (feet, hands, head).
LOOP_BONES: tuple = ("L_Foot", "R_Foot", "L_Hand", "R_Hand", "Head")
# The loop search starts this many frames after the first frame (frames), so a short false match is skipped.
MIN_CYCLE_FRAMES: int = 20


def main() -> None:
    reset_scene()
    bpy.ops.import_scene.gltf(filepath=RAW)
    sc = bpy.context.scene
    arm = next(o for o in sc.objects if o.type == "ARMATURE")
    meshes = [o for o in sc.objects if o.type == "MESH"]
    body = max(meshes, key=lambda o: len(o.data.polygons))
    for o in meshes:
        if o is not body:
            bpy.data.objects.remove(o)  # the stray Icosphere
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    me = body.data
    print("raw tris", sum(len(p.vertices) - 2 for p in me.polygons), "bones", len(arm.data.bones))
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=WELD_M)
    bm.to_mesh(me)
    bm.free()
    me.calc_loop_triangles()
    # staged collapse decimation (one big step wrecks the UVs); stops when the target is met or a pass makes no progress
    for _ in range(MAX_PASSES):
        me.calc_loop_triangles()
        n = len(me.loop_triangles)
        if n <= TARGET_TRIS * 1.05:
            break
        md = body.modifiers.new("dec", "DECIMATE")
        md.decimate_type = "COLLAPSE"
        md.ratio = max(TARGET_TRIS / n, PASS_RATIO)
        bpy.ops.object.modifier_move_to_index(modifier="dec", index=0)  # before the armature modifier
        bpy.ops.object.modifier_apply(modifier="dec")
        me.calc_loop_triangles()
        if len(me.loop_triangles) > n * 0.98:
            break
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.dissolve_degenerate(bm, dist=WELD_M, edges=bm.edges)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < MIN_FACE_AREA], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.calc_loop_triangles()
    print("final tris", len(me.loop_triangles))

    # ---- sample the raw walk (all bones, every integer frame) before any bone is removed
    old = arm.animation_data.action
    f0, f1 = int(round(old.frame_range[0])), int(round(old.frame_range[1]))
    pbs = arm.pose.bones
    samples: dict = {}
    marks: dict = {}
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        samples[f] = {pb.name: (pb.location.copy(), pb.rotation_quaternion.copy(), pb.scale.copy()) for pb in pbs}
        marks[f] = [arm.matrix_world @ pbs[n].head for n in LOOP_BONES]
    # loop point: the later frame whose pose best matches the first frame
    best, best_f = 1e9, f1
    for f in range(f0 + MIN_CYCLE_FRAMES, f1 + 1):
        d = sum((a - b).length for a, b in zip(marks[f], marks[f0]))
        if d < best:
            best, best_f = d, f
    print("walk frames", f0, f1, "loop point", best_f, "mismatch m", round(best, 4))

    # ---- fold dropped bones' weights into the nearest kept ancestor, reparent, delete
    drop = {b.name for b in arm.data.bones if re.search(DROP_BONES, b.name)}
    def kept_ancestor(name: str) -> str:
        b = arm.data.bones[name].parent
        while b is not None and b.name in drop:
            b = b.parent
        return b.name if b else "Hip"
    groups = {g.index: g.name for g in body.vertex_groups}
    for v in me.vertices:
        for ge in list(v.groups):
            gn = groups[ge.group]
            if gn in drop:
                body.vertex_groups[kept_ancestor(gn)].add([v.index], ge.weight, "ADD")
    for gn in drop:
        body.vertex_groups.remove(body.vertex_groups[gn])
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    for b in list(eb):
        if b.name not in drop and b.parent is not None and b.parent.name in drop:
            b.parent = eb[kept_ancestor(b.name)]
    for n in drop:
        eb.remove(eb[n])
    bpy.ops.object.mode_set(mode="OBJECT")
    kept = [pb.name for pb in arm.pose.bones]
    print("bones kept", len(kept), "dropped", len(drop))

    # ---- one clean cycle as a new `walk` action (the last key repeats the first so it loops exactly)
    arm.animation_data.action = None
    bpy.data.actions.remove(old)
    act = bpy.data.actions.new("walk")
    arm.animation_data.action = act
    n = best_f - f0  # cycle length in frames
    for i in range(n + 1):
        src = samples[f0 + (i if i < n else 0)]
        for name in kept:
            pb = arm.pose.bones[name]
            pb.location, pb.rotation_quaternion, pb.scale = src[name]
            pb.keyframe_insert("location", frame=i)
            pb.keyframe_insert("rotation_quaternion", frame=i)
            pb.keyframe_insert("scale", frame=i)
    sc.frame_start, sc.frame_end = 0, n  # keys on frames 0..n so the exported clip starts at t=0 with no held first frame
    # root drift check: horizontal travel of the Hip over the cycle (metres, raw 1-unit space)
    sc.frame_set(0)
    h0 = arm.matrix_world @ arm.pose.bones["Hip"].head
    drift = 0.0
    for i in range(n + 1):
        sc.frame_set(i)
        h = arm.matrix_world @ arm.pose.bones["Hip"].head
        drift = max(drift, math.hypot(h.x - h0.x, h.y - h0.y))
    print("walk cycle frames", n, "seconds", round(n / sc.render.fps, 3), "max hip sway m", round(drift, 4))
    sc.frame_set(0)

    if EXTRA_RAW:
        before = set(sc.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art_source", "tripo", EXTRA_RAW))
        new = set(sc.objects) - before
        arm2 = [o for o in new if o.type == "ARMATURE"][0]
        arm2.animation_data.action = arm2.animation_data.action or bpy.data.actions[-1]
        samples2: dict = {}
        speeds: list = []
        prev = None
        for f in range(EXTRA_START, EXTRA_END + 1):
            sc.frame_set(f)
            samples2[f] = {pb.name: (pb.location.copy(), pb.rotation_quaternion.copy(), pb.scale.copy()) for pb in arm2.pose.bones}
            hand = arm2.matrix_world @ arm2.pose.bones["R_Hand"].head
            speeds.append((0.0 if prev is None else (hand - prev).length, f - EXTRA_START))
            prev = hand
        hit = max(speeds)[1]
        for o in new:
            bpy.data.objects.remove(o)
        for a in list(bpy.data.actions):  # the source clip carries the same name (`slash`): drop it so ours keeps the exact name
            if a is not act:
                bpy.data.actions.remove(a)
        sc.frame_set(0)
        act2 = bpy.data.actions.new(EXTRA_NAME)
        arm.animation_data.action = act2
        for i in range(EXTRA_END - EXTRA_START + 1):
            for name in kept:
                pb = arm.pose.bones[name]
                pb.location, pb.rotation_quaternion, pb.scale = samples2[EXTRA_START + i][name]
                pb.keyframe_insert("location", frame=i)
                pb.keyframe_insert("rotation_quaternion", frame=i)
                pb.keyframe_insert("scale", frame=i)
        print("extra clip", EXTRA_NAME, "frames", EXTRA_END - EXTRA_START, "seconds", round((EXTRA_END - EXTRA_START) / sc.render.fps, 3),
              "fastest hand frame", hit, "= hit at seconds", round(hit / sc.render.fps, 3))
        track = arm.animation_data.nla_tracks.new()
        track.strips.new(EXTRA_NAME, 0, act2)
        arm.animation_data.action = act
        sc.frame_end = n
    # ---- scale + yaw the rig, feet on z=0 (rest-pose world box of the body)
    def box():
        ws = [body.matrix_world @ v.co for v in me.vertices]
        return min(w.z for w in ws), max(w.z for w in ws), (min(w.x for w in ws) + max(w.x for w in ws)) / 2, (min(w.y for w in ws) + max(w.y for w in ws)) / 2
    bpy.context.view_layer.update()
    lo, hi, _, _ = box()
    k = HEIGHT_M / (hi - lo)
    arm.rotation_mode = "XYZ"
    arm.matrix_world = Matrix.Rotation(math.radians(YAW_DEG), 4, "Z") @ Matrix.Scale(k, 4) @ arm.matrix_world
    bpy.context.view_layer.update()
    lo, hi, cx, cy = box()
    arm.location.z -= lo
    arm.location.x -= cx
    arm.location.y -= cy
    for img in bpy.data.images:
        if max(img.size) > TEX_PX:
            s = TEX_PX / max(img.size)
            img.scale(int(img.size[0] * s), int(img.size[1] * s))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=False, export_animations=True,
                              export_skins=True, export_image_format="JPEG", export_image_quality=85)
    print("wrote", OUT, os.path.getsize(OUT))


main()
