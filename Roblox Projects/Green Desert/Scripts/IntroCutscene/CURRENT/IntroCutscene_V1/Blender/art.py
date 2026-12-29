from lib import *
def leafshape(p,ang,L,w,tip=.35,n=9):
    """a feather or petal outline from p along ang (x-z plane)"""
    d=Vector((math.cos(ang),math.sin(ang))); s=Vector((-d.y,d.x)); o=[]
    prof=lambda t: w*min(1,(t/.16)**.6 if t<.16 else 1)*(1 if t<1-tip else math.sqrt(max(0,1-((t-1+tip)/tip)**2)))
    ts=[i/n for i in range(n+1)]
    for t in ts: q=Vector(p)+d*L*t+s*(prof(t)+.004); o.append((q.x,q.y))
    for t in ts[::-1]: q=Vector(p)+d*L*t-s*(prof(t)+.004); o.append((q.x,q.y))
    return o
def wings(c,k,m=gold,arm=gold2,accent=None):
    for d in (-1,1):
        A=bez((.38,0,0),(.78,0,-.12),(.78,0,.5),(.62,0,1.12),40)
        def at(t): q=A[min(40,int(t*40))]; return q
        n=9
        for i in range(n):
            t=.06+.88*i/(n-1); q=at(t); ang=math.radians(-48+122*(i/(n-1))**.9); L=(.46+.30*math.sin(math.pi*min(1,.15+.75*i/(n-1))))*k
            pts=leafshape((q.x*k,q.z*k),ang,L,.128*k,.24); slab([(c[0]+d*x,c[2]+z) for x,z in (pts if d>0 else pts[::-1])],c[1]+.035*k-.006*i*k,.07*k,m,.018*k)
        for i in range(7):
            t=.1+.62*i/6; q=at(t); ang=math.radians(-58+110*i/6); pts=leafshape((q.x*k,q.z*k),ang,.33*k,.092*k,.3); slab([(c[0]+d*x,c[2]+z) for x,z in (pts if d>0 else pts[::-1])],c[1]-.03*k,.07*k,accent or m,.016*k)
        sweep([(c[0]+d*q.x*k,c[1]-.05*k,c[2]+q.z*k) for q in A],lambda t:(.075*(1-.72*t)+.012)*k,arm)
def beetle(c,k,shell,rim,dep=.24,leg=None,relief=False,seam=None):
    X=lambda x,y,z:(c[0]+x*k,c[1]+y*k,c[2]+z*k); leg=leg or rim; Y=lambda y:y*(.5 if relief else 1)
    ball(X(0,0,-.05),(.40*k,dep*.72*k,.56*k),rim)
    for d in (-1,1):
        def el(XX,d=d):
            x,y,z=XX; e=ell(XX,X(0,0,-.13),(.385*k,(dep+.04)*k,.47*k)); return np.maximum(np.maximum(e,.016*k-d*(x-c[0])),(z-c[2])-.115*k)
        soft(el,X(-.45,-.4,-.7),X(.45,.4,.2),shell,res=.014*k)
        def th(XX,d=d):
            x,y,z=XX; e=ell(XX,X(0,0,.17),(.35*k,(dep+.02)*k,.29*k)); return np.maximum(np.maximum(e,.012*k-d*(x-c[0])),.145*k-(z-c[2]))
        soft(th,X(-.45,-.4,.1),X(.45,.4,.55),shell,res=.014*k)
        ball(X(d*.155,-.09*(.5 if relief else 1),.52),(.055*k,)*3,seam or rim,3)
        sweep(bez(X(d*.26,0,.34),X(d*.5,0,.42),X(d*.44,0,.62),X(d*.27,0,.80)),lambda t:(.052-.014*t)*k,leg); ball(X(d*.27,0,.81),.05*k,leg,2)
        sweep(bez(X(d*.34,0,.02),X(d*.56,0,.06),X(d*.60,0,-.06),X(d*.52,0,-.18)),.04*k,leg)
        sweep(bez(X(d*.32,0,-.32),X(d*.60,0,-.34),X(d*.56,0,-.58),X(d*.40,0,-.70)),.045*k,leg); ball(X(d*.40,-.02,-.71),.055*k,leg,2)
    ball(X(0,-.02,.49),(.155*k,dep*.62*k,.13*k),rim if not relief else shell); ball(X(0,-dep*.98,.125),(.05*k,.05*k,.065*k),seam or rim,3)

