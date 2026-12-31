exec(open('/home/claude/art/v2/base.py').read())
skin=mat('skK','d8945f',.55,0,.04,1,wear=.06,dirt=.42); hair=mat('haK','3b2219',.6,0,.18,1.6,wear=.18,dirt=.55,bump=.25); hood=mat('hoK','1f8f98',.8,0,.09,1.1,wear=.2,dirt=.55,bump=.14); hoodI=mat('hoI','14626b',.8,0,.09,1.1,wear=.1,dirt=.5); cream=mat('crK','f6ead0',.8,0,.05,1.1,wear=.12,dirt=.55,bump=.12); tan=mat('taK','dca25c',.75,0,.08,1.2,wear=.2,dirt=.55,bump=.12); wine=mat('wiK','a83238',.75,0,.1,1.2,wear=.2,dirt=.5,bump=.12); blush=mat('blK','e27d55',.6,0,.04,wear=0,dirt=.2); boot=mat('boK','5a3524',.6,0,.12,2,wear=.3); lipm=mat('lipK','a8432f',.5,0,.05,wear=.1,dirt=.2)
bone('Root',(0,0,0)); bone('Hips',(0,0,2.35),'Root'); bone('Spine',(0,0,2.7),'Hips'); bone('Chest',(0,0,3.3),'Spine'); bone('Neck',(0,0,4.2),'Chest'); bone('Head',(0,-.02,4.5),'Neck')
SH,EL,WR=(1.08,0,3.86),(1.58,.02,3.00),(1.68,-.16,2.20)
for s,n in((-1,'R'),(1,'L')):
    bone('Upper'+n,(s*SH[0],SH[1],SH[2]),'Chest'); bone('Lower'+n,(s*EL[0],EL[1],EL[2]),'Upper'+n); bone('Hand'+n,(s*WR[0],WR[1],WR[2]),'Lower'+n); bone('Leg'+n,(s*.52,0,2.1),'Hips'); bone('Foot'+n,(s*.54,.05,.45),'Leg'+n)
torso=lambda p:lerpw(['Hips','Spine','Chest','Neck'],0 if p.z<2.4 else ((p.z-2.4)/.45 if p.z<2.85 else (1+(p.z-2.85)/.6 if p.z<3.45 else 2+max(0,(p.z-4.05)/.3))))
# ---------- body: round and sturdy, belt with a pouch and brushes, a shawl like the regular villager's
soft(lambda X:join(.28,ell(X,(0,.02,2.75),(1.18,.98,.62)),ell(X,(0,-.03,3.45),(1.16,.94,.72)),ell(X,(0,.03,3.85),(1.18,.76,.42))),(-1.6,-1.4,2),(1.6,1.4,4.6),cream,res=.045)
soft(lambda X:cap(X,(0,.02,3.9),(0,-.03,4.6),.44,.42),(-.8,-.8,3.6),(.8,.8,5),skin,res=.045)
lathe([(1.08,-.30),(1.24,-.25),(1.27,0),(1.22,.24),(1.08,.29)],belt,40,(0,0,2.62),True,.84)
for z in(2.40,2.86): sweep([(1.27*math.cos(a),1.07*math.sin(a),z) for a in [TAU*i/40 for i in range(40)]],.05,gl,True,n=6)
gem((0,-1.08,2.62),.24,RX(math.pi/2),cy,rays=8)
k=len(P); raw([(-.28,-.16,-.30),(.28,-.16,-.30),(.28,.16,-.30),(-.28,.16,-.30),(-.30,-.18,.26),(.30,-.18,.26),(.30,.18,.26),(-.30,.18,.26)],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],belt,True,.08); raw([(-.32,-.21,.02),(.32,-.21,.02),(.32,.18,.34),(-.32,.18,.34),(-.32,-.15,.02),(.32,-.15,.02),(.32,.18,.28),(-.32,.18,.28)],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],boot,True,.02); ball((0,-.21,.02),(.07,.05,.07),gl,2); xf(k,T((.86,-.86,2.42))@RZ(.75))
for i,(c,h) in enumerate(((gl,.62),(boot,.74),(cy,.52))): x=-.62-.17*i; y=-.98+.10*i; sweep([(x,y,2.42),(x-.02,y-.02,2.42+h)],.05,c if c!=cy else boot,n=8); ball((x-.02,y-.02,2.46+h),(.075,.06,.13),(cream,gl,cy)[i],2)
def mantle(u,t):
    a=u*TAU; r=.52+1.06*t**.9; ex=1+.10*math.sin(a*6+.4)*t*t; x=r*1.10*ex*math.cos(a); y=.03+r*.90*ex*math.sin(a); z=4.44-.86*t**1.3-.24*t*abs(math.cos(a))**2.2-.30*t*t*max(0,-math.sin(a)); return Vector((x,y,z)),((1-t)*1.30,a*1.45,'cream',.86,.5)
