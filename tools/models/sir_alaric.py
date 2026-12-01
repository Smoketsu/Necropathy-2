"""Sir Alaric, Marshal of the Crimson Covenant (the first boss) for Necropathy 2.

Design reference: assets/sprites/alaric.png: a massive knight in gold plate, a white tabard with a gold cross,
a crimson cape, a plumed helm, and a huge gold warhammer.  About 3 m tall, broad and chunky.
Run:  python sir_alaric.py   -> assets/models/sir_alaric.glb
Parts (own objects, origin at the joint): pelvis, tasset, cuirass, tabard_front/back + cross, cape, collar, helm
(+ visor, plume), pauldron/upper_arm/forearm/gauntlet _L/_R (shoulder / elbow / wrist), cuisse/greave/sabaton _L/_R
(hip / knee / ankle), warhammer (right hand).  All lengths in metres; faces +Y in Blender (-Z in Godot).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

GOLD = "#cf9f35"        # plate armour and hammer
GOLD_DARK = "#8f6a22"   # joints, undersides
WHITE = "#ece6d6"       # tabard
CRIMSON = "#a8222c"     # cape, plume
LEATHER = "#3b2a22"     # belts, grips, haft
STEEL_DARK = "#4a4650"  # mail under the plate, visor slit
HEIGHT = 3.0            # overall height to the helm top (m); the plume rises a bit above
HIP_Z = 1.45            # hip joint height (m)
KNEE_Z = 0.8            # knee height (m)
HIP_X = 0.24            # half distance between hips (m)
SHOULDER_Z = 2.38       # shoulder joint height (m)
SHOULDER_X = 0.62       # half distance between shoulders (m)
HAMMER_X = 0.87         # hammer haft offset to the right (m)


def build() -> None:
    gold = mat("gold", GOLD, metal=0.55, rough=0.45)
    gdark = mat("gold_dark", GOLD_DARK, metal=0.4, rough=0.6)
    white, red = mat("white", WHITE), mat("crimson", CRIMSON)
    leather, steel = mat("leather", LEATHER), mat("mail", STEEL_DARK, metal=0.3)
    slit = mat("slit", "#0c0a0c")

    # trunk
    box("pelvis", (0, 0, HIP_Z + 0.05), (0.62, 0.42, 0.28), steel, pivot=(0, 0, HIP_Z))
    box("tasset", (0, 0, 1.32), (0.7, 0.5, 0.34), gold, taper=0.85, pivot=(0, 0, HIP_Z))
    box("belt", (0, 0, 1.6), (0.64, 0.46, 0.09), leather, pivot=(0, 0, HIP_Z))
    box("cuirass", (0, 0, 2.0), (0.82, 0.5, 0.82), gold, taper=1.18, pivot=(0, 0, HIP_Z + 0.2))
    box("tabard_front", (0, 0.27, 1.72), (0.5, 0.045, 1.46), white, taper=1.0, pivot=(0, 0, HIP_Z + 0.2))
    box("tabard_back", (0, -0.27, 1.72), (0.5, 0.045, 1.46), white, pivot=(0, 0, HIP_Z + 0.2))
    box("cross_v", (0, 0.298, 1.98), (0.1, 0.02, 0.7), gold, pivot=(0, 0, HIP_Z + 0.2))
    box("cross_h", (0, 0.298, 2.15), (0.36, 0.02, 0.1), gold, pivot=(0, 0, HIP_Z + 0.2))
    tube("collar", (0, 0, 2.38), (0, 0, 2.58), 0.34, 0.24, gdark, seg=8, squash=(1.0, 0.8), pivot=(0, 0, 2.4))

    # crimson cape: a long panel from the shoulders, flaring back
    box("cape", (0, -0.42, 1.5), (0.95, 0.06, 1.7), red, taper=0.75, rot=(-7, 0, 0), pivot=(0, -0.2, 2.35))

    # head: great helm, dark visor slit, plume
    box("helm", (0, 0.0, 2.78), (0.4, 0.42, 0.44), gold, taper=0.82, pivot=(0, 0, 2.58))
    sphere("helm_crown", (0, 0, 2.97), (0.18, 0.19, 0.1), gold, seg=8, rings=4, pivot=(0, 0, 2.58))
    box("visor", (0, 0.208, 2.8), (0.3, 0.02, 0.06), slit, pivot=(0, 0, 2.58))
    box("visor_v", (0, 0.208, 2.7), (0.05, 0.02, 0.2), slit, pivot=(0, 0, 2.58))
    tube("plume", (0, -0.02, 3.02), (0, -0.3, 3.18), 0.05, 0.1, red, seg=6, pivot=(0, 0, 2.58))
    tube("plume_b", (0, -0.28, 3.15), (0, -0.5, 2.85), 0.1, 0.03, red, seg=6, pivot=(0, 0, 2.58))

    for s, n in ((1, "R"), (-1, "L")):
        hip = (HIP_X * s, 0, HIP_Z)
        knee = (HIP_X * s, 0.03, KNEE_Z)
        ankle = (HIP_X * s, 0, 0.2)
        tube(f"cuisse_{n}", hip, knee, 0.19, 0.15, gold, seg=6, pivot=hip)
        sphere(f"poleyn_{n}", (knee[0], knee[1] + 0.05, knee[2]), (0.15, 0.13, 0.13), gdark, seg=6, rings=4, pivot=knee)
        tube(f"greave_{n}", knee, ankle, 0.15, 0.115, gold, seg=6, pivot=knee)
        box(f"sabaton_{n}", (HIP_X * s, 0.1, 0.09), (0.22, 0.46, 0.18), gdark, pivot=ankle)

        sh = (SHOULDER_X * s, 0, SHOULDER_Z)
        elbow = ((SHOULDER_X + 0.14) * s, 0.0, 1.86)
        wrist = ((SHOULDER_X + 0.28) * s, 0.12, 1.42)
        # pauldron: a flattened dome over the shoulder with a plate rim
        sphere(f"pauldron_{n}", (sh[0] + 0.06 * s, 0, sh[2] + 0.04), (0.3, 0.27, 0.2), gold, seg=8, rings=5, pivot=sh)
        tube(f"pauldron_rim_{n}", (sh[0] + 0.06 * s, 0, sh[2] - 0.08), (sh[0] + 0.06 * s, 0, sh[2] - 0.2), 0.3, 0.26,
             gdark, seg=8, pivot=sh)
        tube(f"upper_arm_{n}", (sh[0], 0, sh[2] - 0.1), elbow, 0.13, 0.11, steel, seg=6, pivot=sh)
        sphere(f"couter_{n}", elbow, (0.12, 0.12, 0.12), gold, seg=6, rings=4, pivot=elbow)
        tube(f"forearm_{n}", elbow, wrist, 0.115, 0.1, gold, seg=6, pivot=elbow)
        sphere(f"gauntlet_{n}", (wrist[0], wrist[1] + 0.02, wrist[2] - 0.06), (0.1, 0.11, 0.12), gdark, seg=6, rings=4,
               pivot=wrist)

    # warhammer in the right hand: leather haft with a gold head across the top, a pick on the back
    hand = Vector((SHOULDER_X + 0.28, 0.14, 1.36))
    base = Vector((HAMMER_X + 0.05, 0.3, 0.05))
    top = Vector((HAMMER_X + 0.05, 0.12, 2.95))
    tube("hammer_haft", base, top, 0.045, 0.04, leather, seg=6, pivot=tuple(hand))
    sphere("hammer_pommel", base, (0.07, 0.07, 0.07), gdark, seg=6, rings=4, pivot=tuple(hand))
    hx, hy, hz = top.x, top.y, top.z - 0.1
    box("hammer_head", (hx, hy, hz), (0.95, 0.38, 0.4), gold, pivot=tuple(hand))
    box("hammer_face_L", (hx - 0.54, hy, hz), (0.14, 0.44, 0.46), gdark, pivot=tuple(hand))
    box("hammer_face_R", (hx + 0.54, hy, hz), (0.14, 0.44, 0.46), gdark, pivot=tuple(hand))
    tube("hammer_cap", (hx, hy, hz + 0.2), (hx, hy, hz + 0.45), 0.09, 0.0, gold, seg=4, pivot=tuple(hand))
    box("hammer_cross", (hx, hy, hz), (0.1, 0.56, 0.5), gdark, pivot=tuple(hand))


if __name__ == "__main__":
    main_guard(build)
    export_glb("sir_alaric.glb")
