"""Drives the model batch (batch_units.py): `gen` mode pays for Tripo generations, `proc` mode reduces, self-rigs and renders.

Usage:  python3 batch_run.py gen  <unit> [<unit> ...]    one 40-credit generation each (skipped if art_source/tripo/<unit>_raw.glb exists);
                                                         stops before any call when START_BALANCE - balance >= CAP
        python3 batch_run.py proc <unit> [<unit> ...]    waits for the raw file, then reduce_tripo.py -> self_rig.py -> assets/models/<unit>_rigged.glb
                                                         -> render_unit.py (docs/models/unit_<unit>.png); no credits
Every generation is appended to docs/models/tripo_ledger.csv (unit, task id, credits, result).
"""
import json
import os
import subprocess
import sys
import time

import batch_units as bu

# Repo root and folders.
ROOT: str = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART: str = os.path.join(ROOT, "art_source", "tripo")
LEDGER: str = os.path.join(ROOT, "docs", "models", "tripo_ledger.csv")
# Balance when the job was handed over, credits, and the hard cap on what the balance may fall by (the owner's budget rule).
START_BALANCE: float = 3935.0
CAP: float = 1700.0
# Units whose held item is a tall thin thing above the head (spear, banner pole, staff): self_rig.py finds it and skins it to the hand.
ITEM_UNITS: tuple = ("templar", "banner_bearer", "mage", "seraphine")
AUTH: list = ["-H", "Authorization: Bearer tsk_dummy"]  # dummy header, the proxy adds the key


def balance() -> float:
    out = subprocess.run(["curl", "-s", *AUTH, "https://openapi.tripo3d.ai/v3/account/balance"], capture_output=True, text=True).stdout
    return float(json.loads(out)["data"]["balance"])


def gen(unit: str) -> None:
    raw = os.path.join(ART, unit + "_raw.glb")
    if os.path.exists(raw):
        print("skip", unit, "(raw exists)")
        return
    b = balance()
    if START_BALANCE - b >= CAP - 40:
        sys.exit("BUDGET: balance %.0f, spent by the balance rule %.0f; stopping before %s" % (b, START_BALANCE - b, unit))
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "models", "tripo_generate.py"), os.path.join(ART, unit + "_concept.png"), raw],
                       capture_output=True, text=True)
    tid = next((l.split()[1] for l in r.stdout.splitlines() if l.startswith("task ")), "?")
    cr = next((l.split()[1] for l in r.stdout.splitlines() if l.startswith("credits ")), "0")
    with open(LEDGER, "a") as f:
        f.write("%s,%s,%s,%s\n" % (unit, tid, cr, "ok" if r.returncode == 0 else "FAILED " + r.stdout[-80:].replace("\n", " ").replace(",", ";") + r.stderr[-80:].replace("\n", " ").replace(",", ";")))
    print("gen", unit, tid, cr, "balance now", balance(), flush=True)


def blender(script: str, env: dict) -> int:
    e = dict(os.environ, **env)
    r = subprocess.run([os.path.join(ROOT, "tools", "models", "run.sh"), script], capture_output=True, text=True, env=e, cwd=os.path.join(ROOT, "tools", "models"))
    keep = [l for l in r.stdout.splitlines() if l.startswith(("final tris", "method", "BINDING", "item:", "wrote", "no method", "fit: new"))]
    print("\n".join(keep), flush=True)
    return r.returncode


def proc(unit: str) -> None:
    u = bu.UNITS[unit]
    raw = os.path.join(ART, unit + "_raw.glb")
    while not os.path.exists(raw):
        time.sleep(15)
    time.sleep(5)  # the download is finished when the generator exits; this is only a safety margin
    print("== proc", unit, flush=True)
    blender("reduce_tripo.py", {"RAW": unit + "_raw.glb", "OUT": unit + "_tripo.glb", "HEIGHT_M": str(u["height"]), "TARGET_TRIS": str(u["tris"]),
                                "TEX_PX": str(u["tex"]), "WELD_M": "0.0002"})
    out = os.path.join(ROOT, "docs", "models", "selfrig", unit + "_selfrig.glb")
    env = {"STATIC": unit + "_tripo", "DONOR": u["donor"], "OUT": out}
    if unit not in ITEM_UNITS:
        env["NOITEM"] = "1"
    blender("self_rig.py", env)
    subprocess.run(["cp", out, os.path.join(ROOT, "assets", "models", unit + "_rigged.glb")])
    blender("render_unit.py", {"NAME": unit, "HEIGHT_M": str(min(u["height"], 3.0))})


if __name__ == "__main__":
    mode = sys.argv[1]
    for n in sys.argv[2:]:
        (gen if mode == "gen" else proc)(n)
