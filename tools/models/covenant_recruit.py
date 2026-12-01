"""The Covenant Recruit (basic foot soldier of the Crimson Covenant) for Necropathy 2.

Design reference: assets/sprites/recruit.png (grey helm, crimson tunic, spear).  A conscript in a crimson
tabard over grey mail, plain steel cap with a nose guard, leather boots, and a spear held upright at his side.
Run:  python covenant_recruit.py   -> assets/models/covenant_recruit.glb
Parts (own objects, origin at the joint): hips, torso, tabard_front/back, belt, head, helm, nasal, thigh/shin/boot
_L/_R (hip / knee / ankle), upper_arm/forearm/hand _L/_R (shoulder / elbow / wrist), spear (right hand).
All lengths in metres; faces +Y in Blender (-Z in Godot).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

CRIMSON = "#b3262e"   # tabard
CRIMSON_DARK = "#7a1a20"  # trousers, tabard back shading
MAIL = "#8b909b"      # mail shirt and sleeves
STEEL = "#b8bdc7"     # helm, spearhead
LEATHER = "#4a3326"   # boots, belt, gloves
SKIN = "#d9a77d"      # face, hands
WOOD = "#7a5532"      # spear shaft
HIP_Z = 0.9           # hip joint height (m)
KNEE_Z = 0.48         # knee height (m)
HIP_X = 0.1           # half distance between hips (m)
SHOULDER_Z = 1.45     # shoulder joint height (m)
SHOULDER_X = 0.22     # half distance between shoulders (m)
SPEAR_LEN = 2.1       # spear length overall (m)


def build() -> None:
    red, rdark, mail = mat("crimson", CRIMSON), mat("crimson_dark", CRIMSON_DARK), mat("mail", MAIL, metal=0.3, rough=0.7)
    steel, leather = mat("steel", STEEL, metal=0.5, rough=0.5), mat("leather", LEATHER)
    skin, wood = mat("skin", SKIN), mat("wood", WOOD)

    box("hips", (0, 0, HIP_Z + 0.03), (0.34, 0.2, 0.2), rdark, pivot=(0, 0, HIP_Z))
    box("torso", (0, 0, 1.2), (0.42, 0.24, 0.55), mail, taper=1.1, pivot=(0, 0, HIP_Z + 0.1))
    box("tabard_front", (0, 0.135, 1.1), (0.3, 0.04, 0.75), red, taper=1.0, pivot=(0, 0, HIP_Z + 0.1))
    box("tabard_back", (0, -0.135, 1.1), (0.3, 0.04, 0.75), rdark, pivot=(0, 0, HIP_Z + 0.1))
    box("belt", (0, 0, 0.98), (0.37, 0.25, 0.07), leather, pivot=(0, 0, HIP_Z + 0.1))

    # head: skin ball, steel cap, nose guard
    tube("neck", (0, 0, 1.47), (0, 0, 1.54), 0.05, 0.05, skin, seg=6, pivot=(0, 0, 1.47))
    sphere("head", (0, 0.01, 1.63), (0.1, 0.11, 0.115), skin, seg=8, rings=5, pivot=(0, 0, 1.54))
    sphere("helm", (0, -0.005, 1.665), (0.125, 0.135, 0.11), steel, seg=8, rings=4, pivot=(0, 0, 1.54))
    box("helm_crest", (0, 0.0, 1.78), (0.035, 0.24, 0.05), red, pivot=(0, 0, 1.54))
    box("nasal", (0, 0.125, 1.62), (0.025, 0.02, 0.1), steel, pivot=(0, 0, 1.54))
    for s, n in ((1, "R"), (-1, "L")):
        box(f"eye_{n}", (0.04 * s, 0.112, 1.635), (0.025, 0.012, 0.02), mat("eye", "#201510"), pivot=(0, 0, 1.54))

    for s, n in ((1, "R"), (-1, "L")):
        hip = (HIP_X * s, 0, HIP_Z)
        knee = (HIP_X * s, 0.01, KNEE_Z)
        ankle = (HIP_X * s, 0, 0.1)
        tube(f"thigh_{n}", hip, knee, 0.085, 0.07, rdark, seg=6, pivot=hip)
        tube(f"shin_{n}", knee, ankle, 0.07, 0.06, leather, seg=6, pivot=knee)
        box(f"boot_{n}", (HIP_X * s, 0.05, 0.05), (0.12, 0.27, 0.1), leather, pivot=ankle)

        sh = (SHOULDER_X * s, 0, SHOULDER_Z)
        elbow = ((SHOULDER_X + 0.09) * s, 0.01, 1.17)
        wrist = ((SHOULDER_X + 0.15) * s, 0.12, 0.93)
        sphere(f"shoulder_{n}", sh, (0.075, 0.075, 0.075), mail, seg=6, rings=4, pivot=sh)
        tube(f"upper_arm_{n}", sh, elbow, 0.065, 0.055, mail, seg=6, pivot=sh)
        tube(f"forearm_{n}", elbow, wrist, 0.055, 0.045, mail, seg=6, pivot=elbow)
        sphere(f"hand_{n}", (wrist[0], wrist[1] + 0.01, wrist[2] - 0.03), (0.05, 0.055, 0.06), skin, seg=6, rings=4,
               pivot=wrist)

    # spear in the right hand, upright with a slight forward lean; leaf-shaped steel head
    hand = Vector((0.37, 0.13, 0.9))
    lean = Vector((0, 0.06, 1.0)).normalized()
    base = hand - lean * 0.75
    top = base + lean * (SPEAR_LEN - 0.3)
    tube("spear_shaft", base, top, 0.022, 0.02, wood, seg=6, pivot=hand)
    tube("spear_head", top - lean * 0.02, top + lean * 0.3, 0.05, 0.0, steel, seg=4, squash=(1.0, 0.35), pivot=hand)
    tube("spear_collar", top - lean * 0.06, top + lean * 0.0, 0.03, 0.03, leather, seg=6, pivot=hand)


if __name__ == "__main__":
    main_guard(build)
    export_glb("covenant_recruit.glb")
