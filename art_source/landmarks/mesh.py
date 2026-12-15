"""Small flat-shaded mesh builder. Coordinates in metres, +Y up, +Z toward the visitor.
Run python art_source/landmarks/build.py with NumPy and SciPy to rebuild the GLB.
The gallery uses one named mesh per asset. Placement ignores gallery node translations.
"""
from math import sin, cos, pi, tau
from pathlib import Path
from contextlib import contextmanager
import struct, json
import numpy as np
from scipy.spatial import cKDTree

_library = {}
_current = []
_rot = np.eye(3)
_org = np.zeros(3)


def start(name):
    global _current
    _current = []
    _library[name] = _current


@contextmanager
def at(x=0, y=0, z=0, yaw=0, tilt=0, pitch=0):
    global _org, _rot
    before = _org, _rot
    _org = _org + _rot @ [x, y, z]
    c, s = cos(yaw), sin(yaw)
    a, b = cos(tilt), sin(tilt)
    d, e = cos(pitch), sin(pitch)
    _rot = _rot @ [[c,0,s],[0,1,0],[-s,0,c]] @ np.array([[a,-b,0],[b,a,0],[0,0,1]]) @ np.array([[1,0,0],[0,d,-e],[0,e,d]])
    try:
        yield
    finally:
        _org, _rot = before


def face(points, color, outward=None):
    pts = np.array(points, float)
    if outward is not None and np.dot(np.cross(pts[1]-pts[0], pts[2]-pts[0]), outward)<0:
        pts = pts[::-1]
    pts = pts @ _rot.T + _org
    for k in range(1,len(pts)-1):
        _current.append((pts[[0,k,k+1]], color))


def loft(a, b, c, caps=True):
    a, b = np.array(a), np.array(b)
    mid = (a.mean(axis=0)+b.mean(axis=0))*.5
    for i in range(len(a)):
        q=[a[i-1],a[i],b[i],b[i-1]]
        face(q, c[i%len(c)] if isinstance(c,list) else c, np.mean(q,axis=0)-mid)
    if caps:
        for q in (a,b):
            face(q,c[0] if isinstance(c,list) else c,q.mean(axis=0)-mid)


def box(x,y,z,w,h,d,c,top=1,dx=0,dz=0):
    def rect(X,Y,Z,W,D):
        return [(X+i*W/2,Y,Z+j*D/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    a,b=top if isinstance(top,tuple) else (top,top)
    loft(rect(x,y-h/2,z,w,d),rect(x+dx,y+h/2,z+dz,w*a,d*b),c)


def beam(a,b,r,c,tip=1,n=6,caps=True):
    a,b=np.array(a),np.array(b)
    v=b-a
    v=v/np.linalg.norm(v)
    u=np.cross(v,[0,0,1] if abs(v[2])<.9 else [1,0,0])
    u=u/np.linalg.norm(u)
    w=np.cross(u,v)
    off=np.array([r*(u*cos((i+.5)*tau/n)+w*sin((i+.5)*tau/n)) for i in range(n)])
    loft(off+a,off*tip+b,c,caps)


def col(x,y,z,r,h,c,top=1,n=8):
    beam((x,y,z),(x,y+h,z),r,c,top,n)


def path(points,r,c,n=5):
    for a,b in zip(points,points[1:]):
        beam(a,b,r,c,n=n)


def ring(x,y,z,r,th,c,n=12):
    pts=[(x+r*cos(i*tau/n),y+r*sin(i*tau/n),z) for i in range(n+1)]
    path(pts,th,c,5)


def plate(xy,z,d,c):
    loft([(x,y,z) for x,y in xy],[(x,y,z+d) for x,y in xy],c)


def _shade(tris):
    # Flat faces with soft crevice occlusion estimated from nearby face areas.
    pts=np.array([t[0] for t in tris])
    normals=np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0])
    area=np.linalg.norm(normals,axis=1)
    valid=area>1e-7
    pts,area=pts[valid],area[valid]
    normals=normals[valid]/area[:,None]
    palette=[v[1] for v,ok in zip(tris,valid) if ok]
    colors=np.array([list(bytes.fromhex(c.lstrip('!'))) for c in palette])/255.
    centers=pts.mean(axis=1)
    tree=cKDTree(centers)
    p=pts.reshape((-1,3))
    d,j=tree.query(p,k=min(len(pts),40))
    nn=np.repeat(normals,3,axis=0)
    vec=centers[j]-p[:,None,:]
    proj=np.maximum(0,(vec*nn[:,None,:]).sum(axis=2)/(d+.001))
    cover=np.sum(proj*np.minimum(.45,area[j]/(d*d+.09)) * np.exp(-d*1.5),axis=1)
    ao=.63+.37*np.exp(-cover*.57)
    light=np.clip(nn@[-.49,.78,.39],0,1)
    factor=(.77+.32*light+.08*nn[:,1])*ao*(.79+.21*np.clip(p[:,1]/.78,0,1))
    factor[np.repeat([c.startswith('!') for c in palette],3)]=1.
    rgb=np.clip(np.repeat(colors,3,axis=0)*factor[:,None],0,1)
    # glTF vertex colours are linear. Use 16-bit normalized values for dark tones.
    linear=np.where(rgb<=.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)
    return p,nn,linear


def save(filename='stages.glb', columns=3, spacing=(15, 16)):
    blob=bytearray()
    doc=dict(asset=dict(version="2.0",generator="Necropathy II scenery"),scene=0,
             scenes=[dict(nodes=[])],nodes=[],bufferViews=[],accessors=[],meshes=[],
             materials=[dict(doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=1))])
    def attr(a,dtype,dim,kind,position=False):
        a=np.ascontiguousarray(a,dtype=dtype)
        acc=dict(bufferView=len(doc['bufferViews']),componentType=kind,count=len(a),type=dim)
        if kind==5123: acc["normalized"]=True
        if position: acc.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
        doc['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=a.nbytes,target=34962))
        blob.extend(a.tobytes())
        doc['accessors'].append(acc)
        return len(doc['accessors'])-1
    for i,(name,tris) in enumerate(_library.items()):
        p,n,c=_shade(tris)
        rgba=np.column_stack([c,np.ones(len(p))])
        attrs=dict(POSITION=attr(p,'<f4','VEC3',5126,True),NORMAL=attr(n,'<f4','VEC3',5126),
                   COLOR_0=attr(np.rint(rgba*65535),'<u2','VEC4',5123))
        doc['meshes'].append(dict(name=name,primitives=[dict(attributes=attrs,material=0)]))
        doc['nodes'].append(dict(name=name,mesh=i,translation=[(i%columns)*spacing[0],0,(i//columns)*spacing[1]]))
        doc['scenes'][0]['nodes'].append(i)
        print(name,len(p)//3,round(np.linalg.norm(p[:,[0,2]],axis=1).max(),2),round(max(p[:,1]),2))
    doc['buffers']=[dict(byteLength=len(blob))]
    js=json.dumps(doc,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    file=Path(__file__).resolve().parents[2]/'assets/models/landmarks'/filename
    file.parent.mkdir(exist_ok=True,parents=True)
    file.write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(js)+len(blob),len(js),0x4e4f534a)+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
