"""Renders the other Tripo characters' front / back / side previews and the Tripo line-ups.

Run:  ./run.sh render_tripo_lineup.py
Outputs in docs/models/: <name>_tripo_front/back/side.png for SINGLES, lineup_tripo.png (true relative scale, front) and
lineup_tripo_small.png (game view: above and behind, a 1.8 m figure about 110 px tall, grey-green ground).
Uses render_previews.py's scene helpers with colour type TEXTURE so the Tripo textures show.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_previews as rp  # noqa: E402
from common import *  # noqa: E402,F401

# Models that get their own front / back / side renders (file stems in assets/models).
SINGLES: list = ["skeleton_warrior_tripo", "covenant_recruit_tripo", "sir_alaric_tripo"]
# Line-up models left to right (as seen from the front; +X is image-left) with their x (m) and yaw (degrees).
LINEUP: list = [("necromancer_tripo2", 5.0, 0), ("skeleton_warrior_tripo", 3.4, 0), ("covenant_recruit_tripo", 1.9, 0),
                ("sir_alaric_tripo", -0.6, 0), ("gravestone", -3.0, 20), ("coffin", -4.4, 55)]
# Camera target x (m) and distances for the two line-ups (metres).
CENTRE_X: float = 0.3


def _tex() -> None:
    bpy.context.scene.display.shading.color_type = "TEXTURE"


def single(name: str) -> None:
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


def _place_all() -> None:
    for n, x, yaw in LINEUP:
        before = set(bpy.context.scene.objects)
        rp._import(n)
        new = set(bpy.context.scene.objects) - before
        em = bpy.data.objects.new("slot_" + n, None)
        bpy.context.scene.collection.objects.link(em)
        for o in new:
            if o.parent is None:
                o.parent = em
        em.location.x = x
        em.rotation_euler.z = math.radians(yaw)


def lineup() -> None:
    rp.reset_scene()
    _place_all()
    rp._setup(2400, 800, 9.0)
    _tex()
    rp._shoot(os.path.join(rp.OUT_DIR, "lineup_tripo.png"), Vector((CENTRE_X, 0, 1.5)), 14.0, 0, 8, 28)


def lineup_small() -> None:
    rp.reset_scene()
    _place_all()
    rp._setup(1500, 360, 30.0)
    _tex()
    sc = bpy.context.scene
    sc.world.color = rp.SMALL_GROUND
    sc.objects["floor"].data.materials.clear()
    sc.objects["floor"].data.materials.append(mat("ground", "#74906a"))
    rp._shoot(os.path.join(rp.OUT_DIR, "lineup_tripo_small.png"), Vector((CENTRE_X, 0, 1.0)), 9.5, 180, 38, 31)


if __name__ == "__main__":
    for n in SINGLES:
        single(n)
    lineup()
    lineup_small()