k=len(P); grid(mantle,480,120,band,True,.08); sweep([mantle(i/60,1)[0] for i in range(60)],.045,gl,True,n=6); sweep([mantle(i/48,0)[0]+Vector((0,0,.02)) for i in range(48)],.13,hood,True,n=8)
def mw(p): t=min(1,max(0,(abs(p.x)-.85)/.8)); q='UpperR' if p.x<0 else 'UpperL'; return {'Chest':1-.5*t*t*(3-2*t),q:.5*t*t*(3-2*t)}
wt(0,torso); wt(k,mw)
k=len(P)
for i in range(13): q=(i-6)/6; ball((q*.70,-.72-.34*(1-q*q),4.15-.46*(1-q*q)),(.065,.065,.065),gl,2)
gem((0,-1.14,3.60),.21,RX(math.pi/2-.35),cy,rays=0); wt(k,'Chest'); done('Body')
for s,n in((-1,'R'),(1,'L')):
    sh,el,wr=[Vector((s*q[0],q[1],q[2])) for q in(SH,EL,WR)]; W=armw(s,SH,EL,WR); k=len(P); d=wr-el; q=d.normalized().to_track_quat('Z','Y').to_matrix().to_4x4()
    soft(lambda X:join(.12,ell(X,tuple(sh+Vector((-s*.04,0,-.02))),(.46,.46,.42)),cap(X,tuple(sh),tuple(el),.40,.40)),tuple(np.minimum(sh,el)-.8),tuple(np.maximum(sh,el)+.8),cream,res=.045)
    soft(lambda X:cap(X,tuple(el),tuple(wr),.30,.24),tuple(np.minimum(el,wr)-.6),tuple(np.maximum(el,wr)+.6),skin,res=.04)
    j=len(P); lathe([(.34,-.28),(.42,-.24),(.56,.36),(.58,.44),(.50,.46),(.36,.10)],hood,30); lathe([(.555,.30),(.62,.34),(.63,.44),(.55,.47)],gl,30); xf(j,T(el)@q)
    j=len(P); sweep(hring((0,0,.68),.285,.285,20),.05,gl,True,n=6); sweep(hring((0,0,.79),.28,.28,20),.04,cy,True,n=6); xf(j,T(el)@q)
    hand(wr+d.normalized()*.27,d,s,skin,.92); wt(k,W)
done('Arms')
for s,n in((-1,'R'),(1,'L')):
    k=len(P); soft(lambda X:join(.12,cap(X,(s*.52,.04,1.2),(s*.54,.04,.45),.34,.32),ell(X,(s*.55,-.26,.27),(.36,.62,.30))),(s*.5-.7,-1.2,-.1),(s*.5+.7,.7,1.7),boot,res=.04); sweep(hring((s*.54,.04,.80),.36,.36,20),.05,gl,True,n=6); wt(k,lambda p,n=n:{'Foot'+n:1} if p.z<.45 else lerpw(['Foot'+n,'Leg'+n],(p.z-.45)/.35))
done('Feet')
ZT,ZB=2.52,.42; NS=8
def skirtP(a,t): f=1+(.085*math.sin(a*8)+.03*math.sin(a*5+1))*t; e=t**.85; return Vector(((1.14+.58*e)*f*math.cos(a),(.96+.56*e)*f*math.sin(a)+.02,ZT-(ZT-ZB)*t))
for i in range(NS):
    for j in range(3): bone(f'Sk{i}_{j}',skirtP(TAU*i/NS,(.10,.40,.70)[j]),f'Sk{i}_{j-1}' if j else 'Hips')
def skw(p):
    a=math.atan2((p.y-.02)/1.36,p.x/1.5)%TAU; q=a/TAU*NS; i=int(q)%NS; f=q-int(q); f=f*f*(3-2*f); t=(ZT-p.z)/(ZT-ZB); o={}
    x=min(1,max(0,(t-.05)/.2)) if t<.40 else (1+min(1,(t-.40)/.22) if t<.70 else 2+min(1,(t-.70)/.2))
    for c,w in((i,1-f),((i+1)%NS,f)):
        for b,k in lerpw(['Hips']+[f'Sk{c}_{j}' for j in range(3)],x).items(): o[b]=o.get(b,0)+w*k
    return o
