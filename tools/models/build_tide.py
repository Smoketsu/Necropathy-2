"""Author the Black Tide's original low-poly cast in metres. Run with Python 3,
NumPy, SciPy and Pillow. No external meshes. Each clip is in place, and the
contact pose falls at the midpoint of attack. Front is +Z before export.
"""
from math import sin, cos, tau, pi
from tide_mesh import Rig, DEST, V

ink, boot, leather, wood = '151728','352233','803e2f','ad6036'
gold, brass, shine = 'fbb649','bc6829','ffed94'
steel, blade, ivory = '466483','b0d9ed','fff2cf'
sea, foam, jade, glow = '143553','a9ffec','139d9b','59ffde'
navy, blue, plum, red, scarlet = '172449','27519a','681f45','b52b45','fa4836'
black, brown, hair = '201929','522734','d77b36'
skin, dark, pale = 'd27a49','8e4536','ffb979'
purple, violet = '653185','ba6cc7'

CREW = ['deckhand','musketeer','gunnery_mate','powder_runner','boarding_bruiser',
        'boatswain','swashbuckler','voodoo_navigator','elite_bruiser','elite_runner']
CAPTAINS = ['crow','marrec','vandermere','gorran','ghost_bosun']


def pirate(name):
    m = Rig(name)
    chief = name in CAPTAINS
    ghost = name in ['ghost_bosun','vandermere']
    brute = name in ['boarding_bruiser','elite_bruiser','gorran']
    keg = name in ['powder_runner','elite_runner']
    gun = name in ['gunnery_mate','musketeer']
    witch = name == 'voodoo_navigator'
    lady = name in ['marrec','swashbuckler','gunnery_mate']
    fancy = chief or name in ['musketeer','swashbuckler']
    coat = {'crow':navy,'marrec':blue,'vandermere':'104148','gorran':'1e4476',
            'ghost_bosun':'18516e','musketeer':'345b82','swashbuckler':red,
            'voodoo_navigator':plum,'gunnery_mate':navy}.get(name,skin if brute else ivory)
    flesh = '3dbdb6' if ghost else dark if witch or brute else pale if lady else skin
    locks = '107178' if ghost else hair if lady else '78899d' if name=='gorran' else brown
    trim = glow if ghost else gold
    width = 1.34 if brute else .91 if lady else 1
    body = m.bone('Waist',(0,.77,0))
    head = m.bone('Head',(0,1.34,.025),body)
    belt = .253*width
    m.lathe(body,coat,(0,0,0),[(.69,belt*1.08,.193),(.86,belt*.95,.17),
        (1.18,.327*width,.21),(1.30,.289*width,.175),(1.355,.125,.117)])
    m.lathe(body,red if not ghost else jade,(0,0,0),[(.835,belt*1.09,.191),(.96,belt*1.1,.208)])
    m.lathe(body,boot,(0,0,0),[(.808,belt*1.11,.205),(.891,belt*1.12,.214)])
    m.box(body,trim,(0,.85,.207),(.132,.089,.033),True)
    m.box(body,boot,(0,.85,.228),(.076,.047,.01),True)
    m.prism(body,ivory if not brute else flesh,[(-.153,1.31),(.153,1.31),(0,1.013)],.202,.038)
    if not fancy:
        m.rod(body,boot,(-.26*width,1.312,.157),(.22*width,.89,.175),.053,n=5)
    for side,s in [('L',-1),('R',1)]:
        hip = .154*s*width
        leg = m.bone(side+'_Thigh',(hip,.76,0))
        shin = m.bone(side+'_Shin',(hip*1.15,.425,.042),leg)
        foot = m.bone(side+'_Foot',(hip*1.21,.15,0),shin)
        m.rod(leg,navy if not ghost else sea,(hip,.773,0),(hip*1.15,.39,.045),.146*width,.113,n=7)
        m.rod(shin,boot if not ghost else sea,(hip*1.15,.45,.045),(hip*1.21,.09,0),.118,.096,n=7)
        m.rod(shin,leather if not ghost else jade,(hip*1.15,.359,.035),(hip*1.15,.441,.04),.144,.157)
        m.lathe(foot,boot if not ghost else sea,(hip*1.21,0,.07),[(.01,.14,.213),(.08,.145,.212),(.169,.11,.13)],7)
        if fancy or brute:
            m.rod(shin,trim if fancy or name=='elite_bruiser' else steel,(hip*1.15,.342,.03),(hip*1.15,.374,.04),.149,n=7,detail=True)
        if fancy or witch:
            m.prism(body,coat,[(.07*s,.856),(.27*s,.92),(.43*s,.48),(.25*s,.398)],
                    -.055,.26)
            m.rod(body,trim,(s*.139,1.287,.211),(s*.046,.97,.21),.025,n=5,detail=True)
            for y in [.995,1.11,1.209]:
                m.rod(body,trim,(s*.177,y,.167),(s*.177,y,.216),.023,n=5,detail=True)
            m.rod(body,trim,(s*.26,.399,.077),(s*.418,.486,.077),.025,n=4,detail=True)
        if chief:
            # Epaulettes with a row of hanging cords.
            m.oval(body,brass,(.315*width*s,1.282,0),(.19,.099,.233),7)
            m.oval(body,trim,(.315*width*s,1.334,0),(.193,.068,.242),7,True)
            for z in [-.124,-.04,.04,.124]:
                m.rod(body,trim,(s*.452*width,1.30,z),(s*.48*width,1.161,z),.02,.013,4,True)
        if chief or lady or witch:
            m.path(head,locks,[(s*.139,1.665,.0),(s*.223,1.49,.03),(s*.195,1.32,.086),
                               (s*.236,1.24,.14)],[.084,.082,.054,.006],6)
    # Face, high cheek planes, dark eye band, brows, earrings, jaw and nose.
    m.lathe(head,flesh,(0,0,.04),[(1.336,.125,.142),(1.436,.204,.20),(1.63,.232,.202),(1.745,.14,.133)],9)
    m.oval(head,locks,(0,1.55,-.075),(.237,.18,.176))
    for s in [-1,1]:
        m.oval(head,flesh,(s*.203,1.486,.024),(.055,.078,.065),5,True)
        m.rod(head,trim,(s*.229,1.458,.056),(s*.229,1.392,.06),.022,.032,5,True)
        m.rod(head,ink,(s*.038,1.535,.244),(s*.165,1.566,.195),.025,n=5)
        m.box(head,glow if ghost else ink,(s*.095,1.502,.23),(.061,.042,.026))
        if not lady and not witch:
            m.rod(head,locks,(0,1.426,.248),(s*.16,1.394,.202),.04,.029,n=5)
    m.rod(head,flesh,(0,1.51,.217),(0,1.447,.307),.049,.035,n=5)
    if not lady and not witch:
        m.lathe(head,locks,(0,0,.109),[(1.23 if chief or brute else 1.315,.067,.107),
                                        (1.373,.196,.154),(1.433,.2,.136)],7)
    if name in ['crow','gorran','boarding_bruiser','elite_bruiser']:
        m.rod(head,ink,(.099,1.502,.226),(.099,1.504,.262),.061,n=6)
        m.rod(head,ink,(-.176,1.595,.194),(.177,1.465,.198),.014,n=5,detail=True)
    if ghost:
        for i in range(-2,3):
            x = i*.055
            m.path(head,jade if i%2 else glow,[(x,1.411,.204),(x,1.29,.286),
               (x+.055,1.17+.03*abs(i),.29),(x+.04,1.049+.071*abs(i),.34)], [.047,.039,.029,.004],6)
    if fancy:
        # Folded tricorn with sunburst pin and an asymmetric plume.
        felt = sea if ghost else navy
        m.lathe(head,felt,(0,0,.002),[(1.607,.3,.265),(1.78,.282,.201),(1.84,.142,.124)],9)
        m.prism(head,felt,[(-.437,1.695),(-.296,1.62),(.286,1.62),(.437,1.695),(0,1.932)],.18,.182)
        for s in [-1,1]:
            m.rod(head,trim,(s*.436,1.712,.275),(0,1.932,.275),.023,n=5)
            m.rod(head,trim,(s*.421,1.69,.271),(s*.29,1.628,.27),.02,n=4,detail=True)
        m.prism(head,trim,[(-.07,1.754),(0,1.67),(.07,1.754),(0,1.837)],.288,.035,True)
        if chief or name=='swashbuckler':
            m.path(head,glow if ghost else scarlet if lady else ivory,
                   [(-.20,1.74,0),(-.31,1.907,-.05),(-.47,1.98,-.21),(-.63,1.93,-.38)],
                   [.028,.09,.061,.005],6)
    elif witch:
        m.prism(head,wood,[(-.242,1.689),(0,1.247),(.242,1.689)],.253,.095)
        for s in [-1,1]:
            m.rod(head,ivory,(s*.187,1.7,.24),(s*.322,1.91,.22),.067,.005)
            m.rod(head,shine,(s*.042,1.483,.301),(s*.143,1.558,.301),.022,n=4)
        m.prism(head,gold,[(0,1.712),(-.054,1.62),(0,1.53),(.054,1.62)],.31,.015,True)
    elif not brute:
        band = blue if name == 'boatswain' else red
        m.lathe(head,band,(0,0,.028),[(1.569,.259,.254),(1.71,.246,.222),(1.809,.124,.156)],8)
        m.path(head,band,[(-.197,1.625,-.07),(-.344,1.541,-.21),(-.391,1.359,-.33)],[.06,.063,.012])
    if name == 'crow':
        for s in [-1,1]:
            for i in range(5):
                m.path(body,ivory if i%2 else 'd0e3f2',
                       [(s*.18,1.356,-.108),(s*(.37+.028*i),1.214,-.22),
                        (s*(.57+.05*i),.94-i*.088,-.36-i*.073)],
                       [.101,.155,.01],6)
    if name in ['marrec','vandermere','ghost_bosun','swashbuckler']:
        for i in range(-2,3):
            x=i*.123
            m.prism(body,coat if i%2==0 else navy,
                    [(x-.086,1.252),(x+.086,1.252),(x*1.57+.094,.54),(x*1.64,.35-abs(i)*.075),
                     (x*1.57-.094,.54)],-.23,.109)
    if name in ['elite_bruiser','boarding_bruiser']:
        for s in [-1,1]:
            m.oval(body,steel if s==1 else leather,(s*.398,1.258,0),(.223,.134,.208),7)
            if name=='elite_bruiser':
                for z in [-.095,.055]:
                    m.rod(body,trim,(s*.477,1.302,z),(s*.613,1.487,z),.069,.002)
    if keg:
        for x in ([0] if name=='powder_runner' else [-.218,.218]):
            r=.26 if not x else .211
            m.lathe(body,wood,(x,0,-.276),[(.792,r*.82,r*.82),(1.12,r,r),(1.462,r*.82,r*.82)],8)
            for y in [.866,1.326]:
                m.rod(body,ink,(x,y,-.276),(x,y+.067,-.276),r*.96,n=8)
            m.rod(body,leather,(x,1.45,-.276),(x-.094,1.633,-.326),.035)
            m.rod(body,scarlet,(x-.094,1.607,-.326),(x-.182,1.865,-.314),.098,.006)
            m.oval(body,shine,(x-.11,1.705,-.273),(.058,.086,.063),5,True)
    for side,s in [('L',-1),('R',1)]:
        shoulder=(s*.335*width,1.216,0)
        elbow=(s*.438*width,.927,.06)
        hand=(s*.48*width,.854,.329)
        if gun:
            elbow=(s*.438,1.012,.056)
            hand=(.122 if s==-1 else .26,1.102,.55 if s==-1 else .222)
        if name=='boatswain' and s<0:
            elbow=(-.473,1.127,.174)
            hand=(-.167,1.409,.312)
        if name=='vandermere':
            hand=(s*.411,.98,.49)
        arm=m.bone(side+'_Arm',shoulder,body)
        fore=m.bone(side+'_Hand',elbow,arm)
        m.rod(arm,coat,shoulder,elbow,.141*width,.097*width,n=7)
        m.rod(fore,flesh if not fancy else coat,elbow,hand,.117*width,.075*width,n=7)
        a = V(elbow)*.4+V(hand)*.6
        m.rod(fore,trim if fancy or witch else boot,a,hand,.119*width,.089*width,n=7)
        m.oval(fore,boot if fancy else flesh,hand,(.098*width,.105*width,.106*width),6)
        x,y,z=hand
        if s==1 and name in ['deckhand','swashbuckler','marrec','crow','ghost_bosun']:
            m.rod(fore,boot,(x-.051,y-.121,z-.053),(x+.045,y+.113,z+.071),.039)
            m.rod(fore,trim,(x-.129,y+.151,z+.033),(x+.202,y+.073,z+.045),.034)
            m.path(fore,foam if ghost else blade,[(x+.046,y+.12,z+.06),(x+.208,y+.465,z+.156),
                   (x+.291,y+.744,z+.21),(x+.245,y+.93,z+.294)],[.047,.072,.056,.003],5)
        if s==1 and brute:
            m.rod(fore,wood,(x-.13,y+.22,z),(x+.246,y-.427,z),.048)
            m.prism(fore,steel,[(x+.113,.526),(x+.339,.613),(x+.58,.303),(x+.228,.188)],z,.163)
            m.rod(fore,blade,(x+.223,.188,z),(x+.59,.307,z),.048,n=5)
        if (gun and s==1) or (name=='crow' and s==-1):
            r=.098 if name=='gunnery_mate' else .05
            length=.994 if gun else .428
            m.rod(fore,leather,(x,y+.083,z-.22),(x,y+.086,z+.312),.083,.05)
            m.rod(fore,steel,(x,y+.156,z-.078),(x,y+.156,z+length),r*1.22,r,n=7)
            m.rod(fore,trim,(x,y+.156,z+length-.099),(x,y+.156,z+length),r*1.33,n=7)
            m.rod(fore,ink,(x,y+.156,z+length),(x,y+.156,z+length+.012),r*.782,n=7,detail=True)
        if witch and s==1:
            m.rod(fore,wood,(x,.102,z),(x,1.594,z),.042)
            m.oval(fore,gold,(x,1.425,z),(.166,.225,.165))
            m.rod(fore,shine,(x,1.425,z),(x+.012,1.792,z),.096,.003)
            for a in [-1,1]:
                m.rod(fore,brass,(x,1.253,z),(x+a*.225,1.555,z),.037)
    if name=='vandermere':
        wheel=m.bone('Helm',(0,.979,.558),body)
        for k in range(8):
            a=k*pi/4
            p=lambda angle,r: (sin(angle)*r,.979+r*cos(angle),.575)
            m.rod(wheel,wood,p(a,.018),p(a,.667),.042,n=6)
            m.rod(wheel,brass,p(a,.488),p(a+pi/4,.488),.067,n=6)
            m.oval(wheel,trim,p(a,.67),(.05,.052,.057),5,True)
        m.rod(wheel,gold,(0,.979,.452),(0,.979,.68),.141,n=8)
        m.rod(wheel,glow,(0,.979,.68),(0,.979,.73),.081,n=8)
    return m