def clay_jar():
    pr=[(0,0),(.34,0),(.38,.04),(.36,.1),(.42,.2),(.62,.5),(.76,.85),(.80,1.12),(.77,1.35),(.66,1.6),(.50,1.76),(.42,1.86),(.41,1.98),(.45,2.1),(.56,2.14),(.58,2.2),(.56,2.27),(.46,2.28),(.42,2.22),(.36,2.0),(.3,1.8),(0,1.75)]
    P0=[Vector((r,0,z)) for r,z in pr]; q=[]
    for i in range(len(P0)-1):
        a,b,c,d=P0[max(i-1,0)],P0[i],P0[i+1],P0[min(i+2,len(P0)-1)]
        for j in range(4): t=j/4; v=.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3); q.append((max(0,v.x),v.z))
    lathe(q+[pr[-1]],clay,72)
    R=lambda z:np.interp(z,[p[1] for p in pr[:12]],[p[0] for p in pr[:12]])
    for z in (.93,.99,1.36,1.42): sweep(hring((0,0,z),R(z)+.004,R(z)+.004,72),.021,clay if z in(.93,1.42) else clayD,True)
    N=14
    for i in range(N):
        for w,(z0,z1) in ((0,(1.06,1.31)),(.5,(1.31,1.06))):
            pts=[]
            for j in range(9): t=j/8; a=(i+w+t*.5)/N*TAU; z=z0+(z1-z0)*t; pts.append(((R(z)+.004)*math.cos(a),(R(z)+.004)*math.sin(a),z))
            sweep(pts,.02,clayD,seed=Vector((0,0,1)))
        a=(i+.5)/N*TAU; z=1.13; ball(((R(z))*math.cos(a),(R(z))*math.sin(a),z),.034,clayD,2)
    for d in (-1,1): sweep(bez((d*.44,0,1.98),(d*.78,0,2.12),(d*1.08,0,1.78),(d*.72,0,1.33),24),lambda t:.082+.02*abs(2*t-1)**3,clay,n=14)
def papyrus():
    n=0; T=3.1*TAU; sp=lambda a:.10+.30*a/T; K=150; L=1.75; v=[];f=[]; W=26
    for i in range(K+1):
        a=T*i/K; r=sp(a); 
        for j in range(W+1):
            t=j/W; y=-L/2+L*t; rag=(.05*noise.noise(Vector((a*1.2,3,0)))+.035*noise.noise(Vector((a*5,1,0))))*(max(0,(t-.85)/.15)+.35*max(0,(.1-t)/.1)); rr=r*(1+.035*noise.noise(Vector((math.cos(a),math.sin(a),y*2)))); v.append((rr*math.cos(a),y+rag*2.2,rr*math.sin(a)))
    for i in range(K):
        for j in range(W): a=i*(W+1)+j; f.append((a,a+1,a+W+2,a+W+1))
    o=raw(v,f,paper); d=o.modifiers.new('t','SOLIDIFY'); d.thickness=.03; o.modifiers.move(len(o.modifiers)-1,0)
    lathe([(0,-.8),(.1,-.8),(.1,.78),(0,.78)],paperD,24); move([P[-1]],Matrix.Rotation(math.pi/2,4,'X'))
    for y in (-.12,.0,.12): sweep([(.425*math.cos(i/40*TAU),y+.02*math.sin(i/40*TAU*2),.425*math.sin(i/40*TAU)) for i in range(40)],.052,cord,True)
    ball((.14,-.02,-.43),(.1,.12,.09),cord,3)
    move(P,Matrix.Translation((0,.05,.84))@Matrix.Rotation(math.radians(-27),4,'Y')@Matrix.Rotation(math.radians(-68),4,'Z'))
    for a,b,c,d in (((.12,-.4,.62),(.3,-.6,.6),(.5,-.6,.2),(.62,-.72,.1)),((.1,-.4,.6),(.1,-.65,.45),(.2,-.7,.2),(.05,-.8,.05)),((.14,-.4,.62),(.5,-.5,.75),(.62,-.6,.5),(.3,-.55,.45))): sweep(bez(a,b,c,d),lambda t:.05-.012*t,cord,flat=.5)
    for s in(-1,1): sweep([(.30,s*.46,.02),(.52,0,.40),(.66,-s*.30,.66)],.055,cord)
def scarab_stone():
    def d(X):
        x,y,z=X; e=np.sqrt((x/.86)**2+((z-1.14)/1.14)**2); q=(e-1)*.86; n=.02*np.sin(x*9+z*5)*np.sin(z*11-x*4); b=extrude(q+n,y,.2,.09); r=extrude(np.abs(q+.10)-.05,y,.245,.04); 
        b=su(b,r,.03)
        for (ax,az),(bx,bz) in (((0,2.24),(.02,2.02)),((.82,1.2),(.70,1.12)),((-.8,.95),(-.66,.9)),((0,.04),(.0,.24)),((.55,.3),(.45,.42)),((-.62,1.9),(-.5,1.78)),((.6,1.9),(.52,1.76))): b=np.maximum(b,-cap(X,(ax,-.24,az),(bx,-.24,bz),.022))
        return b
    soft(d,(-.98,-.3,-.05),(.98,.3,2.4),stoneD)
    beetle((0,-.19,1.14),1.12,stone,stone,.2,relief=True)
