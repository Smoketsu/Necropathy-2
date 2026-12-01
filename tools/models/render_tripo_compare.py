"""Renders the Tripo Necromancer previews (both: from the pixel sprite, and from the painted concept) and the three-way comparison with the scripted model.

Run:  ./run.sh render_tripo_compare.py
Outputs in docs/models/: necromancer_tripo_front/back/side.png, necromancer_compare.png (front + back of both,
true scale), necromancer_compare_small.png (both ~110 px tall, game-like view from above and behind).
Uses render_previews.py's camera / scene helpers; colour type TEXTURE so the Tripo texture shows.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_previews as rp  # noqa: E402
from common import *  # noqa: E402,F401

# Model file stems left to right: the scripted one, Tripo from the pixel sprite, Tripo from the painted concept.
MODELS: list = ["necromancer", "necromancer_tripo", "necromancer_tripo2"]
# Models that get their own front / back / side renders.
SINGLES: list = ["necromancer_tripo", "necromancer_tripo2"]
# Gap between the two figures (metres, centre to centre).
GAP_M: float = 1.5


def _tex() -> None:
    bpy.context.scene.display.shading.color_type = "TEXTURE"


def _place(name: str, x: float) -> None:
    before = set(bpy.context.scene.objects)
    rp._import(name)
    new = set(bpy.context.scene.objects) - before
    em = bpy.data.objects.new("slot_" + name, None)
    bpy.context.scene.collection.objects.link(em)
    for o in new:
        if o.parent is None:
            o.parent = em
    em.location.x = x


def singles(name: str) -> None:
    rp.reset_scene()
    rp._import(name)
    lo, hi = bounds()
    rp._setup(rp.SIZE, rp.SIZE)
    _tex()
    h = hi.z - lo.z
    tgt = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, h * 0.5))
    dist = (h * 0.62 + 0.2) / math.tan(math.radians(rp.FOV / 2)) + 0.5
    for suf, az in (("front", 35), ("back", 145), ("side", 90)):
        rp._shoot(os.path.join(rp.OUT_DIR, f"{name}_{suf}.png"), tgt, dist, az, rp.ELEV, rp.FOV)


def compare(small: bool) -> None:
    rp.reset_scene()
    for i, n in enumerate(MODELS):  # +X is image-left seen from the front, so the first model goes left
        _place(n, (1 - i) * GAP_M)
    if not small:
        # two views side by side in one image: front pair, then back pair (rendered separately and stitched)
        rp._setup(1200, 800, 5.0)
        _tex()
        for suf, az in (("a", 20), ("b", 160)):
            rp._shoot(os.path.join(rp.OUT_DIR, f"_cmp_{suf}.png"), Vector((0, 0, 1.0)), 8.5, az, 8, 30)
        return
    rp._setup(800, 360, 30.0)
    _tex()
    sc = bpy.context.scene
    sc.world.color = rp.SMALL_GROUND
    sc.objects["floor"].data.materials.clear()
    sc.objects["floor"].data.materials.append(mat("ground", "#74906a"))
    rp._shoot(os.path.join(rp.OUT_DIR, "necromancer_compare_small.png"), Vector((0, 0, 1.0)), 9.5, 180, 38, 31)


if __name__ == "__main__":
    os.makedirs(rp.OUT_DIR, exist_ok=True)
    for n in SINGLES:
        singles(n)
    compare(False)
    compare(True)
    from PIL import Image
    d = rp.OUT_DIR
    a, b = Image.open(f"{d}/_cmp_a.png"), Image.open(f"{d}/_cmp_b.png")
    im = Image.new("RGB", (a.width + b.width, a.height))
    im.paste(a, (0, 0))
    im.paste(b, (a.width, 0))
    im.save(f"{d}/necromancer_compare.png")
    os.remove(f"{d}/_cmp_a.png")
    os.remove(f"{d}/_cmp_b.png")
