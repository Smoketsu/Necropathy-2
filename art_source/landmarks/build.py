"""Six stage kits. Each has a landmark and two smaller props. Dimensions in metres."""
from mesh import start, at, face, box, beam, col, ring, path, plate, save, sin, cos, pi, tau

shadow, iron, pewter = '191820','363544','737583'
grey, stone, chalk, slate = '635f71','9d9b9d','e2dbc7','3e4054'
wood, oak, pine, tar = '683e30','a56740','d89757','372631'
brass, gold, sun = 'b67133','f2bc5e','!fff3a0'
teal, sea, ghost = '265a60','3d9496','!87ffec'
wine, red, cloth = '65162b','cb243c','f2dfbf'


def light(x,y,z,c=sun):
    for h,w in [(0,.32),(.58,.36)]: box(x,y+h,z,w,.09,w,iron)
    box(x,y+.29,z,.253,.51,.253,c)
    box(x,y+.73,z,.44,.24,.44,brass,.12)
    for a in [-.13,.13]:
        for b in [-.13,.13]: box(x+a,y+.29,z+b,.032,.56,.032,iron)


def cross(x,y,z,s,c):
    box(x,y,z,.18*s,1.15*s,.17*s,c)
    box(x,y+.2*s,z,.78*s,.17*s,.18*s,c)


def banner(x,y,z,w,h):
    beam((x-w*.64,y,z),(x+w*.64,y,z),.065,gold)
    for i in [-1,1]:
        face([(x,y,z),(x+i*w*.5,y,z),(x+i*w*.45,y-h,z+.16),(x,y-h*.77,z+.1)],red)
        beam((x+i*w*.46,y,z+.03),(x+i*w*.42,y-h*.95,z+.18),.026,gold)
    cross(x,y-.39*h,z+.12,w*.8,cloth)


def crate(x,y,z,s):
    box(x,y+s*.48,z,s,.96*s,s,wood)
    for i in [-1,1]:
        for j in [-1,1]:
            box(x+i*s*.46,y+s*.5,z+j*s*.46,.12*s,s,.12*s,oak)
            box(x,y+s*(.5+i*.43),z+j*s*.49,s,.12*s,.09*s,pine)
            box(x+j*s*.49,y+s*(.5+i*.43),z,.09*s,.12*s,s,oak)
        beam((x-.4*s,y+.1*s,z+i*s*.51),(x+.4*s,y+.9*s,z+i*s*.51),s*.085,oak,n=4)


def barrel(x,y,z,s=1):
    for a,b,r,t in [(0,.6,.43,.54),(.6,1.2,.54,.43)]: col(x,y+a*s,z,r*s,(b-a)*s,[wood,oak,'95593e'],t/r,10)
    for h,r in [(.12,.47),(.58,.556),(1.07,.47)]: col(x,y+h*s,z,r*s,.09*s,iron,1,10)
    col(x,y+1.2*s,z,.38*s,.02*s,oak,1,10)


def stone_arch(w,h,z,c):
    for side in [-1,1]:
        path([(side*w,0,z),(side*w,h*.60,z),(side*w*.81,h*.77,z),(side*w*.48,h*.91,z),(0,h,z)],.18*w,c,6)


