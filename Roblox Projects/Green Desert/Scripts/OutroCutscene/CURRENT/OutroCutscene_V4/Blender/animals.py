# The outro's animals. Same workshop as Soalar and the villagers: soft shapes joined smoothly, hand-painted look baked to one texture, bones.
# python3 animals.py Doe look | bake      feet at z 0, looks to -y
exec(open('/home/claude/art/v2/base.py').read()); OUT='/home/claude/outro/an/'
fur=mat('fur',None,.9,0,.09,1.3,wear=.10,dirt=.45,bump=.22); eyeM=mat('eyeA','140d0c',.12,0,0,wear=0,dirt=0); horn=mat('hornA','cdb083',.6,0,.14,2,wear=.3,dirt=.55,bump=.25); hoof=mat('hoofA','2c211d',.5,0,.1,2,wear=.2); noseM=mat('noseA','221715',.25,0,.05,wear=.1,dirt=.2); pink=mat('pinkA','d98a80',.6,0,.05,wear=0,dirt=.3); feather=mat('featherA',None,.7,0,.08,1.6,wear=.0,dirt=.12 if WHO in('Songbird','Crane','Duck') else .4,bump=0); beak=mat('beakA','f0a02c',.35,0,.08,2,wear=.3,dirt=.3)
rgb_=lambda h:np.array(lin(h)[:3])
def sst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def pelt(fn,lo,hi,col,res=.05,m=None):
    """a soft shape whose colour at every point comes from col(x,y,z) -> (n,3)"""
    o=soft(fn,lo,hi,m or fur,res=res); me=o.data; n=len(me.vertices); v=np.empty(n*3); me.vertices.foreach_get('co',v); v=v.reshape(-1,3)
    c=np.clip(col(v[:,0],v[:,1],v[:,2]),0,1); at=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[c,np.ones(n)].ravel().astype(np.float32)); return o
def mixc(base,*layers):
    c=base if base.ndim==2 else None
    for k,h in layers: c=c*(1-k[:,None])+rgb_(h)*k[:,None]
    return c
def flat(h,x): return np.repeat(rgb_(h)[None],len(x),0)
SEG=[]
def seg(b,a,z,r=.3): SEG.append((b,Vector(a),Vector(z),r))
def skinw(p):
    w=[]
    for b,a,z,r in SEG:
        d=z-a; t=max(0,min(1,(p-a).dot(d)/max(d.length_squared,1e-6))); q=(p-(a+d*t)).length/r; w.append((math.exp(-q*q*1.5),b))
    w.sort(reverse=True); o={}
    for x,b in w[:4]: o[b]=o.get(b,0)+x
    s=sum(o.values()); return {b:x/s for b,x in o.items()} if s>1e-12 else {w[0][1]:1}
def own(k,b=None): wt(k,(lambda p:skinw(p)) if b is None else b)
def eye2(x,y,z,r,tilt=0): # a glossy dark eye with a light in it, on both sides
    for s in(-1,1):
        k=len(P); ball((s*x,y,z),(r*.62,r*.95,r),eyeM,3); ball((s*(x+r*.40),y-r*.42,z+r*.40),r*.27,shine,2); own(k,'Head')
def legs4(spec): # name -> list of three joints + end + radii ; adds bones and segments
    for n,pts,rs,par in spec:
        for s,q in((-1,'R'),(1,'L')):
            L=[(s*p[0],p[1],p[2]) for p in pts]; prev=par
            for i,b in enumerate(('Up','Lo','Ft')): bone(b+n+q,L[i],prev); seg(b+n+q,L[i],L[i+1],rs[i]); prev=b+n+q
