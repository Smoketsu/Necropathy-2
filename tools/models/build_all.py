"""Rebuilds every model (.glb in assets/models/ and assets/models/props/) and then the preview PNGs (docs/models/).

Run with a python that has `bpy`:   python build_all.py [--no-render]
(previews need a GL context; on a headless box wrap it:  xvfb-run -a python build_all.py)
The Tripo character models are NOT rebuilt here (they come from the Tripo API, see README.md "Tripo route"); the scripted props are.
"""
import os
import subprocess
import sys

# Scripted character / prop model script stems (one .glb each in assets/models/), in line-up order.
MODELS: list = ["necromancer", "skeleton_warrior", "covenant_recruit", "sir_alaric", "gravestone", "coffin"]
# Prop scripts that build several .glb files each into assets/models/props/.
PROP_SCRIPTS: list = ["props_graveyard", "props_unique"]
HERE: str = os.path.dirname(os.path.abspath(__file__))

for m in MODELS + PROP_SCRIPTS:
    subprocess.run([sys.executable, os.path.join(HERE, m + ".py")], check=True)
if "--no-render" not in sys.argv:
    subprocess.run([sys.executable, os.path.join(HERE, "render_previews.py")], check=True)
    subprocess.run([sys.executable, os.path.join(HERE, "render_props.py")], check=True)
