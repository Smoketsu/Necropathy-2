"""Paints one concept image for a unit of batch_units.py with the OpenAI image API (the same route as the first five concepts):
the unit's N1 pixel sprite (enlarged) and the Footman concept (style anchor) are the two references.  The result is flattened on
pure white and saved as art_source/tripo/<name>_concept.png (1024 x 1024).

Usage:  python3 make_concept.py <unit> [<unit> ...]     (needs the N1 repo's tools/gen_image.py: env GEN_IMAGE)
Only the two reference images and a plain character description are sent.  Cost is appended to docs/models/concept_ledger.csv.
"""
import os
import subprocess
import sys
import tempfile

from PIL import Image

import batch_units as bu

# Repo root and the Tripo art folder.
ROOT: str = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART: str = os.path.join(ROOT, "art_source", "tripo")
# The API wrapper of the first game (reads no key itself: the cloud proxy adds it).
GEN_IMAGE: str = os.environ.get("GEN_IMAGE", "/home/user/Vampire-Survivors-Clone-Lol/tools/gen_image.py")
# The style anchor: an existing approved concept.
ANCHOR: str = "/home/user/Necropathy-2/art_source/tripo/footman_concept.png"
# The sprites copied from the first game (the look source).
SPRITES: str = os.path.join(ROOT, "assets", "sprites")


def make(name: str) -> None:
    u = bu.UNITS[name]
    tmp = tempfile.mkdtemp(prefix="concept_")
    spr = Image.open(os.path.join(SPRITES, u["sprite"] + ".png")).convert("RGBA")
    k = max(1, 512 // max(spr.size))
    bg = Image.new("RGBA", (spr.width * k, spr.height * k), (255, 255, 255, 255))
    bg.alpha_composite(spr.resize((spr.width * k, spr.height * k), Image.NEAREST))
    ref = os.path.join(tmp, "sprite.png")
    bg.convert("RGB").save(ref)
    prompt = os.path.join(tmp, "prompt.txt")
    with open(prompt, "w") as f:
        f.write("Redraw the character of the first reference image (a pixel-art sprite) as a smooth painted 3D-model reference sheet "
                "figure: " + u["desc"] + ". " + bu.STYLE)
    raw = os.path.join(tmp, "raw.png")
    env = dict(os.environ, GEN_LEDGER=os.path.join(ROOT, "docs", "models", "concept_ledger.csv"))
    subprocess.run([sys.executable, GEN_IMAGE, prompt, raw, "--ref", ref, "--ref", ANCHOR, "--key", name + "_concept"], check=True, env=env)
    im = Image.open(raw).convert("RGBA")
    flat = Image.new("RGBA", im.size, (255, 255, 255, 255))
    flat.alpha_composite(im)
    flat.convert("RGB").resize((1024, 1024), Image.LANCZOS).save(os.path.join(ART, name + "_concept.png"))
    print("concept", name, "ok")


if __name__ == "__main__":
    os.makedirs(ART, exist_ok=True)
    for n in sys.argv[1:]:
        make(n)
