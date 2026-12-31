import sys,os; sys.path.insert(0,'/home/claude/icons')
from kit import *
I={}; VIEW={}
def ico(f): I[f.__name__]=f; return f
def sunface(M,r,y,m='brass'):
    disc(M[m],r*.42,.08,(0,y,0),.03)
    for i in range(10):
        a=2*pi*i/10; poly(M[m],[(-.075*r/.6,0),(.075*r/.6,0),(0,.26*r/.6)],.07,(math.sin(a)*r*.52,y,math.cos(a)*r*.52),(0,math.degrees(a),0),.015)
@ico
def Coin(M):
    disc(M['gold'],1,.26,bev=.07); disc(M['dkbrass'],.8,.05,(0,-.12,0),.01); tor(M['gold'],.82,.05,(0,-.14,0)); sunface(M,.86,-.17,'bolt')
@ico
def Trophy(M):
    lathe(M['gold'],[(0,-.02),(.18,0),(.5,.2),(.68,.55),(.72,.95),(.8,1.05),(.8,1.12),(.68,1.12),(.6,.9),(0,.8)],(0,0,-.05)); cyl(M['brass'],.13,.35,(0,0,-.2)); lathe(M['gold'],[(0,-.55),(.5,-.55),(.52,-.45),(.3,-.38),(.14,-.3),(0,-.3)],(0,0,0)); box(M['woodD'],(1.05,.8,.24),(0,0,-.66))
    for s in(1,-1): tube(M['gold'],[(s*.62,0,.95),(s*1.0,0,1.0),(s*1.12,0,.6),(s*.85,0,.25),(s*.45,0,.18)],.085)
    drop(M['teal'],.17,(0,-.69,.5),(1,.55,1)); tor(M['brass'],.27,.045,(0,-.66,.56),(80,0,0))
@ico
def Medal(M):
    for s in(1,-1): poly(M['red' if s>0 else 'terra'],[(-.24,0),(.24,0),(.24,1.1),(-.24,1.1)],.09,(s*.12,.06*s,.3),(0,s*24,0),.02)
    disc(M['gold'],.72,.2,(0,-.1,-.2),.06); tor(M['brass'],.58,.05,(0,-.21,-.2)); o=poly(M['gold'],star(5,.44,.2),.14,(0,-.24,-.2),bev=.03); ball(M['teal'],.13,(0,-.33,-.2),(1,.6,1))
@ico
def Star(M):
    poly(M['gold'],star(5,1.05,.5),.34,bev=.13,seg=4); poly(M['bolt'],star(5,.62,.3),.14,(0,-.18,0),bev=.05)
@ico
def Crown(M):
    lathe(M['gold'],[(.8,0),(.86,.02),(.86,.22),(.8,.24),(.74,.22),(.74,.02),(.8,0)],(0,0,-.5))
    for i in range(8):
        a=2*pi*i/8; x,y=.8*math.sin(a),-.8*math.cos(a); poly(M['gold'],[(-.3,0),(.3,0),(.2,.3),(0,.78),(-.2,.3)],.1,(x,y,-.32),(0,0,math.degrees(a)),.03); ball(M['red' if i%2 else 'teal'],.12,(x*1.02,y*1.02,.5))
    for i in range(8):
        a=2*pi*i/8; ball(M['teal' if i%2 else 'red'],.09,(.86*math.sin(a),-.86*math.cos(a),-.38),(1,1,1))
@ico
def Lock(M):
    tube(M['brass'],[(-.42,0,0),(-.42,0,.45),(-.36,0,.95),(0,0,1.12),(.36,0,.95),(.42,0,.45),(.42,0,0)],.13); box(M['gold'],(1.35,.5,1.1),(0,0,-.45),bev=.16); box(M['brass'],(1.08,.1,.82),(0,-.25,-.45),bev=.05); disc(M['dark'],.17,.08,(0,-.31,-.36),.01); poly(M['dark'],[(-.07,0),(.07,0),(.13,-.38),(-.13,-.38)],.08,(0,-.31,-.38),bev=.01)
    for x in(-.52,.52):
        for z in(-.86,-.04): ball(M['dkbrass'],.06,(x,-.27,z),(1,.6,1))
