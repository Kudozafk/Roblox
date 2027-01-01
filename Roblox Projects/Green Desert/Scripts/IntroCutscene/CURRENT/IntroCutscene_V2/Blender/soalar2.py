exec(open('/home/claude/art/v2/base.py').read())
skin=mat('skG','b06a3a',.5,0,.04,1,wear=.06,dirt=.45); beardM=mat('beG','f3cf7a',.55,0,.12,1.6,wear=.35,dirt=.6,bump=.2); beardD=mat('beD','d49a3a',.6,0,.12,1.6,wear=.2,dirt=.6); emer=mat('emG','1f8a52',.7,0,.10,1.2,wear=.2,dirt=.55,bump=.12); cream=mat('crG','f6ead0',.8,0,.05,1.1,wear=.12,dirt=.55,bump=.12); sun=mat('suG','ffbf2e',.25,0,.05,3,emit=.7,wear=.2,dirt=.1); eyeg=mat('eyG','ffb920',.2,0,0,emit=.6,wear=0,dirt=0); gsun=mat('gsG','c8ff5a',.2,0,.05,emit=.6,wear=.1,dirt=.1)
bone('Root',(0,0,0)); bone('Hips',(0,0,3.6),'Root'); bone('Spine',(0,0,4.1),'Hips'); bone('Chest',(0,0,5.05),'Spine'); bone('Neck',(0,0,6.55),'Chest'); bone('Head',(0,-.02,6.95),'Neck')
SH,EL,WR=(1.60,0,6.02),(2.16,.04,4.66),(2.26,-.14,3.48)
for s,n in((-1,'R'),(1,'L')):
    bone('Upper'+n,(s*SH[0],SH[1],SH[2]),'Chest'); bone('Lower'+n,(s*EL[0],EL[1],EL[2]),'Upper'+n); bone('Hand'+n,(s*WR[0],WR[1],WR[2]),'Lower'+n); bone('Leg'+n,(s*.62,0,3.3),'Hips'); bone('Foot'+n,(s*.64,.05,.55),'Leg'+n)
torso=lambda p: {'Hips':1} if p.z<3.7 else lerpw(['Hips','Spine','Chest','Neck'],0+(p.z-3.7)/.55 if p.z<4.25 else (1+(p.z-4.25)/.7 if p.z<4.95 else 2+max(0,(p.z-6.35)/.35)))
# ---------- body: a great chest, a wide belt, a collar like the villagers' shawl
soft(lambda X:join(.30,ell(X,(0,.02,4.25),(1.22,1.0,.75)),ell(X,(0,-.05,5.25),(1.50,1.12,.95)),ell(X,(0,.05,5.95),(1.62,.92,.55))),(-2,-1.6,3.4),(2,1.5,6.8),cream,res=.05)
soft(lambda X:cap(X,(0,.03,6.1),(0,-.04,7.0),.58,.54),(-1,-1,5.8),(1,1,7.4),skin,res=.05)
for i in range(4): # folds crossing the chest
    for s in(-1,1): sweep(bez((s*(1.1-.16*i),-.55-.10*i,6.05-.03*i),(s*(.75-.10*i),-1.18,5.6-.06*i),(s*(.15-.02*i),-1.30,5.0-.07*i),(-s*(.35-.02*i),-1.12,4.5),14),.075,cream if i%2 else beardM,n=6)
lathe([(1.14,-.42),(1.30,-.36),(1.34,0),(1.28,.34),(1.14,.40)],belt,44,(0,0,4.12),True,.84)
for z,r in((3.76,.07),(4.48,.07)): sweep([(1.34*math.cos(a),1.13*math.sin(a),z) for a in [TAU*i/44 for i in range(44)]],r,gl,True,n=7)
for i in range(10):
    a=TAU*(i+.5)/10
    if abs(math.sin(a)+1)>.12: k=len(P); ball((0,0,0),(.11,.06,.11),gl,2); xf(k,T((1.35*math.cos(a),1.14*math.sin(a),4.12))@RZ(a+math.pi/2))
