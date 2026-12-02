"""Shared helpers for the scripted world props (gravestones, trees, coffin, Soul Font, Boss Gate, pickups).

The props use the same primitives as the other models (common.py) but finish differently so they sit with the painted
Tripo characters: every part's flat material colour is BAKED into a vertex colour with a soft hand-painted shading (darker
toward the ground, lighter on up-facing faces, a little deterministic speckle), then all parts are joined into ONE mesh with ONE
material (vertex colours, no texture).  Parts whose material name starts with "glow" are joined into a second mesh with an emissive
material of the same colour (soul-teal water, gems), so the game can drive its brightness on its own.
Conventions as common.py: metres, origin at the middle of the footprint on the ground (z = 0), front on +Y in Blender
(-Z in Godot), +Y up in the .glb.  Output: assets/models/props/<name>.glb.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401
from common import _finish  # noqa: E402,F401  (the underscore name is not star-exported)

# Output folder of the prop models.
PROP_DIR: str = os.path.join(MODEL_DIR, "props")
# Vertex colour attribute name used by the baked paint.
COL: str = "Col"
# Painted shading: share of the colour kept at the ground (0..1) and how much the shade rises to the top of the prop.
AO_FLOOR: float = 0.66
# Extra brightness on faces that look up (0 = none, share of colour).
TOP_LIGHT: float = 0.14
# Deterministic speckle amplitude (share of colour).
SPECKLE: float = 0.07

# Shared palette (sRGB hex; the sprites' blue-grey stone, mossy greens, soul-teal).
STONE = "#8d97ad"
STONE_LIGHT = "#aab4c8"
STONE_DARK = "#5e6679"
MOSS = "#6c9a3c"
MOSS_DARK = "#4a7530"
EARTH = "#5b4332"
EARTH_DARK = "#3f2e23"
BONE = "#e4d7b2"
TEAL = "#38e0c2"
TEAL_DEEP = "#1d9c92"
GOLD = "#f3c248"
CREAM = "#dccfa6"


def _noise(x: float, y: float, z: float) -> float:
    """Deterministic value noise -1..1 from a position (no RNG: models rebuild bit-identically)."""
    return math.modf(abs(math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453))[0] * 2.0 - 1.0


def rock(name, center, radii, material, seg=7, rings=4, jit=0.12, seed=1, rot=(0, 0, 0), floor=True):
    """A chunky boulder: an ellipsoid with deterministic vertex jitter (fraction of the radii) and, with floor=True, a flat
    base clamped to the ground (z = 0) so it sits on the terrain.  Triangles ~ seg * (2 * rings - 2)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    for v in bm.verts:
        k = 1.0 + jit * _noise(v.co.x * 3 + seed, v.co.y * 3 - seed, v.co.z * 3 + seed * 0.5)
        v.co.x *= radii[0] * k
        v.co.y *= radii[1] * k
        v.co.z *= radii[2] * k
    m = Matrix.Translation(Vector(center)) @ Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    if floor:
        for v in bm.verts:
            v.co.z = max(v.co.z, 0.0)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    return _finish(name, bm, material, tuple(center), smooth=False)


