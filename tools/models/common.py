"""Shared helpers for the Necropathy 2 procedural models (run under Blender's `bpy` python module).

Every model script builds its parts with these primitives (bmesh, no bpy.ops, so it works headless),
puts each part in its own mesh object named after the body part (`arm_L`, `head`, `weapon`, ...) with the
object's ORIGIN AT ITS JOINT (shoulder, hip, neck...) so the model can be rigged later, and exports a
glTF binary to `assets/models/`.

Conventions (owner brief, Dec 1 2026):
  * metres, feet at z = 0, Blender Z up; the model FACES +Y in Blender, which the glTF exporter (+Y up)
    turns into -Z, Godot's forward.  Character's right hand is +X in Blender.
  * flat-shaded low poly, flat colours from a few materials (no image textures).
  * every part is applied (no object transforms except the joint-origin location).
"""
import math
import os
import sys

import bpy  # must come before bmesh
import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

# Repository root (tools/models/ -> repo), used for output paths.
ROOT: str = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# Where the exported .glb files go (relative to ROOT).
MODEL_DIR: str = os.path.join(ROOT, "assets", "models")

_materials: dict = {}  # cache: material name -> bpy material, reset by reset_scene()


def reset_scene() -> None:
    """Empty the Blender scene and the material cache (start of every model script)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _materials.clear()


def hex_rgb(h: str) -> tuple:
    """'#rrggbb' -> linear-ish (r, g, b) floats 0-1 (sRGB values converted to linear for Blender)."""
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def mat(name: str, color: str, rough: float = 0.9, metal: float = 0.0, emit: float = 0.0):
    """Flat material. color '#rrggbb'; rough 0-1; metal 0-1; emit > 0 makes it self-lit (strength)."""
    if name in _materials:
        return _materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*hex_rgb(color), 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit > 0:
        b.inputs["Emission Color"].default_value = (*hex_rgb(color), 1.0)
        b.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = (*hex_rgb(color), 1.0)  # viewport (Workbench) colour
    m.roughness = rough
    m.metallic = 0.0  # viewport (Workbench) only: metallic made the previews look ghostly; glTF uses the node value
    _materials[name] = m
    return m


def _finish(name: str, bm: "bmesh.types.BMesh", material, pivot: tuple, smooth: bool = False):
    """Turn a bmesh into an object at `pivot` (world point; mesh moved so the origin sits there)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.translate(bm, vec=-Vector(pivot), verts=bm.verts)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(material)
    ob = bpy.data.objects.new(name, me)
    ob.location = pivot
    bpy.context.scene.collection.objects.link(ob)
    return ob


