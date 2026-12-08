"""Self-rig test: gives a STATIC Tripo mesh our 53-bone skeleton, skin weights and the donor's `walk`, for no credits.

Run (env STATIC / DONOR / OUT / METHOD; defaults make the Covenant Recruit test):
    ./run.sh self_rig.py
Output: docs/models/selfrig/<STATIC>_selfrig.glb (a TEST output, not under assets/): one Armature (53 bones), one skinned
mesh, actions `walk` (copied from the donor), `attack` and `idle` (authored by selfrig_anims.py).  Feet on z=0, front +Y in
Blender (= -Z in Godot), true height.  Prints a report (what was fitted, which binding worked, a tear metric per method).

Steps
 1. Load the static mesh (world metres) and the donor rigged mesh + armature (a Tripo rig we already own).
 2. Find hand-held items on the static mesh: a thin tall thing sticking out above the body top (the spear).  A line is fitted
    to it, grown over the mesh, and its vertices are later skinned 100% to the nearest hand bone (rigid).
 3. FIT: one map F(world point) for the whole skeleton, from landmarks measured the same way on both meshes:
      * z: feet (min z) and body top (head) -> the donor proportions are scaled to the new height (piecewise linear);
      * x / y: the donor's hip centre moves to the new body's centre at hip height; x spread scaled by the ratio of the
        two bodies' widths at chest height (a robust percentile span, items excluded).
    The armature object scale is the donor's times the height ratio, so the donor's keyed hip/root motion scales with it.
 4. BIND, three methods tried in the order bone heat -> donor weight transfer -> envelope; each is scored with the tear
    metric (posed neighbouring vertices that drifted apart / together) and the first one that is complete and clean is kept:
      bone heat  (bpy.ops parent_set ARMATURE_AUTO)  - fails on Tripo's open, UV-shattered meshes
      transfer   donor surface warped by F, nearest point on it per new vertex, barycentric donor weights, then GATED by the
                 distance to each fitted bone (a vertex may not follow a bone much farther than its nearest bone: stops the
                 wrong leg / the torso grabbing an arm), smoothed over spatially welded neighbours (also closes UV seams),
                 limited to 4 influences, normalised
      envelope   (ARMATURE_ENVELOPE) - the radii are bone-length based
 5. Item vertices -> 100% on the hand bone.  Copy `walk`; add `attack` and `idle`; export.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401
import numpy as np  # noqa: E402
from mathutils import kdtree  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
import selfrig_anims  # noqa: E402

# Static (un-rigged) mesh to rig (file stem in assets/models) and the donor rigged model (file stem in assets/models).
STATIC: str = os.environ.get("STATIC", "covenant_recruit_tripo")
DONOR: str = os.environ.get("DONOR", "footman_rigged")
# Output file (inside docs/models/selfrig/).
OUT: str = os.path.join(ROOT, "docs", "models", "selfrig", os.environ.get("OUT", "covenant_recruit_selfrig.glb"))
# Binding methods in fallback order (env METHOD = one name to force it): bone_heat, transfer, envelope.
METHODS: tuple = (os.environ["METHOD"],) if os.environ.get("METHOD") else ("bone_heat", "transfer", "envelope")
# Slice thickness (m) when scanning down from the top for the end of a thin item, and the widest a "thin" slice may be (m).
SCAN_STEP: float = 0.02
THIN_WIDTH: float = 0.15
# Radius (m) around the fitted item line that counts as the item.
ITEM_RADIUS: float = 0.06
# A vertex may follow a bone whose segment is at most this much (m) farther than its nearest bone's; weights of the others x GATE_FLOOR.
GATE_SLACK: float = 0.07
GATE_FLOOR: float = 0.03
# Weight smoothing: neighbour radius (m), blend with the neighbour mean, passes.
SMOOTH_R: float = float(os.environ.get("SMOOTH_R", "0.022"))  # env SMOOTH_R for big, sparse meshes (the 3.8 m guardian needs 0.06)
SMOOTH_BLEND: float = 0.5
SMOOTH_PASSES: int = 2
# Chest band (fraction of body height) whose width sets the x spread of the fit; percentile span (low, high) of x in the band.
CHEST_BAND: tuple = (0.62, 0.80)
SPAN_PCT: tuple = (5.0, 95.0)


def mesh_of(objs):
    return max([o for o in objs if o.type == "MESH" and len(o.data.polygons) > 200], key=lambda o: len(o.data.polygons))


def world_verts(o) -> np.ndarray:
    mw = o.matrix_world
    return np.array([tuple(mw @ v.co) for v in o.data.vertices], dtype=np.float64)


def find_item(P: np.ndarray):
    """The thin tall item above the body: returns (mask over P, line point, line direction) or (None, None, None)."""
    top = P[:, 2].max()
    z = top
    while z > top * 0.5:
        sel = P[P[:, 2] >= z]
        if len(sel) > 3 and max(np.ptp(sel[:, 0]), np.ptp(sel[:, 1])) > THIN_WIDTH:
            break
        z -= SCAN_STEP
    body_top = z + SCAN_STEP
    tip = P[P[:, 2] > body_top + 0.02]
    if len(tip) < 6 or body_top > top - 0.1:
        return None, None, None
    c = tip.mean(axis=0)
    d = np.array([0.0, 0.0, 1.0])  # shortcoming: assumes an upright item (a spear / staff); a diagonal sword would need a better start
    for _ in range(4):  # grow the line over the shaft, refit
        rel = P - c
        dist = np.linalg.norm(rel - np.outer(rel @ d, d), axis=1)
        m = dist < ITEM_RADIUS
        pts = P[m]
        c = pts.mean(axis=0)
        d = np.linalg.svd(pts - c)[2][0]
        if d[2] < 0:
            d = -d
    rel = P - c
    dist = np.linalg.norm(rel - np.outer(rel @ d, d), axis=1)
    return dist < ITEM_RADIUS, c, d


def seg_dist(p: np.ndarray, a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """Distance from points p (N,3) to segment a-b."""
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
    return np.linalg.norm(p - (a + np.outer(t, ab)), axis=1)


def landmarks(P: np.ndarray, body: np.ndarray) -> dict:
    """The fit landmarks of a body (vertices without items): feet z, top z, height, hip-height centre, chest x span."""
    B = P[body]
    zmin, zmax = B[:, 2].min(), B[:, 2].max()
    H = zmax - zmin
    hip = B[(B[:, 2] > zmin + 0.12 * H) & (B[:, 2] < zmin + 0.38 * H)]  # the legs: the body's centre line (arms hang at 0.45-0.7 H)
    ch = B[(B[:, 2] > zmin + CHEST_BAND[0] * H) & (B[:, 2] < zmin + CHEST_BAND[1] * H)]
    lo, hi = np.percentile(ch[:, 0], SPAN_PCT)
    mid = B[(B[:, 2] > zmin + 0.45 * H) & (B[:, 2] < zmin + 0.70 * H)]
    cxm = hip[:, 0].mean()
    hl = np.sort(mid[mid[:, 0] < cxm][:, 0])[:8].mean()  # the arm ends: mean of the 8 outermost verts at hand height, each side
    hr = np.sort(mid[mid[:, 0] > cxm][:, 0])[-8:].mean()
    return {"hand_l": hl, "hand_r": hr, "zmin": zmin, "zmax": zmax, "H": H, "cx": (hip[:, 0].min() + hip[:, 0].max()) / 2 if False else hip[:, 0].mean(),
            "cy": hip[:, 1].mean(), "span": hi - lo}


def tear_metric(obj, arm, pairs, rest, frames) -> tuple:
    """Posed neighbour pairs: (worst stretch ratio, 99.5th percentile ratio, worst squash ratio) over the walk frames."""
    sc = bpy.context.scene
    dg = bpy.context.evaluated_depsgraph_get()
    hi = lo = 0.0
    p995 = []
    for f in frames:
        sc.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        ev = obj.evaluated_get(dg)
        me = ev.to_mesh()
        Q = np.array([tuple(obj.matrix_world @ v.co) for v in me.vertices])
        ev.to_mesh_clear()
        r = np.linalg.norm(Q[pairs[:, 0]] - Q[pairs[:, 1]], axis=1) / rest
        hi = max(hi, r.max())
        lo = min(lo, r.min()) if lo else r.min()
        p995.append(np.percentile(r, 99.5))
    return float(hi), float(max(p995)), float(lo)


def main() -> None:
    reset_scene()
    sc = bpy.context.scene
    # ---- 1. load
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODEL_DIR, STATIC + ".glb"))
    body_obj = mesh_of(sc.objects)
    before = set(sc.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODEL_DIR, DONOR + ".glb"))
    new = set(sc.objects) - before
    darm = next(o for o in new if o.type == "ARMATURE")
    dmesh = mesh_of(new)
    for o in list(sc.objects):  # stray icospheres
        if o.type == "MESH" and o not in (body_obj, dmesh):
            bpy.data.objects.remove(o)
    # sample the donor's walk (every bone's local pose per frame); it is re-keyed on our armature below (a layered action's
    # slot belongs to the donor's object, so sharing the action object would not drive ours)
    darm.animation_data.action = bpy.data.actions["walk"]
    wf0, wf1 = [int(round(x)) for x in bpy.data.actions["walk"].frame_range]
    walk_samples = {}
    for f in range(wf0, wf1 + 1):
        sc.frame_set(f)
        walk_samples[f] = {pb.name: (pb.location.copy(), pb.rotation_quaternion.copy(), pb.scale.copy()) for pb in darm.pose.bones}
    darm.animation_data.action = None
    bpy.data.actions.remove(bpy.data.actions["walk"])
    sc.frame_set(0)
    bpy.context.view_layer.update()
    P = world_verts(body_obj)
    D = world_verts(dmesh)
    # ---- 2. items
    item, ic, idr = (None, None, None) if os.environ.get("NOITEM") else find_item(P)  # env NOITEM=1: no tall held item (a pointed hood is not a spear)
    body = ~item if item is not None else np.ones(len(P), bool)
    # ---- 3. fit
    # donor body = everything not weighted mostly to a hand/finger (shield, spear are held; the body top is the head's)
    gi = {g.index: g.name for g in dmesh.vertex_groups}
    DW = np.zeros((len(D), len(gi)))
    names = [gi[i] for i in range(len(gi))]
    for v in dmesh.data.vertices:
        for g in v.groups:
            DW[v.index, g.group] = g.weight
    head_i = names.index("Head")
    d_body = np.ones(len(D), bool)
    lm_n = landmarks(P, body)
    lm_d = landmarks(D, d_body)
    # the donor's body top is its head-weighted top (a crest or plume would not count; the whole mesh is used for the width)
    lm_d["zmax"] = D[DW[:, head_i] > 0.5][:, 2].max()
    lm_d["H"] = lm_d["zmax"] - lm_d["zmin"]
    s = lm_n["H"] / lm_d["H"]
    # x scale per side: the donor's real hand bones go to the new mesh's arm ends (measured from the mesh)
    dh = {k: (darm.matrix_world @ darm.data.bones[k].head_local).x for k in ("L_Hand", "R_Hand")}
    sxl = (lm_n["hand_l"] - lm_n["cx"]) / (dh["L_Hand"] - lm_d["cx"])
    sxr = (lm_n["hand_r"] - lm_n["cx"]) / (dh["R_Hand"] - lm_d["cx"])
    print("fit: new body H %.3f donor H %.3f  scale %.3f  new arm ends x %.3f / %.3f  donor hand bones x %.3f / %.3f  x scales L %.3f R %.3f" % (
        lm_n["H"], lm_d["H"], s, lm_n["hand_l"], lm_n["hand_r"], dh["L_Hand"], dh["R_Hand"], sxl, sxr))
    print("fit: centre new (%.3f, %.3f) donor (%.3f, %.3f)" % (lm_n["cx"], lm_n["cy"], lm_d["cx"], lm_d["cy"]))

    def F(p: np.ndarray) -> np.ndarray:
        q = np.array(p, dtype=np.float64)
        q[..., 2] = lm_n["zmin"] + (p[..., 2] - lm_d["zmin"]) * s
        dx = p[..., 0] - lm_d["cx"]
        q[..., 0] = lm_n["cx"] + dx * np.where(dx < 0, sxl, sxr)
        q[..., 1] = lm_n["cy"] + (p[..., 1] - lm_d["cy"]) * s
        return q

    # ---- new armature: a copy of the donor's, bones moved through F
    narm_data = darm.data.copy()
    narm = bpy.data.objects.new("Armature", narm_data)
    sc.collection.objects.link(narm)
    mw = darm.matrix_world.copy()
    loc, rot, scl = mw.decompose()
    narm.rotation_mode = "QUATERNION"
    narm.rotation_quaternion = rot
    narm.scale = scl * s
    narm.location = (0, 0, 0)
    bpy.context.view_layer.update()
    inv = narm.matrix_world.inverted()
    bpy.context.view_layer.objects.active = narm
    narm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for eb in narm_data.edit_bones:
        h = darm.matrix_world @ darm.data.bones[eb.name].head_local
        t = darm.matrix_world @ darm.data.bones[eb.name].tail_local
        eb.head = inv @ Vector(F(np.array(tuple(h))))
        eb.tail = inv @ Vector(F(np.array(tuple(t))))
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()
    bone_pos = {b.name: (np.array(tuple(narm.matrix_world @ b.head_local)), np.array(tuple(narm.matrix_world @ b.tail_local))) for b in narm.data.bones}
    # report: joint inside-mesh check (distance of each main joint to the nearest body vertex)
    kd = kdtree.KDTree(len(P))
    for i, p in enumerate(P):
        kd.insert(tuple(p), i)
    kd.balance()
    main_j = ["Hip", "Spine02", "Head", "L_Upperarm", "L_Forearm", "L_Hand", "R_Upperarm", "R_Forearm", "R_Hand", "L_Thigh", "L_Calf", "L_Foot", "R_Thigh", "R_Calf", "R_Foot"]
    print("fit: joint -> nearest mesh vertex (m):", {j: round(kd.find(tuple(bone_pos[j][0]))[2], 3) for j in main_j})

    if os.environ.get("ORACLE"):  # diagnostic only: Tripo's own rig of the same mesh; never used by the fit
        before2 = set(sc.objects)
        acts0 = set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=os.path.join(MODEL_DIR, os.environ["ORACLE"] + ".glb"))
        o2 = [o for o in set(sc.objects) - before2]
        oa = next(o for o in o2 if o.type == "ARMATURE")
        err = {j: round(float(np.linalg.norm(np.array(tuple(oa.matrix_world @ oa.data.bones[j].head_local)) - bone_pos[j][0])), 3) for j in main_j}
        print("oracle: joint error vs Tripo's own rig (m):", err, "mean", round(float(np.mean(list(err.values()))), 3))
        for o in o2:
            bpy.data.objects.remove(o)
        for a in set(bpy.data.actions) - acts0:
            bpy.data.actions.remove(a)
    # ---- mesh into the armature's local space, rest = static mesh
    me = body_obj.data
    mesh_new = me.copy()
    bpy.data.objects.remove(body_obj)
    for o in (dmesh,):
        pass
    bobj = bpy.data.objects.new("body", mesh_new)
    sc.collection.objects.link(bobj)
    for v, p in zip(mesh_new.vertices, P):
        v.co = inv @ Vector(tuple(p))
    bobj.parent = narm
    mod_dummy = None
    bpy.context.view_layer.update()

    # welded-neighbour pairs for the tear metric and the smoothing
    kdn = kdtree.KDTree(len(P))
    for i, p in enumerate(P):
        kdn.insert(tuple(p), i)
    kdn.balance()
    nb = [[j for (_, j, d) in kdn.find_range(tuple(P[i]), SMOOTH_R) if j != i] for i in range(len(P))]
    pairs = np.array([(i, j) for i in range(len(P)) for j in nb[i] if j > i and np.linalg.norm(P[i] - P[j]) > 0.004])
    rest = np.linalg.norm(P[pairs[:, 0]] - P[pairs[:, 1]], axis=1)

    bnames = [b.name for b in narm.data.bones]
    hand_of = None
    if item is not None:
        dl = np.array([np.linalg.norm(np.cross(bone_pos[h][0] - ic, idr)) for h in ("L_Hand", "R_Hand")])
        hand_of = ("L_Hand", "R_Hand")[int(dl.argmin())]
        print("item: %d vertices (thin tall item above the body), nearest hand %s (line distances %s)" % (item.sum(), hand_of, np.round(dl, 3)))
    else:
        print("item: none found")

    def set_weights(W: np.ndarray) -> None:
        """Writes the (N, bones) weight matrix into the body's vertex groups (4 strongest, normalised, item rigid)."""
        bobj.vertex_groups.clear()
        grp = {n: bobj.vertex_groups.new(name=n) for n in bnames}
        W = W.copy()
        for i in range(len(W)):
            if item is not None and item[i]:
                W[i] = 0
                W[i, bnames.index(hand_of)] = 1.0
            else:
                keep = np.argsort(W[i])[-4:]
                m = np.zeros_like(W[i])
                m[keep] = W[i][keep]
                W[i] = m / max(m.sum(), 1e-9)
        for i in range(len(W)):
            for b in np.nonzero(W[i] > 1e-4)[0]:
                grp[bnames[b]].add([i], float(W[i, b]), "REPLACE")

    def attach_modifier() -> None:
        for m in list(bobj.modifiers):
            bobj.modifiers.remove(m)
        m = bobj.modifiers.new("Armature", "ARMATURE")
        m.object = narm

    # transfer weights
    def method_transfer() -> np.ndarray:
        dtri = [tuple(t.vertices) for t in dmesh.data.loop_triangles]
        dmesh.data.calc_loop_triangles()
        dtri = [tuple(t.vertices) for t in dmesh.data.loop_triangles]
        Dw = F(D)
        bvh = BVHTree.FromPolygons([tuple(v) for v in Dw], dtri)
        # donor weights are indexed by the donor's group order; map to the bone order
        col = [names.index(n) for n in bnames]
        W = np.zeros((len(P), len(bnames)))
        from mathutils.interpolate import poly_3d_calc
        for i, p in enumerate(P):
            loc_, nrm, fi, dist = bvh.find_nearest(Vector(tuple(p)))
            tri = dtri[fi]
            bw = poly_3d_calc([Vector(tuple(Dw[k])) for k in tri], loc_)
            W[i] = sum(bw[a] * DW[tri[a]][col] for a in range(3))
        # gate by distance to the fitted bone segments
        dist = np.stack([seg_dist(P, bone_pos[n][0], bone_pos[n][1]) for n in bnames], axis=1)
        dmin = dist.min(axis=1, keepdims=True)
        W = np.where(dist - dmin <= GATE_SLACK, W, W * GATE_FLOOR)
        W = W / np.maximum(W.sum(axis=1, keepdims=True), 1e-9)
        for _ in range(SMOOTH_PASSES):  # smooth over welded neighbours (also joins the UV seams)
            W2 = W.copy()
            for i in range(len(P)):
                if nb[i]:
                    W2[i] = (1 - SMOOTH_BLEND) * W[i] + SMOOTH_BLEND * W[nb[i]].mean(axis=0)
            W = W2
        return W

    def read_group_weights() -> np.ndarray:
        W = np.zeros((len(P), len(bnames)))
        gi2 = {g.index: bnames.index(g.name) for g in bobj.vertex_groups if g.name in bnames}
        for v in bobj.data.vertices:
            for g in v.groups:
                if g.group in gi2:
                    W[v.index, gi2[g.group]] = g.weight
        return W

    def method_auto(kind: str):
        bobj.vertex_groups.clear()
        for m in list(bobj.modifiers):
            bobj.modifiers.remove(m)
        bobj.parent = None
        for o in sc.objects:
            o.select_set(False)
        bobj.select_set(True)
        narm.select_set(True)
        bpy.context.view_layer.objects.active = narm
        if kind == "envelope":
            for b in narm.data.bones:
                b.envelope_distance = max(0.03, b.length * 0.45)
                b.head_radius = b.tail_radius = max(0.02, b.length * 0.18)
        try:
            bpy.ops.object.parent_set(type="ARMATURE_AUTO" if kind == "bone_heat" else "ARMATURE_ENVELOPE")
        except RuntimeError as e:
            print("   %s: parent_set failed: %s" % (kind, str(e).strip().splitlines()[-1]))
            return None
        return read_group_weights()

    narm.animation_data_create()
    walk = bpy.data.actions.new("walk")
    narm.animation_data.action = walk
    for f in range(wf0, wf1 + 1):
        for nm, (lc, rq, sl) in walk_samples[f].items():
            pb = narm.pose.bones[nm]
            pb.location, pb.rotation_quaternion, pb.scale = lc, rq, sl
            pb.keyframe_insert("location", frame=f - wf0)
            pb.keyframe_insert("rotation_quaternion", frame=f - wf0)
            pb.keyframe_insert("scale", frame=f - wf0)
    for pb in narm.pose.bones:
        pb.location, pb.rotation_quaternion, pb.scale = (0, 0, 0), (1, 0, 0, 0), (1, 1, 1)
    nwalk = wf1 - wf0
    frames = list(range(0, nwalk + 1, max(1, nwalk // 8)))
    results = {}
    chosen = None
    keep_W = None
    for meth in METHODS:
        if meth == "transfer":
            W = method_transfer()
        else:
            W = method_auto(meth)
        if W is None:
            results[meth] = "failed"
            continue
        zero = int((W.sum(axis=1) < 0.5).sum())
        used = int((W.max(axis=0) > 0.05).sum())
        bobj.parent = narm
        bobj.parent_type = "OBJECT"
        bobj.matrix_parent_inverse = Matrix.Identity(4)
        set_weights(W)
        attach_modifier()
        narm.animation_data_create()
        narm.animation_data.action = walk
        bpy.context.view_layer.update()
        worst, p995, squash = tear_metric(bobj, narm, pairs, rest, frames)
        results[meth] = {"unweighted": zero, "bones_used": used, "worst_stretch": round(worst, 2), "p99.5": round(p995, 2), "min_ratio": round(squash, 2)}
        print("method %-9s %s" % (meth, results[meth]))
        ok = zero == 0 and used >= 40 and worst < 3.0
        if ok and chosen is None:
            chosen, keep_W = meth, W
            if not os.environ.get("ALL_METHODS"):
                break
    if chosen is None:
        chosen, keep_W = "transfer", method_transfer()
        print("no method passed the check; using transfer anyway")
    print("BINDING USED:", chosen)
    bobj.parent = narm
    bobj.matrix_parent_inverse = Matrix.Identity(4)
    set_weights(keep_W)
    attach_modifier()
    # ---- animations
    narm.animation_data_create()
    narm.animation_data.action = walk
    selfrig_anims.add_actions(narm, bone_pos, hand_of)
    narm.animation_data.action = walk
    sc.frame_start, sc.frame_end = 0, nwalk
    sc.frame_set(0)
    for o in list(sc.objects):
        if o not in (narm, bobj):
            bpy.data.objects.remove(o)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=False, export_animations=True,
                              export_skins=True, export_image_format="JPEG", export_image_quality=85)
    lo = min((bobj.matrix_world @ v.co).z for v in bobj.data.vertices)
    hi = max((bobj.matrix_world @ v.co).z for v in bobj.data.vertices)
    print("wrote", OUT, os.path.getsize(OUT), "height", round(hi - lo, 3), "feet z", round(lo, 3),
          "tris", sum(len(p.vertices) - 2 for p in bobj.data.polygons), "bones", len(narm.data.bones), "actions", [a.name for a in bpy.data.actions])


main()
