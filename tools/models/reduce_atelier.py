"""Build the playable cast from the atelier. From the project root, run
blender -b -t 4 --python-exit-code 1 -P tools/models/reduce_atelier.py
then python3 tools/models/reduce_atelier.py (requires Pillow).
The first pass simplifies surfaces in rest space. The second rewrites just mesh
buffers and embedded images, preserving all joint indices, binds and clip keys.
"""
import io
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "build" / "cast"
DEST = ROOT / "assets/models/cast"
# Triangles per figure, maximum texture side in pixels.
LIMITS = {"heroes": (10500, 512), "summons": (3000, 256), "covenant": (1550, 256)}


def simplify(obj, target, joints):
    import bpy
    import bmesh
    mesh = obj.data
    bpy.context.view_layer.objects.active = obj
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
    bm.to_mesh(mesh)
    bm.free()
    while len(mesh.polygons) > target * 1.03:
        count = len(mesh.polygons)
        mod = obj.modifiers.new("Reduce", "DECIMATE")
        mod.ratio = max(0.4, target / count)
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_move_to_index(modifier=mod.name, index=0)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        if len(mesh.polygons) >= count * 0.99:
            break
    mesh.calc_loop_triangles()
    uv = mesh.uv_layers.active.data
    lookup, vertices, indices = {}, [], []
    for tri in mesh.loop_triangles:
        if tri.area < 1e-10:
            continue
        for corner in tri.loops:
            vi = mesh.loops[corner].vertex_index
            u, v = uv[corner].uv
            key = (vi, u, v)
            if key not in lookup:
                vert = mesh.vertices[vi]
                pairs = sorted(((g.weight, joints[obj.vertex_groups[g.group].name])
                                for g in vert.groups if g.weight > 0), reverse=True)[:4]
                total = sum(w for w, j in pairs)
                assert total > 0
                pairs += [(0, 0)] * (4 - len(pairs))
                x, y, z = vert.co
                nx, ny, nz = vert.normal
                lookup[key] = len(vertices)
                vertices.append(((x, z, -y), (nx, nz, -ny), (u, 1-v),
                                 [j for w, j in pairs], [w/total for w, j in pairs]))
            indices.append(lookup[key])
    assert len(vertices) < 65536 and indices
    return vertices, indices


def reduce(src, doc, budget, cache):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(src))
    joints = {doc['nodes'][n]['name']: j for j, n in enumerate(doc['skins'][0]['joints'])}
    parts = [None] * len(doc['meshes'])
    nodes = [n for n in doc['nodes'] if 'mesh' in n]
    count = sum(len(bpy.data.objects[n['name']].data.polygons) for n in nodes)
    for node in nodes:
        obj = bpy.data.objects[node['name']]
        target = max(80, round(budget * len(obj.data.polygons) / count))
        parts[node['mesh']] = simplify(obj, target, joints)
    cache.write_text(json.dumps(parts))


def pack(src, doc, raw, side, cache):
    from PIL import Image
    views = doc['bufferViews']
    data = [raw[v.get('byteOffset', 0):v.get('byteOffset', 0)+v['byteLength']] for v in views]
    parts = json.loads(cache.read_text())
    for mesh, (verts, indices) in zip(doc['meshes'], parts):
        prim, = mesh['primitives']
        for name, fmt, rows in zip(('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0','INDEX'),
                                   ('3f','3f','2f','4B','4f','H'), [*zip(*verts), [(i,) for i in indices]]):
            acc = doc['accessors'][prim['indices'] if name == 'INDEX' else prim['attributes'][name]]
            assert not acc.get('byteOffset') and 'byteStride' not in views[acc['bufferView']]
            acc.update(count=len(rows), componentType={'B':5121,'H':5123,'f':5126}[fmt[-1]])
            if 'min' in acc or name == 'POSITION':
                acc.update(min=list(map(min, zip(*rows))), max=list(map(max, zip(*rows))))
            data[acc['bufferView']] = b''.join(struct.pack('<'+fmt, *r) for r in rows)
    for i, image in enumerate(doc['images']):
        slot = image['bufferView']
        tex = Image.open(io.BytesIO(data[slot])).convert('RGB')
        tex.thumbnail((side, side), Image.Resampling.LANCZOS)
        stream = io.BytesIO()
        tex.save(stream, 'PNG', optimize=True)
        data[slot] = stream.getvalue()
        image.update(name=f'{src.stem}_{i}', mimeType='image/png')
    buf = bytearray()
    for view, payload in zip(views, data):
        view.update(byteOffset=len(buf), byteLength=len(payload))
        buf.extend(payload)
        buf.extend(bytes(-len(buf) % 4))
    doc['buffers'][0]['byteLength'] = len(buf)
    header = json.dumps(doc, separators=(',', ':')).encode()
    header += b' ' * (-len(header) % 4)
    (DEST/src.name).write_bytes(struct.pack('<4sIII4s', b'glTF', 2, 28+len(header)+len(buf),
                                           len(header), b'JSON') + header + struct.pack('<I4s',len(buf),b'BIN\0') + buf)
    print(src.stem, sum(len(i)//3 for v, i in parts), 'triangles', len(buf), 'bytes')


if __name__ == '__main__':
    import sys
    CACHE.mkdir(parents=True, exist_ok=True)
    (CACHE / ".gdignore").touch()
    DEST.mkdir(exist_ok=True)
    for src in sorted((DEST.parent / 'atelier').glob('*/*.glb')):
        blob = src.read_bytes()
        end = 20 + struct.unpack_from('<I', blob, 12)[0]
        doc = json.loads(blob[20:end])
        cache = CACHE / (src.stem + '.json')
        budget, side = LIMITS[src.parent.name]
        if 'bpy' in sys.modules:
            reduce(src, doc, budget, cache)
        else:
            pack(src, doc, blob[end+8:], side, cache)
