import sys
MODE=sys.argv[1]; sys.argv=['x','none','lib']; exec(open('/home/claude/art/go.py').read().split("cam=bpy.data.cameras.new")[0].replace('cage_extrusion=.035,max_ray_distance=.09','cage_extrusion=.06,max_ray_distance=.16'))
OUT='/home/claude/art/show/'
for o in list(S.objects):
    if o.type=='LIGHT': bpy.data.objects.remove(o)
nt.links.clear(); nt.links.new(bg.outputs[0],[n for n in nt.nodes if n.type=='OUTPUT_WORLD'][0].inputs[0]); bg.inputs[0].default_value=(1,.965,.91,1); bg.inputs[1].default_value=.88
sl=bpy.data.lights.new('sun','SUN'); sl.energy=1.3; sl.angle=.6; so=bpy.data.objects.new('sun',sl); S.collection.objects.link(so); so.rotation_euler=Vector((.5,.9,-1.0)).to_track_quat('-Z','Y').to_euler()
skin=mat('skin','cf8f5e',.6,0,.05,1,wear=.05,dirt=.45); beard=mat('beard','2b1c17',.7,0,.2,2.2,wear=.25,dirt=.5,bump=.5); turb=mat('turb','f3ead8',.8,0,.06,1,wear=.1,dirt=.55,bump=.2); shirt=mat('shirt','f1e6cf',.8,0,.07,1,wear=.1,dirt=.5,bump=.2); vest=mat('vest','14828a',.7,0,.12,1.2,wear=.15,dirt=.55,bump=.25); vestD=mat('vestD','0d5a62',.7,0,.1,1.2,wear=.1); sash=mat('sash','b23222',.75,0,.14,1.4,wear=.15,dirt=.5,bump=.25); pants=mat('pants','6b4630',.8,0,.14,1.3,wear=.1); boot=mat('boot','3b2418',.6,0,.15,1.5,wear=.2); eyeb=mat('eyeb','120b0a',.2,0,.0,wear=0,dirt=0); ruby2=mat('ruby2','d5202c',.2,0,.12,2,wear=.3,dirt=.2); lip=mat('lip','8c4a34',.6,0,.05,wear=0)
def rnd(X,c,h,r): # rounded box
    q=[np.abs(X[i]-c[i])-h[i]+r for i in range(3)]; return np.minimum(np.maximum.reduce(q),0)+np.sqrt(sum(np.maximum(k,0)**2 for k in q))-r
def tap(X,c,h,r,k): # rounded box that narrows upward
    s=1-k*(X[2]-c[2])/h[2]; return rnd(((X[0]-c[0])/s+c[0],(X[1]-c[1])/s+c[1],X[2]),c,h,r)*.8
sets={}
def done(n): sets.setdefault(n,[]).extend(P); P.clear()
RS=.05
# feet at z 0, looks to -y. Joints: waist z 3.0, neck z 5.15, shoulders (+-1.35, 0, 4.75)
# ---------- legs and body
for s in(-1,1):
    soft(lambda X:join(.1,cap(X,(s*.55,0,.5),(s*.6,0,2.6),.5,.62)),(-1.6,-.9,.2),(1.6,.9,3.2),pants,res=RS)
    soft(lambda X:join(.12,ell(X,(s*.6,-.28,.28),(.5,.85,.42)),cap(X,(s*.57,.05,.3),(s*.57,.05,.95),.46)),(-1.4,-1.3,-.2),(1.4,.8,1.5),boot,res=RS)
    lathe([(.47,0),(.56,.06),(.56,.2),(.47,.26)],gold,16,(s*.57,.05,.95))
done('Body')
soft(lambda X:tap(X,(0,0,3.85),(1.32,.86,1.35),.5,.10),(-1.7,-1.3,2.3),(1.7,1.3,5.5),shirt,res=RS)
# open vest: the body a little bigger, cut away in front
soft(lambda X:np.maximum(tap(X,(0,.02,3.92),(1.44,.98,1.30),.52,.10),-np.maximum(np.abs(X[0])-(.40+.16*(X[2]-3)),X[1]+.1)),(-1.8,-1.4,2.2),(1.8,1.4,5.5),vest,res=RS)
for s in(-1,1): sweep(bez((s*.44,-1.02,2.55),(s*.42,-1.07,3.4),(s*.60,-1.0,4.3),(s*.86,-.55,5.12),12),.085,gold,n=7)
for z in(3.35,3.85): 
    for s in(-1,1): ball((s*.72,-1.03,z),(.10,.07,.10),gold,2)
