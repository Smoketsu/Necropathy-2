"""Detail meshes for the two stage clutter passes. Local Y up, +Z faces the viewer.
Rebuild with python art_source/landmarks/clutter.py. The six reused entries live in stages.glb.
"""
from mesh import start, at, face, box, beam, col, ring, path, plate, save, sin, cos, pi, tau
from build import shadow, iron, pewter, grey, stone, chalk, slate, wood, oak, pine, tar
from build import gold, brass, sun, teal, sea, ghost, wine, red, cloth

bone, ochre, moss = 'c2b796', '928160', '3c614a'


def low_rock(x, y, z, w, h, d, c):
    base=[(x+w*a,y,z+d*b) for a,b in [(-.46,-.32),(.31,-.51),(.52,.29),(-.21,.5),(-.53,.13)]]
    top=[(x+.69*(a-x),y+h*(1-.17*(i%3)),z+.72*(b-z)) for i,(a,_,b) in enumerate(base)]
    for i in range(5):
        face([base[i-1],base[i],top[i],top[i-1]],c[i%len(c)])
    face(top,c[0],(0,1,0))


def common():
    # Keep the densest layers inexpensive. Tufts have separate, outward-leaning triangular blades.
    for k,(name,count,h,r) in enumerate([('Sedge',7,.47,.35),('Broadleaf',5,.34,.25),('BentGrass',5,.31,.41)]):
        start(name)
        for i in range(count):
            with at(yaw=i*2.4):
                tip=h*(1-.18*(i%3))
                w=.085 if k!=1 else .119
                face([(-w,-.081,.08),(w,-.081,.09),(.06,tip,r*(.32+.31*(i%3)))],
                     ['365438','517448','829253','47613a'][i%4],(0,1,0))
    start('Kelp')
    for i in range(3):
        with at(yaw=2.34*i):
            face([(-.095,-.05,0),(.13,-.05,0),(.21,.19,.32),(-.04,.137,.3)],'314f37',(0,1,0))
            face([(-.04,.137,.3),(.21,.19,.32),(-.1,.23+.08*i,.52)],'6a793a',(0,1,0))
    start('Scallops')
    for i in range(2):
        with at(-.18+i*.33,0,i*.14,yaw=i*2.6):
            for j in range(5):
                def lip(n):return (.24*sin((n-2.5)*.49),.045+.033*(n%2),.23*cos((n-2.5)*.49))
                face([(0,-.04,-.06),lip(j),lip(j+1)], [cloth,'c68c71',bone][(j+i)%3],(0,1,0))
    start('OldBones')
    for i in range(2):
        with at(0,i*.058,0,yaw=.72-i*1.62):
            beam((-.25,.057,0),(.25,.057,0),.064,bone,n=3,caps=False)
            for s in [-1,1]:beam((s*.21,.06,0),(s*.31,.06,0),.091,ochre,1.24,3)
    start('BoneSkull')
    box(0,.19,0,.39,.32,.35,bone,.92)
    box(0,.079,.09,.28,.18,.29,ochre,.89)
    for s in [-1,1]:
        box(.104*s,.191,.182,.122,.123,.03,shadow,.87)
    face([(-.038,.08,.239),(.038,.08,.239),(0,.163,.239)],shadow)


def march():
    start('Stakes')
    for i in range(5):
        x=(i-2)*.24
        h=1.27+.27*cos(i*3)
        z=(i%2)*.26
        beam((x,-.24,z),(x*1.37,h,z+.15),.128,[wood,oak][i%2],.85,5)
        beam((x*1.37,h,z+.15),(x*1.48,h+.29,z+.17),.113,pine,.02,5)
    beam((-.78,.78,.38),(.74,.63,.4),.109,tar,n=4)
    start('WarStandard')
    col(0,-.31,0,.37,.65,slate,.81,6)
    col(0,.26,0,.096,3.26,wood,1,6)
    col(0,3.44,0,.164,.51,gold,.055,5)
    beam((-.77,3.2,0),(.77,3.2,0),.061,brass)
    for i in [-1,1]:
        face([(0,3.18,.09),(.61*i,3.18,.07),(.58*i,1.22,.28),(0,.86,.21)],red)
        beam((.61*i,3.18,.07),(.58*i,1.22,.28),.03,gold,n=4)
        beam((.58*i,1.22,.28),(0,.86,.21),.03,gold,n=4)
    for z in [.255,.015]:
        box(0,2.21,z,.123,1.16,.037,cloth)
        box(0,2.41,z,.68,.128,.039,cloth)
    start('Roadblock')
    for i in range(6):
        x=-1.21+i*.48
        beam((x,-.32,-.45),(x+.19,1.11,.46),.195,wood,.82,5)
        beam((x+.19,1.11,.46),(x+.23,1.38,.63),.16,pine,.05,5)
        if i%2==0:beam((x,-.29,.5),(x,1.01,-.34),.14,oak,n=4)
    box(0,.66,.39,2.94,.21,.12,oak)
    for x in [-1.05,.03,1.1]:box(x,.68,.46,.12,.13,.07,iron)