# ---------------------------------------------------------------- deer
def deer(kind):
    stag=kind=='Stag'; fawn=kind=='Fawn'
    base,dark,belly,leg=('a5622f','6f3c1d','ecd5ac','8a4f28') if stag else ('c98246','96592d','f6e6c6','b87440')
    B=1.12 if stag else 1; H=1.22 if fawn else 1; nk=1.35 if stag else 1
    bone('Root',(0,0,0)); bone('Hips',(0,1.15,3.45),'Root'); bone('Spine',(0,.3,3.5),'Hips'); bone('Chest',(0,-.75,3.5),'Spine'); bone('Neck',(0,-1.35,3.85),'Chest'); bone('Neck2',(0,-1.85,4.7),'Neck'); bone('Head',(0,-2.15,5.35),'Neck2'); bone('Tail1',(0,1.85,3.75),'Hips')
    for s,q in((-1,'R'),(1,'L')): bone('Ear'+q,(s*.38,-2.0,5.85),'Head')
    FL=[(.50,-1.05,3.15),(.50,-.98,1.70),(.50,-1.05,.55),(.50,-1.18,.05)]; HL=[(.52,1.30,3.15),(.56,.95,2.10),(.56,1.62,1.10),(.56,1.42,.10)]
    seg('Hips',(0,1.5,3.4),(0,.8,3.4),.85); seg('Spine',(0,.6,3.4),(0,-.3,3.4),.85); seg('Chest',(0,-.5,3.4),(0,-1.2,3.5),.85); seg('Neck',(0,-1.35,3.85),(0,-1.85,4.7),.55); seg('Neck2',(0,-1.85,4.7),(0,-2.1,5.2),.45); seg('Head',(0,-2.15,5.45),(0,-3.2,5.25),.5)
    legs4([('F',FL,(.42,.26,.24),'Chest'),('H',HL,(.52,.26,.24),'Hips')])
    def body(X):
        X=(np.abs(X[0]),X[1],X[2])
        d=join(.45,ell(X,(0,1.05,3.42),(.80*B,1.05,.84*B)),ell(X,(0,.1,3.36),(.74*B,1.35,.78*B)),ell(X,(0,-.95,3.46),(.80*B,.92,.94*B)))
        d=su(d,cap(X,(0,-1.25,3.85),(0,-1.95,4.95),.50*nk,.34*nk),.32); d=su(d,cap(X,(0,-1.95,4.95),(0,-2.2,5.35),.34*nk,.36),.2)
        d=su(d,ell(X,(0,-2.32,5.46),(.46*H,.56*H,.47*H)),.18); d=su(d,cap(X,(0,-2.55,5.36),(0,-3.12,5.14),.33*H,.205*H),.16)
        a,b_,c,e=FL; l=join(.14,cap(X,a,b_,.30,.17),cap(X,b_,c,.165,.125),cap(X,c,e,.13,.145)); d=su(d,l,.28)
        a,b_,c,e=HL; l=join(.14,cap(X,a,b_,.50,.27),cap(X,b_,c,.24,.13),cap(X,c,e,.13,.145)); d=su(d,l,.34)
        d=su(d,cap(X,(0,1.80,3.80),(0,2.22,3.42),.17,.12),.14)
        if stag: d=su(d,ell(X,(0,-1.45,3.75),(.42,.42,.85)),.3) # the mane on his chest
        return d
    def col(x,y,z):
        c=flat(base,x); ax=np.abs(x)
        n=np.array([noise.noise(Vector((a*1.7,b*1.7,q*1.7))) for a,b,q in zip(x,y,z)]) if len(x)<200000 else np.zeros(len(x))
        c=mixc(c,(sst(3.6,4.5,z+n*.3)*sst(-1.9,-1.2,y)*.75,dark),(sst(3.15,2.55,z+.12*n)*(z>2.3)*sst(.62,.30,ax)*(np.abs(y)<1.75),belly))
        c=mixc(c,(sst(-2.75,-3.0,y)*.5*(z<5.25),belly),(sst(5.05,4.75,z)*(y<-1.9)*sst(.35,.1,ax)*.95,belly)) # chin and throat
        c=mixc(c,(sst(1.9,1.2,z)*.8,leg),(sst(.42,.30,z),'2c211d'))
        c=mixc(c,(sst(1.75,1.95,y)*(z<3.85),'fdf6e6')) # the white under the tail
        c=mixc(c,(sst(.30,.12,np.sqrt((ax-.30)**2+(y+2.72)**2+(z-5.62)**2))*.45,belly)) # light round the eyes
        if not stag: # spots on the back
            rr=random.Random(4)
            for _ in range(46 if fawn else 26):
                sx,sy,sz=rr.uniform(.12,.82),rr.uniform(-1.3,1.8),rr.uniform(3.35,4.25); c=mixc(c,(sst(.125 if fawn else .10,.055,np.sqrt((ax-sx)**2+(y-sy)**2+(z-sz)**2*1.2)),'fbeed2'))
        return c
    k=len(P); pelt(body,(-1.2,-3.6,-.15),(1.2,2.6,6.3),col,res=.05); own(k)
    k=len(P); ell_=lambda X:ell(X,(0,-3.27,5.24),(.155*H,.10,.115)); soft(ell_,(-.3,-3.5,5),(.3,-3.0,5.5),noseM,res=.02); own(k,'Head'); eye2(.335*H,-2.62,5.60,.165*H)
    for s,q in((-1,'R'),(1,'L')): # ears
        k=len(P); a=Vector((s*.30,-2.02,5.80)); b=Vector((s*(1.15 if fawn else 1.0),-1.92,6.32 if fawn else 6.15)); d=(b-a).normalized()
        f1=lambda X:cap(X,tuple(a),tuple(a.lerp(b,.55)),.10,.21,1,.55); f2=lambda X:su(f1(X),cap(X,tuple(a.lerp(b,.55)),tuple(b),.21,.035,1,.55),.05)
        pelt(f2,(min(a.x,b.x)-.3,-2.4,5.5),(max(a.x,b.x)+.3,-1.5,6.7),lambda x,y,z:mixc(flat(base,x),(sst(-1.98,-2.06,y),'f3cdb0'),(sst(6.1,6.35,z)*.6,dark)),res=.028); own(k,'Ear'+q)
    if stag: # antlers
        for s in(-1,1):
            k=len(P); A=bez((s*.20,-2.12,5.82),(s*.45,-1.75,6.7),(s*1.35,-1.55,6.9),(s*1.25,-2.05,8.1),18); sweep(A,lambda t:.105*(1-t*.72)+.012,horn,n=9)
            for t,v,l in((.16,(s*.05,-.75,.55),.72),(.45,(s*.25,-.62,.75),.85),(.66,(s*.55,.15,.80),.72),(.84,(-s*.35,-.1,.85),.55)):
                p=A[int(t*18)]; v=Vector(v).normalized(); sweep(bez(p,p+v*l*.4,p+v*l*.75+Vector((0,0,.06)),p+v*l+Vector((0,0,.16)),8),lambda u:.075*(1-u*.8)+.010,horn,n=7)
            own(k,'Head')
