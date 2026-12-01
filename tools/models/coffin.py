"""A coffin prop for Necropathy 2 (the game's Coffin point of interest; sprite assets/sprites/objects/coffin.png):
a dark hexagonal coffin lying flat, crimson-trimmed, with a slightly smaller raised lid, a ridge, iron handles,
a gold cross and a violet soul-gem glowing on the lid.  Origin at ground level in the middle; the head end
(the wide end) points +Y in Blender (-Z in Godot is the foot end).
Run:  python coffin.py   -> assets/models/coffin.glb
Parts: box (the hexagonal body), lid, lid_ridge, trim (a crimson band), handle_*, cross_v/cross_h, gem, feet.
All lengths in metres.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

WOOD = "#4a2c3a"      # dark plum-black wood
LID = "#5e3a4e"       # lid wood
CRIMSON = "#8a1f2c"   # trim band
IRON = "#55535c"      # handles, corner straps
GOLD = "#cfa43a"      # cross
GEM = "#b07cff"       # soul gem (self-lit)
LENGTH = 2.0          # overall length (m)
WIDTH_HEAD = 0.76     # width at the shoulders (m)
WIDTH_FOOT = 0.36     # width at the feet (m)
HEIGHT = 0.42         # height of the box body (m)


def hexa(sc: float, y_shift: float = 0.0) -> list:
    """The coffin outline (x, y) scaled by sc about the middle, counter-clockwise."""
    hl, hs, hf = LENGTH / 2, WIDTH_HEAD / 2, WIDTH_FOOT / 2
    pts = [(-hf, -hl), (hf, -hl), (hs, 0.28 * hl), (hs * 0.62, hl), (-hs * 0.62, hl), (-hs, 0.28 * hl)]
    return [(x * sc, y * sc + y_shift) for x, y in pts]


def build() -> None:
    wood, lid, red = mat("wood", WOOD), mat("lid", LID), mat("trim", CRIMSON)
    iron, gold, gem = mat("iron", IRON, metal=0.4, rough=0.6), mat("gold", GOLD, metal=0.5, rough=0.5), mat("gem", GEM, emit=2.5)

    prism("box", hexa(1.0), 0.04, HEIGHT, wood, axis="z", pivot=(0, 0, 0))
    prism("trim", hexa(1.015), HEIGHT * 0.45, HEIGHT * 0.6, red, axis="z", pivot=(0, 0, 0))
    prism("lid", hexa(0.93), HEIGHT, HEIGHT + 0.07, lid, axis="z", pivot=(0, 0, 0))
    prism("lid_ridge", hexa(0.55), HEIGHT + 0.07, HEIGHT + 0.12, lid, axis="z", pivot=(0, 0, 0))
    for sx in (1, -1):
        for i, y in enumerate((-0.45, 0.25)):
            w = WIDTH_FOOT / 2 + (WIDTH_HEAD - WIDTH_FOOT) / 2 * (y + 1.0) / 1.28
            box(f"handle_{'R' if sx > 0 else 'L'}{i}", (sx * (w + 0.015), y, HEIGHT * 0.55), (0.03, 0.2, 0.05), iron,
                bevel=0.008, pivot=(0, 0, 0))
        for i, y in enumerate((-0.85, 0.85)):
            box(f"strap_{'R' if sx > 0 else 'L'}{i}", (0, y, HEIGHT + 0.075), (0.5 if i else 0.32, 0.05, 0.03), iron, pivot=(0, 0, 0))
    box("cross_v", (0, 0.3, HEIGHT + 0.14), (0.06, 0.55, 0.03), gold, bevel=0.006, pivot=(0, 0, 0))
    box("cross_h", (0, 0.5, HEIGHT + 0.14), (0.3, 0.06, 0.03), gold, bevel=0.006, pivot=(0, 0, 0))
    sphere("gem", (0, 0.1, HEIGHT + 0.17), (0.07, 0.07, 0.06), gem, seg=8, rings=4, pivot=(0, 0, 0))
    for sx in (1, -1):
        for y in (-0.85, 0.85):
            box(f"foot_{sx}_{y}", (sx * 0.2 * (1.3 if y > 0 else 0.8), y, 0.02), (0.1, 0.1, 0.04), iron, pivot=(0, 0, 0))


if __name__ == "__main__":
    main_guard(build)
    export_glb("coffin.glb")
