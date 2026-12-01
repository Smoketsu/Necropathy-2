"""One Tripo image-to-model generation: concept PNG in, raw GLB out (the owner-approved character route).

Usage:  python3 tripo_generate.py <concept.png> <raw.glb>
The host openapi.tripo3d.ai is authenticated by the cloud environment's HTTPS proxy, so the Authorization header
below is a dummy (the real key is never seen here).  Only the image is sent.  Prints the credits the task used.
"""
import json
import subprocess
import sys
import time

# API base URL (v3).
API: str = "https://openapi.tripo3d.ai/v3"
# Dummy header the proxy replaces.
AUTH: str = "Authorization: Bearer tsk_dummy"
# Model version (stylised characters; ~40 credits per generation as of Dec 2026).
MODEL: str = "v3.5-20261108"
# Seconds between status polls.
POLL_S: float = 10.0
# Give up after this many polls (x POLL_S seconds).
MAX_POLLS: int = 60


def curl(*args: str) -> str:
    return subprocess.run(["curl", "-s", "-H", AUTH, *args], capture_output=True, text=True, check=True).stdout


def main(png: str, out: str) -> None:
    token = json.loads(curl("-F", f"file=@{png}", f"{API}/files"))["data"]["file_token"]
    body = json.dumps({"model": MODEL, "file": {"type": "png", "file_token": token}})
    sub = json.loads(curl("-X", "POST", "-H", "Content-Type: application/json", "-d", body, f"{API}/generation/image-to-model"))
    if sub.get("code") != 0:
        sys.exit(f"submit failed: {sub}")
    tid = sub["data"]["task_id"]
    print("task", tid, flush=True)
    for _ in range(MAX_POLLS):
        d = json.loads(curl(f"{API}/tasks/{tid}"))["data"]
        if d["status"] in ("success", "failed", "cancelled"):
            break
        time.sleep(POLL_S)
    if d["status"] != "success":
        sys.exit(f"task ended {d['status']}: {d}")
    print("credits", d.get("credits_consumed"), flush=True)
    subprocess.run(["curl", "-s", "-o", out, d["output"]["model_url"]], check=True)
    print("saved", out)


main(sys.argv[1], sys.argv[2])