# ---------------------------------------------------------------- fox (about 5 long; made small on the stage)
def fox():
    bone('Root',(0,0,0)); bone('Hips',(0,1.0,2.3),'Root'); bone('Spine',(0,.2,2.35),'Hips'); bone('Chest',(0,-.65,2.35),'Spine'); bone('Neck',(0,-1.15,2.65),'Chest'); bone('Head',(0,-1.55,3.2),'Neck'); bone('Tail1',(0,1.6,2.45),'Hips'); bone('Tail2',(0,2.6,2.35),'Tail1'); bone('Tail3',(0,3.6,2.35),'Tail2')
    for s,q in((-1,'R'),(1,'L')): bone('Ear'+q,(s*.42,-1.5,3.75),'Head')
    FL=[(.38,-.85,2.05),(.38,-.80,1.15),(.38,-.85,.42),(.38,-1.02,.10)]; HL=[(.40,1.05,2.05),(.44,.75,1.30),(.44,1.32,.72),(.44,1.10,.10)]
    seg('Hips',(0,1.3,2.3),(0,.6,2.3),.62); seg('Spine',(0,.4,2.3),(0,-.2,2.3),.62); seg('Chest',(0,-.4,2.3),(0,-.95,2.4),.62); seg('Neck',(0,-1.1,2.6),(0,-1.45,3.0),.45); seg('Head',(0,-1.65,3.3),(0,-2.6,3.05),.62); seg('Tail1',(0,1.75,2.4),(0,2.4,2.35),.42); seg('Tail2',(0,2.6,2.35),(0,3.4,2.35),.5); seg('Tail3',(0,3.6,2.35),(0,4.4,2.5),.5)
    legs4([('F',FL,(.34,.24,.24),'Chest'),('H',HL,(.42,.24,.24),'Hips')])
    def body(X):
        X=(np.abs(X[0]),X[1],X[2]); d=join(.35,ell(X,(0,.85,2.3),(.60,.80,.60)),ell(X,(0,.1,2.26),(.55,1.0,.55)),ell(X,(0,-.70,2.34),(.62,.72,.68)))
        d=su(d,cap(X,(0,-1.0,2.6),(0,-1.45,3.1),.46,.42),.25); d=su(d,ell(X,(0,-1.62,3.32),(.68,.56,.52)),.18); d=su(d,cap(X,(0,-1.95,3.18),(0,-2.62,3.02),.30,.13),.20)
        a,b,c,e=FL; d=su(d,join(.10,cap(X,a,b,.26,.17),cap(X,b,c,.165,.14),cap(X,c,e,.145,.17)),.2); a,b,c,e=HL; d=su(d,join(.10,cap(X,a,b,.40,.24),cap(X,b,c,.21,.13),cap(X,c,e,.14,.17)),.24)
        d=su(d,cap(X,(0,1.45,2.45),(0,2.35,2.32),.17,.40),.14); d=su(d,cap(X,(0,2.35,2.32),(0,3.45,2.34),.40,.50),.2); return su(d,cap(X,(0,3.45,2.34),(0,4.45,2.55),.50,.05),.2)
    O_='d9651f'
    def col(x,y,z):
        ax=np.abs(x); c=flat(O_,x); c=mixc(c,(sst(2.6,2.95,z)*(y>-1)*.45,'a8431a'),(sst(2.05,1.75,z)*sst(.5,.25,ax)*(y>-1.4)*(z>1.2),'fff3e0'),(sst(1.45,1.0,z),'2e211f'))
        c=mixc(c,(sst(3.75,3.95,y),'fff6e6')); c=mixc(c,(sst(3.22,3.02,z+(ax-.35)*.35)*(y<-1.35)*sst(2.2,2.5,z),'fff6e6')); return mixc(c,(sst(2.7,2.35,z)*(y<-1.05)*(y>-1.9)*sst(.45,.2,ax),'fff6e6'))
    k=len(P); pelt(body,(-1.1,-3,-.1),(1.1,4.8,4.1),col,res=.045); own(k); k=len(P); ball((0,-2.72,3.10),(.115,.09,.095),noseM,3); own(k,'Head'); eye2(.40,-2.02,3.42,.135)
    for s,q in((-1,'R'),(1,'L')):
        k=len(P); f=lambda X:cap(X,(s*.40,-1.52,3.62),(s*.60,-1.42,4.36),.36,.07,1,.45); pelt(f,(s*.5-.5,-2,3.3),(s*.5+.5,-1,4.7),lambda x,y,z:mixc(flat(O_,x),(sst(-1.50,-1.58,y)*(z<4.2),'ffe9d0'),(sst(4.0,4.2,z),'2e211f')),res=.028); own(k,'Ear'+q)
