"""The two one-off set pieces and the two pickups: boss_gate (the Boss Gate), soul_font (the Soul Font), soul_crystal and gold_coin.
Run:  ./run.sh props_unique.py [name ...]   -> assets/models/props/<name>.glb
Sizes follow the billboards they replace (map objects are drawn at 1 sprite px = 0.036 m; pickups x1.6):
Boss Gate 112x112 px = 4.0 x 4.0 m (interact radius 4 m), Soul Font 88x92 px = 3.2 x 3.3 m (circle radius 4 m, an overall
height of about 2.6 m is kept so it does not wall off the view), soul crystal 10x12 px x1.6 = 0.58 x 0.69 m, gold 9x9 px x1.6 =
0.52 m.  The gate and font are up to 1,500 triangles; the pickups stay under 60 (hundreds are on screen).
Colours follow the sprites: moss-covered blue-grey stone with soul-teal light for the gate; cream stone with teal water for the font.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props_common import *  # noqa: E402,F401
from props_graveyard import arch_pts  # noqa: E402


def arch_ring(r_out, r_in, z_spring, z_base, n=8):
    """Polygon (x, z) of an arch band: legs from z_base up to z_spring then a semicircle of outer radius r_out and inner r_in."""
    pts = [(-r_out, z_base), (-r_in, z_base), (-r_in, z_spring)]
    for i in range(1, n):
        a = math.pi - math.pi * i / n
        pts.append((r_in * math.cos(a), z_spring + r_in * math.sin(a)))
    pts += [(r_in, z_spring), (r_in, z_base), (r_out, z_base), (r_out, z_spring)]
    for i in range(n - 1, 0, -1):
        a = math.pi - math.pi * i / n
        pts.append((r_out * math.cos(a), z_spring + r_out * math.sin(a)))
    pts.append((-r_out, z_spring))
    return pts


def boss_gate() -> None:
    stone = mat("stone", "#98a2b8", 1.0)
    light = mat("stone_light", "#b8c1d4", 1.0)
    dark = mat("stone_dark", "#6a7388", 1.0)
    door = mat("door", "#6f7b96", 1.0)
    moss = mat("moss", MOSS, 1.0)
    moss_d = mat("moss_dark", MOSS_DARK, 1.0)
    bone = mat("bone", BONE, 1.0)
    glow = mat("glow_teal", TEAL, 1.0, emit=2.0)
    # the mountain of rock the crypt is cut into (back and sides), 4 m wide and ~3.7 m tall
    rock("mass_back", (0, -0.55, 0.0), (1.95, 0.85, 3.35), stone, seg=9, rings=5, jit=0.1, seed=3)
    rock("mass_left", (-1.3, -0.05, 0.0), (0.8, 0.85, 1.9), stone, seg=7, rings=4, jit=0.14, seed=5)
    rock("mass_right", (1.3, -0.05, 0.0), (0.8, 0.85, 1.75), stone, seg=7, rings=4, jit=0.14, seed=8)
    rock("boulder_l", (-1.6, 0.7, 0.0), (0.72, 0.6, 0.62), stone, seg=7, rings=4, jit=0.16, seed=2)
    rock("boulder_r", (1.6, 0.75, 0.0), (0.66, 0.55, 0.5), stone, seg=7, rings=4, jit=0.16, seed=6)
    # the doorway: two pillars, a thick arch band, and a recessed door with a glowing seam
    for sx in (-1, 1):
        box(f"pillar_{sx}", (sx * 0.98, 0.5, 1.2), (0.55, 0.7, 2.4), light, taper=0.96)
        box(f"plinth_{sx}", (sx * 0.98, 0.52, 0.14), (0.72, 0.84, 0.28), dark)
    prism("arch", arch_ring(1.27, 0.72, 2.4, 2.35, 8), 0.15, 0.85, light, axis="y", pivot=(0, 0.5, 0))
    prism("keystone", [(-0.28, 3.55), (0.28, 3.55), (0.2, 3.95), (-0.2, 3.95)], 0.12, 0.9, dark, axis="y")
    prism("door", arch_pts(1.42, 0.0, 2.95, 1.0, 7), 0.02, 0.3, door, axis="y")
    box("door_frame_l", (-0.5, 0.33, 1.1), (0.1, 0.06, 2.1), dark)
    box("door_frame_r", (0.5, 0.33, 1.1), (0.1, 0.06, 2.1), dark)
    for i, z in enumerate((0.7, 1.35, 2.0)):
        for sx in (-1, 1):
            box(f"stud_{i}_{sx}", (sx * 0.32, 0.33, z), (0.12, 0.05, 0.12), dark)
    # soul-teal light: the seam down the middle, glowing door edges, runes and crystals in the arch
    box("seam", (0.0, 0.33, 1.2), (0.08, 0.04, 2.3), glow)
    box("edge_l", (-0.71, 0.3, 1.1), (0.07, 0.06, 2.1), glow)
    box("edge_r", (0.71, 0.3, 1.1), (0.07, 0.06, 2.1), glow)
    for i, (x, z, s) in enumerate([(-0.9, 2.75, 0.16), (0.9, 2.78, 0.16), (0.0, 2.55, 0.12), (-0.5, 3.0, 0.1), (0.5, 3.02, 0.1)]):
        lathe(f"gem_{i}", [(0.0, s * 0.8), (s * 1.0, s * 0.8), (s * 1.6, 0.0)], glow, seg=5, base=(x, 0.85, z), direction=(0, 1, 0.2),
              caps=(False, False))
    for i, (x, y, h) in enumerate([(-1.45, 1.15, 0.5), (1.4, 1.2, 0.38)]):
        lathe(f"base_gem_{i}", [(0.0, 0.13), (h * 0.7, 0.13), (h, 0.0)], glow, seg=5, base=(x, y, 0.0), direction=(0.1 * (-1) ** i, 0.0, 1.0),
              caps=(False, False))
    # the skull above the keystone
    sphere("skull", (0.0, 0.62, 4.1), (0.3, 0.26, 0.3), bone, seg=8, rings=4)
    box("jaw", (0.0, 0.76, 3.9), (0.28, 0.14, 0.12), bone)
    sphere("eye_l", (-0.1, 0.86, 4.14), (0.07, 0.03, 0.08), dark, seg=5, rings=3)
    sphere("eye_r", (0.1, 0.86, 4.14), (0.07, 0.03, 0.08), dark, seg=5, rings=3)
    # steps and moss
    box("step_1", (0, 1.05, 0.08), (2.3, 0.7, 0.16), dark, taper=0.96)
    box("step_2", (0, 1.4, 0.04), (2.7, 0.5, 0.08), stone, taper=0.97)
    # moss hugging the rocks: caps sunk into the boulders' tops and the mass's shoulders
    for i, (x, y, z, rx, ry, h, mm) in enumerate([(-1.7, 0.7, 0.36, 0.66, 0.56, 0.34, moss), (1.7, 0.75, 0.3, 0.6, 0.5, 0.3, moss_d),
                                                  (-1.2, -0.1, 1.45, 0.62, 0.62, 0.4, moss), (1.25, -0.1, 1.35, 0.6, 0.6, 0.36, moss_d),
                                                  (0.0, -0.5, 3.15, 0.95, 0.65, 0.34, moss)]):
        dome(f"moss_{i}", (x, y, z), rx, ry, h, mm, seg=7, rings=2, seed=i + 1)


def soul_font() -> None:
    cream = mat("cream", "#e6d9b0", 1.0)
    cream_d = mat("cream_dark", "#b6a47a", 1.0)
    stone_d = mat("stone_dark", "#8a7d5a", 1.0)
    glow = mat("glow_teal", TEAL, 1.0, emit=2.0)
    deep = mat("glow_teal_deep", "#25b9aa", 1.0, emit=1.4)
    moss = mat("moss", MOSS, 1.0)
    # wide basin: outer wall, thick rim, inner wall (3.2 m across)
    lathe("basin", [(0.0, 1.2), (0.12, 1.5), (0.6, 1.62), (0.86, 1.58), (0.93, 1.5), (0.93, 1.34), (0.62, 1.3)], cream, seg=16,
          caps=(True, False))
    lathe("rim_band", [(0.5, 1.64), (0.66, 1.64)], cream_d, seg=16, caps=(False, False))
    lathe("base_ring", [(0.0, 1.78), (0.12, 1.78)], stone_d, seg=16, caps=(True, True))
    tube("water", (0, 0, 0.6), (0, 0, 0.7), 1.31, 1.31, deep, seg=16)
    # tiered central fountain: stem, lower bowl, stem, upper bowl, finial
    lathe("stem_1", [(0.0, 0.34), (0.15, 0.2), (0.7, 0.17), (0.8, 0.3)], cream, seg=10, base=(0, 0, 0.62), caps=(False, False))
    lathe("bowl_1", [(0.0, 0.2), (0.14, 0.56), (0.2, 0.62), (0.22, 0.55), (0.1, 0.46)], cream, seg=12, base=(0, 0, 1.38), caps=(True, False))
    lathe("stem_2", [(0.0, 0.14), (0.38, 0.12)], cream, seg=8, base=(0, 0, 1.62), caps=(False, False))
    lathe("bowl_2", [(0.0, 0.1), (0.1, 0.3), (0.14, 0.34), (0.15, 0.3), (0.06, 0.24)], cream, seg=10, base=(0, 0, 1.98), caps=(True, False))
    # the soul-teal flame above the upper bowl and two thin falling curtains of water (open shells, no caps)
    lathe("flame", [(0.0, 0.0), (0.04, 0.12), (0.2, 0.1), (0.4, 0.04), (0.55, 0.0)], glow, seg=6, base=(0, 0, 2.3), caps=(False, False))
    lathe("flame_core", [(0.0, 0.0), (0.03, 0.06), (0.14, 0.05), (0.3, 0.0)], mat("glow_teal_light", "#b8fff0", 1.0, emit=2.5), seg=5,
          base=(0, 0, 2.3), caps=(False, False))
    tube("water_bowl_1", (0, 0, 1.5), (0, 0, 1.56), 0.5, 0.5, deep, seg=10)
    tube("water_bowl_2", (0, 0, 2.24), (0, 0, 2.3), 0.27, 0.27, deep, seg=8)
    for i in range(6):  # thin streams spilling over the lower bowl's lip into the basin
        a = math.pi / 3 * i
        tube(f"stream_{i}", (0.62 * math.cos(a), 0.62 * math.sin(a), 1.56), (0.66 * math.cos(a), 0.66 * math.sin(a), 0.7), 0.035, 0.03, glow, seg=4)
    for i in range(4):  # and over the upper bowl's lip into the lower one
        a = math.pi / 2 * i + 0.4
        tube(f"stream_u{i}", (0.34 * math.cos(a), 0.34 * math.sin(a), 2.24), (0.4 * math.cos(a), 0.4 * math.sin(a), 1.52), 0.03, 0.025, glow, seg=4)
    for i, (x, y, z) in enumerate([(0.3, 0.2, 2.55), (-0.25, 0.3, 2.45), (0.05, -0.32, 2.65), (-0.3, -0.15, 2.9)]):
        sphere(f"drop_{i}", (x, y, z), (0.05, 0.05, 0.06), glow, seg=5, rings=3)
    for i in range(6):
        a = math.pi / 3 * i + 0.3
        sphere(f"rune_{i}", (1.5 * math.cos(a), 1.5 * math.sin(a), 0.9), (0.1, 0.1, 0.05), glow, seg=5, rings=3)
    # mossy patches and a few fallen rim stones
    dome("moss_a", (1.1, 1.0, 0.9), 0.4, 0.3, 0.1, moss, seg=6, rings=2, seed=2)
    dome("moss_b", (-1.2, -0.8, 0.9), 0.35, 0.3, 0.09, moss, seg=6, rings=2, seed=7)
    rock("rubble_a", (1.75, -0.7, 0.0), (0.22, 0.18, 0.14), cream_d, seg=5, rings=3, seed=3)
    rock("rubble_b", (-1.7, 0.9, 0.0), (0.18, 0.15, 0.11), cream_d, seg=5, rings=3, seed=5)


def soul_crystal() -> None:
    glow = mat("glow_teal", TEAL, 1.0, emit=2.0)
    # an elongated hexagonal gem, 0.58 wide x 0.69 tall (10 x 12 px at x1.6), resting on its tip-up base
    lathe("gem", [(0.0, 0.0), (0.22, 0.29), (0.45, 0.22), (0.69, 0.0)], glow, seg=6, caps=(False, False))


def gold_coin() -> None:
    gold = mat("gold", GOLD, 0.8)
    gold_d = mat("gold_dark", "#c9922a", 0.8)
    # a thick coin lying flat, 0.52 m across (9 px x1.6), with a raised centre disc
    tube("coin", (0, 0, 0.0), (0, 0, 0.07), 0.26, 0.26, gold_d, seg=9)
    tube("face", (0, 0, 0.07), (0, 0, 0.095), 0.17, 0.15, gold, seg=6)


# Uniform size factor per model, to land on the billboard footprint (gate 4.0 m wide, font 3.2 m across).
SCALE: dict = {"boss_gate": 0.9, "soul_font": 0.85}
BUILDERS: dict = {"boss_gate": boss_gate, "soul_font": soul_font, "soul_crystal": soul_crystal, "gold_coin": gold_coin}

if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    for n in (which or list(BUILDERS)):
        build_prop(n, BUILDERS[n], SCALE.get(n, 1.0))