grid(lambda u,t:(skirtP(u*TAU,t),((1-t)*2.3,u*TAU*1.52,'tan',.92,.5)),420,80,band,True,.08); sweep([skirtP(TAU*i/110,1) for i in range(110)],.06,gl,True,n=6)
def apron(u,t): x=u*2-1; q=skirtP(-math.pi/2+x*(.40+.14*t)/1.4,t*.80+.02); return Vector((x*(.40+.14*t),q.y-.15+.05*x*x,q.z))
grid(lambda u,t:(apron(u,t),((1-t)*1.8,u*1.0,'teal',.6,.34)),60,90,band,False,.07)
for u in(0,1): sweep([apron(u,j/16) for j in range(17)],.04,gl,n=6)
sweep([apron(i/8,1) for i in range(9)],.055,gl,n=6); wt(0,skw); done('Skirt')
# ---------- head
HZ=5.50
hf=lambda X:join(.24,rnd(X,(0,.02,HZ),(1.14,1.0,1.06),.64),ell(X,(0,-.40,HZ-.55),(.88,.62,.48)))
soft(hf,(-1.5,-1.4,4.2),(1.5,1.4,6.8),skin,res=.042)
soft(lambda X:ell(X,(0,-1.13,HZ-.16),(.21,.23,.19)),(-.5,-1.6,HZ-.5),(.5,-.6,HZ+.4),skin,res=.026)
for s in(-1,1): soft(lambda X:np.maximum(hf(X)-.016,ell(X,(s*.72,-.85,HZ-.30),(.22,.5,.14))),(-1.3,-1.5,HZ-.7),(1.3,0,HZ+.1),blush,res=.022)
soft(lambda X:np.maximum(join(.1,ell(X,(0,.02,HZ+.22),(1.24,1.12,1.08)),ell(X,(0,.4,HZ-.4),(1.12,.80,.9))),-np.maximum(rnd(X,(0,-1.05,HZ-.38),(1.0,.9,1.0),.45),X[1]+.10)),(-1.6,-1.4,4.2),(1.6,1.5,7),hair,res=.045)
soft(lambda X:join(.06,*[cap(X,(x0,-.80,HZ+.80),(x1,-.98,HZ+.52),.15,.085) for x0,x1 in((-.55,-.80),(-.25,-.45),(.10,-.08),(.40,.38),(.62,.82))]),(-1.3,-1.5,HZ+.3),(1.3,-.5,HZ+1.4),hair,res=.032)
for o in P: WF[o.name]=lambda p:{'Head':1}
# two thick braids with gold bands: chains of 3
for s,n in((-1,'R'),(1,'L')):
    k=len(P); pts=[Vector((s*(1.10+.06*i-.02*i*i),-.52-.09*i,HZ-.35-.40*i)) for i in range(6)]
    for i,q in enumerate(pts): soft(lambda X:join(.05,ell(X,tuple(q+Vector((s*.07,0,.03))),(.21-.014*i,.20-.014*i,.24)),ell(X,tuple(q-Vector((s*.07,0,.06))),(.20-.014*i,.20-.014*i,.23))),tuple(np.array(q)-.5),tuple(np.array(q)+.5),hair,res=.034)
    sweep(hring(tuple(pts[4]+Vector((0,0,-.14))),.20,.20,18),.055,gl,True,n=6); ball(tuple(pts[5]+Vector((0,0,-.22))),(.12,.12,.12),cy,2)
    for j in range(3): bone(f'Lap{n}_{j}',pts[1+j*1]+Vector((0,0,.15-.30*j)),f'Lap{n}_{j-1}' if j else 'Head')
    wt(k,lambda p,n=n:lerpw(['Head']+[f'Lap{n}_{j}' for j in range(3)],max(0,(HZ-.45-p.z)/.42)))