@ico
def Checkmark(M):
    poly(M['green'],[(-.95,.05),(-.62,.38),(-.25,.02),(.62,.92),(.97,.6),(-.25,-.68)],.42,bev=.12,seg=4)
@ico
def Warning(M):
    poly(M['brass'],[(-1.08,-.85),(1.08,-.85),(0,1.05)],.3,bev=.14,seg=5); poly(M['bolt'],[(-.8,-.69),(.8,-.69),(0,.73)],.16,(0,-.12,0),bev=.06); poly(M['dark'],[(-.12,.32),(.12,.32),(.07,-.22),(-.07,-.22)],.1,(0,-.22,-.02),bev=.03); ball(M['dark'],.115,(0,-.21,-.42),(1,.5,1))
@ico
def Info(M):
    disc(M['brass'],1,.26,bev=.08); disc(M['tealD'],.8,.12,(0,-.12,0),.03); box(M['white'],(.24,.1,.72),(0,-.22,-.2),bev=.05); box(M['white'],(.42,.1,.13),(0,-.22,-.5),bev=.04); box(M['white'],(.3,.1,.12),(-.07,-.22,.1),bev=.04); ball(M['white'],.16,(0,-.2,.42),(1,.6,1))
@ico
def LocationPin(M):
    lathe(M['red'],[(0,-1.25),(.06,-1.18),(.3,-.6),(.62,-.05),(.72,.3)]+[(.72*math.cos(a),.3+.72*math.sin(a)) for a in [pi/2*i/10 for i in range(1,11)]],(0,0,0)); tor(M['gold'],.36,.08,(0,-.62,.3),(84,0,0)); ball(M['white'],.34,(0,-.52,.3),(1,.55,1)); ball(M['tealD'],.17,(0,-.7,.3),(1,.5,1)); cyl(M['sand'],.55,.12,(0,0,-1.27),bev=.05)
VIEW['LocationPin']=(0,6)
@ico
def Drop(M):
    drop(M['water'],.72,(0,0,-.35)); ball(M['waterL'],.15,(-.3,-.6,-.25),(1,.5,1.7),rot=(0,20,0)); ball(M['waterL'],.07,(-.22,-.66,-.62),(1,.5,1))
@ico
def Splash(M):
    for i in range(9):
        a=2*pi*i/9; r=.62; h=.75+.18*(i%2); tube(M['water'],[(r*.7*math.sin(a),-r*.7*math.cos(a),-.55),(r*math.sin(a),-r*math.cos(a),-.2),(r*1.35*math.sin(a),-r*1.35*math.cos(a),h-.5)],.2,taper=[1.1,.9,.35]); ball(M['waterL'],.1,(r*1.42*math.sin(a),-r*1.42*math.cos(a),h-.32))
    lathe(M['water'],[(0,-.5),(.6,-.52),(1.02,-.6),(1.1,-.68),(1.0,-.74),(0,-.74)]); drop(M['waterL'],.24,(0,0,.55))
@ico
def Cloud(M):
    for x,z,r in((-.62,.0,.42),(-.18,.32,.55),(.4,.2,.48),(.78,-.05,.34),(0,-.05,.5)): ball(M['cloud'],r,(x,0,z+.3),(1,.8,1))
    for x,z,r in((-.5,-.72,.17),(.06,-.88,.2),(.58,-.7,.17)): drop(M['water'],r,(x,-.1,z))
@ico
def Thunderstorm(M):
    for x,z,r in((-.62,.0,.42),(-.18,.32,.55),(.4,.2,.48),(.78,-.05,.34),(0,-.05,.5)): ball(M['storm'],r,(x,0,z+.4),(1,.8,1))
    poly(M['bolt'],[(.1,.45),(-.42,-.4),(-.08,-.4),(-.3,-1.15),(.45,-.15),(.08,-.15),(.38,.45)],.2,(0,-.42,-.1),bev=.05)
    for x in(-.68,.72): drop(M['water'],.13,(x,-.1,-.62))