lathe([(1.30,0),(1.5,.1),(1.52,.32),(1.46,.55),(1.30,.62)],sash,30,(0,0,2.45),True,.70)
for z,t in((2.62,.1),(2.83,-.12)): sweep([(1.51*math.cos(a),1.06*math.sin(a),z+t*.4*math.cos(a)) for a in [TAU*i/28 for i in range(28)]],.05,vestD,True,n=5)
lathe([(0,0),(.36,.0),(.36,.10),(.27,.16),(0,.16)],gold,18,(0,0,0)); P[-1].data.transform(Matrix.Translation((0,-1.0,2.78))@Matrix.Rotation(math.pi/2,4,'X')); ball((0,-1.18,2.78),(.2,.1,.2),ruby2,3)
slab([(.35,2.6),(.85,2.6),(.95,1.35),(.45,1.25)],-1.03,.1,sash,.03)
for i in range(4): sweep([(.5+i*.13,-1.03,1.32),(.5+i*.13,-1.03,1.08)],.035,gold,n=5)
# collar scarf and a necklace
soft(lambda X:join(.12,np.sqrt((np.sqrt((X[0]/1.05)**2+((X[1])/.82)**2)-.78)**2+((X[2]-5.12+.18*X[1]*-1)/.9)**2)-.24),(-1.5,-1.3,4.6),(1.5,1.3,5.7),turb,res=RS)
sweep([(.62*math.sin(a),-1.0-.06*math.cos(a),4.72-.62*math.cos(a)*1.0) for a in [(-1.25+2.5*i/18) for i in range(19)]],.05,gold,n=6); ball((0,-1.1,4.02),(.17,.09,.2),gold,3); ball((0,-1.19,4.02),(.09,.06,.11),lapis,2)
done('Body')
# ---------- arms: right one (his right = -x) lies open on the counter, left one rests
def arm(s,n,el,ha):
    sh=(s*1.42,0,4.72)
    soft(lambda X:join(.16,cap(X,sh,el,.46,.52),cap(X,el,tuple(np.array(el)+(np.array(ha)-np.array(el))*.62),.52,.56)),tuple(np.minimum.reduce([sh,el,ha])-.9),tuple(np.maximum.reduce([sh,el,ha])+.9),shirt,res=RS)
    c=np.array(el)+(np.array(ha)-np.array(el))*.66; d=Vector(np.array(ha)-np.array(el)).normalized(); k=len(P); lathe([(.50,-.12),(.60,-.08),(.60,.12),(.50,.16)],vest,18); lathe([(.58,0),(.65,.03),(.65,.1),(.58,.13)],gold,18,(0,0,-.02)); move(P[k:],Matrix.Translation(Vector(c))@d.to_track_quat('Z','Y').to_matrix().to_4x4())
    h=Vector(ha); up=Vector((0,0,1)); si=d.cross(up).normalized()
    def f(X):
        a=ell(X,tuple(h),(.36,.36,.26)); 
        for i in range(4): b=h+si*(-.24+.16*i)+d*.16; e=b+d*(.36 if i in(1,2) else .28)+up*(.02 if n=='ArmR' else -.10); a=su(a,cap(X,tuple(b),tuple(e),.105),.05)
        t=h+si*(.30*(-s if n=='ArmR' else -s)); return su(a,cap(X,tuple(t),tuple(t+d*.22+si*(-s)*.10+up*.05),.11),.08)
    soft(f,tuple(np.array(ha)-1.0),tuple(np.array(ha)+1.0),skin,res=.035); done(n)
arm(-1,'ArmR',(-1.95,-.35,3.75),(-1.55,-1.75,3.95)); arm(1,'ArmL',(1.98,-.35,3.75),(1.35,-1.70,3.92))
# ---------- head
soft(lambda X:join(.2,rnd(X,(0,0,6.25),(1.02,.92,1.0),.55)),(-1.4,-1.4,5),(1.4,1.4,7.6),skin,res=RS)
for s in(-1,1): soft(lambda X:ell(X,(s*1.06,.05,6.25),(.17,.24,.32)),(-1.5,-.5,5.7),(1.5,.6,6.8),skin,res=.035)
soft(lambda X:join(.12,ell(X,(0,-1.02,6.10),(.25,.30,.27)),ell(X,(-.16,-.95,6.02),(.14,.16,.14)),ell(X,(.16,-.95,6.02),(.14,.16,.14))),(-.7,-1.6,5.5),(.7,-.4,6.7),skin,res=.03)
# full beard round the jaw, a point, a moustache with curls
def bf(X):
    a=rnd(X,(0,-.05,5.62),(1.10,1.02,.62),.5); a=su(a,cap(X,(0,-.62,5.3),(0,-.95,4.62),.62,.22),.25); a=np.maximum(a,-ell(X,(0,-1.3,6.28),(.92,.95,.62)))
    a=a+.035*np.sin(X[0]*13+X[2]*2.5)*np.clip((5.9-X[2])*1.6,0,1); return a