def graveyard():
    start('Mausoleum')
    box(0,.05,0,6.55,1.75,5.52,slate,.98)
    box(0,.93,0,6.8,.28,5.78,stone)
    box(0,2.96,0,5.92,3.86,5.02,grey)
    for i in range(4):
        box(0,-.25+.125*i,3.35-.23*i,4.4-.26*i,1.03+.25*i,.68,stone)
    for s in [-1,1]:
        for z in [-2.4,2.4]:
            x=s*2.87
            box(x,2.9,z,.69,4.1,.72,stone,.86)
            for h,w in [(1.36,.94),(4.52,.84),(5.27,.79)]:box(x,h,z,w,.38,w,slate)
            box(x,5.97,z,.7,1.22,.7,slate,.06)
        for z in [-1.23,0,1.23]:
            box(s*2.968,2.94,z,.07,2.3,.78,slate)
            box(s*3.02,2.95,z,.055,1.81,.13,ghost)
            box(s*3.03,3.23,z,.06,.14,.54,ghost)
        box(s*1.79,2.83,2.64,.42,3.52,.46,stone)
        box(s*1.8,1.52,2.98,.67,1.2,.72,slate)
        light(s*1.8,2.13,3,ghost)
    plate([(-1.36,1),(1.36,1),(1.36,3.2),(.9,4),(0,4.58),(-.9,4),(-1.36,3.2)],2.51,.07,shadow)
    with at(0,1.08,2.7):stone_arch(1.36,3.48,0,stone)
    for i in range(-3,4):
        box(i*.31,2.36,2.61,.088,2.61-.21*abs(i),.09,pewter)
    box(0,1.9,2.63,2.5,.1,.1,iron)
    ring(0,3.16,2.75,.52,.067,brass)
    cross(0,3.04,2.82,1.24,ghost)
    box(0,4.76,0,6.8,.26,5.72,stone)
    for i in range(5):
        w=7.14-i*1.16
        box(0,5.1+.425*i,0,w,.46,5.95-i*.23,[slate,'48485f'][i%2],((w-1.32)/w,.94))
    box(0,7.11,0,1.22,.19,4.91,pewter)
    plate([(-2.43,4.9),(2.43,4.9),(0,6.88)],2.54,.42,grey)
    path([(-2.54,4.89,3),(0,6.99,3),(2.54,4.89,3)],.18,stone)
    ring(0,5.66,3,.49,.11,slate)
    ring(0,5.66,3.04,.28,.056,ghost)
    cross(0,7.79,2.19,1.7,stone)
    start('Headstone')
    box(0,.03,0,1.26,.54,.74,slate,.88)
    with at(tilt=-.08):
        plate([(-.49,.23),(.49,.23),(.49,1.26),(.35,1.52),(0,1.65),(-.35,1.52),(-.49,1.26)],-.18,.36,stone)
        cross(0,1.09,.19,.59,slate)
        for h,w in [(.52,.39),(.64,.56)]:box(0,h,.19,w,.045,.04,grey)
    start('GraveCross')
    box(0,.09,0,1,.75,.74,grey,.73)
    box(0,.5,0,.9,.14,.72,stone)
    cross(0,1.26,0,1.59,stone)
    ring(0,1.55,0,.42,.12,slate,8)
    box(0,1.59,.145,.22,.22,.06,brass)


def march():
    start('Pavilion')
    for i in range(12):
        a,b=i*tau/12,(i+1)*tau/12
        a-=pi/12;b-=pi/12
        def post(t,y,r):return (sin(t)*r,y,cos(t)*r)
        c=cloth if i%3==0 else red
        if i!=0:face([post(a,-.66,4.06),post(b,-.66,4.06),post(b,3.3,3.36),post(a,3.3,3.36)],c)
        for l,h,r,t in [(3.32,4.55,3.87,1.24),(4.55,5.87,1.24,.19)]:
            face([post(a,l,r),post(b,l,r),post(b,h,t),post(a,h,t)],c)
        face([post(a,3.35,3.88),post(b,3.35,3.88),post((a+b)/2,2.63,3.77)],wine)
        beam(post(a,3.34,3.88),post(b,3.34,3.88),.066,gold)
        if i%2==0:
            beam(post(a,3.36,3.7),post(a,-.12,5.15),.038,pine)
            beam(post(a,-.53,5.15),post(a,.44,5.15),.13,wood)
    col(0,0,0,.13,7.61,wood)
    col(0,7.56,0,.24,.66,gold,.02)
    face([(0,7.48,0),(1.48,7.56,.16),(2.8,7.2,.39),(1.33,6.56,.1),(0,6.45,0)],red)
    for s in [-1,1]:
        beam((s*1.42,-.62,4.13),(s*1.18,3.48,3.46),.113,wood)
        face([(s*.04,3.27,3.56),(s*1.08,3.27,3.56),(s*1.53,.1,4.5)],red)
        light(s*1.28,1.37,4.22)
        banner(s*2.91,3.37,2.57,1.05,2.43)
    box(0,1.36,2.58,2.31,3.8,.22,shadow)
    start('SupplyCart')
    box(0,.82,0,2.54,.22,1.42,tar)
    for s in [-1,1]:
        for j in range(3):
            box(0,1.03+j*.22,s*.68,2.48,.19,.13,oak)
            box(s*1.18,1.03+j*.22,0,.14,.19,1.4,wood)
        ring(0,.73,s*.94,.77,.11,tar,10)
        for j in range(6):beam((0,.73,s*.94),(.71*cos(j*pi/3),.73+.71*sin(j*pi/3),s*.94),.055,pine)
        beam((0,.73,0),(0,.73,s*1.12),.14,iron)
        beam((-.8,.75,s*.51),(-2.56,-.1,s*.51),.1,wood)
    crate(.57,1,0,1)
    barrel(-.54,1,0)
    start('Campfire')
    col(0,-.32,0,.7,.62,slate,.75)
    col(0,.3,0,.28,.64,iron,1.27)
    col(0,.9,0,.38,.51,iron,1.94)
    col(0,1.39,0,.79,.12,brass)
    for i in range(7):
        t=i*tau/7
        beam((.37*sin(t),1.48,.37*cos(t)),(.47*sin(t)+.16,2.11+.23*sin(3*t),.47*cos(t)),.238,'!ff8138',.03,5)
    col(0,1.5,0,.37,1.11,sun,.035,6)