# ---------------------------------------------------------------- rabbit (about 4 long)
def rabbit():
    bone('Root',(0,0,0)); bone('Hips',(0,.75,1.25),'Root'); bone('Spine',(0,.1,1.5),'Hips'); bone('Chest',(0,-.55,1.45),'Spine'); bone('Neck',(0,-.9,1.8),'Chest'); bone('Head',(0,-1.1,2.25),'Neck'); bone('Tail1',(0,1.55,1.35),'Hips')
    for s,q in((-1,'R'),(1,'L')): bone('Ear'+q,(s*.24,-.95,2.75),'Head'); bone('EarT'+q,(s*.32,-.72,3.55),'Ear'+q)
    FL=[(.36,-.75,1.15),(.38,-.78,.65),(.38,-.85,.25),(.38,-1.05,.12)]; HL=[(.62,.70,1.05),(.72,.25,.70),(.70,.85,.30),(.68,-.05,.13)]
    seg('Hips',(0,1.1,1.25),(0,.5,1.3),.85); seg('Spine',(0,.3,1.4),(0,-.1,1.4),.8); seg('Chest',(0,-.35,1.4),(0,-.75,1.45),.65); seg('Neck',(0,-.85,1.75),(0,-1.0,2.0),.42); seg('Head',(0,-1.1,2.35),(0,-1.75,2.2),.6)
    legs4([('F',FL,(.30,.22,.22),'Chest'),('H',HL,(.50,.28,.26),'Hips')])
    def body(X):
        X=(np.abs(X[0]),X[1],X[2]); d=join(.35,ell(X,(0,.72,1.25),(.86,.95,.98)),ell(X,(0,-.05,1.38),(.72,.95,.80)),ell(X,(0,-.62,1.38),(.60,.58,.68)))
        d=su(d,ell(X,(0,-1.20,2.32),(.56,.66,.54)),.22); d=su(d,ell(X,(0,-1.70,2.18),(.32,.30,.27)),.14); d=su(d,ell(X,(.28,-1.45,2.14),(.24,.26,.22)),.12)
        a,b,c,e=FL; d=su(d,join(.10,cap(X,a,b,.24,.17),cap(X,b,c,.17,.16),cap(X,c,e,.16,.16)),.18); d=su(d,ell(X,(.62,.62,.92),(.36,.72,.70)),.12); d=su(d,cap(X,(.70,.75,.17),(.68,-.18,.15),.18,.19),.10); return su(d,ell(X,(0,1.62,1.42),(.30,.30,.32)),.05)
    b0='c9a27a'
    def col(x,y,z):
        ax=np.abs(x); c=flat(b0,x); c=mixc(c,(sst(1.7,2.2,z)*(y>-.7)*.35,'8f6a48'),(sst(.85,.45,z)*sst(.75,.3,ax)*.9,'fff4e4'),(sst(1.38,1.5,y)*(z>1.05)*(ax<.36),'fffaf0'),(sst(2.18,1.98,z)*(y<-1.1)*.95,'fff4e4'),(sst(.3,.16,z)*.8,'fff4e4'))
        return mixc(c,(sst(.34,.2,np.sqrt((ax-.44)**2+(y+1.45)**2+(z-2.48)**2))*.45,'fff4e4'))
    k=len(P); pelt(body,(-1.4,-2.3,-.1),(1.4,2.1,3.1),col,res=.04); own(k); k=len(P); ball((0,-1.985,2.27),(.085,.06,.065),pink,3); own(k,'Head'); eye2(.45,-1.47,2.48,.165)
    for s,q in((-1,'R'),(1,'L')):
        k=len(P); f=lambda X:su(cap(X,(s*.22,-.98,2.65),(s*.32,-.74,3.45),.14,.23,1,.45),cap(X,(s*.32,-.74,3.45),(s*.42,-.50,4.15),.23,.13,1,.45),.05); pelt(f,(s*.35-.5,-1.4,2.4),(s*.35+.5,-.1,4.4),lambda x,y,z:mixc(flat(b0,x),(sst(-.02,-.09,y-(-.98+(z-2.65)*.31))*(np.abs(x-s*.31)<.13),'efb3a4')),res=.026)
        wt(k,(lambda q:(lambda p:lerpw(['Ear'+q,'EarT'+q],(p.z-3.2)/.6)))(q))
# ---------------------------------------------------------------- bear
def bear():
    bone('Root',(0,0,0)); bone('Hips',(0,1.6,3.4),'Root'); bone('Spine',(0,.3,3.6),'Hips'); bone('Chest',(0,-1.1,3.6),'Spine'); bone('Neck',(0,-2.0,3.9),'Chest'); bone('Head',(0,-2.6,4.35),'Neck')
    for s,q in((-1,'R'),(1,'L')): bone('Ear'+q,(s*.62,-2.55,5.25),'Head')
    FL=[(.88,-1.35,3.0),(.92,-1.30,1.65),(.92,-1.32,.65),(.92,-1.75,.28)]; HL=[(.90,1.65,3.0),(.95,1.25,1.75),(.95,1.75,.75),(.95,1.20,.28)]
    seg('Hips',(0,2.1,3.3),(0,1.1,3.4),1.4); seg('Spine',(0,.7,3.5),(0,-.3,3.5),1.4); seg('Chest',(0,-.7,3.5),(0,-1.5,3.6),1.35); seg('Neck',(0,-1.95,3.9),(0,-2.35,4.15),.9); seg('Head',(0,-2.75,4.5),(0,-3.9,4.1),.95)
    legs4([('F',FL,(.7,.5,.5),'Chest'),('H',HL,(.75,.5,.5),'Hips')])
    def body(X):
        X=(np.abs(X[0]),X[1],X[2]); d=join(.6,ell(X,(0,1.45,3.35),(1.42,1.45,1.35)),ell(X,(0,.1,3.45),(1.38,1.8,1.32)),ell(X,(0,-1.25,3.62),(1.36,1.20,1.42)))
        d=su(d,cap(X,(0,-1.8,3.95),(0,-2.55,4.35),1.0,.86),.4); d=su(d,ell(X,(0,-2.78,4.52),(.98,.86,.86)),.3); d=su(d,cap(X,(0,-3.35,4.24),(0,-3.88,4.10),.50,.38),.22)
        a,b,c,e=FL; d=su(d,join(.2,cap(X,a,b,.66,.46),cap(X,b,c,.46,.42),cap(X,c,e,.40,.40)),.35); a,b,c,e=HL; d=su(d,join(.2,cap(X,a,b,.80,.52),cap(X,b,c,.50,.42),cap(X,c,e,.42,.40)),.4); return su(d,ell(X,(0,2.92,3.75),(.26,.24,.24)),.1)
    def col(x,y,z):
        ax=np.abs(x); c=flat('7a4a2b',x); c=mixc(c,(sst(4.0,4.9,z)*(y>-2.0)*.5,'9a6238'),(sst(2.2,1.0,z)*.6,'4c2c1b'),(sst(-3.38,-3.55,y)*sst(4.72,4.5,z)*.9,'d6a56e')); return mixc(c,(sst(.42,.30,np.abs(z-(3.05+.35*(1-(ax/.95)**2))))*(y<-2.0)*(z<3.7)*(ax<.95)*.0,'e8c79a'))
    k=len(P); pelt(body,(-2.2,-4.4,-.15),(2.2,3.4,5.6),col,res=.075); own(k); k=len(P); ball((0,-4.22,4.30),(.22,.14,.165),noseM,3); own(k,'Head'); eye2(.47,-3.44,4.78,.165)
    for s,q in((-1,'R'),(1,'L')): k=len(P); pelt(lambda X:ell(X,(s*.72,-2.55,5.28),(.34,.18,.34)),(s*.72-.5,-3,4.8),(s*.72+.5,-2.2,5.8),lambda x,y,z:mixc(flat('7a4a2b',x),(sst(-2.63,-2.70,y)*(np.sqrt((x-s*.72)**2+(z-5.28)**2)<.21),'c08a5c')),res=.03); own(k,'Ear'+q)