def crab():
    m=Rig('hull_crab')
    body=m.bone('Shell',(0,.64,0))
    m.oval(body,'d33b36',(0,.662,0),(.709,.397,.623),9)
    m.lathe(body,'ff7638',(0,0,0),[(.767,.781,.704),(.952,.652,.52),(1.144,.309,.32)],9)
    for s in [-1,1]:
        m.oval(body,ink,(s*.224,.761,.555),(.144,.126,.131),6)
        m.oval(body,shine,(s*.217,.77,.643),(.079,.061,.064),5,True)
        for i in range(3):
            z = (i-1)*.394
            j=m.bone(f'Leg{s}_{i}',(s*.427,.574,z),body)
            m.path(j,red,[(s*.415,.604,z),(s*.882,.64,z*1.5),(s*1.106,.33,z*1.6),
                (s*1.018,.025,z*1.86)],[.093,.15,.085,.009],5)
            m.rod(body,gold,(s*.508,.924,z*.72),(s*.674,1.096,z),.078,.006,n=5,detail=True)
        claw=m.bone('Claw'+str(s),(s*.457,.554,.45),body)
        m.rod(claw,red,(s*.457,.554,.32),(s*.703,.518,.912),.143,.154)
        m.oval(claw,scarlet,(s*.595,.54,.963),(.291,.259,.33),7)
        for d in [-1,1]:
            m.path(claw,'ffaf50',[(s*.549,.54+.104*d,1.108),(s*.436,.54+.155*d,1.304),
                  (s*.277,.54+.07*d,1.436)],[.141,.092,.004],6)
    return m


