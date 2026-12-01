"""Sir Alaric, Marshal of the Crimson Covenant (the first boss) for Necropathy 2.

Design reference: assets/sprites/alaric.png: a massive knight in gold plate, a white tabard with a gold cross,
a crimson cape, a plumed helm, and a huge gold warhammer held two-handed across the body.  About 3 m tall,
broad and heavy: thick armoured legs and pointed sabatons carry a barrel cuirass with layered pauldrons, a
gorget, a belt and tassets; the cape has folds and a ragged hem.
Run:  python sir_alaric.py   -> assets/models/sir_alaric.glb
Parts (own objects, origin at the joint): fauld, tassets, cuirass, belt, gorget, tabard_front/back (+ cross), cape,
helm (+ visor, crest, cheeks), pauldron_*_L/R, upper_arm/couter/forearm/gauntlet _L/_R (shoulder / elbow / wrist),
cuisse/poleyn/greave/sabaton _L/_R (hip / knee / ankle), warhammer (haft, head, faces, pick, pommel).
All lengths in metres; faces +Y in Blender (-Z in Godot).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

GOLD = "#cf9f35"        # plate armour and hammer
GOLD_DARK = "#8f6a22"   # joints, undersides, hammer faces
WHITE = "#ece6d6"       # tabard
CRIMSON = "#a8222c"     # cape, crest
LEATHER = "#3b2a22"     # belts, grips, haft
STEEL_DARK = "#4a4650"  # mail under the plate, visor slit
HEIGHT = 3.0            # helm top (m); the crest rises above
HIP_Z = 1.42            # hip joint height (m)
KNEE_Z = 0.8            # knee height (m)
HIP_X = 0.26            # half distance between hips (m)
SHOULDER_Z = 2.32       # shoulder joint height (m)
SHOULDER_X = 0.66       # half distance between shoulders (m)
HAMMER_TILT = 40.0      # haft tilt from vertical toward the character's right (degrees)


def build() -> None:
    gold = mat("gold", GOLD, metal=0.55, rough=0.45)
    gdark = mat("gold_dark", GOLD_DARK, metal=0.4, rough=0.6)
    white, red = mat("white", WHITE), mat("crimson", CRIMSON)
    leather, steel = mat("leather", LEATHER), mat("mail", STEEL_DARK, metal=0.3)
    slit = mat("slit", "#0c0a0c")

    # --- legs: thick cuisses, spiked poleyns, calf-bulged greaves, pointed sabatons (weight on the left leg) ---
    for s, n in ((1, "R"), (-1, "L")):
        hip = (HIP_X * s, 0.0, HIP_Z)
        knee = (HIP_X * s + 0.02 * s, 0.1 if s > 0 else 0.03, KNEE_Z)
        ankle = (HIP_X * s + 0.02 * s, 0.0 if s > 0 else -0.04, 0.22)
        limb(f"cuisse_{n}", hip, knee, 0.2, 0.15, gold, bulge=0.12, seg=8, pivot=hip)
        sphere(f"poleyn_{n}", (knee[0], knee[1] + 0.07, knee[2]), (0.17, 0.14, 0.16), gdark, seg=8, rings=5, pivot=knee)
        lathe(f"poleyn_spike_{n}", [(0, 0.06), (0.1, 0.0)], gold, seg=5, base=(knee[0], knee[1] + 0.2, knee[2]),
              direction=(0, 1, 0.2), pivot=knee)
        limb(f"greave_{n}", knee, ankle, 0.15, 0.115, gold, bulge=0.16, seg=8, pivot=knee)
        boot = [(-0.15, 0.0), (0.32, 0.0), (0.46, 0.04), (0.47, 0.09), (0.36, 0.16), (0.14, 0.22), (0.1, 0.32),
                (-0.13, 0.32)]
        boot = [(y + ankle[1] + 0.03, z) for y, z in boot]
        prism(f"sabaton_{n}", boot, ankle[0] - 0.135, ankle[0] + 0.135, gdark, axis="x", pivot=ankle)
        box(f"sabaton_plate_{n}", (ankle[0], ankle[1] + 0.2, 0.17), (0.2, 0.2, 0.05), gold, rot=(-20, 0, 0), bevel=0.01,
            pivot=ankle)

    # --- trunk: fauld skirt with layered tassets, belt, barrel cuirass with a breast ridge, gorget ---
    lathe("fauld", [(1.06, 0.4), (1.25, 0.35), (1.46, 0.31)], gold, seg=8, squash=(1.1, 0.85), pivot=(0, 0, HIP_Z),
          caps=(False, False))
    for s, n in ((1, "R"), (-1, "L")):
        for i in range(3):
            box(f"tasset_{n}{i + 1}", (0.25 * s, 0.27 - 0.01 * i, 1.33 - 0.15 * i), (0.28, 0.07, 0.2), gold if i % 2 == 0 else gdark,
                rot=(-6 + 3 * i, 0, 10 * s), bevel=0.012, pivot=(0.25 * s, 0.15, 1.45))
    lathe("belt", [(1.46, 0.325), (1.58, 0.33)], leather, seg=8, squash=(1.12, 0.86), pivot=(0, 0, HIP_Z),
          caps=(False, False))
    box("belt_buckle", (0, 0.285, 1.52), (0.14, 0.04, 0.12), gold, bevel=0.012, pivot=(0, 0, HIP_Z))
    lathe("cuirass", [(1.55, 0.3), (1.72, 0.34), (1.95, 0.41), (2.2, 0.43), (2.38, 0.35), (2.46, 0.25)], gold, seg=8,
          squash=(1.2, 0.8), pivot=(0, 0, 1.6))
    box("breast_ridge", (0, 0.335, 1.98), (0.07, 0.08, 0.75), gdark, taper=0.7, bevel=0.012, pivot=(0, 0, 1.6))
    for i, (z, r) in enumerate([(2.4, 0.3), (2.47, 0.27)]):
        lathe(f"gorget_{i + 1}", [(z, r), (z + 0.1, r - 0.02)], gdark if i == 0 else gold, seg=8, squash=(1.1, 0.9),
              pivot=(0, 0, 2.4), caps=(False, False))
    # tabard: long dagged panels front and back (gold cross on the chest)
    tab = [(-0.26, 2.34), (0.26, 2.34), (0.29, 0.78), (0.15, 0.86), (0.0, 0.74), (-0.15, 0.86), (-0.29, 0.78)]
    t1 = prism("tabard_front", tab, 0.335, 0.385, white, pivot=(0, 0.35, 2.34))
    place(t1, rot=(5, 0, 0))
    t2 = prism("tabard_back", tab, -0.385, -0.335, white, pivot=(0, -0.35, 2.34))
    place(t2, rot=(-5, 0, 0))
    box("cross_v", (0, 0.405, 1.98), (0.1, 0.02, 0.62), gold, bevel=0.005, pivot=(0, 0.35, 2.34))
    box("cross_h", (0, 0.405, 2.12), (0.36, 0.02, 0.1), gold, bevel=0.005, pivot=(0, 0.35, 2.34))
    # cape: folds and a ragged hem behind the back tabard
    cloth("cape", 0.9, 1.35, 2.42, 0.55, -0.46, -0.78, red, nx=10, nz=5, fold_amp=0.09, fold_n=4.0, hem_drop=0.2,
          hem_n=5.0, pivot=(0, -0.4, 2.4))

    # --- head: great helm with a visor slit, brow ridge, cheek plates and a fin crest ---
    lathe("helm", [(2.55, 0.2), (2.68, 0.225), (2.86, 0.215), (2.96, 0.17), (3.03, 0.08), (3.05, 0.0)], gold, seg=8,
          squash=(1.0, 1.05), pivot=(0, 0, 2.55))
    box("helm_brow", (0, 0.205, 2.87), (0.34, 0.07, 0.05), gdark, bevel=0.01, pivot=(0, 0, 2.55))
    box("visor_slit", (0, 0.236, 2.82), (0.28, 0.02, 0.045), slit, pivot=(0, 0, 2.55))
    box("visor_vent", (0, 0.236, 2.68), (0.05, 0.02, 0.2), slit, pivot=(0, 0, 2.55))
    for k in range(3):
        box(f"visor_hole_{k}", (0.08 + 0.05 * k, 0.236, 2.7), (0.015, 0.02, 0.04), slit, pivot=(0, 0, 2.55))
        box(f"visor_hole_m{k}", (-0.08 - 0.05 * k, 0.236, 2.7), (0.015, 0.02, 0.04), slit, pivot=(0, 0, 2.55))
    for s in (1, -1):
        box(f"cheek_{'R' if s > 0 else 'L'}", (0.2 * s, 0.1, 2.68), (0.04, 0.18, 0.2), gdark, bevel=0.008, pivot=(0, 0, 2.55))
    prism("crest", [(0.14, 3.02), (0.12, 3.2), (-0.05, 3.3), (-0.25, 3.18), (-0.3, 2.96), (-0.12, 3.0)], -0.025, 0.025,
          red, axis="x", pivot=(0, 0, 2.55))
    box("crest_base", (0, -0.02, 3.02), (0.06, 0.34, 0.04), gold, bevel=0.008, pivot=(0, 0, 2.55))

    # --- the warhammer, held two-handed diagonally across the body (as in the sprite) ---
    lh, rh = Vector((-0.05, 0.55, 1.45)), Vector((0.45, 0.5, 2.05))
    u = Vector((0.64, -0.06, 0.77)).normalized()
    haft_b, haft_t = lh - u * 0.95, rh + u * 1.0
    piv = tuple(rh)
    tube("hammer_haft", haft_b, haft_t, 0.05, 0.045, leather, seg=6, pivot=piv)
    sphere("hammer_pommel", haft_b, (0.075, 0.075, 0.075), gdark, seg=6, rings=4, pivot=piv)
    for k, tt in enumerate((0.0, 0.14)):
        lathe(f"hammer_band_{k}", [(0, 0.062), (0.05, 0.062)], gold, seg=6, base=haft_t - u * (0.22 + tt), direction=u,
              pivot=piv)
    head_c = haft_t - u * 0.12
    tilt = math.radians(HAMMER_TILT)
    ex = Vector((math.cos(tilt), 0, -math.sin(tilt)))  # the head's long axis after the tilt
    box("hammer_head", tuple(head_c), (0.8, 0.4, 0.4), gold, rot=(0, HAMMER_TILT, 0), bevel=0.03, pivot=piv)
    box("hammer_face", tuple(head_c + ex * 0.44), (0.12, 0.46, 0.46), gdark, rot=(0, HAMMER_TILT, 0), bevel=0.02, pivot=piv)
    lathe("hammer_pick", [(0, 0.15), (0.3, 0.0)], gold, seg=4, base=head_c - ex * 0.4, direction=-ex, pivot=piv)
    lathe("hammer_cap", [(0, 0.1), (0.3, 0.0)], gold, seg=4, base=head_c + u * 0.2, direction=u, pivot=piv)
    box("hammer_socket", tuple(head_c), (0.12, 0.5, 0.5), gdark, rot=(0, HAMMER_TILT, 0), bevel=0.015, pivot=piv)

    # --- arms: layered pauldrons (dome + two lames, tilted outward), plated arms, couters, big gauntlets on the haft ---
    reach = {
        "R": (1, (0.82, 0.26, 1.85), rh + Vector((0.0, -0.1, -0.05))),
        "L": (-1, (-0.56, 0.3, 1.8), lh + Vector((0.0, -0.1, -0.03))),
    }
    for n, (s, elbow, wrist) in reach.items():
        sh = (SHOULDER_X * s, 0.0, SHOULDER_Z)
        out = (0.4 * s, 0, 1)
        lathe(f"pauldron_dome_{n}", [(0, 0.37), (0.05, 0.36), (0.15, 0.3), (0.24, 0.17), (0.28, 0.0)], gold, seg=8,
              base=(sh[0] + 0.02 * s, 0, sh[2] - 0.05), direction=out, pivot=sh, caps=(False, True), squash=(1.0, 0.95))
        for i, (dz, r) in enumerate([(-0.1, 0.35), (-0.2, 0.32)]):
            lathe(f"pauldron_lame{i + 1}_{n}", [(0, r), (0.1, r - 0.04)], gdark if i else gold, seg=8,
                  base=(sh[0] + 0.02 * s - 0.4 * s * dz * 0.0, 0, sh[2] - 0.05 + dz), direction=out, pivot=sh,
                  caps=(False, False))
        limb(f"upper_arm_{n}", (sh[0], 0, sh[2] - 0.2), elbow, 0.13, 0.115, steel, seg=7, pivot=sh)
        sphere(f"couter_{n}", elbow, (0.14, 0.13, 0.13), gold, seg=7, rings=4, pivot=elbow)
        limb(f"forearm_{n}", elbow, wrist, 0.12, 0.1, gold, bulge=0.12, seg=7, pivot=elbow)
        d = (Vector(wrist) - Vector(elbow)).normalized()
        lathe(f"vambrace_cuff_{n}", [(0, 0.11), (0.06, 0.125)], gdark, seg=7, base=Vector(wrist) - d * 0.08, direction=d,
              pivot=elbow, caps=(False, False))
        fist(f"gauntlet_{n}", Vector(wrist) - d * 0.02, d + Vector((0, 0.3, 0)), 0.2, gdark, thumb_side=s, pivot=wrist, seg=7)


if __name__ == "__main__":
    main_guard(build)
    export_glb("sir_alaric.glb")