def ankh():
    loop=[(.0,1.38),(-.17,1.55),(-.34,1.86),(-.33,2.14),(-.18,2.34),(0,2.40),(.18,2.34),(.33,2.14),(.34,1.86),(.17,1.55)]
    q=[]; n=len(loop)
    for i in range(n):
        a,b,c,e=[Vector(loop[(i+k)%n]) for k in(-1,0,1,2)]
        for j in range(6): t=j/6; q.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-e)*t*t+(3*b-a-3*c+e)*t**3))
    loop=[(p.x,p.y) for p in q]
    arm=[(0,1.25),(.24,1.27),(.78,1.13),(.80,1.60),(.24,1.47),(0,1.49),(-.24,1.47),(-.80,1.60),(-.78,1.13),(-.24,1.27)]; stem=[(-.13,1.36),(-.30,.02),(.30,.02),(.13,1.36)]
    def two(x,z): 
        a=np.abs(poly2(x,z,loop))-.135; b=np.minimum(poly2(x,z,arm),poly2(x,z,stem)); return a,b
    def d(X):
        x,y,z=X; a,b=two(x,z); s=np.minimum(a,b); rim=np.maximum(s,-(s+.058)); g=.006*np.sin(z*23+x*9)*np.sin(x*17); return np.minimum(extrude(s,y,.115+g,.02),extrude(rim,y,.155,.025))
    def col(x,y,z): a,b=two(x,z); s=np.minimum(a,b); return np.where((s<-.07)&(np.abs(y)<.135),1,0)
    soft(d,(-.95,-.25,-.05),(.95,.25,2.62),mat('ank',None,.36,.4,.18,5,bump=.4),(('b8762f','70400f'),col),res=.014)
    for y in (-1,1): ball((0,y*.13,1.37),(.17,.11,.17),gold); sweep(ringpts((0,y*.15,1.37),.17,.17),.03,bronze,True)
    for z in (.34,.52): slab([(-.12,z),(0,z-.1),(.12,z),(0,z+.05)],-.125,.03,bronze,.005)
def cat():
    def d(X):
        b=join(.12,ell(X,(0,.26,.52),(.42,.50,.50)),cap(X,(0,-.10,1.22),(0,.14,.62),.25,.36),cap(X,(0,-.14,1.30),(0,-.15,1.72),.20,.165)); 
        for s in(-1,1): b=join(.07,b,ell(X,(s*.33,.16,.42),(.17,.40,.37)),cap(X,(s*.16,-.24,1.08),(s*.165,-.42,.14),.135,.085),ell(X,(s*.165,-.50,.075),(.105,.16,.085)),cap(X,(s*.38,-.34,.08),(s*.38,.1,.09),.085,.1))
        h=join(.07,ell(X,(0,-.20,1.94),(.235,.235,.205)),ell(X,(0,-.40,1.86),(.125,.13,.085)),cap(X,(0,-.30,2.0),(0,-.50,1.90),.06,.045)); 
        for s in(-1,1): 
            e=cap(X,(s*.15,-.16,2.05),(s*.185,-.11,2.46),.125,.012,1,.62); e=np.maximum(e,-cap(X,(s*.155,-.27,2.07),(s*.187,-.17,2.40),.085,.008,1,.7)); h=join(.045,h,e)
        t=cap(X,(.05,.72,.12),(.42,.66,.08),.085,.08); t=su(t,cap(X,(.42,.66,.08),(.62,.25,.08),.08,.075),.05); t=su(t,cap(X,(.62,.25,.08),(.58,-.12,.08),.075,.055),.05)
        return join(.06,b,h,t)
    def col(x,y,z):
        c=np.zeros_like(x)
        for s in(-1,1): c=np.where((np.sqrt(((x-s*.17)/.075)**2+((z-2.2)/.17)**2)<1)&(y<-.16),1,c)
        c=np.where((np.abs(x)<.016+.05*np.clip(z-2.0,0,.1)*8*(np.abs(np.sin(z*60))>.4))&(y<-.3)&(z>2.0)&(z<2.13),1,c); return c
    soft(d,(-.62,-.75,-.03),(.75,.9,2.52),mat('catm',None,.2,.05,.12,4,wear=.55),(('24252e','c98a2a'),col))
    for s in(-1,1): ball((s*.105,-.395,1.975),(.052,.03,.036),eyey,3); ball((s*.105,-.42,1.975),(.016,.014,.032),kohl,2); sweep(ringpts((s*.105,-.39,1.975),.058,.042,24),.011,kohl,True)
    ball((0,-.535,1.875),(.035,.022,.022),kohl,2)
    for s in(-1,1):
        for i in(-1,0,1): sweep([(s*.165+i*.045,-.655+.01*abs(i),.03),(s*.165+i*.045,-.60,.115)],.008,kohl)
    sl=lambda r,z,y0=-.12:[(r*math.cos(i/56*TAU),y0+r*math.sin(i/56*TAU),z+.07*math.sin(i/56*TAU)) for i in range(56)]
    sweep(sl(.20,1.60),.034,gold,True); sweep(sl(.265,1.42),.036,gold,True)
    a,b=sl(.215,1.575),sl(.265,1.44); raw(a+b,[(i,(i+1)%56,56+(i+1)%56,56+i) for i in range(56)],gold2)
    for i in range(0,56,2): sweep([Vector(a[i]),Vector(b[i])],.013,gold)
    ball((0,-.415,1.27),(.10,.045,.10),gold); sweep(ringpts((0,-.43,1.27),.10,.10,30),.02,gold2,True); ball((0,-.46,1.27),.04,gold,3); sweep([(0,-.40,1.17),(0,-.42,1.08)],lambda t:.03*(1-t)+.006,gold)
    move(P,Matrix.Translation((0,-.02,0))@Matrix.Rotation(math.radians(32),4,'Z'))