def shark():
    m=Rig('reef_shark')
    b=m.bone('Spine',(0,.749,0))
    tail=m.bone('Tail',(0,.677,-.366),b)
    bite=m.bone('Jaw',(0,.66,.345),b)
    m.path(b,steel,[(0,.683,-.562),(0,.739,-.037),(0,.816,.517),(0,.907,1.082)],
           [.176,.364,.317,.067],9)
    m.path(tail,steel,[(0,.703,-.386),(0,.582,-.997),(0,.539,-1.286)],[.23,.116,.066])
    for s in [-1,1]:
        m.rod(tail,steel,(0,.552,-1.20),(0,.575+.446*s,-1.531),.129,.009,n=5)
        m.rod(b,steel,(s*.213,.69,.199),(s*.784,.474,-.101),.171,.008,n=5)
        m.oval(b,ink,(s*.246,.88,.638),(.054,.073,.077),5)
        m.oval(b,scarlet,(s*.266,.883,.675),(.036,.04,.041),5,True)
        for i in range(3):
            z=.229-i*.107
            m.rod(b,ink,(s*.332,.861,z),(s*.331,.68,z-.045),.021,.009,n=4,detail=True)
    m.rod(b,steel,(0,.986,-.054),(0,1.547,-.408),.205,.006,n=5)
    m.oval(b,ivory,(0,.546,-.072),(.304,.172,.497))
    m.oval(b,plum,(0,.683,.689),(.222,.105,.322))
    m.oval(bite,ivory,(0,.578,.631),(.231,.093,.417))
    for i in range(-3,4):
        z=.96-.028*i*i
        m.rod(b,ivory,(.066*i,.803,z),(.066*i,.669,z+.017),.039,.003,n=4,detail=True)
    return m