# ---------------------------------------------------------------- squirrel (upright, about 4 high)
def squirrel():
    bone('Root',(0,0,0)); bone('Hips',(0,.35,.9),'Root'); bone('Chest',(0,-.05,1.75),'Hips'); bone('Head',(0,-.35,2.45),'Chest'); bone('Tail1',(0,1.0,.75),'Hips'); bone('Tail2',(0,1.55,1.9),'Tail1'); bone('Tail3',(0,1.35,3.1),'Tail2')
    for s,q in((-1,'R'),(1,'L')): bone('Arm'+q,(s*.42,-.35,1.75),'Chest'); bone('Leg'+q,(s*.5,.2,.7),'Hips'); bone('Ear'+q,(s*.3,-.3,3.1),'Head'); seg('Arm'+q,(s*.45,-.45,1.65),(s*.25,-.95,1.55),.2); seg('Leg'+q,(s*.62,.1,.5),(s*.6,-.6,.15),.35)
    seg('Hips',(0,.4,.7),(0,.3,1.1),.7); seg('Chest',(0,-.05,1.6),(0,-.15,2.0),.55); seg('Head',(0,-.45,2.65),(0,-.9,2.5),.55); seg('Tail1',(0,1.0,.6),(0,1.5,1.4),.42); seg('Tail2',(0,1.6,1.9),(0,1.5,2.8),.5); seg('Tail3',(0,1.35,3.1),(0,1.75,3.6),.5)
    def body(X):
        Y=X; X=(np.abs(X[0]),X[1],X[2]); d=join(.3,ell(X,(0,.25,.92),(.72,.70,.85)),ell(X,(0,-.08,1.65),(.52,.48,.66))); d=su(d,ell(X,(0,-.48,2.62),(.52,.56,.48)),.16); d=su(d,ell(X,(0,-.98,2.50),(.24,.22,.20)),.12); d=su(d,ell(X,(.24,-.75,2.44),(.22,.24,.2)),.1)
        d=su(d,ell(X,(.55,.12,.62),(.32,.55,.52)),.12); d=su(d,cap(X,(.58,.0,.14),(.56,-.68,.13),.16,.15),.1); d=su(d,join(.08,cap(X,(.42,-.30,1.85),(.46,-.62,1.5),.17,.13),cap(X,(.46,-.62,1.5),(.16,-.98,1.62),.13,.12)),.1)
        return su(d,join(.2,cap(X,(0,.85,.45),(0,1.45,1.15),.22,.46),cap(X,(0,1.45,1.15),(0,1.55,2.5),.46,.55),cap(X,(0,1.55,2.5),(0,1.35,3.2),.55,.48),cap(X,(0,1.35,3.2),(0,2.0,3.35),.46,.30)),.1)
    def col(x,y,z):
        ax=np.abs(x); c=flat('b8552a',x); c=mixc(c,(sst(-.18,-.38,y+(z-1.4)*.10)*(z<2.35)*(z>.35)*sst(.42,.28,ax),'fff0dc'),(sst(2.56,2.38,z)*(y<-.6),'fff0dc'),(sst(1.5,2.0,y)*(z>1)*.5,'e08a4a')); return mixc(c,(sst(.26,.15,np.sqrt((ax-.40)**2+(y+.78)**2+(z-2.76)**2))*.5,'fff0dc'))
    k=len(P); pelt(body,(-1.2,-1.5,-.1),(1.2,2.6,4.1),col,res=.04); own(k); k=len(P); ball((0,-1.20,2.56),(.07,.055,.055),noseM,3); own(k,'Head'); eye2(.40,-.83,2.76,.14); k=len(P); ball((0,-1.05,1.62),(.17,.17,.20),mat('acorn','8a5a2c',.5,0,.1,3),3); ball((0,-1.05,1.80),(.19,.19,.10),mat('acornT','5c3a1e',.7,0,.1,6),3); own(k,'ArmR')
    for s,q in((-1,'R'),(1,'L')): k=len(P); pelt(lambda X:cap(X,(s*.30,-.38,2.98),(s*.40,-.30,3.34),.17,.07,1,.5),(s*.35-.3,-.7,2.7),(s*.35+.3,0,3.7),lambda x,y,z:mixc(flat('b8552a',x),(sst(3.2,3.4,z),'6e2f18')),res=.024); own(k,'Ear'+q)
