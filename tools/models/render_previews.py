"""Renders the preview PNGs in docs/models/ from the exported .glb files (Blender Workbench, no GPU needed).

Run:  python render_previews.py [name ...]   (default: every model + the line-up)
Outputs: docs/models/<name>_front.png (front three-quarter), <name>_back.png, lineup.png (all five at true
relative scale).  It imports the .glb files, so it also checks that the exports load.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

# Model names (file stems in assets/models) in line-up order, left to right.
NAMES: list = ["necromancer", "skeleton_warrior", "covenant_recruit", "sir_alaric", "gravestone", "coffin"]
# Output folder for the PNGs.
OUT_DIR: str = os.path.join(ROOT, "docs", "models")
# Neutral grey-blue background (linear RGB) and image size (px).
BG: tuple = (0.17, 0.18, 0.21)
SIZE: int = 800
# Radius (m) of the ground disc under the model.
FLOOR_R: float = 2.2
# Camera field of view (degrees, vertical) and elevation above the horizon (degrees) for single-model shots.
FOV: float = 28.0
ELEV: float = 12.0


def _setup(w: int, h: int, floor_r: float = FLOOR_R) -> None:
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.film_transparent = False
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_cavity = False
    sh.show_object_outline = True
    sh.object_outline_color = (0.02, 0.02, 0.03)
    sh.show_shadows = True
    sh.shadow_intensity = 0.5
    sc.display.render_aa = "8"
    sc.view_settings.view_transform = "Standard"
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = BG
    # a ground disc so feet read
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, radius=floor_r, segments=48)
    me = bpy.data.meshes.new("floor")
    bm.to_mesh(me)
    bm.free()
    g = bpy.data.objects.new("floor", me)
    g.data.materials.append(mat("floor_mat", "#3a3d46"))
    sc.collection.objects.link(g)


def _shoot(path: str, target: Vector, dist: float, az: float, elev: float, fov: float) -> None:
    """Camera at azimuth az (degrees from the model's front, +Y, turning toward +X) looking at target."""
    sc = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.sensor_fit = "VERTICAL"  # set BEFORE the angle, which is converted to a lens with the current fit
    cam.data.angle = math.radians(fov)
    cam.data.clip_end = 200
    sc.collection.objects.link(cam)
    a, e = math.radians(az), math.radians(elev)
    cam.location = target + Vector((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))) * dist
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)


def _import(name: str, dx: float = 0.0) -> None:
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODEL_DIR, name + ".glb"))
    if dx:
        for o in bpy.context.scene.objects:
            if o.parent is None and o.name != "floor" and not getattr(o, "_moved", False) and o.get("lineup") is None:
                o.location.x += dx
                o["lineup"] = 1


def single(name: str) -> None:
    reset_scene()
    _import(name)
    lo, hi = bounds()
    _setup(SIZE, SIZE)
    mid = (lo + hi) / 2
    h = hi.z - lo.z
    target = Vector((mid.x, mid.y, h * 0.5))
    dist = (max(h, hi.x - lo.x, hi.y - lo.y) * 0.62 + 0.2) / math.tan(math.radians(FOV / 2)) + 0.5
    os.makedirs(OUT_DIR, exist_ok=True)
    _shoot(os.path.join(OUT_DIR, f"{name}_front.png"), target, dist, 35, ELEV, FOV)
    _shoot(os.path.join(OUT_DIR, f"{name}_back.png"), target, dist, 180 - 35, ELEV, FOV)
    _shoot(os.path.join(OUT_DIR, f"{name}_side.png"), target, dist, 90, ELEV, FOV)


# Line-up x positions (m, +X is image-left from the front) and yaw (degrees) per model, in NAMES order.
LINEUP_X: list = [4.2, 2.7, 1.2, -1.4, -4.0, -5.6]
LINEUP_YAW: list = [0, 0, 0, 0, 20, 55]


def _place_all(small: bool) -> None:
    """Import every model into the scene at its line-up slot (parented to an empty so it can be yawed)."""
    for n, x, yaw in zip(NAMES, LINEUP_X, LINEUP_YAW):
        before = set(bpy.context.scene.objects)
        _import(n)
        new = set(bpy.context.scene.objects) - before
        em = bpy.data.objects.new("slot_" + n, None)
        bpy.context.scene.collection.objects.link(em)
        for o in new:
            if o.parent is None:
                o.parent = em
        em.location.x = x
        em.rotation_euler.z = math.radians(yaw)


def lineup() -> None:
    """lineup.png: all models at true relative scale, seen from the front."""
    reset_scene()
    _place_all(False)
    _setup(2400, 800, 8.0)
    _shoot(os.path.join(OUT_DIR, "lineup.png"), Vector((-0.7, 0, 1.45)), 12.5, 0, 8, 28)


# Ground and background colour of the small line-up (the game's mid grey-green ground) and its size / figure height.
SMALL_GROUND: tuple = (0.2, 0.3, 0.17)
SMALL_PX: tuple = (1500, 360)


def lineup_small() -> None:
    """lineup_small.png: the game's view: camera above and behind, a 1.8 m figure about 120 px tall."""
    reset_scene()
    _place_all(True)
    _setup(SMALL_PX[0], SMALL_PX[1], 30.0)
    sc = bpy.context.scene
    sc.world.color = SMALL_GROUND
    sc.objects["floor"].data.materials.clear()
    sc.objects["floor"].data.materials.append(mat("ground", "#74906a"))
    # 1.8 m = 120 px of 360: the view is 5.4 m tall; elevation 38 deg foreshortens, so use ~9.5 m of distance
    _shoot(os.path.join(OUT_DIR, "lineup_small.png"), Vector((-0.7, 0, 1.0)), 9.5, 180, 38, 31)


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    which = which or NAMES + ["lineup", "lineup_small"]
    for n in which:
        (lineup() if n == "lineup" else lineup_small() if n == "lineup_small" else single(n))
        print("rendered", n)