soft(bf,(-1.4,-1.5,4.2),(1.4,1.2,6.5),beard,res=.04)
for s in(-1,1): soft(lambda X:join(.1,cap(X,(s*.10,-1.12,5.82),(s*.50,-1.10,5.76),.17,.14),cap(X,(s*.50,-1.10,5.76),(s*.80,-.95,5.95),.14,.05)),(-1.1,-1.5,5.4),(1.1,-.6,6.3),beard,res=.03)
ball((0,-1.02,5.60),(.20,.10,.07),lip,3)
for s in(-1,1):
    ball((s*.40,-.905,6.42),(.135,.07,.20),eyeb,3); ball((s*.40-.045,-.968,6.49),(.045,.02,.055),shine,2)
    sweep([(s*.17,-.97,6.80),(s*.42,-1.0,6.87),(s*.70,-.92,6.74)],lambda t:.055+.05*math.sin(math.pi*min(1,t*.8+.1)),beard,n=7)
# turban: wound rolls
KT=len(P)
soft(lambda X:join(.10,ell(X,(0,.05,7.32),(1.20,1.10,.52)),ell(X,(0,.08,7.65),(1.02,.98,.62))),(-1.6,-1.5,6.4),(1.6,1.6,8.6),turb,res=RS)
for i,(z,r,t) in enumerate(((7.03,1.16,.06),(7.22,1.24,-.12),(7.50,1.18,.16),(7.78,1.0,-.18),(8.0,.74,.12))):
    sweep([(r*math.cos(a),.05+r*.93*math.sin(a),z+t*math.cos(a+i)) for a in [TAU*j/32 for j in range(32)]],.215-.015*i,turb,True,n=9)
sweep([(-1.05,-.35,6.95),(-.5,-1.10,7.18),(.1,-1.28,7.45),(.55,-.95,7.78),(.62,-.2,7.95)],.17,turb,n=9); sweep([(1.05,-.35,6.95),(.5,-1.10,7.18),(-.1,-1.24,7.45),(-.55,-.93,7.78),(-.62,-.2,7.95)],.17,turb,n=9)
k=len(P); lathe([(0,0),(.36,0),(.36,.10),(.26,.16),(0,.16)],gold,18); 
for i in range(10): ball((.36*math.cos(i*TAU/10),.36*math.sin(i*TAU/10),.05),(.07,.07,.07),gold,1)
ball((0,0,.16),(.23,.23,.14),ruby2,3); move(P[k:],Matrix.Translation((0,-1.36,7.42))@Matrix.Rotation(math.pi/2-.12,4,'X'))
soft(lambda X:cap(X,(.35,.95,7.0),(.55,1.25,5.4),.30,.20,sx=1.3),(-.4,.4,4.8),(1.3,1.8,7.6),turb,res=RS)
move(P[KT:],Matrix.Translation((0,0,.17)))
done('Head')
highs={}
for n,ob in sets.items(): P[:]=ob; highs[n]=joined(real(ob),n+'_hi')
def cam_at(loc,tgt,lens,name,res=(520,620),smp=20):
    c=bpy.data.cameras.new('c'); C=bpy.data.objects.new('c',c); S.collection.objects.link(C); S.camera=C; c.lens=lens; C.location=loc; C.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); S.render.resolution_x,S.render.resolution_y=res; S.cycles.samples=smp; S.render.filepath=OUT+name; bpy.ops.render.render(write_still=True)
if MODE=='look': cam_at((0,-19,6),(0,0,4.3),62,'k_front.png'); cam_at((-9,-10,7),(0,0,5.6),62,'k_side.png'); sys.exit()
parts=[]; info={}
for n,size,tris in(('Body',1024,4200),('Head',1024,5200),('ArmR',512,1300),('ArmL',512,1300)):
    for m,h in highs.items(): h.hide_render=not(m==n or (n=='Body' and m=='Head'))
    lo=lowof(highs[n],'Keeper'+n,tris); bake(highs[n],lo,'Keeper_'+n,size); lo.hide_render=True; parts.append(lo); info[n]=sum(len(p.vertices)-2 for p in lo.data.polygons); print('DONE',n,info[n],flush=True)
for h in highs.values(): h.hide_render=True
for o in parts:
    while o.data.color_attributes: o.data.color_attributes.remove(o.data.color_attributes[0])
bpy.ops.object.select_all(action='DESELECT')
for o in parts: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+'TreasureKeeper.glb',use_selection=True,export_yup=True,export_apply=True,export_image_format='AUTO')
for o in parts: o.hide_render=False
cam_at((-5,-16,6.4),(0,0,4.3),62,'k_baked.png'); print('EXPORTED',info)