@ico
def Lighting(M): poly(M['bolt'],[(.12,1.1),(-.72,-.12),(-.1,-.12),(-.38,-1.15),(.72,.26),(.14,.26),(.56,1.1)],.4,bev=.1,seg=4)
@ico
def Leaf(M):
    lathe(M['sand'],[(0,.3),(.25,.28),(.6,.12),(.9,-.1),(.95,-.18),(0,-.18)],(0,0,-.85)); tube(M['leafD'],[(0,0,-.7),(.02,0,-.3),(-.02,0,.05)],.09,taper=[1.2,1,.8]); leafshape(M['leaf'],1.25,.46,(0,0,0),(0,48,8),.28,.09); leafshape(M['leaf'],1.35,.5,(0,-.02,-.02),(0,-40,-8),.28,.09); leafshape(M['leafD'],.7,.24,(0,.05,.02),(-8,4,0),.1,.07)
@ico
def Diamond(M):
    gem(M['teal'],1.0,1.5,(0,0,0),(18,0,10)); 
    for x,z,s in((.95,.75,.2),(-.98,.5,.13)): poly(M['white'],star(4,s,s*.28),.05,(x,-.7,z),bev=.01)
VIEW['Diamond']=(-10,18)
@ico
def Crystal(M):
    crystal(M['teal'],.36,1.75,(0,0,-.85),(0,0,0)); crystal(M['purple'],.27,1.25,(.32,-.1,-.8),(6,26,0)); crystal(M['purple'],.24,1.05,(-.34,-.1,-.8),(8,-28,0)); crystal(M['bolt'],.2,.75,(.1,-.38,-.8),(28,8,0)); lathe(M['stoneD'],[(0,.22),(.5,.18),(.8,0),(.85,-.15),(0,-.15)],(0,0,-.9))
@ico
def Gift(M):
    box(M['terra'],(1.4,1.4,1.05),(0,0,-.35),(0,0,28),.08); box(M['red'],(1.58,1.58,.34),(0,0,.28),(0,0,28),.07)
    for r in(28,118): box(M['gold'],(.3,1.62,1.06),(0,0,-.35),(0,0,r),.02); box(M['gold'],(.3,1.64,.38),(0,0,.28),(0,0,r),.03)
    for s in(1,-1): tor(M['gold'],.3,.1,(s*.3,-.05,.72),(90,s*30,0),(1.25,.8,1))
    ball(M['teal'],.17,(0,-.12,.62))
VIEW['Gift']=(-8,22)
@ico
def Clock(M):
    for z in(-.98,.98): cyl(M['brass'],.72,.2,(0,0,z),bev=.06)
    for i in range(4):
        a=pi/4+pi/2*i; cyl(M['wood'],.075,1.85,(.6*math.cos(a),.6*math.sin(a),0),bev=.01)
    G=[(.0,-.86),(.5,-.84),(.52,-.6),(.36,-.25),(.08,0),(.36,.25),(.52,.6),(.5,.84),(0,.86)]; lathe(M['glass'],G)
    lathe(M['bolt'],[(0,-.82),(.46,-.8),(.44,-.6),(.2,-.38),(0,-.32)]); lathe(M['bolt'],[(0,.05),(.1,.1),(.32,.3),(.4,.5),(0,.42)]); cyl(M['bolt'],.035,.5,(0,0,-.15),bev=0)
@ico
def Settings(M):
    n=8; pts=[]
    for i in range(n):
        for da,r in((-15,.78),(-10,1.05),(10,1.05),(15,.78)): a=math.radians(360*i/n+da); pts.append((r*math.sin(a),r*math.cos(a)))
    poly(M['brass'],pts,.4,bev=.07); tor(M['gold'],.56,.09,(0,-.2,0)); disc(M['dkbrass'],.5,.44,bev=.02); ball(M['teal'],.33,(0,-.2,0),(1,.55,1)); tor(M['gold'],.34,.05,(0,-.26,0))
@ico
def Player(M):
    lathe(M['terra'],[(0,-.5),(.5,-.52),(.9,-.8),(1.05,-1.2),(0,-1.2)]); tor(M['cloth'],.5,.2,(0,0,-.62),(-6,0,0)); ball(M['skin'],.68,(0,0,0),(1,.92,1))
    for s in(1,-1): ball(M['dark'],.09,(s*.25,-.6,.0),(1,.5,1.35)); ball(M['white'],.03,(s*.25-.02,-.66,.05)); ball(M['terra'],.1,(s*.42,-.5,-.17),(1,.3,.6))
    tube(M['dark'],[(-.15,-.6,-.2),(0,-.645,-.28),(.15,-.6,-.2)],.032)
    for z,r,t in((.36,.6,7),(.58,.54,-6),(.78,.4,5)): tor(M['cloth'],r,.21,(0,.02,z),(4,t,0))
    ball(M['cloth'],.5,(0,0,.68),(1,1,.75)); gem(M['teal'],.17,.2,(0,-.86,.42),(84,0,0),6); tor(M['gold'],.18,.045,(0,-.83,.42),(84,0,0))