# ---------------------------------------------------------------- birds
def wing(s,q,root,span,chord,cols,parts=('WingA','WingB'),par='Body',th=.07,sweepb=.0,n=7):
    """a wing spread flat: long feathers in a fan, with two rows of short ones over them. cols: covert, middle, tips"""
    x0,y0,z0=root; L=span
    for i,b in enumerate(parts): bone(b+q,(s*(x0+L*(.0 if i==0 else (.42 if i==1 else .72))),y0,z0),(parts[i-1]+q) if i else par)
    k=len(P); V=[];F=[];C=[]
    def feathr(p,ang,l,w,c0,c1,zo):
        d=Vector((s*math.cos(ang),math.sin(ang),0)); u=Vector((-d.y,d.x,0)); b=len(V); 
        for j in range(6):
            t=j/5; ww=w*(.55+.45*math.sin(math.pi*min(1,t*.75+.12)))*(1 if t<.95 else .45)
            for a in(-1,0,1): V.append(p+d*l*t+u*ww*a*.5+Vector((0,0,zo+(.025 if a==0 else 0)-.10*t*t*l*.18))); C.append(rgb_(c0)*(1-t)+rgb_(c1)*t)
        for j in range(5):
            for a in(0,1): m=b+j*3+a; F.append((m,m+1,m+4,m+3))
    for row,(cnt,l0,l1,zo,ca,cb) in enumerate(((n+5,.62,1.0,0,cols[1],cols[2]),(n+3,.40,.55,.045,cols[0],cols[1]),(n+2,.24,.30,.085,cols[0],cols[0]))):
        for i in range(cnt):
            t=i/(cnt-1); px=x0+L*(.04+.60*t); ang=math.radians(88-82*t**1.6); l=chord*(l0+(l1*1.25-l0)*t**1.2)*(1 if row else 1.05); feathr(Vector((s*px,y0-.02+sweepb*t,z0)),ang,l,chord*.34*(1.1-.2*t),ca,cb,zo)
    me=bpy.data.meshes.new('w'); me.from_pydata([tuple(v) for v in V],[],F); at=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[np.array(C),np.ones(len(C))].ravel().astype(np.float32)); o=add(me,feather,False); o.modifiers.new('t','SOLIDIFY').thickness=th*.5
    a=lambda X:cap(X,(s*x0*.6,y0,z0+.03),(s*(x0+L*.66),y0-.03,z0+.03),chord*.13,chord*.05,1,1); pelt(a,(min(s*x0*.5,s*(x0+L*.7))-.3,y0-.5,z0-.4),(max(s*x0*.5,s*(x0+L*.7))+.3,y0+.5,z0+.5),lambda x,y,z:flat(cols[0],x),res=.04,m=feather)
    names=[b+q for b in parts]; cuts=[0,.42,.72]
    def fn(p):
        t=(abs(p.x)-x0)/L; 
        if t<.02: return {par:.5,names[0]:.5} if t>-.06 else {par:1}
        if len(names)==2: return lerpw(names,(t-.32)/.2)
        return lerpw(names,(t-.32)/.2 if t<.57 else 1+(t-.62)/.2)
    wt(k,fn)
def tailfan(root,n,l,w,spread,c0,c1,b='Tail1'):
    k=len(P); V=[];F=[];C=[]
    for i in range(n):
        a=math.radians(90+(i/(n-1)-.5)*spread); d=Vector((math.cos(a),math.sin(a),0)); u=Vector((-d.y,d.x,0)); q=len(V)
        for j in range(5):
            t=j/4; ww=w*(.5+.6*math.sin(math.pi*min(1,t*.72+.1)))*(1 if t<.95 else .5)
            for e in(-1,0,1): V.append(Vector(root)+d*l*t+u*ww*e*.5+Vector((0,0,(.03 if e==0 else 0)+.012*abs(i-n/2)))); C.append(rgb_(c0)*(1-t)+rgb_(c1)*t)
        for j in range(4):
            for e in(0,1): m=q+j*3+e; F.append((m,m+1,m+4,m+3))
    me=bpy.data.meshes.new('t'); me.from_pydata([tuple(v) for v in V],[],F); at=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[np.array(C),np.ones(len(C))].ravel().astype(np.float32)); o=add(me,feather,False); o.modifiers.new('t','SOLIDIFY').thickness=.04; own(k,b)
def songbird(): # white, coloured on the stage
    bone('Root',(0,0,0)); bone('Body',(0,0,1),'Root'); bone('Head',(0,-.85,1.35),'Body'); bone('Tail1',(0,1.05,1.05),'Body'); seg('Body',(0,.8,1),(0,-.5,1.1),.8); seg('Head',(0,-.95,1.45),(0,-1.3,1.5),.5)
    k=len(P); f=lambda X:su(su(ell(X,(0,.02,1.0),(.62,1.12,.60)),ell(X,(0,-.88,1.42),(.50,.52,.48)),.3),cap(X,(0,.8,1.02),(0,1.35,1.06),.30,.12),.25)
    pelt(f,(-.9,-1.6,.2),(.9,1.6,2.1),lambda x,y,z:mixc(flat('4f9fe8',x),(sst(1.05,.75,z)*(y>-1.2),'fff1dc'),(sst(1.35,1.15,z)*(y<-.9),'f0904a'),(sst(.95,.75,z)*sst(-.2,-.8,y)*.8,'f0904a')),res=.045,m=feather); own(k)
    k=len(P); lathe([(0,0),(.13,0),(.0,.42)],beak,10); move(P[k:],T((0,-1.32,1.42))@RX(math.pi/2+.1)); own(k,'Head'); eye2(.36,-1.10,1.52,.105)
    for s,q in((-1,'R'),(1,'L')): wing(s,q,(.35,-.15,1.15),2.3,1.15,('3f8bd8','2f6fc0','1c3f7c'))
    tailfan((0,1.2,1.05),5,1.0,.30,34,'3f8bd8','1c3f7c')