def _xf(bm, center, rot_deg=(0, 0, 0)):
    """Rotate (Euler XYZ degrees) then move the verts of `bm` to `center`."""
    m = Matrix.Translation(center) @ Euler([math.radians(a) for a in rot_deg], "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)


def box(name, center, size, material, rot=(0, 0, 0), taper=1.0, pivot=None, top_shift=(0.0, 0.0), bevel=0.0):
    """Box. center (x,y,z) m; size (x,y,z) m; rot Euler degrees; taper scales the TOP face x/y (1 = straight,
    <1 narrows upward); top_shift (x,y) m slides the top face; pivot = joint point for the object origin
    (default: center); bevel (m, 0 = sharp) rounds every edge with one bevel segment."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        top = v.co.z > 0
        v.co.x *= size[0] * (taper if top else 1.0)
        v.co.y *= size[1] * (taper if top else 1.0)
        v.co.z *= size[2]
        if top:
            v.co.x += top_shift[0]
            v.co.y += top_shift[1]
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=1, affect="EDGES")
    _xf(bm, Vector(center), rot)
    return _finish(name, bm, material, pivot if pivot is not None else center)


def sphere(name, center, radii, material, seg=8, rings=5, rot=(0, 0, 0), pivot=None):
    """Ellipsoid. radii (rx,ry,rz) m; seg = longitude segments; rings = latitude rings (triangles ~ seg*rings*2)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co.x *= radii[0]
        v.co.y *= radii[1]
        v.co.z *= radii[2]
    _xf(bm, Vector(center), rot)
    return _finish(name, bm, material, pivot if pivot is not None else center)


def tube(name, p0, p1, r0, r1, material, seg=8, caps=True, squash=(1.0, 1.0), pivot=None):
    """Tapered cylinder / cone from point p0 (radius r0) to p1 (radius r1), metres. r1 = 0 makes a point.
    squash (a, b) scales the cross-section along the two perpendicular axes (flat blades, oval limbs).
    pivot = joint point for the object origin (default p0)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=seg,
                          radius1=r0, radius2=r1, depth=d.length)
    for v in bm.verts:
        v.co.x *= squash[0]
        v.co.y *= squash[1]
    # cone is along +Z centred at origin: align +Z to d and put the middle at the midpoint
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    m = Matrix.Translation((p0 + p1) / 2) @ q.to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    return _finish(name, bm, material, pivot if pivot is not None else p0)


def prism(name, pts, z0, z1, material, pivot=None, axis="y"):
    """Extrude a 2D polygon `pts` [(a,b),...] (counter-clockwise) between z0 and z1 along an axis.
    axis 'y': polygon in the X-Z plane (side silhouettes extruded across Y, e.g. blades, shield faces
    seen from the front are 'y' with z0/z1 as the y range); axis 'z': polygon in the X-Y plane extruded
    in Z (plates, hex shields); axis 'x': polygon (y, z) extruded across X (boot side profiles, crests). For axis 'y' the polygon is (x, z) and z0/z1 are the y extent."""
    bm = bmesh.new()
    def P(a, b, c):  # (polygon a, polygon b, extrusion c) -> xyz for the chosen axis
        return (a, c, b) if axis == "y" else ((c, a, b) if axis == "x" else (a, b, c))
    lo = [bm.verts.new(P(a, b, z0)) for a, b in pts]
    hi = [bm.verts.new(P(a, b, z1)) for a, b in pts]
    bm.faces.new(lo)
    bm.faces.new(list(reversed(hi)))
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    c = Vector((sum(v.co.x for v in bm.verts), sum(v.co.y for v in bm.verts), sum(v.co.z for v in bm.verts))) / len(bm.verts)
    return _finish(name, bm, material, pivot if pivot is not None else tuple(c))


def lathe(name, profile, material, seg=8, base=(0, 0, 0), direction=(0, 0, 1), squash=(1.0, 1.0), wobble=None,
          pivot=None, caps=(True, True), closed=False, roll=0.0):
    """Surface of revolution, the workhorse for robes, limbs, helmets, shields.
    profile [(t, r), ...]: t = metres along `direction` from `base`, r = radius there (0 = a point);
    seg = sides (flat shaded, so 6-8 reads as faceted, 10-12 as folds); squash (a, b) scales the cross-section
    along the two perpendicular axes; wobble(theta, t) -> (radius multiplier, dt offset) for folds and ragged hems;
    caps = (bottom, top) closing n-gons; closed=True joins the last profile ring back to the first (a hollow
    ring: rims, belts); roll = start angle (radians); pivot = joint for the object origin (default base)."""
    bm = bmesh.new()
    rings = []
    for t, r in profile:
        if r <= 1e-6:
            rings.append([bm.verts.new((0, 0, t))])
            continue
        ring = []
        for i in range(seg):
            th = roll + 2 * math.pi * i / seg
            m, dt = wobble(th, t) if wobble else (1.0, 0.0)
            ring.append(bm.verts.new((r * m * math.cos(th) * squash[0], r * m * math.sin(th) * squash[1], t + dt)))
        rings.append(ring)
    pairs = list(zip(rings[:-1], rings[1:])) + ([(rings[-1], rings[0])] if closed else [])
    for a, b in pairs:
        if len(a) == 1 and len(b) == 1:
            continue
        for i in range(seg):
            j = (i + 1) % seg
            if len(a) == 1:
                bm.faces.new((a[0], b[j], b[i]))
            elif len(b) == 1:
                bm.faces.new((a[i], a[j], b[0]))
            else:
                bm.faces.new((a[i], a[j], b[j], b[i]))
    if not closed:
        if caps[0] and len(rings[0]) > 1:
            bm.faces.new(list(reversed(rings[0])))
        if caps[1] and len(rings[-1]) > 1:
            bm.faces.new(rings[-1])
    base, d = Vector(base), Vector(direction).normalized()
    q = Vector((0, 0, 1)).rotation_difference(d)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(base) @ q.to_matrix().to_4x4(), verts=bm.verts)
    return _finish(name, bm, material, pivot if pivot is not None else base)


def limb(name, a, b, ra, rb, material, bulge=0.0, seg=8, pivot=None, squash=(1.0, 1.0), caps=(True, True)):
    """Rounded tapered limb segment from a to b (m): radius ra -> rb with a muscle `bulge` (fraction, 0.2 = +20%
    around 35% of the way). pivot defaults to a (the joint)."""
    L = (Vector(b) - Vector(a)).length
    prof = [(0, ra), (L * 0.35, (ra + (rb - ra) * 0.35) * (1 + bulge)), (L * 0.75, (ra + (rb - ra) * 0.75) * (1 + bulge * 0.4)), (L, rb)]
    return lathe(name, prof, material, seg=seg, base=a, direction=Vector(b) - Vector(a), squash=squash, pivot=pivot,
                 caps=caps)


def fist(name, wrist, direction, size, material, thumb_side=1.0, pivot=None, seg=6):
    """Mitten hand from `wrist` pointing along `direction`; size = hand length (m). A flattened rounded palm plus
    a thumb on the side given by thumb_side (+1 / -1 along X) so it wraps a haft."""
    d = Vector(direction).normalized()
    w = Vector(wrist)
    prof = [(0, 0.34 * size), (0.3 * size, 0.46 * size), (0.75 * size, 0.42 * size), (size, 0.26 * size)]
    h = lathe(name, prof, material, seg=seg, base=w, direction=d, squash=(1.0, 0.72), pivot=pivot if pivot else w)
    th = limb(name + "_thumb", w + d * 0.25 * size + Vector((0.3 * size * thumb_side, 0.12 * size, 0)),
              w + d * 0.7 * size + Vector((0.2 * size * thumb_side, 0.3 * size, 0)), 0.13 * size, 0.1 * size, material,
              seg=5, pivot=pivot if pivot else w)
    return h, th


def place(ob, loc=None, rot=None) -> None:
    """Move / rotate (Euler XYZ degrees) a finished object about its own origin (its joint)."""
    if loc is not None:
        ob.location = Vector(loc)
    if rot is not None:
        ob.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")


def cloth(name, top_w, bot_w, z_top, z_bot, y_top, y_bot, material, nx=8, nz=4, fold_amp=0.04, fold_n=3.0,
          hem_drop=0.1, hem_n=4.0, x=0.0, pivot=None):
    """A hanging cloth sheet (cape, mantle back): width top_w -> bot_w (m) from height z_top down to z_bot,
    sliding from y_top to y_bot (m, negative = behind the body); `fold_amp` (m) vertical folds with `fold_n` waves
    across, `hem_drop` (m) ragged hem cut with `hem_n` points. Single sheet: the material must be double sided
    (every material from mat() is: no back-face culling)."""
    bm = bmesh.new()
    grid = []
    for j in range(nz + 1):
        v = j / nz
        row = []
        for i in range(nx + 1):
            u = 2.0 * i / nx - 1.0
            w = (top_w + (bot_w - top_w) * v) / 2
            z = z_top + (z_bot - z_top) * v
            if j == nz:  # ragged hem
                z -= hem_drop * (0.5 + 0.5 * math.sin(hem_n * math.pi * (u + 1) / 2 * 1.0 + 0.7)) * (1 if i % 2 else 0.4)
            y = y_top + (y_bot - y_top) * v + fold_amp * v * math.sin(fold_n * math.pi * u)
            row.append(bm.verts.new((x + u * w, y, z)))
        grid.append(row)
    for j in range(nz):
        for i in range(nx):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    return _finish(name, bm, material, pivot if pivot is not None else (x, y_top, z_top))


def parent(child, par) -> None:
    """Parent `child` under `par` keeping its world position (both already placed)."""
    child.parent = par
    child.matrix_parent_inverse = par.matrix_world.inverted()


def tri_count(objs=None) -> int:
    """Triangle count of the given objects (default: every mesh object in the scene)."""
    n = 0
    for o in (objs or [o for o in bpy.context.scene.objects if o.type == "MESH"]):
        n += sum(len(p.vertices) - 2 for p in o.data.polygons)
    return n


def export_glb(filename: str) -> str:
    """Export the whole scene to assets/models/<filename> as glTF binary (+Y up, transforms applied).
    Prints the triangle count; returns the path."""
    os.makedirs(MODEL_DIR, exist_ok=True)
    path = os.path.join(MODEL_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                              export_cameras=False, export_lights=False, export_materials="EXPORT",
                              export_normals=True, export_texcoords=False)
    print(f"EXPORTED {filename}: {tri_count()} triangles, {os.path.getsize(path)} bytes")
    return path


def bounds() -> tuple:
    """(min Vector, max Vector) of all mesh objects in world space."""
    bpy.context.view_layer.update()  # matrix_world is stale until the depsgraph runs
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
    return lo, hi


def main_guard(build) -> None:
    """Run `build()` after a scene reset (so a script is `main_guard(build)` at the bottom)."""
    reset_scene()
    build()
    lo, hi = bounds()
    print(f"bounds size {tuple(round(x, 2) for x in (hi - lo))} min z {lo.z:.3f}")