VIEW['Player']=(-10,6)
@ico
def House(M):   # the market tent
    n=8
    for i in range(n):
        a0,a1=2*pi*i/n+pi/8,2*pi*(i+1)/n+pi/8; me=bpy.data.meshes.new('t'); P=lambda a,r,z:(r*math.sin(a),-r*math.cos(a),z)
        v=[(0,0,1.15),P(a0,.55,.55),P(a1,.55,.55),P(a0,1.12,.12),P(a1,1.12,.12),P(a0,1.12,-.12),P((a0+a1)/2,1.13,-.26),P(a1,1.12,-.12)]
        me.from_pydata(v,[],[(0,1,2),(1,3,4,2),(3,5,6,7,4)]); me.update(); o=bpy.data.objects.new('t',me); bpy.context.collection.objects.link(o); fin(o,M['red' if i%2 else 'cloth'],0,smooth=False); s=o.modifiers.new('s','SOLIDIFY'); s.thickness=.07
        a=a0; cyl(M['wood'],.06,1.1,(1.02*math.sin(a),-1.02*math.cos(a),-.42),bev=.01)
        if i not in(0,7): 
            x,y=(math.sin((a0+a1)/2)*.93,-math.cos((a0+a1)/2)*.93); box(M['cloth' if i%2 else 'paper'],(.78,.05,.95),(x,y,-.45),(0,0,math.degrees((a0+a1)/2)),.01)
    ball(M['gold'],.13,(0,0,1.22)); cyl(M['sand'],1.25,.1,(0,0,-.98),bev=.04); box(M['wood'],(.7,.35,.4),(0,-.35,-.75),bev=.04)
VIEW['House']=(-6,16)
@ico
def Calendar(M):
    box(M['stone'],(1.75,.3,1.75),(0,0,-.1),bev=.1); box(M['terra'],(1.75,.34,.48),(0,0,.58),bev=.09)
    for x in(-.45,.45): tube(M['gold'],[(x,-.2,.6),(x,-.25,.95),(x,.1,1.0),(x,.2,.7)],.075)
    disc(M['gold'],.27,.1,(0,-.18,-.33),.03)
    for i in range(8): a=2*pi*i/8; poly(M['gold'],[(-.08,0),(.08,0),(0,.2)],.08,(.35*math.sin(a),-.18,-.33+.35*math.cos(a)),(0,math.degrees(a),0),.012)
@ico
def Book(M):   # the Restorer's Journal
    box(M['bookD'],(1.5,.46,1.95),(0,0,0),bev=.07); box(M['paper'],(1.42,.34,1.82),(.08,0,0),bev=.02); box(M['bookL'],(1.55,.12,1.98),(0,-.23,0),bev=.05); box(M['bookL'],(1.55,.12,1.98),(0,.23,0),bev=.05); cyl(M['bookD'],.29,1.98,(-.74,0,0),bev=.05)
    for z in(-.7,.7): cyl(M['gold'],.305,.12,(-.74,0,z),bev=.02)
    for x in(.62,):
        for z in(-.86,.86): poly(M['gold'],[(.17,-.17*(1 if z>0 else -1)),(.17,.14*(1 if z>0 else -1)),(-.2,.14*(1 if z>0 else -1))],.06,(x,-.3,z),bev=.015)
    tor(M['gold'],.42,.055,(.05,-.3,.08)); leafshape(M['leaf'],.55,.2,(.05,-.34,-.12),(0,38,0),.05,.06); leafshape(M['leaf'],.6,.22,(.05,-.34,-.12),(0,-32,0),.05,.06); tube(M['leafD'],[(.05,-.33,-.3),(.05,-.34,-.05)],.045)
    poly(M['red'],[(-.1,0),(.1,0),(.1,-.6),(0,-.48),(-.1,-.6)],.05,(.42,-.05,-.9),bev=.01)