def eye():
    sweep(ringpts((0,0,2.30),.17,.17,36),.062,gold,True); lathe([(0,0),(.13,0),(.15,.05),(.10,.13),(0,.13)],gold,24,(0,0,2.02))
    up=lambda x,h,z:z+h*(1-(abs(x)/1.0)**1.7)
    xs=[-1+i/20 for i in range(41)]
    top=[(x,up(x,.50,1.62)+(.10*max(0,abs(x)-.8)/.2)) for x in xs]; low=[(x,up(x,.42,1.40)) for x in xs]
    slab([(x,z) for x,z in top]+[(x,z) for x,z in low[::-1]],.02,.16,lapis,.01)
    for L,r in ((top,.075),(low,.06)): sweep([(x,-.03,z) for x,z in L],r,gold,flat=1.35)
    for d in(-1,1): sweep([(d*1.0,-.03,1.36),(d*1.0,-.03,1.74)],.066,gold,flat=1.35); sweep([(d*1.0,-.02,1.40),(d*.99,-.02,1.05)],.06,gold,flat=1.35)
    eU=[(x*.92,1.18+.36*(1-abs(x)**2)) for x in xs]; eL=[(x*.92,1.18-.27*(1-abs(x)**2)) for x in xs]
    slab(eU+eL[::-1],.03,.12,white,.01)
    sweep([(x,-.05,z) for x,z in eU],.05,gold,flat=1.3); sweep([(x*1.07,-.05,z-.03) for x,z in eL],.066,gold,flat=1.3)
    for d in(-1,1): slab([(d*.9,1.18),(d*1.0,1.38),(d*.55,1.44)][::d],.02,.12,lapis,.005); slab([(d*.9,1.16),(d*1.0,1.02),(d*.6,1.0)][::d],.02,.12,lapis,.005)
    ball((0,-.05,1.20),(.27,.13,.27),irisD); ball((0,-.10,1.20),(.215,.13,.215),iris); ball((0,-.17,1.20),(.10,.085,.10),kohl); ball((-.08,-.235,1.29),(.04,.02,.035),shine,2)
    sp=[(-.02,.92)]; curl=bez((.10,0,.93),(-.18,0,.62),(-.42,0,.42),(-.72,0,.42),14)+[Vector((-.72+(.30-.21*t)*math.sin(t*5.6+0)*-1,0,.42+.30-.05*t-(.30-.21*t)*math.cos(t*5.6))) for t in [i/26 for i in range(1,27)]]
    sweep([(p.x,-.03,p.z) for p in curl],lambda t:.082-.03*t,gold,flat=1.2,n=14)
    slab([(.22,.95),(.62,.95),(.60,.06),(.30,.06)],.0,.17,gold,.03); slab([(.33,.93),(.53,.93),(.52,.17),(.37,.17)],-.03,.17,lapis,.01)
    slab([(.62,.93),(.80,.93),(1.0,.62),(.90,.56)],.0,.12,gold,.02); ball((.96,-.01,.56),(.08,.06,.08),gold,3)
    sweep(bez((-.35,.12,.02),(-.1,.16,.02),(.05,.10,.5),(.1,.05,.95)),.055,gold2)
def golden_scarab():
    beetle((0,-.05,1.02),1.18,gold,gold2,.34,leg=gold)
    wings((0,.05,.92),1.12,gold,gold)
    sweep(ringpts((0,-.05,2.24),.25,.25,44),.07,gold,True); ball((0,-.05,2.24),(.215,.12,.215),mat('pearl','cfc6b4',.15,.5,.1,3)); 
    ball((0,.05,.13),(.52,.30,.15),lapis)
