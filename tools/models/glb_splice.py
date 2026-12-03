"""Pure-python GLB helpers (no Blender): add animations from one GLB to another WITHOUT touching anything else, and check a GLB.

splice(orig, extra, names, out): copies the animations called `names` from the GLB `extra` (a Blender export of the same rig) into a
copy of `orig`: their accessors / buffer views are APPENDED to orig's binary chunk, channels are re-targeted by node NAME, and the
animation entries are appended after the existing ones.  The mesh, skin, textures and the existing animations (walk, slash) keep
their bytes and indices.  Run `python3 glb_splice.py check <file> [<reference file>]` for the verification (bone / triangle counts,
animation lengths and, against a reference, that every animation it has in common is value-identical).
"""
import json
import struct
import sys

import numpy as np

_COMP = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
_NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read_glb(path: str) -> tuple:
    d = open(path, "rb").read()
    magic, ver, total = struct.unpack("<4sII", d[:12])
    assert magic == b"glTF" and ver == 2
    off, js, bn = 12, None, b""
    while off < total:
        ln, ty = struct.unpack("<II", d[off:off + 8])
        body = d[off + 8:off + 8 + ln]
        if ty == 0x4E4F534A:
            js = json.loads(body)
        elif ty == 0x004E4942:
            bn = body
        off += 8 + ln
    return js, bn


def write_glb(path: str, js: dict, bn: bytes) -> None:
    jb = json.dumps(js, separators=(",", ":")).encode()
    jb += b" " * (-len(jb) % 4)
    bn = bn + b"\0" * (-len(bn) % 4)
    total = 12 + 8 + len(jb) + 8 + len(bn)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<II", len(jb), 0x4E4F534A) + jb)
        f.write(struct.pack("<II", len(bn), 0x004E4942) + bn)


def accessor(js: dict, bn: bytes, i: int) -> np.ndarray:
    a = js["accessors"][i]
    bv = js["bufferViews"][a["bufferView"]]
    n, nc = a["count"], _NCOMP[a["type"]]
    dt = np.dtype(_COMP[a["componentType"]])
    stride = bv.get("byteStride") or dt.itemsize * nc
    base = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    if stride == dt.itemsize * nc:
        arr = np.frombuffer(bn, dtype=dt, count=n * nc, offset=base)
    else:
        arr = np.stack([np.frombuffer(bn, dtype=dt, count=nc, offset=base + k * stride) for k in range(n)])
    return arr.reshape(n, nc) if nc > 1 else arr.reshape(n)


def splice(orig: str, extra: str, names: list, out: str) -> None:
    jo, bo = read_glb(orig)
    je, be = read_glb(extra)
    node_idx = {n.get("name"): i for i, n in enumerate(jo["nodes"])}
    bo = bytearray(bo)
    jo.setdefault("animations", [])
    jo["animations"] = [a for a in jo["animations"] if a.get("name") not in names]
    for anim in je["animations"]:
        if anim.get("name") not in names:
            continue
        acc_map: dict = {}

        def copy_acc(i: int) -> int:
            if i in acc_map:
                return acc_map[i]
            a = dict(je["accessors"][i])
            arr = np.ascontiguousarray(accessor(je, be, i))
            raw = arr.tobytes()
            bo.extend(b"\0" * (-len(bo) % 4))
            jo["bufferViews"].append({"buffer": 0, "byteOffset": len(bo), "byteLength": len(raw)})
            bo.extend(raw)
            a["bufferView"] = len(jo["bufferViews"]) - 1
            a.pop("byteOffset", None)
            a.pop("sparse", None)
            jo["accessors"].append(a)
            acc_map[i] = len(jo["accessors"]) - 1
            return acc_map[i]

        samplers = [{"input": copy_acc(s["input"]), "output": copy_acc(s["output"]), "interpolation": s.get("interpolation", "LINEAR")} for s in anim["samplers"]]
        channels = []
        for c in anim["channels"]:
            nm = je["nodes"][c["target"]["node"]].get("name")
            assert nm in node_idx, "node %s missing in the original" % nm
            channels.append({"sampler": c["sampler"], "target": {"node": node_idx[nm], "path": c["target"]["path"]}})
        jo["animations"].append({"name": anim["name"], "samplers": samplers, "channels": channels})
    jo["buffers"][0]["byteLength"] = len(bo) + (-len(bo) % 4)
    write_glb(out, jo, bytes(bo))


def triangles(js: dict) -> int:
    n = 0
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            n += js["accessors"][p["indices"]]["count"] // 3 if "indices" in p else js["accessors"][p["attributes"]["POSITION"]]["count"] // 3
    return n


def anim_table(js: dict, bn: bytes) -> dict:
    """name -> (duration s, keys, {(node name, path): values array})."""
    out = {}
    for a in js.get("animations", []):
        ch = {}
        dur = 0.0
        keys = 0
        for c in a["channels"]:
            s = a["samplers"][c["sampler"]]
            t = accessor(js, bn, s["input"])
            v = accessor(js, bn, s["output"])
            dur = max(dur, float(t.max()))
            keys = max(keys, len(t))
            ch[(js["nodes"][c["target"]["node"]].get("name"), c["target"]["path"])] = (t, v)
        out[a.get("name")] = (dur, keys, ch)
    return out


def check(path: str, ref: str = None) -> None:
    js, bn = read_glb(path)
    skin = js["skins"][0]
    print(path.split("/")[-1], "bones", len(skin["joints"]), "triangles", triangles(js), "size", len(bn))
    t = anim_table(js, bn)
    for n, (d, k, ch) in t.items():
        print("  anim %-8s %.3f s  %d keys  %d channels" % (n, d, k, len(ch)))
    if ref:
        jr, br = read_glb(ref)
        tr = anim_table(jr, br)
        same_mesh = triangles(jr) == triangles(js) and len(jr["skins"][0]["joints"]) == len(skin["joints"])
        print("  vs reference: bones/triangles equal:", same_mesh)
        for n, (d, k, ch) in tr.items():
            if n not in t:
                print("  MISSING animation", n)
                continue
            ch2 = t[n][2]
            ok = set(ch) == set(ch2) and all(np.array_equal(ch[c][0], ch2[c][0]) and np.array_equal(ch[c][1], ch2[c][1]) for c in ch)
            print("  animation %-6s identical to reference: %s (keys %d vs %d)" % (n, ok, k, t[n][1]))
        # binary prefix: every original byte range must still be there
        print("  binary chunk starts with the reference's:", bn[:len(br)] == br)


if __name__ == "__main__":
    if sys.argv[1] == "check":
        check(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)
