"""The later points of interest (GDD §15.0 "Curse Skulls", "Coin Jars"): curse_skull, curse_skull_lit and coin_jar.
Run:  ./run.sh props_poi.py [name ...]   -> assets/models/props/<name>.glb
Sizes follow their billboards (1 sprite px = 0.036 m): the skull on its plinth 20x28 px = 0.72 x 1.0 m, the jar 12x14 px =
0.43 x 0.5 m (built x1.2: 0.6 m tall).  The skull stays under 400 triangles; the jar under 100 (dozens are on screen, one MultiMesh).
curse_skull_lit is the same skull with its eye sockets glowing crimson (an emissive "glow" part) once its curse was taken.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props_common import *  # noqa: E402,F401

# Crimson of a lit skull's eyes (GDD §10 colour meaning: crimson = danger / penalty).
CRIMSON: str = "#ff3a28"


def _skull(lit: bool) -> None:
    stone = mat("stone", STONE, 1.0)
    stone_d = mat("stone_dark", STONE_DARK, 1.0)
    stone_l = mat("stone_light", STONE_LIGHT, 1.0)
    bone = mat("bone", BONE, 1.0)
    bone_d = mat("bone_dark", "#b4a682", 1.0)
    eye = mat("glow_crimson", CRIMSON, 1.0, emit=2.5) if lit else mat("socket", "#1e181e", 1.0)
    # the short plinth: a wide foot, a tapered shaft and a cap slab (0.55 m tall)
    box("foot", (0, 0, 0.06), (0.62, 0.62, 0.12), stone_d)
    box("shaft", (0, 0, 0.3), (0.38, 0.38, 0.36), stone, taper=0.9)
    box("cap", (0, 0, 0.52), (0.5, 0.5, 0.08), stone_l)
    # the skull: cranium, cheeks and a jaw, facing front (+Y in Blender)
    sphere("cranium", (0, 0, 0.8), (0.2, 0.21, 0.19), bone, seg=8, rings=5)
    box("jaw", (0, 0.06, 0.6), (0.2, 0.16, 0.1), bone_d)
    sphere("eye_l", (-0.075, 0.17, 0.79), (0.055, 0.04, 0.055), eye, seg=6, rings=3)
    sphere("eye_r", (0.075, 0.17, 0.79), (0.055, 0.04, 0.055), eye, seg=6, rings=3)
    box("nose", (0, 0.19, 0.71), (0.04, 0.03, 0.05), mat("socket_nose", "#3a3030", 1.0))


def curse_skull() -> None:
    _skull(False)


def curse_skull_lit() -> None:
    _skull(True)


def coin_jar() -> None:
    clay = mat("clay", "#c97f4a", 1.0)
    clay_d = mat("clay_dark", "#8a4a2c", 1.0)
    # a squat clay jar: belly, short neck and a lip (lathe profile (height, radius)), 7 sides
    lathe("jar", [(0.0, 0.15), (0.16, 0.21), (0.32, 0.18), (0.4, 0.09), (0.46, 0.08)], clay, seg=7, caps=(True, False))
    lathe("lip", [(0.46, 0.08), (0.47, 0.11), (0.5, 0.11), (0.5, 0.0)], clay_d, seg=7, caps=(False, False))


# Uniform size factor per model (the jar read as a speck among the clutter at 0.5 m: 0.6 m tall).
SCALE: dict = {"coin_jar": 1.2}
BUILDERS: dict = {"curse_skull": curse_skull, "curse_skull_lit": curse_skull_lit, "coin_jar": coin_jar}

if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    for n in (which or list(BUILDERS)):
        build_prop(n, BUILDERS[n], SCALE.get(n, 1.0))