def crane():
    bone('Root',(0,0,0)); bone('Body',(0,.2,4.6),'Root'); bone('Neck',(0,-1.0,5.0),'Body'); bone('Neck2',(0,-1.55,6.2),'Neck'); bone('Neck3',(0,-1.45,7.4),'Neck2'); bone('Head',(0,-1.6,8.3),'Neck3'); bone('Tail1',(0,1.6,4.5),'Body')
    for s,q in((-1,'R'),(1,'L')): bone('Leg'+q,(s*.32,.35,4.0),'Body'); bone('Shin'+q,(s*.32,.5,2.1),'Leg'+q); seg('Leg'+q,(s*.32,.35,3.7),(s*.32,.48,2.3),.25); seg('Shin'+q,(s*.32,.5,1.9),(s*.32,.35,.1),.25)
    seg('Body',(0,1.3,4.5),(0,-.6,4.8),1.0); seg('Neck',(0,-1.05,5.1),(0,-1.5,6.0),.4); seg('Neck2',(0,-1.55,6.3),(0,-1.5,7.2),.4); seg('Neck3',(0,-1.45,7.5),(0,-1.55,8.1),.4); seg('Head',(0,-1.65,8.4),(0,-2.9,8.3),.45)
    N=bez((0,-.8,4.95),(0,-2.0,5.6),(0,-1.1,7.0),(0,-1.55,8.25),12)
    def body(X):
        X=(np.abs(X[0]),X[1],X[2]); d=su(ell(X,(0,.25,4.6),(.82,1.6,.80)),ell(X,(0,-.55,4.75),(.62,.75,.66)),.3)
        for i in range(12): d=su(d,cap(X,tuple(N[i]),tuple(N[i+1]),.34-.012*i,.33-.012*i),.12)
        d=su(d,ell(X,(0,-1.72,8.38),(.30,.42,.29)),.12); return su(d,cap(X,(.32,.35,4.2),(.32,.45,3.2),.26,.12),.25)
    k=len(P); pelt(body,(-1.2,-2.6,2.9),(1.2,2.3,9),lambda x,y,z:mixc(flat('fbf7ee',x),(sst(5.9,6.4,z)*sst(8.25,7.9,z)*(y>-1.55+.0*x)*.0,'222222'),(sst(8.42,8.55,z),'d8402f'),(sst(3.5,3.2,z),'3a3234'),(sst(1.2,1.7,y)*.4,'c9d4dc')),res=.055,m=feather); own(k)
    for s,q in((-1,'R'),(1,'L')):
        k=len(P); sweep([(s*.32,.45,3.35),(s*.32,.5,2.1),(s*.32,.42,1.0),(s*.32,.35,.12)],.085,hoof,n=8); ball((s*.32,.5,2.1),.12,hoof,2)
        for a in(-.55,0,.55): sweep([(s*.32,.35,.10),(s*.32+math.sin(a)*.42,.35-math.cos(a)*.52,.06)],.055,hoof,n=6)
        own(k)
    k=len(P); lathe([(0,0),(.12,0),(.085,.6),(.0,1.35)],beak,10); move(P[k:],T((0,-2.05,8.34))@RX(math.pi/2+.06)); own(k,'Head'); eye2(.235,-1.90,8.44,.075)
    for s,q in((-1,'R'),(1,'L')): wing(s,q,(.55,-.35,5.0),5.6,2.2,('fbf7ee','f1f1ee','23262e'),('WingA','WingB','WingC'),n=9,th=.09)
    tailfan((0,1.55,4.5),6,1.2,.45,46,'fbf7ee','3a3f4a')
def duck():
    bone('Root',(0,0,0)); bone('Body',(0,.2,.9),'Root'); bone('Neck',(0,-.95,1.25),'Body'); bone('Head',(0,-1.25,2.2),'Neck'); bone('Tail1',(0,1.55,1.25),'Body'); seg('Body',(0,1.2,.9),(0,-.7,.9),1.0); seg('Neck',(0,-1.0,1.4),(0,-1.15,1.95),.45); seg('Head',(0,-1.3,2.4),(0,-1.9,2.3),.5)
    def body(X):
        X=(np.abs(X[0]),X[1],X[2]); d=su(ell(X,(0,.25,.85),(.92,1.45,.78)),ell(X,(0,-.62,.92),(.74,.72,.72)),.35); d=su(d,cap(X,(0,-.95,1.3),(0,-1.2,2.1),.40,.34),.25); d=su(d,ell(X,(0,-1.32,2.42),(.44,.52,.44)),.14); return su(d,cap(X,(0,1.35,1.15),(0,1.95,1.55),.34,.10),.25)
    k=len(P); pelt(body,(-1.2,-2.1,-.05),(1.2,2.3,3.1),lambda x,y,z:mixc(flat('b9a48a',x),(sst(-.35,-.75,y)*(z<1.75),'7b3f22'),(sst(1.62,1.72,z)*(y<-.4),'fbf4e6'),(sst(1.76,1.84,z)*(y<-.3),'177a4b'),(sst(1.2,1.5,y),'fbf4e6'),(sst(.55,.3,z)*(y>-.4)*.8,'efe6d6')),res=.05,m=feather); own(k)
    k=len(P); soft(lambda X:su(ell(X,(0,-1.92,2.30),(.26,.36,.085)),ell(X,(0,-1.75,2.36),(.17,.2,.13)),.08),(-.4,-2.4,2.0),(.4,-1.4,2.7),beak,res=.03); own(k,'Head'); eye2(.36,-1.56,2.54,.10)
    for s,q in((-1,'R'),(1,'L')): wing(s,q,(.70,-.25,1.20),2.4,1.25,('a08a70','8a765f','4a3f38'))
    tailfan((0,1.65,1.35),5,.6,.3,40,'fbf4e6','e8dcc8')
def fish():
    bone('Root',(0,0,0)); bone('Body',(0,-.4,1),'Root'); bone('Head',(0,-.9,1),'Body'); bone('Mid',(0,.5,1),'Body'); bone('Tail1',(0,1.3,1),'Mid'); seg('Body',(0,-1.4,1),(0,-.1,1),.7); seg('Mid',(0,.4,1),(0,1.0,1),.6); seg('Tail1',(0,1.4,1),(0,2.4,1),.6)
    k=len(P); f=lambda X:su(su(ell(X,(0,-.35,1.0),(.38,1.35,.62)),cap(X,(0,.6,1),(0,1.4,1),.30,.13,.8,1),.3),su(cap(X,(0,1.4,1.05),(0,2.15,1.72),.13,.10,.55,1),cap(X,(0,1.4,.95),(0,2.15,.28),.13,.10,.55,1),.12),.14); g=lambda X:su(f(X),su(cap(X,(0,-.6,1.55),(0,.35,1.62),.10,.05,.6,1),cap(X,(0,-.2,1.72),(0,.35,1.62),.10,.05,.6,1),.2),.15)
    pelt(g,(-.7,-1.9,0),(.7,2.5,2.1),lambda x,y,z:mixc(flat('f28a2e',x),(sst(1.05,.75,z),'fff0d0'),(sst(1.35,1.6,z)*.7,'d8501c'),(sst(.10,.05,np.abs(y+.85+.12*np.sin(z*4)))*.9,'fff6e6'),(sst(.10,.05,np.abs(y-.35))*.9,'fff6e6')),res=.04); own(k); eye2(.27,-1.18,1.16,.11)
