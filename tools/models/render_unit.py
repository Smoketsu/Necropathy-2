"""One contact sheet per batch unit: walk (front three-quarter, back), attack and idle rows of a rigged glb, written to docs/models/unit_<name>.png.

Run:  NAME=purifier [GLB=path] [HEIGHT_M=1.75] ./run.sh render_unit.py     (default GLB docs/models/selfrig/<NAME>_selfrig.glb, the finished
file assets/models/<NAME>_rigged.glb once installed: pass GLB)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_selfrig as rs  # noqa: E402
from common import *  # noqa: E402,F401

# Unit name and the file to draw.
NAME: str = os.environ["NAME"]
GLB: str = os.environ.get("GLB", os.path.join(ROOT, "docs", "models", "selfrig", NAME + "_selfrig.glb"))
rs.HEIGHT_M = float(os.environ.get("HEIGHT_M", "1.8"))
rs.CELL = 240
rs.FRAMES = 6
rs.OUT = os.path.join(ROOT, "docs", "models")
os.makedirs(rs.OUT, exist_ok=True)
rows = rs.rows(GLB, "walk", (35, 180)) + rs.rows(GLB, "attack", (35, 90)) + rs.rows(GLB, "idle", (35,))
rs.stack(rows, os.path.join(rs.OUT, "unit_%s.png" % NAME))