def sanctum():
    start('RoseArch')
    for s in [-1,1]:
        x=s*3.22
        box(x,.09,0,2.45,1.88,2.59,'917559',.87)
        box(x,1.1,0,2.29,.32,2.36,gold)
        box(x,3.59,0,1.62,4.8,1.76,chalk)
        for z in [-.86,.86]:
            for a in [-.67,.67]:col(x+a,1.18,z,.23,4.77,'c7a476',1,6)
        box(x,6.03,0,2.24,.47,2.28,brass)
        box(x,6.39,0,2.1,.29,2.16,cloth)
        box(x,7.66,0,1.84,2.42,1.82,chalk,.16)
        col(x,8.85,0,.25,.88,gold,.02)
        banner(x,5.82,1.17,1.28,3.2)
        for z in [-.43,.43]:
            path([(x,5.61,z),(s*2.3,7.52,z),(s*1.3,8.49,z),(0,9.39,z)],.59,chalk,8)
        path([(x,5.97,1),(s*2.3,7.81,1),(s*1.3,8.78,1),(0,9.68,1)],.11,gold)
    ring(0,6.84,.21,1.49,.147,gold,16)
    for i in range(12):
        t=tau*i/12
        beam((cos(t)*.49,6.84+sin(t)*.49,.24),(cos(t)*1.42,6.84+sin(t)*1.42,.24),.196,brass,.17,4)
    beam((0,6.84,-.22),(0,6.84,.41),.68,wine,n=12)
    beam((0,6.84,.4),(0,6.84,.85),.5,sun,.18,8)
    cross(0,9.96,0,1.35,brass)
    start('FallenColumn')
    box(0,0,0,1.97,.83,1.97,'87725e')
    col(0,.36,0,1.03,.31,chalk,.85)
    col(0,.65,0,.81,.17,gold)
    col(0,.81,0,.76,1.97,[chalk,'c8b596'],.94,12)
    col(0,2.79,0,.74,.18,brass)
    for a in [-.42,0,.4]:box(a,3.08,0,.43,.53+a,.91,chalk,.79)
    start('Votives')
    col(0,-.29,0,.76,.66,'bc9a75',.82)
    col(0,.36,0,.69,.15,brass)
    for i in range(7):
        x,z=.42*sin(tau*i/7),.42*cos(tau*i/7)
        h=.36+.29*(i%3)
        col(x,.5,z,.115,h,cloth,1,6)
        col(x,.51+h,z,.084,.235,sun,.03,5)
    col(0,.44,0,.19,1.2,chalk)
    col(0,1.64,0,.14,.31,sun,.01,5)