def jackal_jar():
    pr=[(0,0),(.40,0),(.44,.05),(.56,.32),(.70,.70),(.74,.98),(.70,1.22),(.58,1.40),(0,1.44)]; lathe([(float(np.interp(t,[i/8 for i in range(9)],[p[0] for p in pr])),float(np.interp(t,[i/8 for i in range(9)],[p[1] for p in pr]))) for t in [i/48 for i in range(49)]],alab,64)
    R=lambda z:float(np.interp(z,[p[1] for p in pr],[p[0] for p in pr]))
    def on(a,z,o=.0): r=R(z)+o; b=a-math.pi/2; return (r*math.cos(b),r*math.sin(b),z)
    for q in range(-2,3):
        c=q*.62
        sweep([on(c+x,z) for x,z in ((-.24,.5),(.24,.5),(.24,.75),(.24,1.12),(0,1.12),(-.24,1.12),(-.24,.75))],.017,ink,True,seed=Vector((0,0,1)))
        G=[[(-.12,.62),(0,.86),(.12,.62)],[(-.14,.92),(.14,.92)],[(-.1,1.0),(0,1.07),(.1,1.0)]] if q%2==0 else [[(-.1,.6),(-.1,.8),(.1,.8),(.1,.6)],[(-.14,.88),(-.05,.92),(.05,.88),(.14,.92)],[(0,.97),(0,1.07)]]
        for g in G: sweep([on(c+g[i][0]+(g[i+1][0]-g[i][0])*t,g[i][1]+(g[i+1][1]-g[i][1])*t) for i in range(len(g)-1) for t in (0,.5,1)],.019,ink,seed=Vector((0,.3,1)))
    lathe([(.62,1.30),(.66,1.33),(.40,1.60),(.36,1.58)],lapis,48)
    for i in range(22): a=i/22*TAU; sweep([(.645*math.cos(a),.645*math.sin(a),1.34),(.40*math.cos(a),.40*math.sin(a),1.60)],.018,gold,seed=Vector((0,0,1)))
    sweep(hring((0,0,1.32),.655,.655),.05,gold,True); sweep(hring((0,0,1.61),.375,.375),.048,gold,True)
    i0=len(P)
    def d(X):
        h=join(.10,cap(X,(0,.02,1.55),(0,-.0,1.86),.27,.21),ell(X,(0,-.05,2.02),(.215,.27,.205)),cap(X,(0,-.20,2.0),(0,-.68,1.86),.145,.07),cap(X,(0,-.15,1.90),(0,-.55,1.79),.10,.05),ell(X,(0,-.735,1.895),(.055,.05,.045)))
        for s in(-1,1):
            e=cap(X,(s*.135,.02,2.12),(s*.185,.06,2.82),.125,.012,1,.6); e=np.maximum(e,-cap(X,(s*.14,-.09,2.18),(s*.187,-.0,2.72),.082,.008,1,.6)); h=join(.05,h,e)
        return np.maximum(h,-cap(X,(-.2,-.70,1.80),(.2,-.70,1.80),.011))
    def col(x,y,z):
        c=np.zeros_like(x)
        for s in(-1,1): c=np.where((np.abs(x-s*(.14+.07*(z-2.15)))<.075*(1-(z-2.15)/.62))&(z>2.2)&(z<2.72)&(y<.02),1,c)
        return c
    soft(d,(-.4,-.85,1.45),(.4,.4,2.9),mat('catm'),(('24252e','c98a2a'),col))
    for s in(-1,1): ball((s*.155,-.235,2.045),(.03,.058,.034),eyey,3); ball((s*.175,-.245,2.045),(.014,.022,.024),kohl,2); sweep([(s*.165,-.31,2.03),(s*.17,-.24,2.09),(s*.185,-.14,2.05),(s*.17,-.24,2.005)],.011,kohl,True)
    ball((0,-.775,1.905),(.045,.03,.035),kohl,3)
    move(P[i0:],Matrix.Rotation(math.radians(38),4,'Z'))