gem((0,-1.14,4.12),.33,RX(math.pi/2),sun,rays=12)
# collar: cloth over the shoulders with the villagers' border
def mantle(u,t):
    a=u*TAU; r=.62+1.42*t**.9; ex=1.0+.10*math.sin(a*7)*t*t; x=r*1.06*ex*math.cos(a); y=.04+r*.80*ex*math.sin(a); z=6.86-1.05*t**1.35-.42*t*abs(math.cos(a))**2.2-.25*t*t*max(0,-math.sin(a)); return Vector((x,y,z)),((1-t)*1.75,a*1.9,'cream',1.0)
k=len(P); grid(mantle,520,130,band,True,.09)
sweep([mantle(i/72,1)[0] for i in range(72)],.055,gl,True,n=6); sweep([mantle(i/60,.0)[0]+Vector((0,0,.02)) for i in range(60)],.13,gl,True,n=8)
def mw(p): t=min(1,max(0,(abs(p.x)-1.15)/1.0)); q='UpperR' if p.x<0 else 'UpperL'; return {'Chest':1-.55*t*t*(3-2*t),q:.55*t*t*(3-2*t)}
wt(0,torso); wt(k,mw)
k=len(P); gem((0,-1.44,5.62),.27,RX(math.pi/2-.30),gsun,rays=14); wt(k,'Chest')
done('Body')
# ---------- shoulders of gold leaves, arms, bracers, great hands
u_=(Vector(WR)-Vector(EL)).normalized()
for s,n in((-1,'R'),(1,'L')):
    sh,el,wr=[Vector((s*q[0],q[1],q[2])) for q in(SH,EL,WR)]; W=armw(s,SH,EL,WR); k=len(P)
    soft(lambda X:join(.14,ell(X,tuple(sh+Vector((-s*.05,0,-.02))),(.62,.60,.56)),cap(X,tuple(sh),tuple(el),.52,.46)),tuple(np.minimum(sh,el)-.9),tuple(np.maximum(sh,el)+.9),cream,res=.05)
    soft(lambda X:join(.10,cap(X,tuple(el),tuple(wr),.40,.31)),tuple(np.minimum(el,wr)-.7),tuple(np.maximum(el,wr)+.7),skin,res=.045)
    d=(wr-el); q=d.normalized().to_track_quat('Z','Y').to_matrix().to_4x4()
    j=len(P); lathe([(.42,.30),(.50,.32),(.44,.72),(.42,.98),(.37,1.0)],gl,26); lathe([(.47,.50),(.52,.56),(.49,.64)],emer,26); xf(j,T(el)@q)
    j=len(P); [ (lf(.34,.10,leaf if i%2 else gl),P[-1].data.transform(RZ(i*TAU/10)@T((0,.46,.36))@RX(1.2))) for i in range(10)]; xf(j,T(el)@q)
    j=len(P); gem((0,0,0),.15,Matrix.Identity(4),gsun); xf(j,T(el+d*.66+Vector((s*.10,-.42,.03)))@RX(math.pi/2)); wt(k,W)
    k=len(P); hand(wr+d.normalized()*.36,d,s,skin,1.18,fist=(s<0)); wt(k,W)
    k=len(P) # pauldron: a small sun of leaves
    for row,(r,num,l,w,b) in enumerate(((.62,11,.62,.17,.55),(.36,9,.52,.16,.9))):
        for i in range(num): a=-.35*math.pi+1.7*math.pi*i/(num-1); j=len(P); lf(l,w,(gl,leaf)[(i+row)%2]); xf(j,T(sh+Vector((s*.10,0,.30+.10*row)))@RY(s*.55)@RZ(a)@T((0,r*.55,.10*row))@RX(-b))
    j=len(P); gem((0,0,0),.22,Matrix.Identity(4),sun,rays=8); xf(j,T(sh+Vector((s*.24,0,.58)))@RY(s*.55)); wt(k,lambda p,n=n:{'Upper'+n:.62,'Chest':.38})