def cove():
    start('SmugglersShack')
    for s in [-1,1]:
        for z in [-2.09,2.0,3.33]:
            col(2.71*s,-1.13,z,.23,2.99,wood,.89)
            col(2.71*s,1.5,z,.26,.21,pine)
        for i in range(6):box(s*2.69,1.68+i*.459,0,.17,.447,4.3,[wood,oak,wood][i%3])
        beam((s*2.64,-.22,3.25),(s*.83,1.29,3.25),.127,wood,n=4)
        beam((s*2.46,1.21,3.23),(s*2.46,3.99,3.23),.14,tar)
        box(s*1.56,2.79,2.18,1.36,1.23,.25,tar)
        box(s*1.56,2.8,2.32,1.14,.92,.05,'!ffb95c')
        for dx in [-.24,.24]:box(s*1.56+dx,2.79,2.38,.083,1,.09,wood)
        box(s*1.56,2.79,2.37,1.14,.09,.08,wood)
        box(s*1.56,2.15,2.27,1.57,.14,.43,oak)
    for i in range(13):
        x=(i-6)*.414
        box(x,2.83,2,.4,2.98,.18,[wood,oak,'895038'][i%3])
    for i in range(14):box((i-6.5)*.444,1.26,.66,.431,.24,6.06,oak)
    for i in range(5):box(0,.12-i*.155,3.92+i*.44,1.7,2.42-i*.31,.52,wood)
    for i in range(7):box(0,1.69+.4*i,-2.05,5.47,.405,.21,[wood,oak][i%2])
    for s in [-1,1]:
        for i in range(4):
            box(s*2.68,2.38,-1.75+i*1.19,.18,2.51,.19,tar)
    box(0,2.57,2.18,1.32,2.46,.17,tar)
    for s in [-1,1]:
        plate([(-2.8,4.05),(2.8,4.05),(0,5.84)],s*2.06,.16,wood)
        for i in range(4):
            with at(s*(.41+i*.83),5.66-i*.51,0,tilt=-s*.55):
                box(0,0,0,1.21,.16,5.54,[teal,'38767a',sea,teal][i])
        beam((0,6,2.89),(s*3.58,3.8,2.89),.16,pine,n=4)
    beam((0,6,-2.94),(0,6,2.94),.18,tar)
    box(-1.82,5.15,-1,.71,2.42,.72,slate)
    box(-1.82,6.31,-1,.89,.22,.91,stone)
    for i in range(7):
        x=(i-3)*.776
        with at(x,3.97,3.05,pitch=.22):
            box(0,0,0,.78,.09,1.98,[sea,cloth][i%2])
            box(0,-.16,.98,.78,.33,.07,[teal,cloth][i%2])
    beam((-2.39,3.61,3.6),(-2.39,3.1,3.6),.04,tar)
    light(-2.39,2.37,3.6)
    barrel(1.76,1.35,2.96,.91)
    for i in range(6):
        x=3.15+i*.32
        beam((x,.06,1.43),(x-.47,2.37,2),.029,pine)
        beam((2.68,2.37-i*.38,2-i*.09),(4.32,2.37-i*.38,2-i*.09),.027,pine)
    for x in [2.7,4.32]:col(x,-.64,1.96,.12,3.53,tar)
    start('Cargo')
    crate(-.6,-.2,0,1.29)
    with at(-.54,1.09,.06,yaw=.29):crate(0,0,0,.86)
    barrel(.62,-.14,.37,1.16)
    barrel(.51,-.14,-.59,.84)
    start('Skiff')
    for s in [-1,1]:
        poly=[(x,y,z*s) for x,y,z in [(-2.62,1.16,.06),(-1.61,.84,.78),(-.25,.74,.95),(1.43,.88,.79),(2.25,.99,.55)]]
        path(poly,.094,pine)
        for a,b in zip(poly,poly[1:]):
            face([a,b,(b[0]*.88,-.34,b[2]*.52),(a[0]*.88,-.34,a[2]*.52)],wood)
    face([(2.25,.99,.55),(2.25,.99,-.55),(2,-.3,-.32),(2,-.3,.32)],oak)
    for x in [-1.1,0,1.08]:box(x,.6,0,.4,.145,1.55,oak)
    box(0,.03,0,3.67,.16,.91,tar)
    beam((-1.95,.24,-.3),(1.83,1.03,.76),.068,pine)