VIEW['Book']=(-26,14)
@ico
def Scroll(M):
    box(M['paper'],(1.3,.08,1.5),(0,0,0),bev=.02)
    for z in(.78,-.78): cyl(M['paper'],.21,1.42,(0,.0,z),(0,90,0),.03); cyl(M['wood'],.09,1.85,(0,0,z),(0,90,0),.02); [ball(M['gold'],.13,(s*.95,0,z)) for s in(1,-1)]
    for z,w in((.38,.85),(.18,.95),(-.02,.7)): box(M['ink'],(w,.04,.07),(0,-.05,z),bev=.01)
    disc(M['red'],.24,.1,(.25,-.1,-.36),.04); poly(M['gold'],star(5,.13,.06),.04,(.25,-.16,-.36),bev=.008)
@ico
def Rocket(M):   # refills itself: a water jar with a stream
    lathe(M['terra'],[(0,-.95),(.42,-.95),(.72,-.45),(.78,-.05),(.6,.4),(.34,.58),(.32,.78),(.46,.92),(.4,.95),(.26,.8),(0,.75)],(-.12,0,0),(0,20,0)); tor(M['gold'],.75,.05,(-.1,0,-.1),(0,20,0)); tor(M['gold'],.36,.06,(.1,0,.58),(0,20,0))
    for s in(-1,): tube(M['terra'],[(-.15,0,.75),(-.75,0,.8),(-.95,0,.35),(-.75,0,.02)],.09)
    tube(M['water'],[(.25,0,.85),(.7,0,.98),(.98,0,.6),(1.02,0,-.2),(1.0,0,-.7)],.16,taper=[1,1,.95,.8,.6]); ball(M['waterL'],.13,(.8,-.1,-.85)); ball(M['water'],.17,(1.08,-.05,-.88))
@ico
def Upgrade(M):
    poly(M['gold'],[(0,1.12),(.98,.12),(.44,.12),(.44,-.4),(-.44,-.4),(-.44,.12),(-.98,.12)],.3,bev=.08); poly(M['green'],[(0,.86),(.62,.24),(.3,.24),(.3,-.26),(-.3,-.26),(-.3,.24),(-.62,.24)],.18,(0,-.12,0),bev=.04); box(M['gold'],(.88,.3,.2),(0,0,-.66),bev=.06); box(M['gold'],(.88,.3,.16),(0,0,-.98),bev=.05)
@ico
def Teleporter(M):
    disc(M['portal'],.68,.1,(0,.05,.12),.01); box(M['portal'],(1.36,.1,.95),(0,.05,-.4),bev=.01); tor(M['waterL'],.36,.05,(0,-.02,.05)); tor(M['tealD'],.55,.04,(0,-.02,.0))
    for i in range(7): a=math.radians(-90+30*i); box(M['stone' if i%2 else 'stoneD'],(.44,.5,.36),(.88*math.sin(a),0,.12+.88*math.cos(a)),(0,math.degrees(a),0),.05)
    for s in(1,-1): [box(M['stone' if k else 'stoneD'],(.38,.52,.46),(s*.88,0,-.28-.46*k),bev=.05) for k in(0,1)]
    box(M['stoneD'],(2.35,.7,.2),(0,0,-1.03),bev=.05); gem(M['teal'],.18,.25,(0,-.3,1.0),(80,0,0),6)
@ico
def ShoppingCart(M):   # the merchant's coin pouch
    lathe(M['leather'],[(0,-.9),(.5,-.9),(.85,-.6),(.92,-.2),(.75,.2),(.42,.48),(.32,.58),(.45,.8),(.6,.95),(.5,.95),(.3,.75),(0,.7)]); tor(M['gold'],.37,.085,(0,0,.56),(0,0,0)); tube(M['gold'],[(.2,-.33,.55),(.35,-.55,.3),(.25,-.75,.05)],.045); ball(M['red'],.09,(.25,-.78,0)); disc(M['gold'],.36,.1,(0,-.87,-.25),.03,rot=(84,0,0)); poly(M['dkbrass'],star(8,.2,.12),.05,(0,-.94,-.24),bev=.01)
    for x,y,z,r in((-.75,-.6,-.82,(12,0,0)),(.72,-.65,-.8,(-8,10,0)),(.95,-.3,-.7,(70,20,30))): cyl(M['gold'],.32,.12,(x,y,z),r,.03)
