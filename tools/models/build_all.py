"""Rebuilds every model (.glb in assets/models/) and then the preview PNGs (docs/models/).

Run with a python that has `bpy`:   python build_all.py [--no-render]
(previews need a GL context; on a headless box wrap it:  xvfb-run -a python build_all.py)
"""
import os
import subprocess
import sys

# Model script stems, in line-up order.
MODELS: list = ["necromancer", "skeleton_warrior", "covenant_recruit", "sir_alaric", "gravestone", "coffin"]
HERE: str = os.path.dirname(os.path.abspath(__file__))

for m in MODELS:
    subprocess.run([sys.executable, os.path.join(HERE, m + ".py")], check=True)
if "--no-render" not in sys.argv:
    subprocess.run([sys.executable, os.path.join(HERE, "render_previews.py")], check=True)
