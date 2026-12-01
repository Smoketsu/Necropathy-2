"""The Skeleton Warrior (Warrior summon) for Necropathy 2: a plain bone-coloured skeleton with a notched sword and a
battered round shield.

In the game this unit is a soul-teal translucent GHOST; that look is a SHADER (alpha + teal rim / emission)
applied to this mesh in the view, not baked in here, so the model keeps ordinary bone and dull-iron colours.
Design reference: Necropathy (N1) assets/sprites/warrior.png (armoured melee undead with sword and shield).
Run:  python skeleton_warrior.py   -> assets/models/skeleton_warrior.glb
Parts (own objects, origin at the joint): pelvis, vertebra_1..6 (spine), rib_1..6 + ribcage_core + sternum,
collar (clavicles) + shoulder blades, skull (+ brow, cheeks, teeth, sockets, nose), jaw, femur/shin/foot _L/_R
(origins hip / knee / ankle), humerus/forearm/hand _L/_R (shoulder / elbow / wrist), sword (hand), shield (forearm).
All lengths in metres; faces +Y in Blender (-Z in Godot).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

BONE = "#ddd6c0"        # bones
BONE_SHADE = "#b9b09a"  # ribs / joints a touch darker so the silhouette separates
CORE = "#4b4234"        # dark chest cavity behind the ribs so they read
SOCKET = "#14110d"      # eye sockets, nose, mouth
IRON = "#a3a9b4"        # sword blade (light steel)
SHIELD_RIM = "#4a4d57"  # shield rim (dark so it reads against any ground)
IRON_DARK = "#3c3f47"   # hilt, boss
SHIELD_FACE = "#8d7a5a"  # worn wooden shield face
HIP_Z = 0.93            # hip joint height (m)
KNEE_Z = 0.5            # knee height (m)
HIP_X = 0.1             # half distance between hips (m)
SHOULDER_Z = 1.5        # shoulder joint height (m)
SHOULDER_X = 0.21       # half distance between shoulders (m)
SPINE_TOP = 1.5         # top of the spine at the neck (m)
SWORD_PITCH = 28.0      # sword tilt forward from vertical (degrees)


def build() -> None:
    bone, shade = mat("bone", BONE), mat("bone_shade", BONE_SHADE)
    sock, iron, idark = mat("socket", SOCKET), mat("iron", IRON, metal=0.4, rough=0.6), mat("iron_dark", IRON_DARK)
    face, rim, core = mat("shield_face", SHIELD_FACE), mat("shield_rim", SHIELD_RIM), mat("core", CORE)

    # --- pelvis: a flared bowl with two hip sockets and a sacrum wedge ---
    lathe("pelvis", [(HIP_Z - 0.1, 0.07), (HIP_Z - 0.04, 0.15), (HIP_Z + 0.05, 0.17), (HIP_Z + 0.12, 0.13)], bone, seg=8,
          squash=(1.25, 0.72), pivot=(0, 0, HIP_Z), caps=(True, False), base=(0, 0, 0))
    box("sacrum", (0, -0.075, HIP_Z + 0.02), (0.1, 0.05, 0.16), shade, taper=0.8, bevel=0.01, pivot=(0, 0, HIP_Z))
    # --- spine: six stacked vertebrae curving back at the shoulders ---
    for i in range(6):
        z = HIP_Z + 0.12 + i * 0.082
        y = -0.06 - 0.02 * math.sin(i / 5 * math.pi)
        lathe(f"vertebra_{i + 1}", [(0, 0.032), (0.012, 0.038), (0.05, 0.034), (0.06, 0.03)], shade, seg=6,
              base=(0, y, z), pivot=(0, 0, HIP_Z + 0.1))
    # --- ribcage with volume: six rings, widest at the lower-middle, around a dark core, plus a sternum ---
    rib_spec = [(1.44, 0.115), (1.37, 0.15), (1.3, 0.17), (1.23, 0.175), (1.16, 0.16), (1.09, 0.13)]
    for i, (z, r) in enumerate(rib_spec):
        lathe(f"rib_{i + 1}", [(-0.012, r - 0.014), (-0.012, r + 0.012), (0.014, r + 0.012), (0.014, r - 0.014)], shade,
              seg=8, squash=(1.0, 0.74), closed=True, base=(0, 0.0, z), pivot=(0, 0, HIP_Z + 0.1))
    lathe("ribcage_core", [(1.07, 0.1), (1.2, 0.15), (1.33, 0.14), (1.46, 0.09)], core, seg=8, squash=(1.0, 0.72),
          pivot=(0, 0, HIP_Z + 0.1), caps=(True, True))
    box("sternum", (0, 0.118, 1.28), (0.05, 0.035, 0.3), bone, taper=0.8, bevel=0.01, pivot=(0, 0, HIP_Z + 0.1))
    for s, n in ((1, "R"), (-1, "L")):
        box(f"clavicle_{n}", (0.1 * s, 0.03, SHOULDER_Z - 0.01), (0.2, 0.04, 0.04), bone, rot=(0, -8 * s, 0), bevel=0.008,
            pivot=(0, 0, SHOULDER_Z))
        box(f"scapula_{n}", (0.1 * s, -0.07, SHOULDER_Z - 0.12), (0.14, 0.03, 0.2), shade, taper=1.2, bevel=0.01,
            pivot=(0, 0, SHOULDER_Z))

    # --- skull: cranium, brow ridge, cheekbones, sockets, nose, teeth and a hinged jaw ---
    tube("neck", (0, -0.04, SPINE_TOP - 0.03), (0, -0.01, 1.6), 0.03, 0.028, shade, seg=6, pivot=(0, 0, 1.58))
    sphere("skull", (0, 0.0, 1.69), (0.1, 0.115, 0.108), bone, seg=10, rings=6, pivot=(0, 0, 1.6))
    box("skull_brow", (0, 0.095, 1.715), (0.19, 0.05, 0.035), bone, bevel=0.01, pivot=(0, 0, 1.6))
    for s, n in ((1, "R"), (-1, "L")):
        sphere(f"socket_{n}", (0.045 * s, 0.1, 1.69), (0.032, 0.025, 0.036), sock, seg=6, rings=4, pivot=(0, 0, 1.6))
        box(f"cheek_{n}", (0.07 * s, 0.085, 1.645), (0.035, 0.05, 0.03), bone, rot=(0, 0, -20 * s), bevel=0.006,
            pivot=(0, 0, 1.6))
    box("nose", (0, 0.118, 1.65), (0.022, 0.02, 0.04), sock, taper=0.5, pivot=(0, 0, 1.6))
    box("teeth_upper", (0, 0.1, 1.615), (0.075, 0.04, 0.022), mat("teeth", "#efe9d6"), bevel=0.004, pivot=(0, 0, 1.6))
    box("jaw", (0, 0.07, 1.57), (0.085, 0.1, 0.04), bone, taper=1.2, bevel=0.01, pivot=(0, 0.0, 1.6))
    box("teeth_lower", (0, 0.105, 1.592), (0.065, 0.03, 0.018), mat("teeth", "#efe9d6"), pivot=(0, 0.0, 1.6))

    # --- limbs: bone-shaped (bulb ends, thin shaft) with knobbly joints; legs bent a touch, weight on the right ---
    for s, n in ((1, "R"), (-1, "L")):
        hip = (HIP_X * s, 0.0, HIP_Z - 0.02)
        knee = (HIP_X * s + 0.005 * s, 0.05 if s > 0 else 0.0, KNEE_Z + (0.0 if s > 0 else 0.03))
        ankle = (HIP_X * s, 0.0 if s > 0 else -0.04, 0.09)
        for nm, a, b, ra, rb in ((f"femur_{n}", hip, knee, 0.05, 0.048), (f"shin_{n}", knee, ankle, 0.046, 0.034)):
            L = (Vector(b) - Vector(a)).length
            lathe(nm, [(0, ra), (L * 0.15, ra * 0.78), (L * 0.5, ra * 0.62), (L * 0.85, rb * 0.8), (L, rb)], bone, seg=6,
                  base=a, direction=Vector(b) - Vector(a), pivot=a)
        sphere(f"hip_ball_{n}", hip, (0.058, 0.058, 0.058), bone, seg=7, rings=4, pivot=hip)
        sphere(f"knee_{n}", knee, (0.062, 0.058, 0.058), bone, seg=7, rings=4, pivot=knee)
        sphere(f"ankle_{n}", ankle, (0.045, 0.045, 0.045), bone, seg=6, rings=4, pivot=ankle)
        foot = [(-0.06, 0.0), (0.2, 0.0), (0.24, 0.02), (0.2, 0.06), (0.08, 0.09), (0.04, 0.12), (-0.05, 0.1)]
        foot = [(y + ankle[1], z) for y, z in foot]  # world coordinates (sole on the floor)
        prism(f"foot_{n}", foot, ankle[0] - 0.045, ankle[0] + 0.045, bone, axis="x", pivot=ankle)

        sh = (SHOULDER_X * s, -0.01, SHOULDER_Z)
        elbow = ((SHOULDER_X + 0.1) * s, 0.0 if s > 0 else 0.04, 1.23)
        wrist = ((SHOULDER_X + 0.17) * s, 0.16 if s > 0 else 0.15, 1.04 if s > 0 else 1.02)
        sphere(f"shoulder_{n}", sh, (0.06, 0.06, 0.06), bone, seg=7, rings=4, pivot=sh)
        for nm, a, b, ra, rb in ((f"humerus_{n}", sh, elbow, 0.042, 0.04), (f"forearm_{n}", elbow, wrist, 0.036, 0.028)):
            L = (Vector(b) - Vector(a)).length
            lathe(nm, [(0, ra), (L * 0.15, ra * 0.78), (L * 0.5, ra * 0.62), (L * 0.88, rb * 0.82), (L, rb)], bone,
                  seg=6, base=a, direction=Vector(b) - Vector(a), pivot=a)
        sphere(f"elbow_{n}", elbow, (0.05, 0.05, 0.05), bone, seg=7, rings=4, pivot=elbow)
        fist(f"hand_{n}", wrist, (0.0, 0.25, -0.5) if s > 0 else (0.1, 0.2, -0.5), 0.1, bone, thumb_side=s, pivot=wrist)

    # --- notched sword in the right hand, tilted forward; blade polygon in the X-Z plane with bites in one edge ---
    w = Vector((SHOULDER_X + 0.17, 0.16, 1.04))
    blade = [(-0.034, 0.0), (0.034, 0.0), (0.034, 0.26), (0.026, 0.285), (0.034, 0.31), (0.034, 0.46), (0.03, 0.5),
             (0.034, 0.53), (0.0, 0.72), (-0.034, 0.5), (-0.034, 0.16)]
    for nm, ob in (("sword_blade", prism("sword_blade", blade, -0.007, 0.007, iron, pivot=(0, 0, 0))),
                   ("sword_guard", box("sword_guard", (0, 0, -0.02), (0.2, 0.04, 0.04), idark, bevel=0.01, pivot=(0, 0, 0))),
                   ("sword_grip", tube("sword_grip", (0, 0, -0.03), (0, 0, -0.17), 0.02, 0.02, idark, seg=6, pivot=(0, 0, 0))),
                   ("sword_pommel", sphere("sword_pommel", (0, 0, -0.19), (0.03, 0.03, 0.03), idark, seg=6, rings=3,
                                           pivot=(0, 0, 0)))):
        place(ob, w + Vector((0, 0.0, 0.03)), (-SWORD_PITCH, 0, 0))

    # --- battered round shield on the left forearm: dished wood, iron rim with a bite out of it, boss, plank cracks ---
    sc = Vector((-0.42, 0.2, 1.1))
    bite = lambda th, t: (1.0 - 0.28 * max(0.0, math.cos(th - 0.9)) ** 12, 0.0)
    lathe("shield_face", [(0, 0.0), (0, 0.27), (0.03, 0.27), (0.05, 0.22), (0.075, 0.09), (0.085, 0.0)], face, seg=12,
          base=sc, direction=(0, 1, 0), wobble=bite, pivot=(-0.37, 0.12, 1.0), roll=0.3)
    lathe("shield_rim", [(-0.008, 0.25), (-0.008, 0.285), (0.04, 0.285), (0.04, 0.25)], rim, seg=12, base=sc,
          direction=(0, 1, 0), wobble=bite, closed=True, pivot=(-0.37, 0.12, 1.0), roll=0.3)
    sphere("shield_boss", sc + Vector((0, 0.085, 0)), (0.07, 0.045, 0.07), idark, seg=8, rings=4, pivot=(-0.37, 0.12, 1.0))
    for i, x in enumerate((-0.08, 0.1)):
        box(f"shield_crack_{i + 1}", sc + Vector((x, 0.05, 0.02 * (i + 1))), (0.012, 0.012, 0.36), mat("crack", "#3a2f20"),
            rot=(0, 8 - 10 * i, 0), pivot=(-0.37, 0.12, 1.0))
    box("shield_strap", sc + Vector((0.05, -0.02, 0)), (0.05, 0.02, 0.3), mat("strap", "#3f2e22"), pivot=(-0.37, 0.12, 1.0))


if __name__ == "__main__":
    main_guard(build)
    export_glb("skeleton_warrior.glb")
