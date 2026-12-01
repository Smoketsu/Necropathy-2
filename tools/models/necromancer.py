"""The Necromancer (player) for Necropathy 2: a hooded violet robe, a gnarled staff with a glowing soul orb.

Design reference: assets/sprites/necromancer.png (violet pointed hood, dark face, pale-blue orb staff).
He is seen mostly from BEHIND, so the back is designed too: a deep hood with a drooping point, a mantle with a
cloth cape over the shoulders, a spellbook strapped between the shoulder blades, a hanging belt tail and a
bone-clasped satchel strap.
Run:  python necromancer.py   (needs the `bpy` pip module)   -> assets/models/necromancer.glb
Parts (each its own object, origin at its joint): robe (folded, uneven hem), torso, belt, mantle, cape, hood (+
hood_rim, hood_tip), face, eye_L/R, skull_charm, tome (+ clasp), boot_L/R (ankle), arm_L/R + forearm_L/R + cuff_L/R
(shoulder / elbow), hand_L/R (wrist), staff (+ knots, prongs, orb).
Every parameter below is in metres unless noted; the character faces +Y in Blender (-Z in Godot).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

# --- palette (flat materials; matches the sprite's violet robe, pale-blue orb) ---
ROBE = "#5b3a8c"        # main robe colour
ROBE_DARK = "#33224f"   # belt, boots, hood lining, cape underside
TRIM = "#8c68c9"        # mantle / cuffs / hood rim lighter violet
BONE = "#d9d2bd"        # hands, skull charm, clasps
WOOD = "#5a3d28"        # staff shaft
ORB = "#8fd4ff"         # soul orb (self-lit)
LEATHER = "#46302a"     # belt, tome cover, strap

HEIGHT_HOOD_TIP = 1.9   # top of the pointed hood (m)
SHOULDER_Z = 1.44       # height of the shoulder joints (m)
SHOULDER_X = 0.26       # half shoulder width (m)
HEM_RADIUS = 0.42       # robe radius at the floor (m)
FOLD_AMP = 0.07         # robe fold depth as a fraction of the radius (0.07 = 7%) at the hem, fading upward
HEM_LIFT = 0.07         # how far the uneven hem rises above the floor at its highest (m)
STAFF_X = 0.58          # staff offset to the character's right, +X (m)
STAFF_Y = 0.2           # staff offset forward, +Y (m)
STAFF_TOP = 2.0         # staff shaft top (m); the orb sits above it


def _robe_wobble(th: float, t: float):
    """Folds (radius multiplier) and an uneven hem (height offset) for the robe lathe."""
    fade = max(0.0, 1.0 - t / 1.1)
    m = 1.0 + FOLD_AMP * fade * (math.sin(5 * th + 0.4) * 0.7 + math.sin(3 * th + 2.0) * 0.5)
    dt = HEM_LIFT * max(0.0, 1.0 - t / 0.3) * (0.5 + 0.5 * math.sin(4 * th + 1.1))
    return m, dt


def build() -> None:
    robe, dark, trim = mat("robe", ROBE), mat("robe_dark", ROBE_DARK), mat("trim", TRIM)
    bone, wood, leather = mat("bone", BONE), mat("wood", WOOD), mat("leather", LEATHER)
    orb = mat("orb", ORB, emit=3.0)
    eye = mat("eye", "#c9f3ff", emit=3.0)
    void = mat("void", "#120d1a")

    # --- robe: a 12-sided flared lathe with folds, uneven hem, slightly longer at the back (the roll) ---
    lathe("robe", [(0, HEM_RADIUS), (0.12, HEM_RADIUS * 0.93), (0.45, 0.33), (0.85, 0.27), (1.15, 0.255), (1.38, 0.235)],
          robe, seg=12, wobble=_robe_wobble, pivot=(0, 0, 0.95), caps=(False, True), squash=(1.0, 0.95))
    # inner dark so the hem reads as cloth with depth from below / the side
    lathe("robe_lining", [(0.0, HEM_RADIUS * 0.85), (0.4, 0.3), (0.8, 0.24)], dark, seg=12, pivot=(0, 0, 0.95),
          caps=(True, False))
    lathe("torso", [(0.98, 0.25), (1.2, 0.26), (1.36, 0.255), (1.5, 0.2)], robe, seg=8, squash=(1.15, 0.85),
          pivot=(0, 0, 0.98))
    # belt with a rope knot and two hanging ends (front and back), a skull charm on a cord
    lathe("belt", [(0.98, 0.275), (1.1, 0.27)], dark, seg=10, squash=(1.0, 0.9), closed=False, pivot=(0, 0, 0.98))
    box("belt_buckle", (0, 0.255, 1.04), (0.09, 0.03, 0.09), bone, bevel=0.01, pivot=(0, 0, 0.98))
    box("belt_tail_front", (-0.1, 0.262, 0.86), (0.07, 0.03, 0.34), leather, bevel=0.008, pivot=(0, 0, 0.98))
    box("belt_tail_back", (0.11, -0.235, 0.78), (0.08, 0.03, 0.42), leather, bevel=0.008, pivot=(0, 0, 0.98))
    tube("skull_cord", (0.12, 0.26, 1.07), (0.14, 0.275, 0.92), 0.008, 0.008, leather, seg=4, pivot=(0, 0, 0.98))
    sphere("skull_charm", (0.14, 0.285, 0.88), (0.06, 0.055, 0.065), bone, seg=8, rings=5, pivot=(0, 0, 0.98))
    box("skull_charm_jaw", (0.14, 0.295, 0.83), (0.04, 0.03, 0.025), bone, pivot=(0, 0, 0.98))
    for sx in (-1, 1):
        box(f"skull_charm_eye{sx}", (0.14 + 0.02 * sx, 0.337, 0.89), (0.018, 0.012, 0.022), void, pivot=(0, 0, 0.98))

    # --- shoulders: a layered mantle with a stand-up collar, and a cloth cape behind ---
    lathe("mantle", [(1.28, 0.33), (1.38, 0.34), (1.48, 0.3), (1.54, 0.2)], trim, seg=10, squash=(1.1, 0.88),
          pivot=(0, 0, 1.44), wobble=lambda th, t: (1.0 + 0.04 * math.sin(5 * th), 0.0))
    lathe("collar", [(1.5, 0.19), (1.6, 0.17)], dark, seg=10, pivot=(0, 0, 1.5), caps=(False, False))
    cloth("cape", 0.62, 0.9, 1.45, 0.62, -0.19, -0.33, dark, nx=8, nz=4, fold_amp=0.05, fold_n=3.0, hem_drop=0.12,
          pivot=(0, -0.2, 1.45))
    # spellbook strapped across the back, with a bone clasp and a strap over the shoulder
    box("tome", (0.02, -0.285, 1.12), (0.3, 0.09, 0.4), leather, rot=(0, -12, 0), bevel=0.015, pivot=(0, -0.2, 1.4))
    box("tome_pages", (0.045, -0.285, 1.12), (0.27, 0.085, 0.36), mat("pages", "#cdbfa0"), rot=(0, -12, 0), pivot=(0, -0.2, 1.4))
    box("tome_clasp", (-0.14, -0.285, 1.14), (0.04, 0.1, 0.1), bone, rot=(0, -12, 0), bevel=0.008, pivot=(0, -0.2, 1.4))
    box("tome_strap", (0.0, -0.255, 1.4), (0.07, 0.04, 0.45), leather, rot=(0, -14, 0), pivot=(0, -0.2, 1.4))

    # --- head: a deep hood with a visible rim, a dark face in it, a drooping bent point ---
    lathe("hood", [(1.46, 0.235), (1.55, 0.255), (1.66, 0.235), (1.76, 0.17), (1.84, 0.09)], robe, seg=10,
          squash=(0.95, 1.05), pivot=(0, 0, 1.52), caps=(True, False), base=(0, -0.025, 0))
    tube("hood_tip", (0, -0.06, 1.8), (0, -0.2, HEIGHT_HOOD_TIP - 0.1), 0.1, 0.045, robe, seg=8, pivot=(0, 0, 1.52))
    tube("hood_tip2", (0, -0.2, HEIGHT_HOOD_TIP - 0.1), (0, -0.33, HEIGHT_HOOD_TIP - 0.2), 0.045, 0.0, robe, seg=8,
         pivot=(0, 0, 1.52))
    # opening: a rim ring (axis Y) around the face, lighter than the cloth
    lathe("hood_rim", [(0.0, 0.12), (0.0, 0.18), (0.05, 0.18), (0.05, 0.12)], trim, seg=10, base=(0, 0.2, 1.6),
          direction=(0, 1, 0), squash=(0.88, 1.12), closed=True, pivot=(0, 0, 1.52))
    sphere("face", (0, 0.15, 1.6), (0.125, 0.12, 0.15), void, seg=8, rings=6, pivot=(0, 0, 1.52))
    for s, n in ((1, "R"), (-1, "L")):
        box(f"eye_{n}", (0.052 * s, 0.262, 1.63), (0.04, 0.02, 0.022), eye, rot=(0, 12 * s, 0), pivot=(0, 0, 1.52))
    # neck-cowl so the head sits in the mantle from behind
    lathe("cowl", [(1.42, 0.2), (1.5, 0.19)], dark, seg=10, base=(0, 0, 0), pivot=(0, 0, 1.45), caps=(False, False))

    # --- feet: pointed boots peeking out of the hem (side profile prism) ---
    for x, n in ((0.12, "R"), (-0.12, "L")):
        boot = [(-0.08, 0.0), (0.2, 0.0), (0.27, 0.025), (0.26, 0.07), (0.14, 0.11), (0.1, 0.2), (-0.07, 0.2)]
        prism(f"boot_{n}", boot, x - 0.06, x + 0.06, dark, axis="x", pivot=(x, 0.0, 0.2))
        # (the prism is already placed in world space around the ankle)
    # --- arms: bent sleeves that widen to a cuff, bone hands ---
    sw = {"R": 1, "L": -1}
    arm = {
        "R": ((SHOULDER_X, 0.0, SHOULDER_Z), (0.4, 0.08, 1.14), (STAFF_X, STAFF_Y - 0.02, 1.0)),
        "L": ((-SHOULDER_X, 0.0, SHOULDER_Z), (-0.38, 0.0, 1.14), (-0.5, 0.16, 0.96)),
    }
    for n, (sh, el, wr) in arm.items():
        s = sw[n]
        limb(f"arm_{n}", sh, el, 0.085, 0.088, robe, bulge=0.1, seg=8, pivot=sh)
        sphere(f"elbow_{n}", el, (0.09, 0.09, 0.09), robe, seg=8, rings=4, pivot=el)
        d = (Vector(wr) - Vector(el)).normalized()
        lathe(f"forearm_{n}", [(0, 0.088), (0.2, 0.1), (0.34, 0.125), (0.4, 0.135)], robe, seg=8, base=el, direction=d,
              pivot=el, caps=(False, True))
        lathe(f"cuff_{n}", [(0.33, 0.125), (0.33, 0.14), (0.4, 0.14), (0.4, 0.125)], trim, seg=8, base=el, direction=d,
              closed=True, pivot=el)
        fist(f"hand_{n}", Vector(el) + d * 0.4, d, 0.13, bone, thumb_side=s, pivot=wr)

    # --- gnarled staff: a kinked shaft with knots, three twisted prongs cradling the orb ---
    sx, sy = STAFF_X, STAFF_Y
    pts = [(sx, sy, 0.0), (sx + 0.015, sy, 0.7), (sx - 0.012, sy - 0.01, 1.4), (sx + 0.01, sy, STAFF_TOP - 0.05)]
    for i in range(3):
        limb(f"staff_{i + 1}", pts[i], pts[i + 1], 0.034 if i < 2 else 0.032, 0.03 if i < 2 else 0.028, wood, seg=6,
             pivot=(sx, sy, 0.95))
    for i, z in enumerate((0.35, 1.1, 1.62)):
        sphere(f"staff_knot_{i + 1}", (sx + 0.005, sy, z), (0.05, 0.048, 0.04), wood, seg=6, rings=4,
               pivot=(sx, sy, 0.95))
    top = (sx + 0.01, sy, STAFF_TOP - 0.05)
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.5
        mid = (top[0] + 0.085 * math.cos(a), top[1] + 0.085 * math.sin(a), top[2] + 0.1)
        tip = (top[0] + 0.05 * math.cos(a + 0.5), top[1] + 0.05 * math.sin(a + 0.5), top[2] + 0.25)
        limb(f"staff_prong_{k + 1}a", top, mid, 0.03, 0.02, wood, seg=5, pivot=(sx, sy, 0.95))
        limb(f"staff_prong_{k + 1}b", mid, tip, 0.02, 0.008, wood, seg=5, pivot=(sx, sy, 0.95))
    sphere("staff_orb", (top[0], top[1], top[2] + 0.13), (0.085, 0.085, 0.09), orb, seg=10, rings=6,
           pivot=(sx, sy, 0.95))


if __name__ == "__main__":
    main_guard(build)
    export_glb("necromancer.glb")
