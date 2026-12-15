"""Small rigid-skin mesh builder for the Black Tide cast. Metres, Y up, +Z toward
the sculptor. Convert to Godot's -Z at export, including the joint rotations.
A single indexed surface and a nearest-sampled swatch atlas per character.
"""
import io
import json
import struct
from math import cos, sin, tau
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation

V = np.array
TURN = V([-1., 1., -1.])
DEST = Path(__file__).resolve().parents[2] / 'assets/models/tide'


def unit(v):
    return v / np.linalg.norm(v)


class Rig:
    def __init__(self, name):
        self.name = name
        self.joints = {}
        self.faces = []
        self.bone('Root', (0, 0, 0), None)

    def bone(self, name, pivot, parent='Root'):
        self.joints[name] = (V(pivot, float), parent)
        return name

    def face(self, joint, color, points, detail=False):
        a, b, c = map(V, points[:3])
        normal = np.cross(b-a, c-a)
        if np.linalg.norm(normal) < 1e-8:
            return
        self.faces.append((joint, color, points, unit(normal), detail))

    def connect(self, j, color, rings, detail=False, cap=True):
        # Rings are counterclockwise viewed from the tip.
        n = len(rings[0])
        if cap:
            self.face(j, color, rings[0][::-1], detail)
        for a, b in zip(rings, rings[1:]):
            for i in range(n):
                self.face(j, color, [a[i-1], a[i], b[i], b[i-1]], detail)
        if cap:
            self.face(j, color, rings[-1], detail)

    def lathe(self, j, color, center, profile, n=8, detail=False, angle=0):
        rings = []
        for h, x, z in profile:
            rings.append([V(center) + V([x*cos(a), h, -z*sin(a)])
                          for a in (angle + (i+.5)*tau/n for i in range(n))])
        self.connect(j, color, rings, detail)

    def oval(self, j, color, center, radii, n=7, detail=False):
        x,y,z = radii
        self.lathe(j, color, center, [(-y,.38*x,.38*z),(-.36*y,x,z),
                                     (.34*y,x,z),(y,.48*x,.48*z)], n, detail)

    def rod(self, j, color, a, b, r, end=None, n=6, detail=False):
        axis = unit(V(b)-V(a))
        u = unit(np.cross(axis, (0,0,1) if abs(axis[2])<.9 else (0,1,0)))
        v = np.cross(axis, u)
        rings = [[V(c) + w*(cos(t)*u+sin(t)*v) for t in (tau*i/n for i in range(n))]
                 for c,w in ((a,r),(b,r if end is None else end))]
        self.connect(j, color, rings, detail)

    def path(self, j, color, points, radii, n=6, detail=False):
        # Parallel transport keeps the rings from twisting through curved tentacles.
        rings = []
        for i,(p,r) in enumerate(zip(points,radii)):
            axis = unit(V(points[min(i+1,len(points)-1)])-V(points[max(0,i-1)]))
            if not i:
                u = V([0,0,1]) if abs(axis[2])<.92 else V([1,0,0])
            u = unit(u-axis*np.dot(u,axis))
            v = np.cross(axis, u)
            rings.append([V(p)+r*(cos(t)*u+sin(t)*v) for t in (tau*k/n for k in range(n))])
        self.connect(j, color, rings, detail)

    def prism(self,j,color,outline,z,depth,detail=False):
        # Convex front silhouette, with depth along the local Z axis.
        if sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(outline,outline[1:]+outline[:1]))<0:
            outline = outline[::-1]
        self.connect(j,color,[[V([x,y,d]) for x,y in outline] for d in (z-depth/2,z+depth/2)],detail)

    def box(self,j,color,c,size,detail=False):
        x,y,z = c
        w,h,d = (k*.5 for k in size)
        self.prism(j,color,[(x-w,y-h),(x+w,y-h),(x+w,y+h),(x-w,y+h)],z,d,detail)

    def export(self, pose, times):
        joints = list(self.joints)
        palette = list(dict.fromkeys(f[1] for f in self.faces))
        assert len(palette)<=64
        atlas = Image.new('RGB',(128,128))
        for i,col in enumerate(palette):
            x,y = i%8*16,i//8*16
            atlas.paste(tuple(bytes.fromhex(col)),(x,y,x+16,y+16))
        png = io.BytesIO()
        atlas.save(png,'PNG')
        blob = bytearray()
        views,access = [],[]
        def view(raw):
            views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(raw)))
            blob.extend(raw)
            blob.extend(bytes(-len(blob)%4))
            return len(views)-1

        def put(values,kind,dtype='f',bounds=False):
            a = np.array(values,dtype=dtype)
            assert np.all(np.isfinite(a))
            data = dict(bufferView=view(a.tobytes()), count=len(a), type=kind,
                        componentType={'f':5126,'H':5123,'B':5121}[dtype])
            if bounds:
                data.update(min=a.reshape(len(a),-1).min(axis=0).tolist(),
                            max=a.reshape(len(a),-1).max(axis=0).tolist())
            access.append(data)
            return len(access)-1

        xyz,norm,uv,uv2,skin,indices = [],[],[],[],[],[]
        for j,col,pts,normal,detail in self.faces:
            k = len(xyz)
            swatch = palette.index(col)
            for p in pts:
                xyz.append(V(p)*TURN)
                norm.append(normal*TURN)
                uv.append(((swatch%8+.5)/8,(swatch//8+.5)/8))
                # Second UV encodes rigid bone and optional fine detail for the crowd renderer.
                uv2.append(((joints.index(j)+.5)/64, .75 if detail else .25))
                skin.append((joints.index(j),0,0,0))
            for t in range(1,len(pts)-1):
                indices.extend((k,k+t,k+t+1))
        assert len(xyz)<65536
        attrs = dict(POSITION=put(xyz,'VEC3',bounds=True), NORMAL=put(norm,'VEC3'),
                     TEXCOORD_0=put(uv,'VEC2'), TEXCOORD_1=put(uv2,'VEC2'),
                     JOINTS_0=put(skin,'VEC4','B'), WEIGHTS_0=put([(1,0,0,0)]*len(xyz),'VEC4'))
        prim = dict(attributes=attrs,indices=put(indices,'SCALAR','H'),material=0)
        nodes = [dict(name=self.name,mesh=0,skin=0)]
        binds = []
        for j,(p,parent) in self.joints.items():
            q = self.joints[parent][0] if parent else V([0,0,0])
            node = dict(name=j,translation=((p-q)*TURN).tolist())
            children = [k+1 for k,key in enumerate(joints) if self.joints[key][1]==j]
            if children:
                node['children']=children
            nodes.append(node)
            mat = np.eye(4)
            mat[:3,3]=-p*TURN
            binds.append(mat.T.flatten())
        skeleton = dict(inverseBindMatrices=put(binds,'MAT4'),joints=list(range(1,len(nodes))),skeleton=1)
        animations = []
        for clip,duration in times.items():
            samples = np.linspace(0,1,13)
            poses = [pose(clip,t) for t in samples]
            timeline = put(samples*duration,'SCALAR',bounds=True)
            channels,samplers = [],[]
            def channel(idx,path,data,kind):
                channels.append(dict(sampler=len(samplers),target=dict(node=idx,path=path)))
                samplers.append(dict(input=timeline,output=put(data,kind)))
            channel(1,'translation',[V(p.get('offset',(0,0,0)))*TURN for p in poses],'VEC3')
            for k,j in enumerate(joints):
                angles = [V(p.get(j,(0,0,0)))*TURN for p in poses]
                if np.any(angles):
                    channel(k+1,'rotation',Rotation.from_euler('xyz',angles,degrees=True).as_quat(),'VEC4')
            animations.append(dict(name=clip,samplers=samplers,channels=channels))
        doc = dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0,1])],
                   meshes=[dict(name=self.name,primitives=[prim])],nodes=nodes,
                   skins=[skeleton],animations=animations,accessors=access,bufferViews=views,
                   materials=[dict(name='Salt enamel',doubleSided=True,pbrMetallicRoughness=dict(
                       baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.82))],
                   textures=[dict(source=0,sampler=0)],samplers=[dict(magFilter=9728,minFilter=9728)],
                   images=[dict(name='swatches',bufferView=view(png.getvalue()),mimeType='image/png')],
                   buffers=[dict(byteLength=len(blob))])
        header = json.dumps(doc,separators=(',',':')).encode()
        header += b' '*(-len(header)%4)
        out = struct.pack('<4sIII4s',b'glTF',2,len(header)+len(blob)+28,len(header),b'JSON')
        out += header + struct.pack('<I4s',len(blob),b'BIN\0') + blob
        (DEST/(self.name+'.glb')).write_bytes(out)
        print(self.name, len(indices)//3, 'triangles',len(joints),'bones',len(out),'bytes')