def pharaoh():
    hood=[(0,2.56),(.32,2.50),(.56,2.32),(.70,2.02),(.82,1.60),(.95,1.16),(.84,1.02),(.58,1.0),(-.58,1.0),(-.84,1.02),(-.95,1.16),(-.82,1.60),(-.70,2.02),(-.56,2.32),(-.32,2.50)]
    lap=[(.28,1.5),(.72,1.5),(.70,.8),(.62,.24),(.33,.24),(.26,.9)]
    def d(X):
        x,y,z=X; a=extrude(poly2(x,z,hood),y-.12,.30,.16); a=su(a,ell(X,(0,.08,2.06),(.58,.48,.52)),.08); ax=np.abs(x); b=extrude(poly2(ax,z,lap),y+.16,.13,.05)
        s=np.where(z>2.02,0,1); a=su(a,b,.05); a=a+.010*np.sign(np.sin(z*TAU/.235))*(z<2.0)
        return np.maximum(a,-ell(X,(0,-.55,1.68),(.40,.55,.56)))
    def col(x,y,z):
        lo=(np.sin(z*TAU/.235)>0); an=np.arctan2(x,z-1.45); up=(np.sin(an*21+math.pi/2)>0); return np.where(z>2.03,up,lo).astype(int)
    soft(d,(-1.05,-.5,.18),(1.05,.7,2.7),vcm,(('eaa92c','1c4597'),col),res=.017)
    def f(X):
        h=join(.09,ell(X,(0,-.10,1.80),(.37,.36,.46)),ell(X,(0,-.16,1.50),(.265,.27,.26))); h=su(h,cap(X,(0,-.44,1.86),(0,-.535,1.665),.030,.046),.05)
        for s in(-1,1): h=su(h,ell(X,(s*.035,-.505,1.655),(.034,.035,.024)),.03); h=su(h,ell(X,(s*.19,-.34,1.62),(.12,.10,.12)),.08); h=su(h,-(-ell(X,(s*.40,-.12,1.76),(.055,.09,.14))),.03); h=np.maximum(h,-(ell(X,(s*.155,-.475,1.84),(.105,.05,.05))))
        h=su(h,ell(X,(0,-.435,1.535),(.115,.045,.026)),.02); h=su(h,ell(X,(0,-.43,1.488),(.085,.045,.028)),.02); h=su(h,ell(X,(0,-.385,1.34),(.09,.07,.07)),.06)
        n=cap(X,(0,-.03,1.5),(0,0,.9),.21,.25); c=ell(X,(0,.03,.62),(.72,.33,.46)); return join(.06,h,n,c)
    soft(f,(-.8,-.65,.1),(.8,.45,2.3),gold,res=.015)
    for s in(-1,1):
        ball((s*.155,-.415,1.84),(.09,.04,.043),white,3); ball((s*.15,-.447,1.842),(.036,.018,.038),iris,3); ball((s*.15,-.462,1.842),(.018,.01,.02),kohl,2); ball((s*.15-.014,-.47,1.858),(.008,.005,.008),shine,2)
        sweep([(s*.055,-.455,1.835),(s*.10,-.475,1.875),(s*.16,-.47,1.89),(s*.23,-.42,1.865),(s*.34,-.30,1.85)],.013,kohl); sweep([(s*.055,-.455,1.83),(s*.14,-.465,1.795),(s*.23,-.41,1.815),(s*.30,-.33,1.84)],.009,kohl)
        sweep([(s*.055,-.465,1.95),(s*.15,-.475,1.99),(s*.27,-.38,1.965),(s*.33,-.30,1.92)],lambda t:.022-.012*t,kohl)
    sweep([(.45*math.sin(a),-.08-.42*math.cos(a),2.10+.02*math.cos(a)) for a in [(-1.5+3*i/30) for i in range(31)]],.062,gold,flat=1.0,seed=Vector((0,0,1)))
    sweep(bez((0,-.50,2.05),(0,-.66,2.2),(0,-.42,2.34),(0,-.56,2.58),20),lambda t:.075+.035*math.sin(math.pi*min(1,t*1.4))-.04*t,gold); ball((0,-.60,2.58),(.062,.085,.055),lapis,3); ball((0,-.555,2.33),(.055,.05,.12),lapis,3)
    for s in(-1,1): sweep(ringpts((s*.15,-.47,2.34),.055,.075,20),.018,gold2,True)
    sweep([(0,-.40,1.33),(0,-.45,1.16),(0,-.50,.94),(0,-.55,.76)],lambda t:.072+.03*t,lapis); ball((0,-.555,.73),(.10,.09,.075),lapis,3)
    for i in range(8): t=i/7; sweep(hring((0,-.415-.13*t,1.28-.48*t),.080+.028*t,.080+.028*t,24),.015,gold,True)
    for z,r,m in ((1.02,.30,lapis),(.92,.36,gold),(.83,.42,teal)): sweep([(r*1.05*math.sin(a),-r*.92*math.cos(a)+.0,z-.10*math.cos(a)) for a in [-1.35+2.7*i/26 for i in range(27)]],.05,m,seed=Vector((0,0,1)))
    A=bez((-.93,.05,1.12),(-1.05,.05,.35),(-.62,.02,.13),(0,-.02,.13),20); A=A+[Vector((-p.x,p.y,p.z)) for p in A[::-1][1:]]
    sweep(A,lambda t:.10+.05*math.sin(math.pi*t),gold2,flat=2.2,n=16); sweep([(p.x*.93,p.y-.2,p.z+.06) for p in A],.035,gold)
def sun_disk():
    beetle((0,-.05,.60),.80,teal,gold,.32,leg=gold,seam=gold); wings((0,.06,.72),1.30,gold,gold,accent=None)
    for d in(-1,1):
        for i in range(6): t=i/5; q=bez((.38,0,0),(.78,0,-.12),(.78,0,.5),(.62,0,1.12),40)[int(4+22*t)]; ball((d*(q.x*1.30+.05),-.07,.72+q.z*1.30),(.075,.035,.055),teal,2)
    sweep(ringpts((0,0,1.90),.60,.60,60),.085,gold,True); sweep(ringpts((0,-.05,1.90),.54,.54,60),.03,gold2,True)
    lathe([(0,.10),(.55,.10),(.55,.16),(0,.16)],gold2,48); move([P[-1]],Matrix.Translation((0,0,1.90))@Matrix.Rotation(math.pi/2,4,'X')@Matrix.Translation((0,0,-.26)))
    slab([(-.2,0),(.2,0),(.14,.1),(-.14,.1)],-.05,.36,gold,.02)
