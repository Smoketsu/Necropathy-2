"""The Covenant Recruit (basic foot soldier of the Crimson Covenant) for Necropathy 2.

Design reference: assets/sprites/recruit.png (grey helm, crimson tunic, spear).  A conscript in a kettle helm,
a quilted gambeson under a draped crimson tabard with the Covenant's gold cross, a belt with a short sword,
a round crimson shield on the left arm and a spear in the right hand.  Hundreds are on screen, so this is the
cheapest model (budget ~1,200 triangles).
Run:  python covenant_recruit.py   -> assets/models/covenant_recruit.glb
Parts (own objects, origin at the joint): torso (gambeson), skirt, tabard_front/back (+ cross), belt, sword, neck, head
(+ nose, brow, ears), helm (+ nasal, crest), shoulder/upper_arm/forearm/hand _L/_R (shoulder / elbow / wrist),
thigh/shin/boot _L/_R (hip / knee / ankle), spear (right hand), shield (left forearm).
All lengths in metres; faces +Y in Blender (-Z in Godot).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

CRIMSON = "#b3262e"       # tabard, shield face
CRIMSON_DARK = "#7a1a20"  # hose, tabard back
GAMBESON = "#8b909b"      # quilted gambeson / mail
STEEL = "#b8bdc7"         # helm, spearhead, shield rim
LEATHER = "#4a3326"       # boots, belt, gloves
SKIN = "#d9a77d"          # face, hands
WOOD = "#7a5532"          # spear shaft
GOLD = "#d4a838"          # Covenant mark
HIP_Z = 0.9               # hip joint height (m)
KNEE_Z = 0.48             # knee height (m)
HIP_X = 0.1               # half distance between hips (m)
SHOULDER_Z = 1.44         # shoulder joint height (m)
SHOULDER_X = 0.23         # half distance between shoulders (m)
SPEAR_LEN = 2.15          # spear length overall (m)


def build() -> None:
    red, rdark = mat("crimson", CRIMSON), mat("crimson_dark", CRIMSON_DARK)
    mail, steel = mat("gambeson", GAMBESON, rough=0.8), mat("steel", STEEL, metal=0.5, rough=0.5)
    leather, skin, wood = mat("leather", LEATHER), mat("skin", SKIN), mat("wood", WOOD)
    gold, dark = mat("gold", GOLD, metal=0.5, rough=0.5), mat("dark", "#1c1410")

    # --- torso: quilted gambeson, a flared tunic skirt, a belt with buckle and a short sword ---
    lathe("torso", [(0.98, 0.205), (1.1, 0.225), (1.28, 0.245), (1.42, 0.225), (1.5, 0.12)], mail, seg=8,
          squash=(1.15, 0.82), pivot=(0, 0, HIP_Z + 0.1))
    lathe("skirt", [(0.7, 0.27), (0.85, 0.24), (1.0, 0.21)], rdark, seg=8, squash=(1.1, 0.9), pivot=(0, 0, HIP_Z),
          caps=(False, False))
    lathe("belt", [(0.98, 0.215), (1.06, 0.215)], leather, seg=8, squash=(1.15, 0.85), pivot=(0, 0, HIP_Z + 0.1),
          caps=(False, False))
    box("belt_buckle", (0, 0.2, 1.02), (0.06, 0.02, 0.06), gold, pivot=(0, 0, HIP_Z + 0.1))
    # tabard front/back: trapezoid panels with a dagged hem, hanging a touch outward; gold cross on the chest
    tab = [(-0.14, 1.46), (0.14, 1.46), (0.18, 0.72), (0.09, 0.78), (0.0, 0.7), (-0.09, 0.78), (-0.18, 0.72)]
    top = (0, 0.2, 1.46)
    t1 = prism("tabard_front", tab, 0.19, 0.22, red, pivot=top)
    place(t1, rot=(6, 0, 0))
    t2 = prism("tabard_back", tab, -0.22, -0.19, rdark, pivot=(0, -0.2, 1.46))
    place(t2, rot=(-6, 0, 0))
    box("cross_v", (0, 0.236, 1.26), (0.03, 0.012, 0.2), gold, pivot=top)
    box("cross_h", (0, 0.236, 1.31), (0.12, 0.012, 0.03), gold, pivot=top)
    # short sword on the left hip: scabbard + hilt
    limb("sword_scabbard", (-0.22, 0.05, 1.0), (-0.3, -0.12, 0.62), 0.028, 0.02, leather, seg=5, pivot=(-0.2, 0, 1.0))
    box("sword_hilt", (-0.215, 0.07, 1.06), (0.07, 0.02, 0.02), steel, rot=(0, 0, 20), pivot=(-0.2, 0, 1.0))

    # --- head: skin head with nose, brow, ears; kettle helm with nasal bar and a crimson crest ---
    lathe("neck", [(1.46, 0.055), (1.55, 0.05)], skin, seg=6, pivot=(0, 0, 1.5))
    sphere("head", (0, 0.01, 1.64), (0.095, 0.105, 0.11), skin, seg=7, rings=4, pivot=(0, 0, 1.52))
    box("chin", (0, 0.07, 1.565), (0.07, 0.07, 0.045), skin, taper=1.3, pivot=(0, 0, 1.52))
    box("nose", (0, 0.12, 1.625), (0.03, 0.04, 0.06), skin, taper=0.6, pivot=(0, 0, 1.52))
    box("brow", (0, 0.092, 1.665), (0.15, 0.04, 0.022), skin, pivot=(0, 0, 1.52))
    for s, n in ((1, "R"), (-1, "L")):
        box(f"eye_{n}", (0.04 * s, 0.103, 1.65), (0.025, 0.012, 0.018), dark, pivot=(0, 0, 1.52))
        sphere(f"ear_{n}", (0.098 * s, 0.0, 1.635), (0.015, 0.025, 0.035), skin, seg=5, rings=3, pivot=(0, 0, 1.52))
    box("mouth", (0, 0.108, 1.585), (0.04, 0.01, 0.01), dark, pivot=(0, 0, 1.52))
    lathe("helm", [(0, 0.2), (0.018, 0.185), (0.04, 0.125), (0.085, 0.118), (0.125, 0.08), (0.145, 0.0)], steel, seg=8,
          base=(0, 0.005, 1.675), pivot=(0, 0, 1.52), caps=(True, False))
    box("nasal", (0, 0.118, 1.635), (0.022, 0.016, 0.085), steel, pivot=(0, 0, 1.52))
    prism("helm_crest", [(-0.14, 1.8), (0.14, 1.8), (0.1, 1.86), (-0.1, 1.86)], -0.014, 0.014, red, axis="x",
          pivot=(0, 0, 1.52))

    # --- legs: hose, leather boots with a toe; the right leg a step forward ---
    for s, n in ((1, "R"), (-1, "L")):
        hip = (HIP_X * s, 0.0, HIP_Z)
        knee = (HIP_X * s, 0.05 if s > 0 else 0.0, KNEE_Z)
        ankle = (HIP_X * s, 0.0 if s > 0 else -0.03, 0.1)
        limb(f"thigh_{n}", hip, knee, 0.085, 0.065, rdark, bulge=0.1, seg=5, pivot=hip)
        limb(f"shin_{n}", knee, ankle, 0.066, 0.055, leather, bulge=0.12, seg=5, pivot=knee)
        boot = [(-0.07, 0.0), (0.2, 0.0), (0.25, 0.03), (0.22, 0.07), (0.12, 0.1), (0.07, 0.2), (-0.07, 0.2)]
        boot = [(y + ankle[1], z) for y, z in boot]
        prism(f"boot_{n}", boot, HIP_X * s - 0.055, HIP_X * s + 0.055, leather, axis="x", pivot=ankle)

    # --- arms: shoulder cops, padded sleeves, mitten hands; right arm bent on the spear, left carries the shield ---
    arm = {"R": (1, (0.33, 0.1, 1.2), (0.3, 0.29, 1.13)), "L": (-1, (-0.31, 0.08, 1.19), (-0.25, 0.22, 1.08))}
    for n, (s, el, wr) in arm.items():
        sh = (SHOULDER_X * s, 0, SHOULDER_Z)
        sphere(f"shoulder_{n}", (sh[0] + 0.01 * s, 0, sh[2] + 0.01), (0.085, 0.08, 0.06), steel, seg=5, rings=3, pivot=sh)
        limb(f"upper_arm_{n}", sh, el, 0.07, 0.058, mail, bulge=0.1, seg=5, pivot=sh)
        limb(f"forearm_{n}", el, wr, 0.058, 0.045, leather if n == "R" else mail, bulge=0.1, seg=5, pivot=el)
        d = (Vector(wr) - Vector(el)).normalized()
        fist(f"hand_{n}", wr, (0.0, 0.2, 0.0) if n == "R" else (0.0, 0.4, -0.2), 0.09, skin, thumb_side=s, pivot=wr, seg=5)

    # --- spear in the right hand: shaft, leaf head, binding ---
    hand = Vector((0.3, 0.3, 1.15))
    lean = Vector((0, 0.03, 1.0)).normalized()
    base = hand - lean * 0.95
    topp = base + lean * (SPEAR_LEN - 0.34)
    tube("spear_shaft", base, topp, 0.022, 0.019, wood, seg=6, pivot=tuple(hand))
    lathe("spear_head", [(0, 0.0), (0.0, 0.025), (0.1, 0.045), (0.3, 0.0)], steel, seg=4, squash=(1.0, 0.35), base=topp,
          direction=lean, pivot=tuple(hand), caps=(True, False))
    lathe("spear_collar", [(-0.06, 0.03), (0.0, 0.03)], leather, seg=6, base=topp, direction=lean, pivot=tuple(hand))

    # --- round shield on the left forearm (crimson face, steel rim and boss) ---
    sc = Vector((-0.34, 0.27, 1.12))
    lathe("shield", [(0, 0.0), (0, 0.24), (0.025, 0.24), (0.04, 0.2), (0.06, 0.07), (0.065, 0.0)], red, seg=8, base=sc,
          direction=(0, 1, 0), pivot=(-0.28, 0.22, 1.08))
    lathe("shield_rim", [(-0.006, 0.215), (-0.006, 0.25), (0.032, 0.25), (0.032, 0.215)], steel, seg=8, base=sc,
          direction=(0, 1, 0), closed=True, pivot=(-0.28, 0.22, 1.08))
    sphere("shield_boss", sc + Vector((0, 0.065, 0)), (0.05, 0.03, 0.05), steel, seg=6, rings=3, pivot=(-0.28, 0.22, 1.08))


if __name__ == "__main__":
    main_guard(build)
    export_glb("covenant_recruit.glb")