def fleet():
    start('StrandedStern')
    # Flared stern galleries and the fractured ribs of the missing foredeck.
    for i in range(7):
        y=.09+i*.62
        w=5.05+min(i,5)*.67
        box(0,y,-.62,w,.64,3.71,[tar,wood,'583337'][i%3],(1+(.66/w if i<5 else 0),1.03))
    for s in [-1,1]:
        for z in [-2.35,-1.23,-.12,1.03]:
            path([(s*2.29,-.55,z),(s*4.18,2.82,z),(s*4.27,4.39,z)],.16,oak,4)
        for i in range(3):
            x=s*(2.5+i*.73)
            beam((x,4.49,1.34),(-1.15,10.13,.19),.036,pine)
        for i in range(4):
            box(s*(1.78+i*.54),.73+i*.23,1.36,.42,.19,.21,brass)
    box(0,-.54,-.62,4.99,.94,3.6,tar)
    for y in [1.72,3.74,4.31]:
        box(0,y,-.63,8.96 if y>2 else 7.34,.16,4.11,brass)
    for i in range(-3,4):
        x=i*1.08
        box(x,2.77,1.47,.99,1.62,.24,tar)
        box(x,2.83,1.615,.79,1.31,.08,'!ffb867' if i not in [-2,1] else slate)
        box(x,2.82,1.69,.09,1.48,.075,wood)
        box(x,2.86,1.69,.88,.09,.075,wood)
        box(x+.53,2.77,1.52,.12,1.89,.24,oak)
    for i in range(11):
        if i!=3:box((i-5)*.82,4.77,1.21,.16,1.02,.19,oak)
    box(-3.3,5.29,1.21,2.39,.19,.26,brass)
    box(1.87,5.29,1.21,5.25,.19,.26,brass)
    for s in [-1,1]:
        for i in range(4):
            x=s*(2.03+.08*i)
            z=1.66+i*.85
            path([(x,-.86,z),(x+s*.97,.86,z),(x+s*1.56,3.21-i*.63,z)],.256,oak,4)
        light(s*4.1,5.33,1.18)
        beam((s*4,4.39,-1.26),(-1.82,11,-.48),.043,pine)
    with at(0,4.3,-.43,tilt=.216):
        col(0,0,0,.32,8.21,wood,.5)
        beam((-4.6,6.07,0),(4.6,6.07,0),.16,pine,n=8)
        for i,h in enumerate([2.58,3.97,3.55,3.21,4.18,3.41,2.18,2.88]):
            x=(i-4)*1.06
            c=wine if i in [0,7] else 'a2383d'
            face([(x,6,.11),(x+1.06,6,.11),(x+1.06,4.32,.86),(x,4.32,.86)],c)
            face([(x,4.32,.86),(x+1.06,4.32,.86),(x+.72,6-h,.51),(x+.03,6-h+.45,.51)],c)
        cross(0,4.52,1.01,2.06,cloth)
        col(0,6.26,0,.58,.91,tar,1.68)
        col(0,7.14,0,1,.16,brass)
        face([(0,8.26,0),(2,8.04,0),(1.45,7.77,0),(0,7.52,0)],red)
    start('Helm')
    box(0,.24,0,1.07,1.16,.92,wood,.62)
    with at(0,1.39,.31,tilt=-.23):
        ring(0,0,0,1,.121,oak,16)
        beam((0,0,-.44),(0,0,.26),.259,brass,n=8)
        for i in range(8):
            t=i*pi/4
            beam((0,0,0),(1.39*cos(t),1.39*sin(t),0),.079,pine)
            beam((1.22*cos(t),1.22*sin(t),0),(1.42*cos(t),1.42*sin(t),0),.113,brass)
    start('HullRibs')
    for i in range(4):
        x=-1.83+i*1.24
        path([(x,-.53,.29),(x,.71,.15),(x,1.73,-.4),(x,2.36+.36*cos(i*4),-1.13)],.225,wood,4)
        box(x,.54,.44,.15,.15,.13,brass)
    for i in range(3):box(.15,.06+i*.44,.325-i*.117,4.85-i*.42,.417,.18,[tar,oak,wood][i])