def ruby():
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1); me=bpy.data.meshes.new('g')
    for v in bm.verts: v.co=Vector((v.co.x*.535,v.co.y*.27-.03,v.co.z*.535+1.90))
    bm.to_mesh(me); bm.free(); return add(me,mat('rubym',None,.06,0,.0,dirt=0,wear=0),False)
def petal(a,r0,L,w,open_,z,m,curl=.35,back=lapis):
    v=[];f=[];n=10;k=6
    for i in range(n+1):
        t=i/n; wd=w*math.sin(math.pi*min(1,(t*.86+.14))**.85)**.8 if t<1 else 0; ang=math.radians(open_)*(1-t*curl); r=r0+L*(t*math.cos(ang)); h=z+L*(t*math.sin(ang))+.25*L*t*t*curl
        for j in range(-k,k+1): s=j/k; x=wd*s; bow=-.32*w*(1-s*s)*(1-t*.6); v.append((r-bow*math.sin(ang),x,h+bow*math.cos(ang)))
    c=2*k+1
    for i in range(n):
        for j in range(c-1): q=i*c+j; f.append((q,q+1,q+c+1,q+c))
    o=raw(v,f,m); d=o.modifiers.new('t','SOLIDIFY'); d.thickness=.05; d.offset=0; o.modifiers.move(len(o.modifiers)-1,0); move([o],Matrix.Rotation(a,4,'Z')); 
    edge=[v[i*c] for i in range(n+1)]+[v[i*c+c-1] for i in range(n,-1,-1)]; sweep(edge,.022,gold); move([P[-1]],Matrix.Rotation(a,4,'Z'))
def lotus():
    lathe([(0,0),(.52,0),(.54,.06),(.46,.12),(.28,.17),(.25,.24),(.40,.32),(.42,.36),(0,.40)],gold,56)
    for i in range(8): petal((i+.5)/8*TAU-math.pi/2,.22,1.02,.36,66,.26,gold2)
    for i in range(8): petal(i/8*TAU-math.pi/2,.24,.86,.38,48,.20,gold)
def crystal(prof,n,at,name,seed=1):
    r=random.Random(seed); v=[];f=[]
    for j,(R,z) in enumerate(prof):
        if R==0: v.append([(at[0],at[1],at[2]+z)]); continue
        v.append([(at[0]+R*math.cos((i+(j%2)*.5)/n*TAU),at[1]+R*math.sin((i+(j%2)*.5)/n*TAU),at[2]+z) for i in range(n)])
    flat=[p for q in v for p in q]; off=[0]
    for q in v: off.append(off[-1]+len(q))
    for j in range(len(v)-1):
        a,b=v[j],v[j+1]
        for i in range(n):
            k=(i+1)%n
            if len(a)==1: f.append((off[j],off[j+1]+i,off[j+1]+k))
            elif len(b)==1: f.append((off[j]+i,off[j]+k,off[j+1]))
            else:
                A,B=off[j],off[j+1]
                if j%2==0: f+= [(A+i,A+k,B+i),(A+k,B+k,B+i)]
                else: f+=[(A+i,B+k,B+i),(A+i,A+k,B+k)]
    me=bpy.data.meshes.new('g'); me.from_pydata(flat,[],f); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); return add(me,mat('rubym',None,.06,0,.0,dirt=0,wear=0),False)
def nile(): return crystal([(0,0),(.36,.10),(.57,.42),(.60,.74),(.47,1.15),(.27,1.62),(0,2.20)],8,(0,0,.42),'nile')
def seed_body():
    T=[(0,2.62),(1.12,.10),(-1.12,.10)]; I=[(0,2.13),(.79,.33),(-.79,.33)]
    def d(X):
        x,y,z=X; o,i=poly2(x,z,T),poly2(x,z,I); fr=np.maximum(o+.02,-i); return np.minimum(extrude(fr,y,.17,.035),extrude(np.maximum(np.maximum(o+.06,-i-.07),-(-o-.02)),y,.205,.02))
    soft(d,(-1.25,-.3,0),(1.25,.3,2.75),gold,res=.017)
    slab([(p[0]*1.02,p[1]) for p in I],.07,.08,dark,0)
    slab([(0,2.0),(.05,1.80),(.21,1.70),(0,1.56),(-.21,1.70),(-.05,1.80)],-.02,.12,gold,.02)
    for d in(-1,1): slab([(d*.70,.38),(d*.50,.72),(d*.46,.50),(d*.34,.42)][::d],-.0,.10,gold2,.015); sweep(bez((d*.10,-.12,.42),(d*.24,-.14,.44),(d*.42,-.16,.55),(d*.52,-.12,.72)),lambda t:.10*math.sin(math.pi*(t*.85+.1))+.008,gold,flat=.5)
    lathe([(0,0),(.52,0),(.54,.05),(.50,.10),(.36,.33),(.20,.44),(0,.47)],gold,48,(0,-.12,0),sy=.85)
    # the eye on the dome's front
    on=lambda x,z:(x,-.12-.85*math.sqrt(max(.0,(float(np.interp(z,[0,.05,.10,.33,.44,.47],[.52,.54,.50,.36,.20,0])))**2-x*x))-.0,z)
    sweep([on(.26*math.cos(a),.205+.095*math.sin(a)*(1-.35*abs(math.cos(a)))) for a in [i/36*TAU for i in range(36)]],.019,bronzeD,True); c=on(0,.205); sweep([(.06*math.cos(a),c[1]-.01-.02*math.sin(a),.205+.06*math.sin(a)) for a in [i/20*TAU for i in range(20)]],.015,bronzeD,True); ball((0,c[1],.205),.03,gold2,2)
