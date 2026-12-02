"""Graveyard decor props, drawn in hundreds: gravestone_round, gravestone_cross, gravestone_broken, standing_stone, dead_tree_a,
dead_tree_b (each 150-300 triangles), plus the grave_mound pickup (about 350) and the coffin (closed, and coffin_open).
Run:  ./run.sh props_graveyard.py [name ...]   -> assets/models/props/<name>.glb
Sizes follow the sprites they replace (ViewData.PIXEL_SIZE 0.036 m per pixel x the clutter scale): gravestone 24x32 px =
0.86 x 1.15 m, cross 26x42 = 0.94 x 1.5, standing stone 18x33 = 0.65 x 1.19, dead tree 28x52 x1.3 = 1.31 x 2.43,
grave mound 38x40 = 1.4 x 1.4, coffin 30x40 = 1.08 x 1.44 (modelled 1.7 x 0.78 so it reads as a coffin next to a 2 m
necromancer).  All lengths in metres; front on +Y in Blender.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props_common import *  # noqa: E402,F401


def _mats():
    return dict(stone=mat("stone", STONE, 1.0), light=mat("stone_light", STONE_LIGHT, 1.0), dark=mat("stone_dark", STONE_DARK, 1.0),
                moss=mat("moss", MOSS, 1.0), moss_d=mat("moss_dark", MOSS_DARK, 1.0), earth=mat("earth", EARTH, 1.0),
                earth_d=mat("earth_dark", EARTH_DARK, 1.0), bone=mat("bone", BONE, 1.0))


def tuft(name, x, y, m, h=0.16):
    """A grass tuft: three thin cones fanned out (30 triangles... kept to 3 x 5)."""
    for i in range(3):
        a = i * 2.1 + x * 7
        tube(f"{name}_{i}", (x, y, 0.0), (x + 0.05 * math.cos(a), y + 0.05 * math.sin(a), h * (0.8 + 0.2 * i / 2)), 0.035, 0.0, m, seg=4)


def arch_pts(w, h0, h1, top_r_frac=1.0, n=7):
    """Polygon (x, z) of an arched slab: flat bottom at h0, straight sides to h1 - w/2, semicircular top."""
    r = w / 2
    pts = [(-r, h0), (r, h0), (r, h1 - r)]
    for i in range(1, n):
        a = math.pi * i / n
        pts.append((r * math.cos(a), h1 - r + r * top_r_frac * math.sin(a)))
    pts.append((-r, h1 - r))
    return pts


def gravestone_round() -> None:
    m = _mats()
    dome("mound", (0, -0.12, 0.0), 0.62, 0.62, 0.22, m["earth"], seg=9, rings=2, seed=3)
    box("base", (0, 0.0, 0.07), (0.9, 0.4, 0.14), m["dark"], taper=0.92)
    slab = arch_pts(0.74, 0.1, 1.15, 1.0, 6)
    st = prism("stone", slab, -0.12, 0.12, m["stone"], pivot=(0, 0, 0.1))
    st.rotation_euler[0] = math.radians(-4)
    st.rotation_euler[1] = math.radians(3)
    cv = box("cross_v", (0, 0.135, 0.68), (0.07, 0.03, 0.34), m["dark"], pivot=(0, 0, 0.1))
    ch = box("cross_h", (0, 0.135, 0.76), (0.24, 0.03, 0.07), m["dark"], pivot=(0, 0, 0.1))
    for o in (cv, ch):
        o.rotation_euler[0] = math.radians(-4)
        o.rotation_euler[1] = math.radians(3)
    dome("moss", (0.18, 0.1, 0.14), 0.22, 0.12, 0.07, m["moss"], seg=6, rings=2)
    tuft("tuft_a", -0.42, 0.18, m["moss_d"])
    tuft("tuft_b", 0.45, -0.05, m["moss_d"])


def gravestone_cross() -> None:
    m = _mats()
    dome("mound", (0, 0.0, 0.0), 0.58, 0.5, 0.3, m["earth"], seg=9, rings=2, seed=5)
    box("plinth", (0, 0.0, 0.1), (0.5, 0.36, 0.2), m["dark"], taper=0.9)
    st = box("shaft", (0, 0, 0.62), (0.2, 0.17, 0.84), m["stone"], taper=0.86, pivot=(0, 0, 0.2))
    arm = box("arm", (0, 0, 1.12), (0.74, 0.17, 0.17), m["stone"], pivot=(0, 0, 0.2))
    top = box("top", (0, 0, 1.38), (0.2, 0.17, 0.34), m["stone"], taper=0.8, pivot=(0, 0, 0.2))
    ring = lathe("ring", [(-0.04, 0.27), (0.0, 0.3), (0.04, 0.27), (0.0, 0.24)], m["light"], seg=10, base=(0, 0.0, 1.12),
                 direction=(0, 1, 0), closed=True, pivot=(0, 0, 0.2))
    for o in (st, arm, top, ring):
        o.rotation_euler[0] = math.radians(-3)
        o.rotation_euler[1] = math.radians(5)
    dome("moss", (-0.05, 0.1, 0.2), 0.16, 0.1, 0.06, m["moss"], seg=6, rings=2)
    tuft("tuft_a", 0.38, 0.1, m["moss_d"])
    tuft("tuft_b", -0.4, -0.15, m["moss_d"])


def gravestone_broken() -> None:
    m = _mats()
    dome("mound", (0, 0.0, 0.0), 0.6, 0.5, 0.2, m["earth"], seg=9, rings=2, seed=9)
    box("base", (0, 0.0, 0.06), (0.88, 0.38, 0.12), m["dark"], taper=0.92)
    r = 0.36
    pts = [(-r, 0.1), (r, 0.1), (r, 0.5), (r - 0.04, 0.72), (r - 0.14, 0.64), (r - 0.2, 0.86), (r - 0.3, 0.8), (0.0, 0.98),
           (-0.16, 0.78), (-0.24, 0.9), (-r + 0.02, 0.7), (-r, 0.44)]
    st = prism("stone", pts, -0.11, 0.11, m["stone"], pivot=(0, 0, 0.1))
    st.rotation_euler[0] = math.radians(-6)
    st.rotation_euler[1] = math.radians(-8)
    rot = (0, 0, 0)
    cr = box("crack", (0.1, 0.115, 0.5), (0.03, 0.03, 0.4), m["dark"], rot=(0, 20, 0), pivot=(0, 0, 0.1))
    cr.rotation_euler[0] = math.radians(-6)
    rock("chunk_a", (0.5, 0.3, 0.1), (0.2, 0.14, 0.12), m["stone"], seg=5, rings=3, seed=4, rot=(0, 0, 30))
    rock("chunk_b", (-0.45, 0.32, 0.06), (0.12, 0.1, 0.07), m["light"], seg=5, rings=3, seed=2, rot=(0, 0, -20))
    tuft("tuft_a", -0.4, 0.2, m["moss_d"])
    tuft("tuft_b", 0.2, -0.3, m["moss_d"])


def standing_stone() -> None:
    m = _mats()
    dome("mound", (0, 0.0, 0.0), 0.5, 0.45, 0.12, m["earth"], seg=8, rings=2, seed=6)
    prof = [(0.0, 0.3), (0.35, 0.3), (0.85, 0.22), (1.1, 0.12), (1.19, 0.0)]
    lathe("menhir", prof, m["stone"], seg=6, base=(0, 0, 0.0), wobble=lambda th, t: (1.0 + 0.12 * math.sin(th * 2 + t * 4), 0.0))
    dome("moss", (-0.04, 0.0, 0.0), 0.28, 0.26, 0.26, m["moss"], seg=6, rings=2, seed=11)
    dome("moss_top", (0.0, 0.0, 0.6), 0.2, 0.2, 0.12, m["moss_d"], seg=6, rings=2, seed=12)
    rock("pebble", (0.38, 0.22, 0.05), (0.1, 0.08, 0.06), m["light"], seg=5, rings=3, seed=1)


# How far the dead tree's branches reach sideways, share of their length (keeps it near the sprite's 1.3 m width).
REACH: float = 0.7


def dead_tree(variant: int) -> None:
    """A gnarled dead tree 1.3 m wide and 2.43 m tall: flared roots, a leaning twisted trunk, a hollow knot, and seven forking,
    bending branches (two segments each plus a twig).  variant 0 / 1 lean and fork to opposite sides."""
    m = _mats()
    bark = mat("bark", "#9a9eb0", 1.0)
    bark_d = mat("bark_dark", "#575c70", 1.0)
    sg = 1 if variant == 0 else -1
    # flared roots
    for i in range(3):
        a = i * 2.1 + 0.4 * variant
        tube(f"root_{i}", (0.1 * math.cos(a), 0.1 * math.sin(a), 0.16), (0.42 * math.cos(a), 0.42 * math.sin(a), 0.0), 0.11, 0.04, bark, seg=5, caps=False)
    lean = 0.06 * sg
    prof = [(0.0, 0.3), (0.35, 0.22), (0.9, 0.17), (1.5, 0.14), (1.85, 0.1)]
    lathe("trunk", prof, bark, seg=6, base=(0, 0, 0.0), direction=(lean, 0.0, 1.0),
          wobble=lambda th, t: (1.0 + 0.14 * math.sin(th * 2 + t * 4), 0.0))
    sphere("knot", (0.0, 0.2, 0.75), (0.1, 0.06, 0.17), bark_d, seg=5, rings=3)
    # branches: (height on trunk m, direction angle rad, length m)
    spec = [(0.95, 0.2, 0.85), (1.2, math.pi - 0.3, 0.9), (1.4, math.pi / 2 + 0.2, 0.7), (1.55, -0.4, 0.8), (1.7, math.pi + 0.5, 0.75),
            (0.7, math.pi + 0.1, 0.55)]
    for i, (z0, a0, L) in enumerate(spec):
        a0 = a0 * sg if sg < 0 else a0
        p0 = (lean * z0, 0.0, z0)
        k = REACH
        p1 = (p0[0] + math.cos(a0) * L * 0.5 * k, p0[1] + math.sin(a0) * L * 0.4 * k, p0[2] + L * 0.32)
        p2 = (p1[0] + math.cos(a0 + 0.5 * sg) * L * 0.42 * k, p1[1] + math.sin(a0 + 0.5 * sg) * L * 0.4 * k, p1[2] + L * 0.6)
        p3 = (p2[0] + math.cos(a0 - 0.7 * sg) * L * 0.25 * k, p2[1] + math.sin(a0 - 0.7 * sg) * L * 0.25 * k, p2[2] + L * 0.35)
        r0 = 0.1 if z0 < 1.3 else 0.08
        tube(f"br_a{i}", p0, p1, r0, r0 * 0.7, bark, seg=5, caps=False)
        tube(f"br_b{i}", p1, p2, r0 * 0.7, r0 * 0.38, bark, seg=5, caps=False)
        tube(f"br_c{i}", p2, p3, r0 * 0.38, 0.0, bark_d, seg=4, caps=False)
    tube("leader", (lean * 1.85, 0.0, 1.85), (lean * 1.85 + 0.06 * sg, 0.0, 2.43), 0.1, 0.0, bark, seg=5, caps=False)
    dome("moss", (0.1, 0.05, 0.05), 0.2, 0.15, 0.1, m["moss_d"], seg=6, rings=2, seed=4)


def grave_mound() -> None:
    m = _mats()
    glow = mat("glow_teal", TEAL, 1.0, emit=2.0)
    dome("earth", (0, 0, 0.0), 0.68, 0.64, 0.38, m["earth"], seg=12, rings=3, jit=0.03, seed=7)
    rock("pebble_a", (0.5, -0.3, 0.0), (0.14, 0.11, 0.08), m["dark"], seg=5, rings=3, seed=2)
    rock("pebble_b", (-0.55, -0.2, 0.0), (0.11, 0.1, 0.07), m["stone"], seg=5, rings=3, seed=5)
    # small rounded headstone leaning at the back
    slab = arch_pts(0.34, 0.0, 0.78, 1.0, 5)
    st = prism("stone", slab, -0.07, 0.07, m["stone"], pivot=(0, 0, 0.0))
    place(st, (-0.1, -0.34, 0.12))
    st.rotation_euler[0] = math.radians(-6)
    st.rotation_euler[1] = math.radians(-6)
    # bones sticking out of the soil
    tube("bone_a", (0.34, 0.28, 0.2), (0.56, 0.4, 0.42), 0.03, 0.03, m["bone"], seg=5)
    sphere("bone_a_end", (0.57, 0.41, 0.44), (0.05, 0.05, 0.05), m["bone"], seg=5, rings=3)
    sphere("skull", (-0.38, 0.3, 0.2), (0.12, 0.13, 0.11), m["bone"], seg=6, rings=3)
    # soul-teal crystals bursting out of the middle
    for i, (x, y, h, r, tilt) in enumerate([(0.05, 0.12, 0.62, 0.1, (-8, 6, 0)), (-0.15, 0.15, 0.42, 0.075, (10, -14, 0)),
                                            (0.22, 0.02, 0.34, 0.07, (-6, 16, 0))]):
        lathe(f"crystal_{i}", [(0.0, r), (h * 0.7, r * 1.0), (h, 0.0)], glow, seg=5, base=(x, y, 0.2),
              direction=(math.sin(math.radians(tilt[1])), -math.sin(math.radians(tilt[0])), 1.0), caps=(False, False))
    tuft("tuft_a", 0.5, -0.1, m["moss_d"], 0.14)


def coffin(open_variant: bool = False) -> None:
    wood = mat("coffin_wood", "#4a2432", 0.9)
    lid = mat("coffin_lid", "#7a2030", 0.9)
    trim = mat("coffin_trim", "#2e1520", 0.9)
    gold = mat("gold", GOLD, 0.8)
    iron = mat("iron", "#5b5f6e", 0.8)
    gem = mat("glow_violet", "#b07cff", 1.0, emit=2.5)
    L, WH, WF, H = 1.7, 0.78, 0.36, 0.46
    hl, hs, hf = L / 2, WH / 2, WF / 2
    outline = lambda s, dy=0.0: [(x * s, y * s + dy) for x, y in [(-hf, -hl), (hf, -hl), (hs, 0.28 * hl), (hs * 0.62, hl), (-hs * 0.62, hl), (-hs, 0.28 * hl)]]
    prism("body", outline(1.0), 0.06, H, wood, axis="z", pivot=(0, 0, 0))
    prism("band", outline(1.03), H * 0.4, H * 0.58, trim, axis="z", pivot=(0, 0, 0))
    for sx in (1, -1):
        for y in (-0.4, 0.25):
            w = WF / 2 + (WH - WF) / 2 * (y + hl) / (1.28 * hl) if False else (hf + (hs - hf) * (y + hl) / (1.28 * hl))
            box(f"handle_{sx}_{y}", (sx * (min(w, hs) + 0.02), y, H * 0.5), (0.04, 0.22, 0.06), iron, pivot=(0, 0, 0))
        for y in (-0.8, 0.8):
            box(f"foot_{sx}_{y}", (sx * 0.17, y, 0.03), (0.12, 0.12, 0.06), iron, pivot=(0, 0, 0))
    if not open_variant:
        prism("lid", outline(0.94), H, H + 0.07, lid, axis="z", pivot=(0, 0, 0))
        prism("ridge", outline(0.58), H + 0.07, H + 0.13, lid, axis="z", pivot=(0, 0, 0))
        for y in (-0.7, 0.7):
            box(f"strap_{y}", (0, y, H + 0.1), (0.5 if y > 0 else 0.34, 0.06, 0.04), iron, pivot=(0, 0, 0))
        box("cross_v", (0, 0.3, H + 0.16), (0.07, 0.56, 0.03), gold, pivot=(0, 0, 0))
        box("cross_h", (0, 0.5, H + 0.16), (0.32, 0.07, 0.03), gold, pivot=(0, 0, 0))
        sphere("gem", (0, 0.1, H + 0.2), (0.08, 0.08, 0.06), gem, seg=8, rings=4, pivot=(0, 0, 0))
    else:
        # open: a dark hollow in the box and the lid leaning against the right side
        prism("hollow", outline(0.8), H - 0.0, H + 0.012, mat("inside", "#150a10", 1.0), axis="z", pivot=(0, 0, 0))
        lid_ob = prism("lid", outline(0.94), -0.035, 0.035, lid, axis="z", pivot=(0, 0, 0))
        lid_ob.rotation_euler[1] = math.radians(-68)
        lid_ob.location = (hs + 0.55, 0.0, 0.05)
        for y in (-0.5, 0.4):
            box(f"cross_{y}", (0, 0, 0), (0.2, 0.2, 0.2), gold, pivot=(0, 0, 0)).hide_viewport = False
        sphere("gem", (0, 0.1, 0.06), (0.07, 0.07, 0.05), gem, seg=8, rings=4)


# Uniform size factor per model (the dead trees are trimmed to the sprite's 2.43 m).
SCALE: dict = {"dead_tree_a": 0.92, "dead_tree_b": 0.92}
BUILDERS: dict = {
    "gravestone_round": gravestone_round,
    "gravestone_cross": gravestone_cross,
    "gravestone_broken": gravestone_broken,
    "standing_stone": standing_stone,
    "dead_tree_a": lambda: dead_tree(0),
    "dead_tree_b": lambda: dead_tree(1),
    "grave_mound": grave_mound,
    "coffin": lambda: coffin(False),
    "coffin_open": lambda: coffin(True),
}

if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    for n in (which or list(BUILDERS)):
        build_prop(n, BUILDERS[n], SCALE.get(n, 1.0))
