"""The Necromancer (player) for Necropathy 2: a hooded violet robe, a crooked staff with a glowing soul orb.

Design reference: assets/sprites/necromancer.png (violet pointed hood, dark face, pale-blue orb staff).
Run:  python necromancer.py   (needs the `bpy` pip module)   -> assets/models/necromancer.glb
Parts (each its own object, origin at its joint): robe_skirt, torso, belt, mantle, hood, hood_tip, face,
eye_L/eye_R, skull_charm, boot_L/boot_R, arm_L/arm_R (origin shoulder), hand_L/hand_R (origin wrist), staff (+ orb).
Every parameter below is in metres unless noted; the character faces +Y in Blender (-Z in Godot).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

# --- palette (flat materials; matches the sprite's violet robe, pale-blue orb) ---
ROBE = "#5b3a8c"      # main robe colour
ROBE_DARK = "#33224f"  # belt, boots, hood lining
TRIM = "#8c68c9"      # mantle / cuffs lighter violet
BONE = "#d9d2bd"      # hands, skull charm
WOOD = "#5a3d28"      # staff shaft
ORB = "#8fd4ff"       # soul orb (self-lit)

# --- dimensions (m) ---
HEIGHT_HOOD_TIP = 1.92   # top of the pointed hood
SHOULDER_Z = 1.45        # height of the shoulder joints
SHOULDER_X = 0.27        # half shoulder width
HEM_RADIUS = 0.40        # robe radius at the floor
STAFF_X = 0.62           # staff offset to the character's right (+X)
STAFF_Y = 0.12           # staff offset forward (+Y)
STAFF_TOP = 2.0          # staff shaft top (the orb sits on it)


def build() -> None:
    robe, dark, trim = mat("robe", ROBE), mat("robe_dark", ROBE_DARK), mat("trim", TRIM)
    bone, wood = mat("bone", BONE), mat("wood", WOOD)
    orb = mat("orb", ORB, emit=3.0)
    eye = mat("eye", "#c9f3ff", emit=3.0)
    void = mat("void", "#120d1a")

    # body: a flared robe over a chest block; the skirt origin sits at the hips
    tube("robe_skirt", (0, 0, 0), (0, 0, 1.05), HEM_RADIUS, 0.27, robe, seg=8, pivot=(0, 0, 0.95))
    tube("torso", (0, 0, 1.0), (0, 0, 1.52), 0.27, 0.23, robe, seg=8, squash=(1.15, 0.85), pivot=(0, 0, 1.0))
    tube("belt", (0, 0, 0.98), (0, 0, 1.1), 0.285, 0.275, dark, seg=8, squash=(1.0, 0.9))
    tube("mantle", (0, 0, 1.34), (0, 0, 1.5), 0.38, 0.2, trim, seg=8, squash=(1.1, 0.9), pivot=(0, 0, 1.45))
    sphere("skull_charm", (0, 0.27, 1.02), (0.055, 0.05, 0.06), bone, seg=6, rings=4)
    for x, n in ((0.11, "R"), (-0.11, "L")):
        box(f"boot_{n}", (x, 0.27, 0.06), (0.13, 0.24, 0.12), dark, pivot=(x, 0, 0.9))

    # head: round hood, bent point, dark face with two lit eyes
    sphere("hood", (0, -0.01, 1.57), (0.21, 0.22, 0.2), robe, seg=8, rings=5, pivot=(0, 0, 1.55))
    tube("hood_tip", (0, -0.02, 1.62), (0, -0.16, HEIGHT_HOOD_TIP), 0.19, 0.0, robe, seg=8, pivot=(0, 0, 1.55))
    sphere("face", (0, 0.11, 1.57), (0.14, 0.1, 0.15), void, seg=8, rings=5, pivot=(0, 0, 1.55))
    for s, n in ((1, "R"), (-1, "L")):
        box(f"eye_{n}", (0.05 * s, 0.205, 1.59), (0.04, 0.02, 0.025), eye, pivot=(0, 0, 1.55))

    # arms: wide cuffed sleeves angled slightly out; hands at the wrist
    arms = {"R": (1, (0.6, 0.12, 1.0)), "L": (-1, (-0.56, 0.1, 1.0))}
    for n, (s, hand) in arms.items():
        sh = (SHOULDER_X * s, 0.0, SHOULDER_Z)
        tube(f"arm_{n}", sh, hand, 0.085, 0.125, robe, seg=6, pivot=sh)
        tube(f"cuff_{n}", (hand[0] - 0.02 * s, hand[1], hand[2] + 0.06), hand, 0.12, 0.13, trim, seg=6, pivot=sh)
        sphere(f"hand_{n}", (hand[0], hand[1] + 0.02, hand[2] - 0.05), (0.05, 0.05, 0.055), bone, seg=6, rings=4,
               pivot=hand)

    # staff in the right hand: shaft, a cradle of two curved prongs, the orb
    sx, sy = STAFF_X, STAFF_Y
    tube("staff", (sx, sy, 0), (sx, sy, STAFF_TOP - 0.08), 0.032, 0.026, wood, seg=6, pivot=(sx, sy, 0.95))
    for s, n in ((1, "a"), (-1, "b")):
        tube(f"staff_prong_{n}", (sx, sy, STAFF_TOP - 0.1), (sx + 0.09 * s, sy, STAFF_TOP + 0.12), 0.03, 0.012, wood,
             seg=5, pivot=(sx, sy, 0.95))
    sphere("staff_orb", (sx, sy, STAFF_TOP + 0.04), (0.085, 0.085, 0.085), orb, seg=8, rings=5, pivot=(sx, sy, 0.95))


if __name__ == "__main__":
    main_guard(build)
    export_glb("necromancer.glb")