def boat():
    m=Rig('ghost_longboat')
    hull=m.bone('Keel',(0,.625,0))
    m.lathe(hull,sea,(0,0,0),[(.198,.228,.837),(.531,.48,1.374),(.714,.502,1.457)],10)
    m.lathe(hull,jade,(0,0,0),[(.654,.514,1.46),(.737,.514,1.482)],10)
    m.lathe(hull,ink,(0,0,0),[(.74,.454,1.345),(.755,.45,1.326)],10,True)
    m.path(hull,glow,[(0,.433,1.09),(0,.768,1.343),(0,1.122,1.395),(0,1.242,1.54)],
           [.134,.111,.105,.01])
    m.rod(hull,brass,(0,.747,.098),(0,1.933,.098),.047,.03)
    m.rod(hull,wood,(-.704,1.812,.098),(.704,1.812,.098),.032)
    sail=m.bone('Sail',(0,1.789,.123),hull)
    for i in range(-2,3):
        x=i*.229
        m.prism(sail,foam if i%2 else glow,[(x-.124,1.792),(x+.124,1.792),(x+.116,1.182),
            (x+.03,1.054-.095*cos(i*3)),(x-.124,1.19)],.292-.029*i*i,.072)
    m.prism(sail,sea,[(0,1.751),(-.175,1.506),(0,1.27),(.175,1.506)],.359,.025)
    for s in [-1,1]:
        for k in range(3):
            z=.64-k*.64
            oar=m.bone(f'Oar{s}_{k}',(.4*s,.699,z),hull)
            m.rod(oar,jade,(.223*s,.852,z),(.944*s,.253,z-.268),.037)
            m.rod(oar,glow,(.883*s,.289,z-.249),(1.13*s,.099,z-.343),.062,.093,5)
    return m