def sanctum():
    start('PrayerStand')
    for i in range(3):
        with at(yaw=tau*i/3):
            beam((0,-.17,.43),(0,1.05,.23),.066,brass,n=4)
    col(0,.88,0,.29,.23,brass,1.8,7)
    col(0,1.09,0,.54,.078,gold,1,8)
    for i in range(5):
        x,z=.32*cos(i*1.256),.32*sin(i*1.256)
        h=.27+.12*(i%3)
        col(x,1.13,z,.088,h,cloth,1,5)
        col(x,1.13+h,z,.056,.18,sun,.02,4)
    start('Gargoyle')
    col(0,-.29,0,.64,.69,slate,.82)
    col(0,.38,0,.49,.55,grey,.84)
    col(0,.87,0,.62,.17,stone)
    box(0,1.37,-.06,.65,.88,.74,slate,.72)
    box(0,1.98,.12,.67,.54,.56,grey,.92)
    box(0,1.84,.47,.45,.22,.38,slate,.88)
    for s in [-1,1]:
        box(.31*s,1.21,.27,.25,.39,.54,grey)
        box(.15*s,2.03,.415,.18,.065,.042,'!ffce72')
        beam((.21*s,2.15,0),(.44*s,2.55,-.11),.122,stone,.04,5)
        a,b,c,d=(.19*s,1.38,-.3),(.74*s,2.69,-.26),(.97*s,1.64,-.15),(.57*s,1.83,-.43)
        face([a,b,d],slate)
        face([b,c,d],grey)
        face([c,a,d],pewter)
        path([a,b,c],.073,stone,4)


def crate(x,y,z,w):
    box(x,y+w*.48,z,w,w*.96,w,wood)
    for s in [-1,1]:
        for t in [-1,1]:
            box(x+w*.46*s,y+w*.5,z+w*.46*t,w*.11,w,w*.11,oak)
            box(x,y+w*(.5+.44*t),z+s*w*.49,w,w*.1,w*.08,pine)
        beam((x-.4*w,y+.1*w,z+s*.51*w),(x+.4*w,y+.9*w,z+s*.51*w),.084*w,oak,n=4)


def cove():
    start('Casks')
    for i,x in enumerate([-.36,.37]):
        with at(x,-.16,i*.18):
            col(0,0,0,.338,.53,[wood,oak],1.16,8)
            col(0,.53,0,.392,.53,[wood,oak],.85,8)
            for h,r in [(.18,.383),(.8,.382)]:col(0,h,0,r,.096,iron,1,8)
            if i==1:col(0,.46,0,.402,.18,red)
    start('NettedCatch')
    low_rock(0,-.21,0,1.54,.92,1.28,[teal,wood,oak])
    for i in range(-3,4):
        x=i*.189
        y=.87-.74*x*x
        path([(x,-.07,-.65),(x,y,-.23),(x,y,.26),(x,.01,.63)],.025,pine,3)
    for i in range(5):
        z=(i-2)*.26
        y=.9-.96*z*z
        path([(-.74,0,z),(-.41,y-.12,z),(0,y,z),(.41,y-.12,z),(.74,0,z)],.023,bone,3)
    for i in [-1,0,1]:col(.47*i,.34,.54,.113,.21,'d47943',.8,6)
    start('HarborLight')
    col(0,-.27,0,.49,.55,slate,.89,6)
    col(0,.26,0,.249,.71,grey,1.26,6)
    box(0,1,0,.88,.18,.88,stone)
    box(0,1.38,0,.51,.63,.51,sun)
    for s in [-1,1]:
        for t in [-1,1]:box(.29*s,1.38,.29*t,.123,.65,.123,slate)
    box(0,1.81,0,1.21,.36,1.21,grey,.29)
    col(0,1.96,0,.17,.23,brass,.22,6)
    start('MooringAnchor')
    col(0,-.31,0,.99,.54,slate,.92,9)
    col(0,.23,0,.81,.19,stone,.88,9)
    with at(tilt=-.11):
        box(0,1.31,0,.196,1.88,.208,iron)
        box(0,1.81,0,1.08,.138,.18,oak)
        ring(0,2.32,0,.22,.055,brass,8)
        for s in [-1,1]:
            path([(0,.5,0),(.54*s,.68,0),(.88*s,1.12,0)],.137,pewter,4)
            plate([(.52*s,1.01),(.99*s,.91),(.94*s,1.46)],-.13,.26,iron)