def seed(): return crystal([(0,0),(.22,.07),(.35,.30),(.36,.52),(.27,.82),(.14,1.04),(0,1.22)],8,(0,-.06,.44),'seed')
def pedestal():
    N=9; r=random.Random(5)
    for i in range(N):
        a0,a1=i/N*TAU+.022,(i+1)/N*TAU-.022; j=r.uniform(-.02,.02); v=[];f=[];K=6
        for z,R in ((0,1.2),(.34+j,1.2)):
            v+=[(.10*math.cos((a0+a1)/2),.10*math.sin((a0+a1)/2),z)]+[((R+r.uniform(-.015,.02))*math.cos(a0+(a1-a0)*k/K),(R+r.uniform(-.015,.02))*math.sin(a0+(a1-a0)*k/K),z) for k in range(K+1)]
        c=K+2; f=[tuple(range(c)),tuple(range(2*c-1,c-1,-1))]+[(k,(k+1)%c,c+(k+1)%c,c+k) for k in range(c)]; raw(v,f,ped,bev=.035)
        am=(a0+a1)/2; q=[(1.212*math.cos(am+x),1.212*math.sin(am+x),z) for x,z in ((-.14,.08),(-.05,.22),(.03,.12),(.10,.26),(.15,.14))]; sweep(q,.012,pedL,seed=Vector((0,0,1)))
    lathe([(0,.0),(1.16,0),(1.16,.30),(0,.30)],pedL,40)
def mound():
    dirt=mat('dirt','8a5a32',.9,0,.28,1.6,wear=.35,dirt=.7,bump=1.0); dirtD=mat('dirtD','5a371c',.95,0,.25,2.2,wear=.2,dirt=.7,bump=1.0); n=72; R=30; v=[];f=[]
    for j in range(R+1):
        r=2.9*j/R
        for i in range(n):
            t=i/n*TAU; x,y=r*math.cos(t),r*math.sin(t); lump=noise.noise(Vector((x*.9,y*.9,3)))*.30+noise.noise(Vector((x*2.3,y*2.3,7)))*.16+noise.noise(Vector((x*5,y*5,1)))*.05
            h=.95*math.exp(-((r-1.25)/.62)**2)+.10; h=h*(1+lump*1.6); h*=max(0,1-(r/2.9)**6); h-=.30*(r/2.9)**8; v.append((x*(1+.10*noise.noise(Vector((math.cos(t)*1.5,math.sin(t)*1.5,9)))),y*(1+.10*noise.noise(Vector((math.cos(t)*1.5,math.sin(t)*1.5,5)))),h))
    for j in range(R):
        for i in range(n): p=j*n+i; q=j*n+(i+1)%n; f.append((p,q,q+n,p+n))
    raw(v,f,dirt); r=random.Random(8)
    for _ in range(26):
        t=r.uniform(0,TAU); d=r.choice((r.uniform(.9,1.7),r.uniform(1.9,2.8))); s=r.uniform(.08,.24); h=.95*math.exp(-((d-1.25)/.62)**2); ball((d*math.cos(t),d*math.sin(t),max(.02,h*.95)),(s,s*r.uniform(.7,1.1),s*r.uniform(.6,.9)),r.choice((dirtD,dirt,stoneD)),2)
SET=[('ClayJar',clay_jar,None,3000),('PapyrusScroll',papyrus,None,3000),('ScarabStone',scarab_stone,None,3200),('BronzeAnkh',ankh,None,2400),('CatIdol',cat,None,3600),('EyeAmulet',eye,None,3600),('GoldenScarab',golden_scarab,None,4600),('JackalJar',jackal_jar,None,4200),('PharaohMask',pharaoh,None,5200),('SunDisk',sun_disk,('Gem',ruby,('ff3a22','c90f0c','ff8a5a')),5000),('TearOfTheNile',lotus,('Gem',nile,('2f9bff','0f55d8','8fe6ff')),3600),('FirstSeed',seed_body,('Gem',seed,('4fd62a','148a1e','c6ff7a')),2600),('Pedestal',pedestal,None,900),('DigMound',mound,None,900)]