def kraken():
    m=Rig('hollow_eye')
    b=m.bone('Mantle',(0,1.103,0))
    m.lathe(b,purple,(0,0,0),[(.759,.341,.379),(1.443,.737,.652),(1.997,.782,.699),
                      (2.358,.539,.452),(2.501,.207,.246)],11)
    for r,c,z in [(.425,plum,.615),(.337,violet,.687),(.274,shine,.749),(.208,ivory,.81)]:
        m.rod(b,c,(0,1.687,z-.136),(0,1.687,z),r,n=12)
    m.oval(b,ink,(0,1.686,.82),(.045,.167,.038),7)
    for k in range(8):
        a=(k+.5)*pi/4
        def p(r,h,d=0):
            return (r*sin(a+d),h,r*cos(a+d))
        limb=m.bone('Arm'+str(k),p(.422,1.155),b)
        tip=m.bone('Tip'+str(k),p(1.128,.318),limb)
        m.path(limb,purple,[p(.354,1.265),p(.599,.788),p(.763,.419),p(1.193,.318)],
               [.262,.237,.196,.147],7)
        height=.491 if k in [0,7,3,4] else 1.233
        m.path(tip,purple,[p(1.067,.318),p(1.394,.398,.142),p(1.595,height,.241),
                    p(1.456,height+.156,.37),p(1.301,height+.044,.415)],
               [.157,.131,.103,.065,.01],7)
        for r,y,d in [(.859,.605,0),(1.018,.507,0),(1.219,.458,.06),(1.393,.516,.125)]:
            m.oval(tip if r>1.1 else limb,violet,p(r,y,d),(.079,.049,.079),5,True)
        m.oval(b,violet,p(.689,1.964),(.107,.104,.104),5,True)
    return m