done('Arms')
# ---------- feet: gold sandals
for s,n in((-1,'R'),(1,'L')):
    k=len(P); soft(lambda X:join(.12,cap(X,(s*.62,.05,1.7),(s*.64,.05,.5),.42,.36),ell(X,(s*.66,-.32,.30),(.42,.74,.32))),(s*.6-.8,-1.4,-.1),(s*.6+.8,.8,2.2),skin,res=.045)
    slab([(s*.66-.44,-.02),(s*.66+.44,-.02),(s*.66+.44,.10),(s*.66-.44,.10)],-.30,1.60,gl,.03)
    for y in(-.62,-.22): sweep([(s*.66+.42*math.cos(a),y,.12+.46*math.sin(a)) for a in [math.pi*i/12 for i in range(13)]],.06,gl,n=6)
    wt(k,lambda p,n=n:{'Foot'+n:1} if p.z<.55 else lerpw(['Foot'+n,'Leg'+n],(p.z-.55)/.4))
done('Feet')
# ---------- robe: 8 chains of 3 bones
ZT,ZB=3.95,.30; NS=8
def skirtP(a,t): f=1+(.085*math.sin(a*9)+.03*math.sin(a*5+1))*t; e=t**.85; return Vector(((1.20+.86*e)*f*math.cos(a),(1.0+.80*e)*f*math.sin(a)+.02,ZT-(ZT-ZB)*t))
for i in range(NS):
    a=TAU*i/NS
    for j in range(3): bone(f'Sk{i}_{j}',skirtP(a,(.12,.42,.72)[j]),f'Sk{i}_{j-1}' if j else 'Hips')
def skw(p):
    a=math.atan2((p.y-.02)/1.6,p.x/1.8)%TAU; q=a/TAU*NS; i=int(q)%NS; f=q-int(q); f=f*f*(3-2*f); t=(ZT-p.z)/(ZT-ZB); o={}
    for c,w in((i,1-f),((i+1)%NS,f)):
        names=['Hips']+[f'Sk{c}_{j}' for j in range(3)]; x=0 if t<.06 else (min(1,(t-.06)/.16) if t<.42 else (1+min(1,(t-.42)/.22) if t<.72 else 2+min(1,(t-.72)/.2)))
        if t<.42: x=min(1,max(0,(t-.06)/.18))
        for b,k in lerpw(names,x).items(): o[b]=o.get(b,0)+w*k
    return o
grid(lambda u,t:(skirtP(u*TAU,t),((1-t)*3.9,u*TAU*1.86,'cream',1.15,.545)),420,90,band,True,.09)
sweep([skirtP(TAU*i/120,1) for i in range(120)],.075,gl,True,n=6)
# the long front panel with a living vine
def panel(u,t): x=(u*2-1); w=.46+.22*t; q=skirtP(-math.pi/2+x*w/1.6,t*.95+.01); return Vector((x*w,q.y-.13+.05*x*x,q.z))
def pcol(x,t): d=min((1-abs(x))*.55,(1-t)*3.6); return C_['gold'] if d<.05 else C_['green']*(1-.25*t)
grid(lambda u,t:(panel(u,t),(u*2-1,t)),40,80,pcol,False,.09)
for u in(0,1): sweep([panel(u,j/20) for j in range(21)],.05,gl,n=6)
sweep([panel(i/8,1) for i in range(9)],.07,gl,n=6)
sweep([panel(.5+.10*math.sin(j*.9),j/26)+Vector((0,-.07,0)) for j in range(1,26)],.045,gl,n=6)
for j in range(11):
    t=.07+.085*j; c=panel(.5+.10*math.sin(t*26*.9),t)+Vector((0,-.10,0)); s=1 if j%2 else -1; k=len(P); lf(.42,.13,gl if j%3 else leafL); xf(k,T(c)@RX(math.pi/2-.12)@RZ(-s*1.05))