def vortex():
    start('LeviathanSkull')
    ivory,dirty,pale='c4c59e','777d69','e1deb6'
    # Sloped cranial plates, swept horns and a tapering snout.
    box(0,1.55,-.69,6.89,4.45,5,ivory,.75)
    box(0,4,-1.03,5.57,1.72,4.34,ivory,.59)
    box(0,2.09,2.34,3.46,1.92,3.96,ivory,(.71,.81),dz=-.38)
    box(0,1.02,2.47,3.75,1.43,3.88,shadow,.9)
    for s in [-1,1]:
        x=2.26*s
        box(x,2.02,1.41,1.98,1.87,1.68,dirty,(1,.71))
        with at(x,2.85,2.02,yaw=.23*s,tilt=.38*s):
            beam((0,0,-.68),(0,0,.22),1,shadow,.94,8)
            beam((0,0,.19),(0,0,.28),.54,teal,.9,8)
            box(0,0,.31,.136,.78,.14,ghost,.68)
            box(.06,1.07,0,2.46,.54,1.15,pale,.81)
        horn=[(s*2.29,3.51,-.93),(s*4.13,4.78,-1.46),(s*5.07,6.78,-2.31),(s*4.68,8.44,-3.16),(s*3.55,9.4,-3.45)]
        for i,(a,b) in enumerate(zip(horn,horn[1:])):
            rr=[1.3,1.05,.68,.36,.041]
            beam(a,b,rr[i],[dirty,ivory,pale,pale][i],rr[i+1]/rr[i],8)
        for i in range(5):
            z=1.23+i*.76
            beam((s*1.71,1.56,z),(s*1.44,.28-.35*cos(i*2),z+.13),.341,pale,.027,6)
        for i in range(2):
            beam((s*(.42+i*.76),1.56,4.35),(s*(.42+i*.71),.31-i*.32,4.59),.346,pale,.025,6)
        box(s*.67,2.26,4.12,.51,.72,.32,shadow,.47)
        beam((s*2.37,1.81,1.72),(s*3.65,.1,3.02),.62,ivory,.075,6)
    for i in range(4):beam((0,4.36,-2.47+i*.99),(0,6.57-i*.58,-3.38+i*1.2),.62,ivory,.055,5)
    # A rear jaw, bony muzzle ridge and smaller swept cheek spines break up the outline.
    box(0,-.22,2.86,3.48,1.06,3.93,dirty,(1.17,1.04))
    box(0,.24,3.81,3.96,.34,2.13,ivory,(.94,1.04))
    for s in [-1,1]:
        beam((s*1.14,2.11,4.12),(s*.51,4.91,.19),.38,pale,.88,5)
        for j in range(3):
            beam((s*(2.67-j*.18),1.83+j*.45,.28-j*.88),(s*(4.34-j*.17),2.19+j*.49,-.68-j*.86),.57,ivory,.06,6)
        for j in range(2):
            beam((s*(1.72-.69*j),.27,4.69),(s*(1.63-.67*j),1.1-.29*j,4.81),.195,pale,.023,6)
    start('WhaleRib')
    p=[(-.52,-.9,0),(-.94,1.25,0),(-.83,2.92,0),(-.14,4.27,0),(1.19,5.52,0)]
    for i in range(4):beam(p[i],p[i+1],[.51,.45,.31,.19][i],ivory,[.91,.7,.65,.056][i],7)
    start('Coral')
    for i in range(5):
        t=1.27*i
        x,z=.87*cos(t),.77*sin(t)
        col(x,-.33,z,.64,.67,[teal,slate,'284451'][i%3],.59,5)
        a=(x,.24,z)
        b=(x*1.15,1.03+.35*sin(i*2),z*1.25)
        beam(a,b,.188,'c04d5d',.7,6)
        for s in [-1,1]:
            end=(b[0]+s*.44,b[1]+.36,b[2]+.26)
            beam(b,end,.129,'ed7971',.78,5)
            beam(end,(end[0],end[1]+.43,end[2]),.112,'ffab7b',.36,5)
    for i in range(3):beam((0,.07,0),(.36*i-.43,1.83+.42*sin(i*3.7),-.12),.26,ghost,.13,5)


if __name__ == '__main__':
    graveyard()
    march()
    sanctum()
    cove()
    fleet()
    vortex()
    save()
