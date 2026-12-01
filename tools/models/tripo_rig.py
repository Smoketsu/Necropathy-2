"""Rigs a Tripo-generated character and retargets one in-place animation; saves the rigged + animated GLB.

Usage:  python3 tripo_rig.py <generation_task_id|rig:<rig_task_id>> <out.glb> [preset]
  - a plain task id runs animate_rig first (biped, 25 credits), then animate_retarget (10 credits);
  - "rig:<id>" skips the rig and retargets an existing rig task.
Only task ids and settings are sent.  The host openapi.tripo3d.ai is authenticated by the cloud proxy (dummy header).
"""
import json
import subprocess
import sys
import time

# API base URL (v3).
API: str = "https://openapi.tripo3d.ai/v3"
# Dummy header the proxy replaces.
AUTH: str = "Authorization: Bearer tsk_dummy"
# Rig settings (same as the Necromancer): rig model version, rig type, bone naming.
RIG: dict = {"model": "v3.0-20260909", "rig_type": "biped", "spec": "tripo", "out_format": "glb"}
# Seconds between polls.
POLL_S: float = 8.0


def call(path: str, body: dict = None) -> dict:
    args = ["curl", "-s", "-H", AUTH]
    if body is not None:
        args += ["-X", "POST", "-H", "Content-Type: application/json", "-d", json.dumps(body)]
    return json.loads(subprocess.run(args + [f"{API}/{path}"], capture_output=True, text=True, check=True).stdout)


def wait(tid: str) -> dict:
    while True:
        d = call(f"tasks/{tid}")["data"]
        if d["status"] in ("success", "failed", "cancelled"):
            if d["status"] != "success":
                sys.exit(f"task {tid} {d['status']}: {d}")
            return d
        time.sleep(POLL_S)


def main(src: str, out: str, preset: str) -> None:
    if src.startswith("rig:"):
        rig = src[4:]
    else:
        r = call("animations/rig", {"input": src, **RIG})
        if r.get("code") != 0:
            sys.exit(f"rig submit failed: {r}")
        rig = r["data"]["task_id"]
        d = wait(rig)
        print("rig", rig, "credits", d.get("credits_consumed"), flush=True)
    r = call("animations/retarget", {"input": rig, "animation": preset, "out_format": "glb", "animate_in_place": True})
    if r.get("code") != 0:
        sys.exit(f"retarget submit failed: {r}")
    d = wait(r["data"]["task_id"])
    print("retarget", r["data"]["task_id"], "credits", d.get("credits_consumed"), flush=True)
    subprocess.run(["curl", "-s", "-o", out, d["output"]["model_url"]], check=True)
    print("saved", out)


main(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "preset:walk")