wt(0,skw); done('Skirt')
# ---------- cape: 5 chains of 5 bones, deep green, gold rays woven in
def capeP(u,t): x=u*2-1; w=1.50+.95*t; fo=.16*t*math.sin(x*9+.5); return Vector((x*w,.80+1.05*t**.8-.75*x*x*(1-.45*t)+fo,6.35-5.95*t+.12*abs(x)*(1-t)))
def ccol(x,t):
    d=(1-t)*5.4; e=(1-abs(x))*2.2
    if d<1.0: return band(d,x*2.4,'greenD',1.05)
    if e<.10: return C_['gold']
    r=math.hypot(x*2.0,(t-.45)*5.6); a=math.atan2(x*2.0,(t-.45)*5.6)
    if r<.42 or .52<r<.62: return C_['gold']
    if .70<r<(1.35 if int((a/TAU*16)%16)%2 else 1.05) and abs((a/TAU*16)%1-.5)<.42*(1.45-r): return C_['gold']
    return C_['green']*(1-.22*t)
grid(lambda u,t:(capeP(u,t),(u*2-1,t)),240,220,ccol,False,.09)
sweep([capeP(i/60,1) for i in range(61)],.07,gl,n=6)
for u in(0,1): sweep([capeP(u,j/30) for j in range(31)],.05,gl,n=6)
for i in range(5):
    for j in range(5): bone(f'Cape{i}_{j}',capeP(i/4,j*.2+.02),f'Cape{i}_{j-1}' if j else 'Chest')
def cpw(p):
    t=max(0,(6.35-p.z)/5.95); w=1.50+.95*t; u=max(0,min(3.999,(p.x/w*.5+.5)*4)); i=int(u); f=u-i; f=f*f*(3-2*f); o={}
    for c,k in((i,1-f),(i+1,f)):
        for b,q in lerpw(['Chest']+[f'Cape{c}_{j}' for j in range(5)],0 if t<.02 else (t-.02)/.2+.5 if t>.12 else (t-.02)/.1).items(): o[b]=o.get(b,0)+k*q
    return o
wt(0,cpw); done('Cape')
# ---------- head: big and square like the villagers', calm, strong
HZ=7.95
hf=lambda X:join(.22,rnd(X,(0,.02,HZ),(1.18,1.02,1.12),.62),ell(X,(0,-.55,HZ-.42),(.86,.55,.42)))
soft(hf,(-1.5,-1.4,6.5),(1.5,1.4,9.3),skin,res=.045)
soft(lambda X:join(.10,ell(X,(0,-1.22,HZ-.10),(.24,.27,.22)),cap(X,(0,-1.0,HZ+.36),(0,-1.15,HZ),.13,.18)),(-.6,-1.8,HZ-.6),(.6,-.6,HZ+.7),skin,res=.028)
for s in(-1,1): soft(lambda X:ell(X,(s*1.20,.05,HZ-.05),(.15,.24,.30)),(-1.6,-.4,HZ-.6),(1.6,.5,HZ+.5),skin,res=.035)
k=len(P); ball((0,-1.02,HZ-.60),(.34,.10,.20),red,3); ball((0,-1.05,HZ-.70),(.22,.09,.10),tongue,3)
for s in(-1,1): # moustache: two thick locks
    soft(lambda X:join(.10,cap(X,(s*.10,-1.22,HZ-.40),(s*.46,-1.16,HZ-.47),.17,.16),cap(X,(s*.46,-1.16,HZ-.47),(s*.92,-.86,HZ-.34),.16,.07)),(-1.4,-1.7,HZ-.9),(1.4,-.4,HZ),beardM,res=.03)