def butterfly(): # flat wings, white with a dark edge: tinted on the stage
    bone('Root',(0,0,0)); bone('Body',(0,0,1),'Root'); k=len(P); sweep(bez((0,-.7,1),(0,-.3,1.03),(0,.3,1.0),(0,.8,.95),8),lambda t:.09*math.sin(math.pi*min(1,.15+t*.8))+.02,noseM,n=8); 
    for s in(-1,1): sweep(bez((s*.04,-.68,1.04),(s*.15,-1.0,1.2),(s*.3,-1.2,1.3),(s*.36,-1.35,1.3),6),.018,noseM,n=5)
    own(k,'Body')
    for s,q in((-1,'R'),(1,'L')):
        bone('WingA'+q,(s*.05,0,1.02),'Body'); k=len(P); V=[];F=[];C=[]
        for a0,a1,l in((-70,28,1.75),(20,86,1.15)):
            b=len(V); nu,nv=14,7
            for j in range(nv+1):
                for i in range(nu+1):
                    t=i/nu; a=math.radians(a0+(a1-a0)*t); r=l*(j/nv)*(math.sin(math.pi*(.12+.76*t))**.45)*(1+.03*math.sin(t*22)); V.append((s*(.05+math.cos(a)*r),math.sin(a)*r,1.02+(.004 if l<1.5 else .02))); e=j/nv; q_=min(1,max(0,(e-.76)/.08)); base=rgb_('ffffff')*(1-.35*(e<.35)); dots=1 if(.86<e<.95 and math.sin(t*26)>.55) else 0; C.append(rgb_('ffffff') if dots else base*(1-q_)+rgb_('2a1c1a')*q_)
            for j in range(nv):
                for i in range(nu): m=b+j*(nu+1)+i; F.append((m,m+1,m+nu+2,m+nu+1))
        me=bpy.data.meshes.new('b'); me.from_pydata(V,[],F); at=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[np.array(C),np.ones(len(C))].ravel().astype(np.float32)); o=add(me,mat('flyW',None,.6,0,.0,1,wear=0,dirt=0)); o.modifiers.new('t','SOLIDIFY').thickness=.03; wt(k,'WingA'+q)
if WHO in('Songbird','Crane','Duck'): # feathers lie so close that baked light goes black between them: birds take their plain colours
    _bake=bpy.ops.object.bake
    class _B:
        def __getattr__(self,n): return getattr(bpy.ops.object,n)
    import types
    def bake(high,low,name,size):
        img=bpy.data.images.new(name,size,size,alpha=False); m=bpy.data.materials.new('T_'+name); m.use_nodes=True; t=m.node_tree; n=t.nodes.new('ShaderNodeTexImage'); n.image=img; t.nodes.active=n
        low.data.materials.clear(); low.data.materials.append(m)
        for p in low.data.polygons: p.material_index=0
        bpy.ops.object.select_all(action='DESELECT'); high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active=low; S.cycles.samples=16
        bpy.ops.object.bake(type='DIFFUSE',pass_filter={'COLOR'},use_selected_to_active=True,cage_extrusion=.05,max_ray_distance=.13,margin=10,use_clear=True)
        img.filepath_raw=OUT+name+'.png'; img.file_format='PNG'; img.save(); p=t.nodes['Principled BSDF']; t.links.new(n.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=1; return img
KIND={'Stag':(lambda:deer('Stag'),1024,6500),'Doe':(lambda:deer('Doe'),1024,5000),'Fawn':(lambda:deer('Fawn'),512,3600),'Fox':(fox,512,4000),'Rabbit':(rabbit,512,3200),'Bear':(bear,1024,5000),'Squirrel':(squirrel,512,3200),'Songbird':(songbird,512,1900),'Crane':(crane,1024,4000),'Duck':(duck,512,2400),'Fish':(fish,256,1000),'Butterfly':(butterfly,256,700)}
make,SIZE_,TRI=KIND[WHO]; make(); done('Body')
if MODE=='look':
    S.cycles.use_adaptive_sampling=True; hi=joined(real(SETS['Body']),'hi'); bb=[hi.matrix_world@Vector(c) for c in hi.bound_box]; lo_=Vector([min(b[i] for b in bb) for i in range(3)]); hi_=Vector([max(b[i] for b in bb) for i in range(3)]); mid=(lo_+hi_)/2; R_=(hi_-lo_).length
    c=bpy.data.cameras.new('c'); C=bpy.data.objects.new('c',c); S.collection.objects.link(C); S.camera=C; c.lens=60; S.render.resolution_x,S.render.resolution_y=520,460; S.cycles.samples=12
    for nm,d in(('a',(-1.0,-1.1,.35)),('b',(.35,-1.4,.12))): C.location=mid+Vector(d).normalized()*R_*1.75; C.rotation_euler=(mid-C.location).to_track_quat('-Z','Y').to_euler(); S.render.filepath=OUT+WHO+'_'+nm+'.png'; bpy.ops.render.render(write_still=True)
    print('LOOK',WHO,len(hi.data.polygons),[round(x,2) for x in(hi_-lo_)])
else: finish(WHO,[('Body',SIZE_,TRI)])
