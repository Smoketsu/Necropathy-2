"""Renders the prop previews into docs/models/: props_lineup.png (every prop at true relative scale beside a 2 m necromancer
silhouette), props_lineup_small.png (game-like view from above and behind, a 2 m figure about 110 px tall) and a close
render per unique object (props_<name>.png: boss_gate, soul_font, coffin, coffin_open, grave_mound, dead_tree_a,
gravestone_round, soul_crystal, gold_coin).
Run:  ./run.sh render_props.py     (Blender Workbench, vertex colours shown; the glow parts are just bright colour here)
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_previews as rp  # noqa: E402
from common import *  # noqa: E402,F401
from common import _finish  # noqa: E402,F401

# Props in line-up order, left to right: (file stem in assets/models/props, x m, y m (negative = back row), yaw degrees).
LINEUP: list = [("gold_coin", -8.2, 0.0, 0), ("soul_crystal", -7.4, 0.0, 0), ("gravestone_round", -6.2, 0.0, 0),
                ("gravestone_cross", -4.8, 0.0, 0), ("gravestone_broken", -3.4, 0.0, 0), ("standing_stone", -2.1, 0.0, 0),
                ("dead_tree_a", -0.7, 0.0, 0), ("dead_tree_b", 0.7, 0.0, 0), ("grave_mound", 2.3, 0.0, 0), ("coffin", 4.1, 0.0, 90),
                ("coffin_open", 6.0, 0.0, 90), ("soul_font", -3.0, -6.0, 0), ("boss_gate", 4.5, -6.0, 0)]
# Where the 2 m necromancer silhouette stands (x metres, left of the first prop group's end).
FIGURE_X: float = 8.0
# Camera for the line-ups: target (x, y, z), distance m.
TARGET: tuple = (0.0, -2.0, 1.7)
# Close-up renders: (name, camera distance m, target height m, azimuth degrees from the front).
CLOSE: list = [("boss_gate", 12.5, 1.9, 25), ("soul_font", 9.0, 1.1, 30), ("coffin", 4.4, 0.3, 40), ("coffin_open", 4.8, 0.4, 40),
               ("grave_mound", 3.6, 0.4, 30), ("dead_tree_a", 6.0, 1.2, 30), ("gravestone_round", 3.4, 0.6, 30),
               ("soul_crystal", 1.6, 0.35, 30), ("gold_coin", 1.3, 0.05, 25)]


def _import(name: str, x: float = 0.0, y: float = 0.0, yaw: float = 0.0) -> None:
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODEL_DIR, "props", name + ".glb"))
    new = set(bpy.context.scene.objects) - before
    em = bpy.data.objects.new("slot_" + name, None)
    bpy.context.scene.collection.objects.link(em)
    for o in new:
        if o.parent is None:
            o.parent = em
    em.location.x = x
    em.location.y = y
    em.rotation_euler.z = math.radians(yaw)


def _paint_floor(color: tuple) -> None:
    """Give the preview ground a vertex colour (the VERTEX shading mode reads colour attributes)."""
    fl = bpy.context.scene.objects["floor"]
    attr = fl.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for d in attr.data:
        d.color = (*color, 1.0)


def _figure(x: float) -> None:
    """A 2 m dark-violet necromancer silhouette (hooded cone robe, head, hat point) for scale."""
    from props_common import _paint_material  # noqa: F401
    cols = hex_rgb("#4a3a66")
    m = mat("figure", "#4a3a66")
    parts = [lathe("robe", [(0.0, 0.5), (0.5, 0.36), (1.3, 0.28), (1.5, 0.2)], m, seg=10, base=(x, 0, 0), caps=(True, True)),
             sphere("head", (x, 0, 1.65), (0.18, 0.18, 0.2), m, seg=8, rings=4),
             tube("hat", (x, 0, 1.7), (x + 0.1, 0, 2.0), 0.22, 0.0, m, seg=8)]
    for o in parts:
        attr = o.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        for d in attr.data:
            d.color = (*cols, 1.0)


def _setup(w: int, h: int, floor_r: float, ground: tuple) -> None:
    rp._setup(w, h, floor_r)
    sh = bpy.context.scene.display.shading
    sh.color_type = "VERTEX"
    _paint_floor(ground)


def lineup() -> None:
    rp.reset_scene()
    for n, x, y, yaw in LINEUP:
        _import(n, x, y, yaw)
    _figure(FIGURE_X)
    _setup(2600, 700, 16.0, hex_rgb("#4b5f45"))
    rp._shoot(os.path.join(rp.OUT_DIR, "props_lineup.png"), Vector(TARGET), 13.5, 0, 9, 33)


def lineup_small() -> None:
    rp.reset_scene()
    for n, x, y, yaw in LINEUP:
        _import(n, x, -y, yaw)  # big pieces to the far side of the row, away from this behind-view camera
    _figure(FIGURE_X)
    _setup(1900, 420, 40.0, hex_rgb("#74906a"))
    sc = bpy.context.scene
    sc.world.color = hex_rgb("#74906a")
    rp._shoot(os.path.join(rp.OUT_DIR, "props_lineup_small.png"), Vector((0.0, 2.0, 1.0)), 17.0, 180, 38, 31)


def close(name: str, dist: float, tz: float, az: float) -> None:
    rp.reset_scene()
    _import(name)
    _setup(900, 900, max(dist * 0.35, 2.0), hex_rgb("#4b5f45"))
    rp._shoot(os.path.join(rp.OUT_DIR, f"props_{name}.png"), Vector((0, 0, tz)), dist, az, 16, 28)


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    todo = which or ["lineup", "small"] + [c[0] for c in CLOSE]
    for t in todo:
        if t == "lineup":
            lineup()
        elif t == "small":
            lineup_small()
        else:
            close(*next(c for c in CLOSE if c[0] == t))
        print("rendered", t)