def fleet():
    start('WreckPlate')
    with at(tilt=.14):
        box(0,.48,0,2.47,1.29,.3,tar,.92)
        box(0,.55,0,2.36,1.02,.43,slate,.92)
        for x in [-.92,.92]:
            box(x,.52,0,.21,1.23,.48,brass)
            for y in [.22,.86]:beam((x,y,-.286),(x,y,.286),.061,iron,n=5)
    start('CrateStack')
    crate(-.36,-.15,0,.74)
    crate(.38,-.15,0,.74)
    with at(.06,.59,-.02,yaw=.31):crate(0,0,0,.71)
    start('DeckRelic')
    # Inert silhouette of the Fleet's weathered deck ornament.
    box(0,.39,0,1.46,.49,.74,wood,.89)
    beam((-.96,.82,0),(1.05,.97,0),.362,iron,.69,8)
    beam((.92,.96,0),(1.07,.97,0),.311,brass,1,8)
    for x in [-.48,.48]:
        beam((x,.19,-.54),(x,.19,.54),.26,oak,n=7)
    start('SalvageChest')
    box(0,.32,0,1.51,1.07,1.16,wood)
    box(0,1.07,0,1.52,.52,1.19,oak,(1,.53))
    for s in [-1,1]:
        box(0,.73,s*.59,1.65,.163,.106,iron)
        box(.47*s,.47,0,.176,1.14,1.26,brass)
        box(.47*s,1.12,0,.18,.46,1.23,brass,(1,.58))
    box(0,.73,.64,.34,.41,.14,gold)
    box(0,.78,.72,.092,.19,.03,tar)
    for x in [-.74,.74]:
        beam((x,.9,.63),(x,1.13,-.43),.09,teal,n=4)
    start('CraterStone')
    for i in range(7):
        t=i*tau/7
        low_rock(1.02*cos(t),-.52,.81*sin(t),.96,1+.21*sin(i*4),.84,[slate,grey,pewter])


def maelstrom():
    start('ReefRock')
    low_rock(-.26,-.41,0,1.49,2.33,1.41,[pewter,slate,grey])
    low_rock(.5,-.24,.19,1.13,1.28,1.07,[teal,pewter,slate])
    for j in range(3):
        x=.23+j*.19
        path([(x,.31,.51),(x,.68+.15*j,.49),(x+.124,.832+j*.135,.51)],.076,'d58952',4)
    start('BarnaclePost')
    col(0,-.54,0,.68,.91,teal,.82,7)
    col(0,.33,0,.516,2.14,['47716c',teal,slate],.83,7)
    col(0,2.43,0,.65,.32,sea,.81,7)
    col(0,2.73,0,.47,.24,moss,.6,7)
    for i in range(12):
        with at(yaw=i*2.41):
            h=.49+(i*.39)%2.05
            beam((0,h,.38),(0,h+.13,.67),.2,bone,.69,5)
            beam((0,h+.13,.66),(0,h+.145,.69),.09,teal,n=5)
    start('DrownedIdol')
    col(0,-.4,0,.94,.82,slate,.89,8)
    col(0,.42,0,.73,.15,sea,1,8)
    box(0,.97,0,1.19,.84,.87,teal,.73)
    box(0,1.64,0,1.04,.91,.92,'588883',.82)
    col(0,2.06,0,.61,.23,brass,.87,7)
    for s in [-1,1]:
        box(.211*s,1.71,.46,.267,.072,.11,ghost)
        beam((.36*s,1.94,0),(.67*s,2.47,-.21),.156,sea,.047,5)
        beam((.43*s,.81,.5),(.55*s,1.44,.46),.16,sea,.69,5)
    box(0,1.5,.5,.13,.38,.16,slate)
    for i in range(3):beam(((i-1)*.2,1.32,.45),((i-1)*.29,.69,.52),.093,sea,.43,5)
    start('OssuarySpire')
    col(0,-.45,0,.77,.76,slate,.83,7)
    col(0,.24,0,.45,3.6,wood,.88,6)
    for i in range(4):
        with at(0,.72+i*.843,0,yaw=(-1)**i*.29):
            box(0,.06,0,.96,.68,.81,bone,.85)
            box(0,-.26,0,.67,.23,.69,ochre)
            for s in [-1,1]:
                for n in [-1,1]:
                    box(s*.234,.054,n*.38,.242,.238,.091,shadow,.86)
    for s in [-1,1]:
        beam((.34*s,3.39,0),(.83*s,3.99,-.11),.218,brass,.7,5)
        beam((.83*s,3.99,-.11),(.61*s,4.62,-.26),.164,ochre,.018,5)


if __name__ == '__main__':
    common()
    march()
    sanctum()
    cove()
    fleet()
    maelstrom()
    save('clutter.glb', columns=5, spacing=(4,5))