@ico
def Chest(M):
    box(M['wood'],(1.8,1.1,.85),(0,0,-.45),bev=.05); poly(M['wood'],[(.54*math.cos(pi*i/20),.54*math.sin(pi*i/20)) for i in range(21)],1.8,(0,0,0),(0,0,90),.03)
    for x in(-.72,0,.72): box(M['gold'],(.2,1.18,.88),(x,0,-.45),bev=.03); cyl(M['gold'],.595,.2,(x,0,.02),(0,90,0),.03)
    box(M['gold'],(1.86,1.16,.13),(0,0,-.03),bev=.03); box(M['brass'],(.42,.12,.46),(0,-.6,-.12),bev=.05); drop(M['teal'],.1,(0,-.68,-.16),(1,.5,1))
VIEW['Chest']=(-24,20)
@ico
def Tree(M):   # a palm
    tube(M['wood'],[(.1,0,-1.1),(-.05,0,-.5),(-.02,0,.1),(.12,0,.55)],.17,taper=[1.25,1,.85,.7])
    for i in range(9): leafshape(M['leaf' if i%2 else 'leafD'],1.2,.25,(.12,0,.52),(0,70 if i%2 else 50,40*i+12),.55,.07)
    for i in range(5): leafshape(M['leaf'],.85,.2,(.12,0,.58),(0,26,72*i),.4,.07)
    for x,y in((-.02,-.18),(.25,-.16),(.12,.12)): ball(M['terra'],.13,(x,y,.45))
    lathe(M['sand'],[(0,.22),(.4,.18),(.8,0),(.82,-.08),(0,-.08)],(.08,0,-1.12))
VIEW['Tree']=(-10,10)
@ico
def Colosseum(M):
    for lev,(R,z,h) in enumerate(((1.1,-.55,.55),(1.02,.02,.5))):
        n=14
        for i in range(n):
            a=2*pi*i/n
            if lev==1 and i in(1,2,3): continue
            x,y=R*math.sin(a),-R*math.cos(a)*.8; box(M['stone'],(.2,.26,h),(x,y,z),(0,0,math.degrees(a)),.03)
        lathe(M['stoneD' if lev==0 else 'stone'],[(R-.16,-.07),(R+.16,-.07),(R+.16,.07),(R-.16,.07),(R-.16,-.07)],(0,0,z+h/2+.04),s=(1,.8,1)) if lev==0 else None
        lathe(M['dark'],[(R-.12,-h/2),(R-.12,h/2)],(0,0,z),s=(1,.8,1)) if lev==0 else None
    for i in range(14):
        if i in(0,1,2,3): continue
        a=2*pi*(i+.5)/14; box(M['stone'],(.52,.3,.14),(1.02*math.sin(a),-1.02*math.cos(a)*.8,.32),(0,0,math.degrees(a)),.03)
    lathe(M['sand'],[(0,.0),(1.35,0),(1.35,-.12),(0,-.12)],(0,0,-.84),s=(1,.8,1))
VIEW['Colosseum']=(-10,24)
@ico
def Ruins(M):
    for x,h in((-.72,1.7),(.0,1.15),(.72,.7)):
        cyl(M['stone'],.23,h,(x,0,-.85+h/2),bev=.02,n=12); box(M['stoneD'],(.62,.62,.16),(x,0,-.87),bev=.03)
        if h>1: box(M['stoneD'],(.6,.6,.17),(x,0,-.85+h+.06),bev=.03)
    box(M['stone'],(1.2,.55,.25),(-.55,0,1.08),(0,3,0),.04); lathe(M['sand'],[(0,.05),(1.2,0),(1.25,-.1),(0,-.1)],(0,0,-.98),s=(1,.65,1)); box(M['stoneD'],(.4,.35,.3),(.95,-.35,-.8),(10,20,30),.05); leafshape(M['leaf'],.55,.16,(.25,-.4,-.95),(10,30,0),.2,.06); leafshape(M['leaf'],.5,.15,(.25,-.4,-.95),(10,-30,0),.2,.06)
@ico
def Sun(M):
    ball(M['bolt'],.62,(0,0,0),(1,.45,1))
    for i in range(12): a=2*pi*i/12; L=.42 if i%2 else .58; poly(M['gold'],[(-.15,0),(.15,0),(0,L)],.18,(.66*math.sin(a),0,.66*math.cos(a)),(0,math.degrees(a),0),.04)
