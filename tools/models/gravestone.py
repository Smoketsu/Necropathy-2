"""A graveyard gravestone prop for Necropathy 2: an arched headstone leaning a little in a mound of earth, with a
carved cross panel, a stepped base and a few grass tufts.  Origin at ground level in the middle of the base.
Run:  python gravestone.py   -> assets/models/gravestone.glb
Parts: mound, base, stone (chipped arched slab), chunk (fallen piece), cross_v/cross_h (raised relief), crack, tuft_1..3.
All lengths in metres; the carved face points +Y in Blender (-Z in Godot).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

STONE = "#7f8590"      # weathered grey granite
STONE_DARK = "#5d626c"  # base, crack
EARTH = "#3d2f26"      # burial mound
GRASS = "#4b6b3a"      # tufts
MOSS = "#58733f"       # moss patch on the base
WIDTH = 0.62           # stone width (m)
SHAFT_H = 0.8          # height of the straight part of the slab above the base (m)
THICK = 0.14           # slab thickness (m)
LEAN_DEG = 5.0         # backward lean of the slab (degrees)


def build() -> None:
    stone, dark = mat("stone", STONE, rough=1.0), mat("stone_dark", STONE_DARK, rough=1.0)
    earth, grass, moss = mat("earth", EARTH), mat("grass", GRASS), mat("moss", MOSS)

    tube("mound", (0, -0.45, 0.0), (0, -0.45, 0.2), 0.7, 0.35, earth, seg=8, squash=(0.85, 1.5))
    box("base", (0, 0, 0.1), (0.86, 0.36, 0.2), dark, taper=0.95, bevel=0.015)
    box("moss", (0.2, 0.17, 0.205), (0.3, 0.1, 0.02), moss)

    # headstone silhouette in the X-Z plane: a chipped, uneven arch (a corner broken off the top right, a bite out
    # of the left shoulder, a chipped lower right edge), extruded across Y
    r = WIDTH / 2
    h0, h1 = 0.2, 0.2 + SHAFT_H
    pts = [(-r, h0), (r, h0), (r + 0.01, h0 + 0.18), (r - 0.02, h0 + 0.24), (r, h0 + 0.5), (r, h1 + 0.02),
           (r - 0.1, h1 + 0.17), (r - 0.2, h1 + 0.2), (r - 0.27, h1 + 0.13),  # broken top-right corner
           (r - 0.34, h1 + 0.26), (0.0, h1 + 0.3), (-r * 0.55, h1 + 0.24), (-r + 0.05, h1 + 0.1),
           (-r - 0.015, h1 - 0.04), (-r + 0.03, h1 - 0.1), (-r, h1 - 0.3), (-r + 0.02, h0 + 0.3)]
    st = prism("stone", pts, -THICK / 2, THICK / 2, stone, pivot=(0, 0, 0.2))
    st.rotation_euler[0] = math.radians(-LEAN_DEG)  # lean back (top toward -Y)
    st.rotation_euler[1] = math.radians(2.5)        # and a little sideways
    # carved cross relief on the front face (children of the slab so they lean with it)
    cv = box("cross_v", (0, THICK / 2 + 0.01, 0.2 + SHAFT_H * 0.62), (0.07, 0.03, 0.42), dark, bevel=0.006, pivot=(0, 0, 0.2))
    ch = box("cross_h", (0, THICK / 2 + 0.01, 0.2 + SHAFT_H * 0.75), (0.26, 0.03, 0.07), dark, bevel=0.006, pivot=(0, 0, 0.2))
    cr = box("crack", (0.12, THICK / 2 + 0.005, 0.2 + SHAFT_H * 0.25), (0.03, 0.02, 0.28), dark, rot=(0, 25, 0),
             pivot=(0, 0, 0.2))
    for o in (cv, ch, cr):
        o.rotation_euler[0] = math.radians(-LEAN_DEG)
        o.rotation_euler[1] = math.radians(2.5)
    # a fallen chunk of the broken corner lying on the mound
    box("chunk", (0.38, 0.32, 0.07), (0.16, 0.12, 0.1), stone, rot=(10, 20, 35), taper=0.7, bevel=0.01)
    for i, (x, y) in enumerate([(-0.32, 0.22), (0.38, 0.12), (-0.1, -0.7)]):
        tube(f"tuft_{i + 1}", (x, y, 0.0), (x + 0.02, y, 0.2), 0.07, 0.0, grass, seg=5)


if __name__ == "__main__":
    main_guard(build)
    export_glb("gravestone.glb")