done('Head')
# ---------- the hood: a shell on the head, a long cloth down her back (5 chains of 4)
def hoodP(u,t): # over the head from brow to nape, then down
    a=math.radians(-40)+math.radians(260)*u; w=1+(.05*math.sin(u*31)+.03*math.sin(u*17))*max(0,t-.3); top=min(1,t/.34); drop=max(0,t-.34)/.66; r=math.sin(top*math.pi*.5)**.8*(1.40)+.10*drop; z=HZ+.10+1.34*math.cos(top*math.pi*.5)-3.5*drop**1.05
    return Vector((r*1.02*w*math.cos(a),.12+(r*.98+.35*drop*max(0,math.sin(a)))*w*math.sin(a),z))
def hcol(u,t): d=(1-t)*3.6; e=min(u,1-u)*6; return C_['gold'] if e<.12 else (band(d,u*6.6,'teal',.82,.46) if d<.90 else C_['teal'])
grid(lambda u,t:(hoodP(u,.02+.98*t),(u,t)),260,170,hcol,False,.10)
soft(lambda X:np.maximum(ell(X,(0,.10,HZ+.30),(1.40,1.30,1.18)),HZ+.62-X[2]),(-1.7,-1.5,HZ+.4),(1.7,1.7,HZ+1.7),hood,res=.05)
for i in range(5):
    for j in range(4): bone(f'Cape{i}_{j}',hoodP(.12+.19*i,.42+.145*j),f'Cape{i}_{j-1}' if j else 'Head')
def hdw(p):
    a=(math.degrees(math.atan2(p.y-.12,p.x))+90)%360-90; u=max(0,min(1,(a+40)/260)) if a>-90 else 0; q=max(0,min(3.999,(u-.12)/.19)); i=int(q); f=q-i; f=f*f*(3-2*f); x=max(0,(HZ+.05-p.z)/.80); o={}
    for c,k in((i,1-f),(i+1,f)):
        for b,w in lerpw(['Head']+[f'Cape{c}_{j}' for j in range(4)],x).items(): o[b]=o.get(b,0)+k*w
    return o
wt(0,hdw); k=len(P)
sweep([(1.42*math.cos(a),.10+1.34*math.sin(a),HZ+.62-.07*math.sin(a)) for a in [TAU*i/48 for i in range(48)]],.095,gl,True,n=8); sweep([(1.40*math.cos(a),.10+1.32*math.sin(a),HZ+.80-.07*math.sin(a)) for a in [TAU*i/48 for i in range(48)]],.05,gl,True,n=6)
gem((0,-1.25,HZ+.72),.23,RX(math.pi/2-.10),cy,rays=9)
for i in range(-3,4):
    if i: a=-math.pi/2+i*.26; lathe([(0,-.20),(.05,-.14),(.055,-.08),(.018,0),(0,0)],gl,8,(1.42*math.cos(a),.09+1.35*math.sin(a),HZ+.56))
wt(k,'Head'); done('Hood')
# ---------- face
for s,n in((-1,'R'),(1,'L')):
    bone('Brow'+n,(s*.44,-.98,HZ+.46),'Head'); k=len(P); sweep([(s*.24,-1.03,HZ+.42),(s*.46,-1.045,HZ+.50),(s*.74,-.93,HZ+.41)],lambda t:.075*(1-.55*t),hair,n=8); wt(k,'Brow'+n)
bone('MouthA',(0,-1.0,HZ-.50),'Head'); bone('MouthB',(0,-1.0,HZ-.52),'Head'); bone('Jaw',(0,-.3,HZ-.4),'Head')
k=len(P); sweep([(-.30,-.965,HZ-.44),(-.16,-1.04,HZ-.52),(0,-1.065,HZ-.545),(.16,-1.04,HZ-.52),(.30,-.965,HZ-.44)],lambda t:.022+.032*math.sin(math.pi*t),lipm,n=8); wt(k,'MouthA')
k=len(P); ball((0,-1.005,HZ-.54),(.17,.09,.15),red,3); ball((0,-1.05,HZ-.61),(.10,.055,.065),tongue,2); sweep([(.18*math.cos(a),-1.055+.02*abs(math.cos(a)),HZ-.54+.165*math.sin(a)) for a in [TAU*i/22 for i in range(22)]],.036,lipm,True,n=6); wt(k,'MouthB')
done('Brows')
for s in(-1,1): LID=eye(s,s*.44,-.985,HZ+.06,.155,.235,skin,inkb,None,.018)
finish('Keeper2',[('Body',1024,5200),('Arms',512,3600),('Feet',256,800),('Skirt',1024,4200),('Head',1024,6500),('Hood',1024,4600),('Brows',128,900),('Eyes',64,300),('LidsU',64,5000),('LidsD',64,5000)])