def pose(name,clip,t):
    walk=clip=='walk'
    swing=sin(t*tau)
    step=swing if walk else 0
    strike=sin(pi*t)**5 if clip=='attack' else 0
    prep=sin(pi*t*2)**2 if clip=='attack' and t<.5 else 0
    bob=.047*(1-cos(t*tau*2)) if walk else .012*(1-cos(t*tau))
    p={'offset':(0,bob,0)}
    if name=='reef_shark':
        p.update(Spine=(-7*swing+15*strike,7*swing,5*swing), Tail=(0,36*sin(t*tau+.8),0),
                 Jaw=(7+5*swing+32*prep-5*strike,0,0),offset=(0,.077*swing,.212*strike))
    elif name=='hull_crab':
        p['Shell']=(6*strike,4*swing,4*step)
        for s in [-1,1]:
            for i in range(3):
                p[f'Leg{s}_{i}']=(0,s*step*(-1)**i*19,9*max(step*(-1)**i,0)*s)
            p['Claw'+str(s)]=(7*swing-37*prep+9*strike,-s*12*strike,0)
    elif name=='ghost_longboat':
        p['Keel']=(4*swing+19*strike,0,6*swing)
        p['offset']=(0,.087*swing,0)
        p['Sail']=(-9+9*swing,5*swing,0)
        for s in [-1,1]:
            for i in range(3):
                p[f'Oar{s}_{i}']=(0,s*swing*(33 if walk else 12),s*11*cos(t*tau))
    elif name=='hollow_eye':
        p['Mantle']=(5*swing+17*strike-11*prep,9*swing,3*swing)
        for i in range(8):
            v=sin(t*tau+i*pi/2)
            p['Arm'+str(i)]=(7*v-39*prep+14*strike,9*v,7*v)
            p['Tip'+str(i)]=(19*v-38*prep+19*strike,15*v,22*v)
    else:
        gun = name in ['musketeer','gunnery_mate']
        loaded = gun or name=='vandermere'
        p['Waist']=(6*abs(step)+19*strike-10*prep,8*step-29*prep+21*strike,3*swing)
        p['Head']=(-3*swing-7*strike,-6*step+12*prep-14*strike,-2*swing)
        for side,s in [('L',-1),('R',1)]:
            p[side+'_Thigh']=(-s*28*step-9*strike,0,0)
            p[side+'_Shin']=(max(0,s*cos(t*tau))*34 if walk else 0,0,0)
            p[side+'_Foot']=(s*15*step,0,0)
            p[side+'_Arm']=(s*step*(5 if loaded else 25)+4*swing-16*strike,0,s*4*abs(step))
            p[side+'_Hand']=(-7*abs(step)-3*swing,0,0)
        if gun:
            for side in ['L','R']:
                p[side+'_Arm']=(-7*prep-31*strike+3*swing,0,0)
        elif name=='vandermere':
            p['Helm']=(0,0,13*swing+65*strike)
        else:
            p['R_Arm']=(25*step-75*prep-5*strike,-42*strike,14*prep)
            p['R_Hand']=(-7*swing-20*prep+40*strike,0,0)
    return p


if __name__=='__main__':
    DEST.mkdir(exist_ok=True,parents=True)
    for model in [*map(pirate,CREW+CAPTAINS),shark(),boat(),crab(),kraken()]:
        boss=model.name in CAPTAINS+['hollow_eye']
        model.export(lambda c,t:pose(model.name,c,t),{'idle':2.4,'walk':.93 if boss else .72,
                                                     'attack':1.0 if boss else .6})