def dome(name, center, rx, ry, height, material, seg=10, rings=3, jit=0.08, seed=1):
    """A low earth mound / moss cap: the upper half of an ellipsoid (radii rx, ry, height) standing on z = center.z, open
    underneath.  Triangles ~ seg * (2 * rings - 1)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings * 2, radius=1.0)
    for v in list(bm.verts):
        k = 1.0 + jit * _noise(v.co.x * 3 + seed, v.co.y * 3, seed)
        v.co.x *= rx * k
        v.co.y *= ry * k
        v.co.z = max(v.co.z, 0.0) * height
    bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(center)), verts=bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bm.faces.ensure_lookup_table()
    flat = [f for f in bm.faces if all(abs(v.co.z - center[2]) < 1e-6 for v in f.verts)]
    bmesh.ops.delete(bm, geom=flat, context="FACES_ONLY")
    return _finish(name, bm, material, tuple(center), smooth=False)


def _paint_material(name: str, glow_rgb=None):
    """Material that shows the baked vertex colours (Color Attribute -> Base Color); glow_rgb adds a constant emission."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = COL
    nt.links.new(vc.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.95
    if glow_rgb is not None:
        b.inputs["Emission Color"].default_value = (*glow_rgb, 1.0)
        b.inputs["Emission Strength"].default_value = 2.0
    return m


def finish(name: str, height: float = None, scale: float = 1.0) -> list:
    """Bake colours, join and return the final objects: [body] (+ one object per glow colour); scale = uniform size factor
    applied to every part about the ground origin (fits a model to its billboard's footprint).
    Every mesh object's material colour (set by mat()) becomes its vertex colour, shaded as described at the top."""
    bpy.context.view_layer.update()
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    lo, hi = bounds()
    h = max(hi.z - max(lo.z, 0.0), 1e-3) * scale if height is None else height
    groups: dict = {}
    for o in objs:
        m = o.data.materials[0]
        base = Vector(m.diffuse_color[:3])
        o.data.transform(Matrix.Scale(scale, 4) @ o.matrix_world)
        o.matrix_world = Matrix.Identity(4)
        o.parent = None
        me = o.data
        me.calc_loop_triangles()
        attr = me.color_attributes.new(COL, "FLOAT_COLOR", "CORNER")
        glow = m.name.startswith("glow")
        for poly in me.polygons:
            n = poly.normal
            for li in poly.loop_indices:
                p = me.vertices[me.loops[li].vertex_index].co
                if glow:
                    k = 0.85 + 0.15 * max(0.0, n.z) + 0.1 * _noise(p.x * 5, p.y * 5, p.z * 5)
                else:
                    ao = AO_FLOOR + (1.0 - AO_FLOOR) * min(1.0, max(0.0, p.z / h)) ** 0.6
                    k = ao + TOP_LIGHT * max(0.0, n.z) + SPECKLE * _noise(p.x * 9, p.y * 9, p.z * 9)
                c = base * k
                attr.data[li].color = (min(c.x, 1.0), min(c.y, 1.0), min(c.z, 1.0), 1.0)
        me.color_attributes.active_color = attr
        key = m.name if glow else "body"
        groups.setdefault(key, []).append((o, base))
    out = []
    for key, lst in groups.items():
        for o in bpy.context.scene.objects:
            o.select_set(False)
        for o, _ in lst:
            o.select_set(True)
        bpy.context.view_layer.objects.active = lst[0][0]
        if len(lst) > 1:
            bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        ob.name = name if key == "body" else f"{name}_{key}"
        ob.data.materials.clear()
        ob.data.materials.append(_paint_material("prop" if key == "body" else key + "_emissive", None if key == "body" else tuple(lst[0][1])))
        for p in ob.data.polygons:
            p.use_smooth = False
        out.append(ob)
    return out


def export_prop(name: str) -> str:
    """Export the scene to assets/models/props/<name>.glb (vertex colours on, no textures) and print triangles / size."""
    os.makedirs(PROP_DIR, exist_ok=True)
    path = os.path.join(PROP_DIR, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_cameras=False,
                              export_lights=False, export_materials="EXPORT", export_normals=True, export_texcoords=False,
                              export_vertex_color="MATERIAL", export_all_vertex_colors=True)
    lo, hi = bounds()
    print(f"PROP {name}: {tri_count()} tris, size {hi.x - lo.x:.2f} x {hi.y - lo.y:.2f} x {hi.z - lo.z:.2f} m (x, depth, height), "
          f"{os.path.getsize(path)} bytes")
    return path


def build_prop(name: str, build, scale: float = 1.0) -> None:
    """Reset the scene, run build(), bake + join (scaled by `scale`), export."""
    reset_scene()
    build()
    finish(name, scale=scale)
    export_prop(name)