# royal head cloth: cap, wings and a border in the villagers' colours
soft(lambda X:np.maximum(ell(X,(0,.12,HZ+.34),(1.40,1.32,1.12)),-np.maximum(rnd(X,(0,-1.15,HZ-.42),(1.12,.95,1.02),.4),X[1]+.12)),(-1.7,-1.5,6.8),(1.7,1.7,9.6),cream,res=.05)
soft(lambda X:join(.2,ell(X,(0,.62,HZ-.35),(1.12,.72,.85)),ell(X,(0,.72,HZ-1.0),(.8,.45,.5))),(-1.5,-.3,HZ-1.7),(1.5,1.6,HZ+.7),cream,res=.05)
for i in range(3): sweep([(1.14*math.cos(a)*(1-.10*i),.64+.70*math.sin(a),HZ-.15-.36*i) for a in [math.pi*j/18 for j in range(19)]],.06,(emer,gl)[i%2],n=6)
for i in range(6):
    zz=HZ+1.22-.27*i; rr=math.sqrt(max(0,1-((zz-HZ-.34)/1.12)**2)); sweep([(1.42*rr*math.cos(a),.12+1.34*rr*math.sin(a),zz) for a in [math.radians(-26+232*j/26) for j in range(27)]],.062,(gl,emer)[i%2],n=6)
def wing(s,u,t):
    xi=1.06-.10*t; fl=.52*math.sin(math.pi*min(1,t*1.6))**1.1 if t<.625 else 0; xo=max(1.24+fl,xi+.44); x=xi+(xo-xi)*u; y=-.42-.62*max(0,t-.30)/.7+.60*u**1.6*(1-.8*max(0,t-.5)/.5); return Vector((s*x,y,HZ+.42-3.1*t))
for s,n in((-1,'R'),(1,'L')):
    k=len(P); grid(lambda u,t:(wing(s,u,t),(t,)),16,90,lambda t:C_['cream'] if (t*15)%1<.5 else (C_['green'] if int(t*15)%2 else C_['gold']),False,.19)
    for u in(0,1): sweep([wing(s,u,j/24) for j in range(25)],.06,gl,n=6)
    sweep([wing(s,i/4,1) for i in range(5)],.09,gl,n=6)
    for j,t in enumerate((.56,.72,.88)): bone(f'Lap{n}_{j}',wing(s,.5,t),f'Lap{n}_{j-1}' if j else 'Head')
    wt(k,lambda p,n=n:lerpw(['Head']+[f'Lap{n}_{j}' for j in range(3)],max(0,((HZ+.42-p.z)/3.1-.48)/.16)))
k=len(P); sweep([(1.40*math.cos(a),.10+1.33*math.sin(a),HZ+.72-.06*math.sin(a)) for a in [TAU*i/48 for i in range(48)]],.12,gl,True,n=8)
for i in range(7): # rays of the crown
    q=i-3; a=-math.pi/2+q*.30; h=(1.25,.88,1.02)[0 if q==0 else (1 if q%2 else 2)]*(1 if q==0 else .92-.08*abs(q)); k2=len(P); ray(.16,h,.10,gl); xf(k2,T((1.40*math.cos(a),.10+1.33*math.sin(a),HZ+.76))@RZ(a+math.pi/2)@RX(math.pi/2-.16))
gem((0,-1.27,HZ+.80),.25,RX(math.pi/2-.10),gsun,rays=10)
for f in WF: pass
for o in P:
    if o.name not in WF: WF[o.name]=lambda p:{'Head':1}
done('Head')
# beard: a carved golden beard that is the jaw, with bands
bone('Jaw',(0,-.35,HZ-.42),'Head'); bone('Beard_0',(0,-.95,HZ-1.15),'Jaw'); bone('Beard_1',(0,-1.02,HZ-1.65),'Beard_0')
LK=[(-.80,.42,.36),(-.42,.86,.40),(0,1.20,.44),(.42,.86,.40),(.80,.42,.36)]
def bf(X):
    d=np.maximum(rnd(X,(0,-.28,HZ-.84),(1.06,.92,.34),.28),-rnd(X,(0,.42,HZ-.6),(1.3,.55,1.0),.2))
    for x,l,r0 in LK: y=-1.0+.26*x*x; d=su(d,su(cap(X,(x*.96,y,HZ-.92),(x*.90,y-.16,HZ-1.0-l*.45),r0,r0*.74),cap(X,(x*.90,y-.16,HZ-1.0-l*.45),(x*.66,y+.02,HZ-1.12-l),r0*.74,.05),.08),.10)
    return d
