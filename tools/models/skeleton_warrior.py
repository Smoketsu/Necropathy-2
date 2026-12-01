"""The Skeleton Warrior (Warrior summon) for Necropathy 2: a plain bone-coloured skeleton with sword and round shield.

In the game this unit is a soul-teal translucent GHOST; that look is a SHADER (alpha + teal rim / emission)
applied to this mesh in the view, not baked in here, so the model keeps ordinary bone and dull-iron colours.
Design reference: Necropathy (N1) assets/sprites/warrior.png (armoured melee undead with sword and shield).
Run:  python skeleton_warrior.py   -> assets/models/skeleton_warrior.glb
Parts (own objects, origin at the joint): pelvis, spine, rib_1..4, sternum, collar, skull, jaw, thigh/shin/foot _L/_R
(origins hip / knee / ankle), upper_arm/forearm/hand _L/_R (shoulder / elbow / wrist), sword (hand), shield (forearm).
All lengths in metres; faces +Y in Blender (-Z in Godot).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *  # noqa: E402,F401

BONE = "#ddd6c0"        # bones
BONE_SHADE = "#b9b09a"  # ribs / joints a touch darker so the silhouette separates
SOCKET = "#1b1712"      # eye sockets, nose
IRON = "#a3a9b4"        # sword blade (light steel)
SHIELD_RIM = "#4a4d57"  # shield rim and back (dark so it reads against any ground)
IRON_DARK = "#3c3f47"   # hilt, boss
SHIELD_FACE = "#8d7a5a"  # worn wooden shield face
HIP_Z = 0.93            # hip joint height (m)
KNEE_Z = 0.5            # knee height (m)
HIP_X = 0.1             # half distance between hips (m)
SHOULDER_Z = 1.5        # shoulder joint height (m)
SHOULDER_X = 0.2        # half distance between shoulders (m)


def build() -> None:
    bone, shade = mat("bone", BONE), mat("bone_shade", BONE_SHADE)
    sock, iron, idark = mat("socket", SOCKET), mat("iron", IRON, metal=0.4, rough=0.6), mat("iron_dark", IRON_DARK)
    face = mat("shield_face", SHIELD_FACE)

    box("pelvis", (0, 0, HIP_Z + 0.02), (0.3, 0.16, 0.14), bone, taper=1.0, pivot=(0, 0, HIP_Z))
    tube("spine", (0, -0.04, HIP_Z + 0.05), (0, -0.04, 1.5), 0.03, 0.028, shade, seg=6, pivot=(0, 0, HIP_Z + 0.08))
    # ribcage: four flattened rings stepping out, plus a sternum
    for i, (z, rx, ry) in enumerate([(1.38, 0.15, 0.1), (1.3, 0.17, 0.115), (1.22, 0.16, 0.11), (1.14, 0.14, 0.1)]):
        tube(f"rib_{i + 1}", (0, 0, z - 0.02), (0, 0, z + 0.02), 1.0, 1.0, shade, seg=8, squash=(rx, ry),
             pivot=(0, 0, HIP_Z + 0.08))
    box("sternum", (0, 0.105, 1.26), (0.045, 0.03, 0.3), bone, pivot=(0, 0, HIP_Z + 0.08))
    box("collar", (0, 0, SHOULDER_Z - 0.02), (0.42, 0.07, 0.05), bone, pivot=(0, 0, SHOULDER_Z - 0.02))

    # head
    tube("neck", (0, 0, 1.5), (0, 0, 1.58), 0.03, 0.03, shade, seg=6, pivot=(0, 0, 1.5))
    sphere("skull", (0, 0.01, 1.66), (0.1, 0.115, 0.11), bone, seg=8, rings=6, pivot=(0, 0, 1.58))
    box("jaw", (0, 0.055, 1.565), (0.085, 0.09, 0.05), bone, taper=1.25, pivot=(0, 0, 1.58))
    for s, n in ((1, "R"), (-1, "L")):
        box(f"socket_{n}", (0.045 * s, 0.112, 1.665), (0.035, 0.03, 0.055), sock, pivot=(0, 0, 1.58))
    box("nose", (0, 0.122, 1.625), (0.02, 0.02, 0.035), sock, pivot=(0, 0, 1.58))

    # legs and arms: each limb a chain of separate parts jointed at its origin
    for s, n in ((1, "R"), (-1, "L")):
        hip = (HIP_X * s, 0, HIP_Z)
        knee = (HIP_X * s, 0.01, KNEE_Z)
        ankle = (HIP_X * s, 0, 0.09)
        tube(f"thigh_{n}", hip, knee, 0.05, 0.042, bone, seg=6, pivot=hip)
        sphere(f"knee_{n}", knee, (0.05, 0.05, 0.05), shade, seg=6, rings=4, pivot=knee)
        tube(f"shin_{n}", knee, ankle, 0.04, 0.03, bone, seg=6, pivot=knee)
        box(f"foot_{n}", (HIP_X * s, 0.07, 0.04), (0.1, 0.24, 0.08), bone, pivot=ankle)

        sh = (SHOULDER_X * s, 0, SHOULDER_Z)
        elbow = ((SHOULDER_X + 0.1) * s, 0.0, 1.22)
        wrist = ((SHOULDER_X + 0.17) * s, 0.12, 1.0)
        sphere(f"shoulder_{n}", sh, (0.055, 0.055, 0.055), shade, seg=6, rings=4, pivot=sh)
        tube(f"upper_arm_{n}", sh, elbow, 0.04, 0.034, bone, seg=6, pivot=sh)
        sphere(f"elbow_{n}", elbow, (0.045, 0.045, 0.045), shade, seg=6, rings=4, pivot=elbow)
        tube(f"forearm_{n}", elbow, wrist, 0.034, 0.028, bone, seg=6, pivot=elbow)
        sphere(f"hand_{n}", (wrist[0], wrist[1] + 0.02, wrist[2] - 0.03), (0.04, 0.045, 0.05), bone, seg=6, rings=4,
               pivot=wrist)

    # sword in the right hand: raised forward, wide blade face to the camera
    w = (0.37, 0.14, 1.0)  # right wrist
    up = Vector((0, 0.3, 0.95)).normalized()
    g0, g1 = Vector(w) - up * 0.1, Vector(w) + up * 0.08
    tube("sword_grip", g0, g1, 0.02, 0.02, idark, seg=5, pivot=w)
    box("sword_guard", tuple(g1), (0.2, 0.045, 0.045), idark, rot=(18, 0, 0), pivot=w)
    sphere("sword_pommel", tuple(g0), (0.03, 0.03, 0.03), idark, seg=5, rings=3, pivot=w)
    tube("sword_blade", g1, g1 + up * 0.78, 0.04, 0.0, iron, seg=4, squash=(1.0, 0.28), pivot=w)

    # round shield strapped to the left forearm, facing forward
    c = Vector((-0.43, 0.2, 1.1))
    tube("shield_rim", c - Vector((0, 0.03, 0)), c + Vector((0, 0.03, 0)), 0.3, 0.3, mat("shield_rim", SHIELD_RIM), seg=12, pivot=(-0.37, 0.12, 1.0))
    tube("shield_face", c + Vector((0, 0.025, 0)), c + Vector((0, 0.045, 0)), 0.25, 0.25, face, seg=12,
         pivot=(-0.37, 0.12, 1.0))
    sphere("shield_boss", c + Vector((0, 0.05, 0)), (0.08, 0.05, 0.08), idark, seg=8, rings=4, pivot=(-0.37, 0.12, 1.0))


if __name__ == "__main__":
    main_guard(build)
    export_glb("skeleton_warrior.glb")