@ico
def Spring(M):   # a hidden basin
    lathe(M['stone'],[(0,-.5),(.8,-.5),(1.05,-.2),(1.12,.05),(.95,.1),(.8,-.1),(0,-.2)]); lathe(M['water'],[(0,.0),(.88,.0),(.88,-.05)])
    for i in range(7): a=2*pi*i/7+.3; box(M['stoneD'],(.42,.3,.34),(1.05*math.sin(a),-1.05*math.cos(a),-.02),(0,8,math.degrees(a)),.08)
    drop(M['waterL'],.26,(0,0,.45)); tor(M['waterL'],.42,.035,(0,0,.02),(0,0,0)); leafshape(M['leaf'],.8,.2,(-.85,.3,.05),(0,-20,0),.25,.06); leafshape(M['leafD'],.7,.18,(-.8,.3,.05),(0,15,0),.25,.06); leafshape(M['leaf'],.65,.18,(.88,.25,.05),(0,25,0),.25,.06)
VIEW['Spring']=(-10,26)
@ico
def Cactus(M):   # a potted saguaro in flower: the desert coming back to life
    import kit
    g=mat('cact','#5fcf3e',.42,coat=.35,col2='#45b02f',scale=2); gd=mat('cactD','#2c8a34',.5,coat=.2); sp=mat('spine','#fff3c4',.5)
    def col(r,h,at,n=11):
        pr=[(0,0),(r*.86,0),(r*.98,h*.12),(r,h*.5),(r*.97,h-r*.75)]+[(r*.97*math.cos(a),h-r*.75+r*.75*math.sin(a)) for a in [pi/2*i/7 for i in range(1,7)]]+[(0,h)]
        o=lathe(g,pr,at,n=n*8)
        for v in o.data.vertices:
            a=math.atan2(v.co.y,v.co.x); q=math.hypot(v.co.x,v.co.y); k_=1-.13*(.5-.5*math.cos(a*n))**.7; v.co.x*=k_; v.co.y*=k_
        o.modifiers.clear()
        for k in range(n):
            a=2*pi*k/n
            if math.sin(a)>.25: continue
            for j in range(int(h/.27)):
                z=.2+j*.27
                if z<h-r*.55: ball(sp,.034,(at[0]+r*1.0*math.cos(a),at[1]+r*1.0*math.sin(a),at[2]+z),sub=2)
    col(.46,2.05,(0,0,-.62))
    for s,z,h,x in((-1,.12,.85,.86),(1,.42,.72,.82)):
        tube(g,[(s*.2,0,z),(s*.62,0,z-.02),(s*x,0,z+.08),(s*x,0,z+.36)],.235); col(.25,h,(s*x,0,z+.16),9)
    def flower(at,r):
        for i in range(7): a=2*pi*i/7; leafshape(mat('petal','#ff5f9e',.45,coat=.3,col2='#f23f86',scale=3),r,r*.36,at,(0,58,math.degrees(a)),-.25,.05)
        for i in range(5): a=2*pi*i/5+.4; leafshape(mat('petal2','#ff9cc6',.45,coat=.3),r*.75,r*.28,(at[0],at[1],at[2]+.02),(0,30,math.degrees(a)),-.2,.05)
        ball(M['bolt'],r*.24,(at[0],at[1],at[2]+r*.22))
    flower((0,0,1.42),.46); flower((-.86,0,1.12),.27)
    lathe(M['terra'],[(0,-1.32),(.52,-1.32),(.74,-.62),(.86,-.62),(.88,-.42),(.72,-.40),(.68,-.56),(0,-.56)]); tor(M['gold'],.67,.05,(0,0,-.92),(0,0,0)); lathe(M['sand'],[(0,-.44),(.4,-.46),(.74,-.52)])
VIEW['Cactus']=(-14,12)
if __name__=='__main__':
    a=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
    res,spp=int(a[0]),int(a[1])
    for k in (a[2:] or I):
        co=setup(res,spp); I[k](mats()); frame(co,*VIEW.get(k,(-16,14))); bpy.context.scene.render.filepath=f'/home/claude/icons/out/{k}.png'; bpy.ops.render.render(write_still=True); print('OK',k,flush=True)