soft(bf,(-1.5,-1.9,HZ-2.8),(1.5,.6,HZ-.3),beardM,res=.030)
for x,l in((-.62,.36),(-.21,.70),(.21,.70),(.62,.36)): sweep([(x,-1.335+.20*x*x,HZ-.74),(x*.97,-1.40+.20*x*x,HZ-1.02),(x*.88,-1.36+.18*x*x,HZ-1.12-l*.55)],lambda t:.045*(1-.65*t),beardD,n=6)
sweep(hring((0,-1.13,HZ-1.86),.235,.235,20),.06,gl,True,n=7)
wt(0,lambda p:lerpw(['Jaw','Beard_0','Beard_1'],max(0,(HZ-1.12-p.z)/.42))); done('Jaw')
for s,n in((-1,'R'),(1,'L')):
    bone('Brow'+n,(s*.46,-1.0,HZ+.52),'Head'); k=len(P); soft(lambda X:join(.08,cap(X,(s*.20,-1.09,HZ+.46),(s*.50,-1.08,HZ+.56),.12,.13),cap(X,(s*.50,-1.08,HZ+.56),(s*.84,-.94,HZ+.46),.13,.07)),(-1.2,-1.5,HZ+.1),(1.2,-.6,HZ+.9),beardM,res=.026); wt(k,'Brow'+n)
done('Brows')
for s in(-1,1): LID=eye(s,s*.47,-1.005,HZ+.10,.175,.25,skin,inkb,eyeg)
# ---------- green that lives on him: crown, collar. It dries when the land does
for i in range(30):
    a=TAU*i/30
    if abs(math.sin(a)+1)<.03: continue
    k=len(P); lf(.52,.15,leafL if i%3==0 else leaf); xf(k,T((1.42*math.cos(a),.10+1.35*math.sin(a),HZ+.76-.06*math.sin(a)))@RZ(a-math.pi/2+(.5 if i%2 else -.5))@RX(.95)); wt(k,'Head')
for i in range(26):
    a=TAU*(i+.5)/26; p=mantle((a%TAU)/TAU,.30)[0]; k=len(P); lf(.52,.16,leaf if i%2 else leafL); xf(k,T(p+Vector((0,0,.09)))@RZ(a-math.pi/2)@RX(-.62)); wt(k,mw)
done('Leaves')
# ---------- the sun behind his head
YH=1.45; ZH=HZ+.35
bone('Halo',(0,YH,ZH),'Head'); bone('HaloIn',(0,YH,ZH),'Halo')
def disc(r0,r1,th,m): lathe([(r0,-th),(r1,-th),(r1,th),(r0,th),(r0,-th)],m,72)
k=len(P); disc(1.98,2.26,.08,gl); disc(1.40,1.50,.06,gl)
for i in range(12): a=i*TAU/12; q=len(P); ray(.22 if i%2==0 else .15,1.15 if i%2==0 else .62,.10,gl); xf(q,RZ(a)@T((0,2.22,0)))
for i in range(12): a=(i+.5)*TAU/12; q=len(P); lf(.44,.15,leaf); xf(q,RZ(a)@T((0,1.52,.02)))
xf(k,T((0,YH,ZH))@RX(math.pi/2)); wt(k,'Halo'); done('Halo')
k=len(P); disc(1.70,1.94,.03,sun); 
for i in range(24): a=i*TAU/24; q=len(P); ray(.07,.30,.04,sun); xf(q,RZ(a)@T((0,1.55,0)))
xf(k,T((0,YH,ZH))@RX(math.pi/2)); wt(k,'HaloIn'); done('HaloGlow')
finish('Soalar',[('Body',1024,6000),('Arms',1024,6500),('Feet',256,900),('Skirt',1024,5200),('Cape',1024,4200),('Head',1024,7500),('Jaw',512,2400),('Brows',128,400),('Eyes',128,500),('LidsU',64,5000),('LidsD',64,5000),('Leaves',512,2600),('Halo',512,2200),('HaloGlow',64,900)])
