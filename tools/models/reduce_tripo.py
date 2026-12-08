"""Reduces a Tripo-generated character GLB (art_source/tripo/<name>_raw.glb) to game size (any character; env RAW, OUT, HEIGHT_M, TARGET_TRIS, TEX_PX).

Run:  ./run.sh reduce_tripo.py     (needs the raw file; it is not committed, it is ~55 MB)
Output: assets/models/<OUT> (default necromancer_tripo.glb; one textured mesh, feet at z=0, faces +Y in Blender = -Z in Godot).
Steps: import, join the meshes, scale to HEIGHT_M, put the feet on the origin, turn to face +Y, weld, decimate
(collapse) to about TARGET_TRIS triangles, shrink every texture to TEX_PX, export.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

# Raw Tripo download (relative to the repo root).
RAW: str = os.path.join(ROOT, "art_source", "tripo", os.environ.get("RAW", "necromancer_raw.glb"))
# Output file. RAW, OUT and HEIGHT_M can be overridden by environment variables (the concept-based model: necromancer_raw2.glb -> necromancer_tripo2.glb, 2.0 m with hat and flame = about 1.8 m to the hood).
OUT: str = os.path.join(MODEL_DIR, os.environ.get("OUT", "necromancer_tripo.glb"))
# Final height of the figure including hat tip and staff flame (metres); the scripted model is about 1.85 m.
HEIGHT_M: float = float(os.environ.get("HEIGHT_M", "1.85"))
# Triangle count to decimate to (triangles; override with env TARGET_TRIS; the brief asked 3,000-5,000 for the Necromancer).
TARGET_TRIS: int = int(os.environ.get("TARGET_TRIS", "4500"))
# Longest side of the shrunken textures (pixels; override with env TEX_PX).
TEX_PX: int = int(os.environ.get("TEX_PX", "512"))
# Yaw applied after import (degrees, about Z, Blender): Tripo faces +X, the game wants the front on +Y.
YAW_DEG: float = float(os.environ.get("YAW_DEG", "90"))
# Vertex merge distance before decimating (metres).
WELD_M: float = float(os.environ.get("WELD_M", "0.0005"))


def tris(ob) -> int:
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


def main() -> None:
    reset_scene()
    bpy.ops.import_scene.gltf(filepath=RAW)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in bpy.context.scene.objects:  # flatten hierarchy, keep world transforms
        o.select_set(False)
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    raw_tris = sum(tris(o) for o in meshes)
    if len(meshes) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    print("raw meshes", len(meshes), "raw tris", raw_tris, "verts", len(ob.data.vertices))
    # scale, yaw, feet to origin (apply so no object transform remains)
    me = ob.data
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me.transform(Matrix.Rotation(math.radians(YAW_DEG), 4, "Z"))  # (the glTF importer uses quaternion rotation, so no rotation_euler)
    zs = [v.co.z for v in me.vertices]
    k = HEIGHT_M / (max(zs) - min(zs))
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    off = Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, min(zs)))
    for v in me.vertices:
        v.co = (v.co - off) * k
    # weld + decimate
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=WELD_M)
    bm.to_mesh(me)
    bm.free()
    ratio = TARGET_TRIS / max(tris(ob), 1)
    md = ob.modifiers.new("dec", "DECIMATE")
    md.decimate_type = "COLLAPSE"
    md.ratio = min(ratio, 1.0)
    bpy.ops.object.modifier_apply(modifier="dec")
    bm = bmesh.new()  # drop zero-area faces / loose bits the collapse leaves (Godot warned about non-finite normals)
    bm.from_mesh(me)
    bmesh.ops.dissolve_degenerate(bm, dist=WELD_M, edges=bm.edges)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-10], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    print("final tris", tris(ob))
    ob.name = "necromancer_tripo"
    for p in ob.data.polygons:
        p.use_smooth = True
    # shrink textures
    for img in bpy.data.images:
        if img.size[0] > TEX_PX or img.size[1] > TEX_PX:
            s = TEX_PX / max(img.size)
            img.scale(int(img.size[0] * s), int(img.size[1] * s))
        print("image", img.name, tuple(img.size))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True,
                              export_image_format="JPEG", export_image_quality=85)
    print("wrote", OUT, os.path.getsize(OUT))


main()
