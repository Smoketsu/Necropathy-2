"""Reduces Tripo's rigged + walk-animated Necromancer GLB to game size, keeping the skeleton, skin weights and the walk.

Run:  ./run.sh reduce_tripo_rigged.py     (needs art_source/tripo/necromancer_walk_raw.glb, ~79 MB, not committed)
Output: assets/models/necromancer_tripo_rigged.glb  (Armature with 78 bones + one skinned mesh + the "walk" action,
feet at z=0, faces +Y in Blender = -Z in Godot).
Steps: import, delete Tripo's stray Icosphere, weld, decimate (collapse; vertex groups = skin weights survive), drop
degenerate faces, scale the whole rig (object scale on the armature, so bone animation is untouched) to HEIGHT_M and
yaw it to face +Y, shrink textures to TEX_PX, export WITHOUT applying modifiers (the armature modifier must stay).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

# Rigged + animated raw download (relative to the repo root).
RAW: str = os.path.join(ROOT, "art_source", "tripo", os.environ.get("RAW", "necromancer_walk_raw.glb"))
# Output file.
OUT: str = os.path.join(MODEL_DIR, os.environ.get("OUT", "necromancer_tripo_rigged.glb"))
# Final height with hat tip and staff flame (metres), same as necromancer_tripo2.glb.
HEIGHT_M: float = float(os.environ.get("HEIGHT_M", "2.0"))
# Triangle count to decimate to (triangles).
TARGET_TRIS: int = int(os.environ.get("TARGET_TRIS", "4500"))
# Longest side of the shrunken textures (pixels).
TEX_PX: int = int(os.environ.get("TEX_PX", "512"))
# Yaw (degrees about Z) so the front faces +Y: Tripo's front is +X in Blender.
YAW_DEG: float = float(os.environ.get("YAW_DEG", "90"))
# Vertex merge distance before decimating (metres, in the raw 1-unit-tall space).
WELD_M: float = 0.0003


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
    print("raw tris", sum(len(p.vertices) - 2 for p in me.polygons), "bones", len(arm.data.bones), "vgroups", len(body.vertex_groups))
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=WELD_M)
    bm.to_mesh(me)
    bm.free()
    me.calc_loop_triangles()
    md = body.modifiers.new("dec", "DECIMATE")
    md.decimate_type = "COLLAPSE"
    md.ratio = min(TARGET_TRIS / max(len(me.loop_triangles), 1), 1.0)
    bpy.ops.object.modifier_move_to_index(modifier="dec", index=0)  # before the armature modifier
    bpy.ops.object.modifier_apply(modifier="dec")
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.dissolve_degenerate(bm, dist=WELD_M, edges=bm.edges)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-12], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.calc_loop_triangles()
    print("final tris", len(me.loop_triangles), "vgroups", len(body.vertex_groups), "modifiers", [m.type for m in body.modifiers])
    # scale + yaw the whole rig, then put the feet on z=0 (world-space box of the body in the rest pose)
    def zrange():
        zs = [(body.matrix_world @ v.co).z for v in me.vertices]
        return min(zs), max(zs)
    lo, hi = zrange()
    k = HEIGHT_M / (hi - lo)
    arm.rotation_mode = "XYZ"
    arm.matrix_world = Matrix.Rotation(math.radians(YAW_DEG), 4, "Z") @ Matrix.Scale(k, 4) @ arm.matrix_world
    bpy.context.view_layer.update()
    lo, hi = zrange()
    arm.location.z -= lo
    bpy.context.view_layer.update()
    xs = [(body.matrix_world @ v.co) for v in me.vertices]
    arm.location.x -= (max(v.x for v in xs) + min(v.x for v in xs)) / 2
    arm.location.y -= (max(v.y for v in xs) + min(v.y for v in xs)) / 2
    for img in bpy.data.images:
        if max(img.size) > TEX_PX:
            s = TEX_PX / max(img.size)
            img.scale(int(img.size[0] * s), int(img.size[1] * s))
    for a in bpy.data.actions:
        print("action", a.name, tuple(a.frame_range))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=False, export_animations=True,
                              export_skins=True, export_image_format="JPEG", export_image_quality=85)
    print("wrote", OUT, os.path.getsize(OUT))


main()
