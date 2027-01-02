# ============================== PLANTS ==============================
def frond(p0,az,el,L,droop,nl,wid,rr,sheets,ribs,seg=9):
    d=Vector((cos(az)*cos(el),sin(az)*cos(el),sin(el))); pts=[]; p=p0.copy(); e=el
    for i in range(seg+1):
        pts.append(p.copy()); e-=droop/seg*(.4+1.3*i/seg); p=p+Vector((cos(az)*cos(e),sin(az)*cos(e),sin(e)))*(L/seg)
    ribs.append(tube('rb',pts,lambda t:.17*(1-t)+.03,4)); V=[];F=[]
    side=Vector((-sin(az),cos(az),0))
    for i in range(nl):
        t=.10+.90*i/(nl-1); q=t*seg; k=min(int(q),seg-1); c=pts[k].lerp(pts[k+1],q-k); td=(pts[k+1]-pts[k]).normalized(); up=side.cross(td)
        if up.z<0: up=-up
        l=wid*(sin(pi*min(1,.13+t*.87))**.6)*(1-.25*t)*rr.uniform(.88,1.1)
        for s in(-1,1):
            dr=(side*s*.80+td*(.45+.35*t)+up*(.30-.55*t)).normalized(); tip=c+dr*l-Vector((0,0,.16*l)); w=td*.20*(1+.2*rr.random()); m=c+dr*l*.5+up*.05
            b=len(V); V+=[c-w*.5,c+w*.7,m+w*.8,tip,m-w*.6]; F+=[(b,b+1,b+2,b+4),(b+4,b+2,b+3)]
            V+=[v.copy() for v in V[b:b+5]]; F+=[(b+9,b+7,b+6,b+5),(b+8,b+7,b+9)]
    sheets.append(tri('fr',V,F))
def palm(name,H,lean,seed,nf=22):
    rr=random.Random(seed); az=rr.uniform(0,6.28); L=Vector((cos(az),sin(az),0))*lean
    def c(t): return L*(t**1.7)+Vector((0,0,H*t))
    rings=[]; m=int(H*1.6)
    for i in range(m*2+1):
        t=i/(m*2); r=(1.35-.45*t**.6)*(1.0+(.13 if i%2 else -.03))*(1+.5*math.exp(-t*H/1.4)); rings.append([c(t)+Vector((cos(k/10*2*pi+i*.3)*r,sin(k/10*2*pi+i*.3)*r,0)) for k in range(10)])
    done(name,'Trunk',[solid('t',rings,None),ball('b',1.35,c(1)+Vector((0,0,.2)),mat('Trunk'),10)]); top=c(1)+Vector((0,0,.8)); A=[];B=[];R_=[];D_=[]
    for i in range(nf):
        q=i/nf; a=i*2.39996+rr.uniform(-.1,.1); el=math.radians(78-95*q**.9+rr.uniform(-5,5)); frond(top+Vector((cos(a)*.4,sin(a)*.4,-.7*q)),a,el,rr.uniform(12.5,14.5)*(1-.15*(q<.2)),math.radians(72+20*rr.random()),22,3.4,rr,A if i%3 else B,R_)
    done(name,'Leaf',A,False); done(name,'LeafB',B+R_,False)
    for i in range(4):
        a=rr.uniform(0,6.28); s=top+Vector((cos(a)*.9,sin(a)*.9,-.6)); e=s+Vector((cos(a)*1.9,sin(a)*1.9,-1.4)); D_.append(tube('s',[s,s.lerp(e,.5)+Vector((0,0,.5)),e],.09,4))
        for k in range(8): D_.append(ball('d',.34,e+Vector((rr.uniform(-.6,.6),rr.uniform(-.6,.6),-rr.uniform(0,2.6))),mat('Dates'),4))
    done(name,'Dates',D_)
palm('PalmA',27,3.0,5); palm('PalmB',21,-2.2,9,20)
def agave(name,n,L,seed,mt,wid=.95,up=62):
    rr=random.Random(seed); obs=[];tips=[]
    for i in range(n):
        q=i/n; a=i*2.39996; el=math.radians(up+18-72*q**.8); l=L*(.62+.5*q)*rr.uniform(.92,1.06); w=wid*(.7+.4*q)
        def f(u,v,off):
            e=el-math.radians(18)*v; r=v*l; x=u*2-1; W=w*(1-.25*(1-v))*max(0,1-v**2.6)*(.62+.8*v*(1-v)*2)+.01; d=Vector((cos(a)*cos(e),sin(a)*cos(e),sin(e))); s=Vector((-sin(a),cos(a),0)); nn=s.cross(d); nn=nn if nn.z>0 else -nn
            return Vector((cos(a)*.35,sin(a)*.35,.1))+d*r+s*x*W+nn*(.30*W*x*x*1.6+off*(1-v)*(1-x*x))
        obs+=pair(grid('a',lambda u,v:f(u,v,.05),4,8,mat(mt)),grid('a',lambda u,v:f(u,v,-.38),4,8,mat(mt)))
        tips.append(tube('t',[f(.5,.96,0),f(.5,1,0)+(f(.5,1,0)-f(.5,.96,0))*2],lambda t:.05*(1-t)+.01,4))
    done(name,mt,obs); done(name,'Spine',tips)
agave('Agave',26,5.2,2,'Agave'); agave('Aloe',20,2.9,4,'LeafB',.5,70)
def cactus_body(prof,ribs,at,depth=.14,n=None):
    n=ribs*2; V=[];F=[]
    for r,z in prof:
        for k in range(n):
            a=k/n*2*pi; q=r*(1-depth*(.5-.5*cos(a*ribs))**.8); V.append(at+Vector((cos(a)*q,sin(a)*q,z)))
    for j in range(len(prof)-1):
        for k in range(n): F.append((j*n+k,j*n+(k+1)%n,(j+1)*n+(k+1)%n,(j+1)*n+k))
    return recalc(tri('c',V,F))
def spines(prof,ribs,at,step=1):
    V=[];F=[]
    for r,z in prof[1:-1]:
        for k in range(0,ribs,step):
            a=k/ribs*2*pi; c=at+Vector((cos(a)*r,sin(a)*r,z)); o=Vector((cos(a),sin(a),.3)); s=Vector((-sin(a),cos(a),0))
            for d in(o+s*.6,o-s*.6,o+Vector((0,0,.7))): b=len(V); d=d.normalized()*.34; V+=[c-s*.03,c+s*.03,c+d,c+Vector((0,0,.05))]; F+=[(b,b+1,b+2),(b+1,b+3,b+2),(b+3,b,b+2)]
    return tri('s',V,F)
bar=[];bsp=[];bfl=[]
for (x,y,R) in((0,0,1.7),(2.6,1.0,1.15),(1.2,-2.2,.95),(-2.0,1.7,.8)):
    pr=[(max(.02,R*sin(pi*i/9)**.8),R*(.95-1.0*cos(pi*i/9)*.98)) for i in range(10)]; at=Vector((x,y,-.15)); bar.append(cactus_body(pr,14,at)); bsp.append(spines(pr,14,at,2))
    for k in range(5): a=k/5*2*pi; bfl.append(ball('f',.17*R**.5,at+Vector((cos(a)*R*.42,sin(a)*R*.42,R*1.86)),mat('FlowerB'),6))
done('Barrel','LeafDark',bar); done('Barrel','Spine',bsp,False); done('Barrel','FlowerB',bfl)
def sag(name,H,arms,seed):
    B=[];S_=[];R=1.25
    def col(at,h,r):
        pr=[(r*.85,0)]+[(r*(.95+.06*sin(i*1.1)),h*(.06+.80*i/8)) for i in range(9)]+[(r*.88,h*.92),(r*.62,h*.975),(.03,h)]; B.append(cactus_body(pr,12,at,.16)); S_.append(spines([(a,b) for a,b in pr[1:-2]],12,at))
    col(Vector((0,0,0)),H,R)
    for a,z,l,h in arms:
        p=[Vector((cos(a)*(l*sin(t*pi/2)),sin(a)*(l*sin(t*pi/2)),z+1.6*(1-cos(t*pi/2)))) for t in [i/6 for i in range(7)]]; B.append(tube('ar',p,.82,12)); col(p[-1]-Vector((0,0,.2)),h,.88)
    done(name,'LeafDark',B); done(name,'Spine',S_,False)
sag('Saguaro',17,[(0.3,6,3.2,6.5),(3.5,8,2.9,5)],1)
def tuft(name,n,h,seed,mt,plume=None):
    rr=random.Random(seed); V=[];F=[];PV=[]
    for i in range(n):
        a=rr.uniform(0,6.28); q=rr.random()**.6; b0=Vector((cos(a)*q*.5,sin(a)*q*.5,0)); l=h*rr.uniform(.65,1.1); o=Vector((cos(a),sin(a),0))*l*(.25+.55*q); s=Vector((-sin(a),cos(a),0))*.085; p=[b0+o*(t**1.8)+Vector((0,0,l*(t-.28*t**3*q*1.5))) for t in(0,.4,.75,1)]; b=len(V)
        V+=[p[0]-s,p[0]+s,p[1]-s,p[1]+s,p[2]-s*.7,p[2]+s*.7,p[3]]; f=[(0,1,3,2),(2,3,5,4),(4,5,6)]; F+=[tuple(b+k for k in g) for g in f]; V+=[v.copy() for v in V[b:b+7]]; F+=[tuple(b+7+k for k in g[::-1]) for g in f]
    done(name,mt,[tri('g',V,F)],False)
    if plume:
        pp=[]
        for i in range(7): a=rr.uniform(0,6.28); o=Vector((cos(a),sin(a),0)); pts=[o*(.2+1.1*t*t)+Vector((0,0,h*1.5*t)) for t in [k/6 for k in range(7)]]; pp.append(tube('pl',pts,lambda t:.04 if t<.62 else .04+.26*sin(pi*(t-.62)/.38*.97),5))
        done(name,plume,pp)
tuft('Grass',70,3.6,3,'Dry','Spine'); tuft('GrassGreen',60,2.6,8,'LeafB')
def cards(pts,size,seed,fold=.5):
    rr=random.Random(seed); V=[];F=[]
    for p in pts:
        n=Vector((rr.gauss(0,1),rr.gauss(0,1),rr.gauss(0,1)+.4)).normalized(); x=n.orthogonal().normalized(); x=(Matrix.Rotation(rr.uniform(0,6.28),3,n)@x); y=n.cross(x); s=size*rr.uniform(.7,1.25); b=len(V)
        V+=[p-y*s*.6,p+x*s*.42+n*s*.16,p+y*s*.7,p-x*s*.42+n*s*.16]; F+=[(b,b+1,b+2),(b,b+2,b+3)]; V+=[v.copy() for v in V[b:b+4]]; F+=[(b+6,b+5,b+4),(b+7,b+6,b+4)]
    return tri('cards',V,F)
# bougainvillea: up the left pier of a bay (inner side, y=-2.4) and over the arch
rr=random.Random(12); gp=[];fp=[]
def spot(t): 
    x,z=(-11.3+.5*sin(t*30),t*52) if t<.60 else (-11.3+ (t-.60)/.40*17,31.2+3.4*sin((t-.60)/.40*2.6)); return Vector((x,-2.9,z))
for i in range(1500):
    t=rr.random()**.85; c=spot(t); w=.9+1.5*t; p=c+Vector((rr.gauss(0,w*.62),-abs(rr.gauss(0,.62))-.1,rr.gauss(0,w*.55)-(abs(rr.gauss(0,1.8)) if t>.6 and rr.random()<.4 else 0))); (fp if rr.random()<.52 and t>.18 else gp).append(p)
done('Bougain','Leaf',[cards(gp,.95,3)]+[tube('st',[spot(i/20)+Vector((.3*sin(i*2),.35,0)) for i in range(14)],.18,5)],False); done('Bougain','Flower',[cards(fp,.85,4)],False)
rr=random.Random(5); fg=[Vector((rr.gauss(0,1.5),rr.gauss(0,1.5),abs(rr.gauss(0,.55))+.15)) for _ in range(230)]; ff=[Vector((rr.gauss(0,1.5),rr.gauss(0,1.5),1.0+rr.gauss(0,.28))) for _ in range(110)]
done('Flowers','LeafDark',[cards(fg,.85,6)],False); done('Flowers','Bloom',[cards(ff,.62,7)],False)
# ============================== ROCK ISLANDS ==============================
def island(name,R,depth,na,nr,seed,topz=-3.2,inner=.01,crown=0):
    V=[];F=[];of=Vector((seed*13.1,seed*3.7,0))
    def nz(x,y,z,f): return noise.noise(Vector((x,y,z))*f+of)
    def edgeof(a):
        c,s_=cos(a),sin(a); k=.10*nz(c*2.3,s_*2.3,0,1.0)+.05*nz(c*7,s_*7,0,1.)+.02*nz(c*19,s_*19,0,1.); return R*(1+max(-.02,k))
    for j in range(nr+1):
        s=j/nr
        for i in range(na):
            a=i/na*2*pi; c,s_=cos(a),sin(a); edge=edgeof(a)
            dw=abs((math.degrees(a)-180+180)%360-180); cutw=203/max(.5,cos(math.radians(dw))); bl=min(1,max(0,(18-dw)/6)) if name=='Island' else 0; edge=edge*(1-bl)+min(edge,cutw)*bl
            if s<.06: r=edge*(.90+.10*(s/.06)**.5); z=topz-.4*(s/.06)
            else:
                q=(s-.06)/.94; lobes=1+(.42*nz(c*2.6,s_*2.6,q*1.4,1.0)+.20*nz(c*6,s_*6,q*3,1.0))*min(1,q*4); r=edge*(1-q)**.50*(1-.18*q)*lobes if q<1 else 0; terr=.028*R*sin(q*22+2.0*nz(c*3,s_*3,0,1.)); r+=terr*(1-q)*min(1,q*8); r+=(.10*R*nz(c*8,s_*8,q*7,1.)+.05*R*nz(c*17,s_*17,q*15,1.))*(1-q)*min(1,q*6); z=topz-.4-depth*(q**1.12)*(1+.10*nz(c*3,s_*3,1,1.))
            V.append(Vector((c*max(r,.0),s_*max(r,.0),z)))
    for j in range(nr):
        for i in range(na): F.append((j*na+i,(j+1)*na+i,(j+1)*na+(i+1)%na,j*na+(i+1)%na))
    o=tri('is',V,F); o.data.update()
    if sum(p.normal.dot(Vector((p.center.x,p.center.y,-.2*R)))*p.area for p in o.data.polygons)<0: flipit(o)
    top=V[:na]; TV=[];TF=[]; m=6    # the sandy top, out to the broken edge
    for j in range(m+1):
        t=j/m
        for p in top: q=inner+(1-inner)*t; TV.append(Vector((p.x*q,p.y*q,p.z+crown*(1-t*t)+(.25*sin(p.x*.3)*sin(p.y*.27)*(1-t) if crown else 0))))
    for j in range(m):
        for i in range(na): TF.append((j*na+i,(j+1)*na+i,(j+1)*na+(i+1)%na,j*na+(i+1)%na))
    return o,up(tri('top',TV,TF))
o,t=island('Island',226,205,170,40,3,inner=.62); done('Island','Rock',[o]); done('Island','Sand',[t])
o,t=island('Islet',31,50,72,26,8,topz=0,crown=2.6); done('Islet','Rock',[o]); done('Islet','Sand',[t])
for i,(s,c) in enumerate((((9,7,6.5),5),((5,4,3.2),4))):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=3,radius=.5)
    for v in bm.verts: q=v.co.normalized(); k=1+.35*noise.noise(q*1.6+Vector((i*7,3,1)))+.10*noise.noise(q*5); v.co=Vector((q.x*s[0]*.5*k,q.y*s[1]*.5*k,q.z*s[2]*.5*k)); 
    me=bpy.data.meshes.new('r'); bm.to_mesh(me); bm.free(); me.uv_layers.new(name='w'); o=bpy.data.objects.new('r',me); bpy.context.scene.collection.objects.link(o); done(f'Rock{i+1}','Rock',[o])
rr=random.Random(4); V=[];F=[];n=0; Q=[]
for i in range(11):
    r=rr.uniform(.30,.52); c=Vector((rr.uniform(-.55,.55),rr.uniform(-.38,.38),rr.uniform(-.09,.09)))*100; h=r*100; a=rr.uniform(0,6.28); x=Vector((cos(a),sin(a),rr.uniform(-.06,.06)))*h; y=Vector((-sin(a),cos(a),rr.uniform(-.06,.06)))*h*.8; b=len(V); V+=[c-x-y,c+x-y,c+x+y,c-x+y]; F.append((b,b+1,b+2,b+3))
me=bpy.data.meshes.new('cl'); me.from_pydata(V,[],F); l=me.uv_layers.new(name='w')
for p in me.polygons:
    for li,k in zip(p.loop_indices,((0,0),(1,0),(1,1),(0,1))): l.data[li].uv=k
o=bpy.data.objects.new('cl',me); bpy.context.scene.collection.objects.link(o); done('Cloud','Card',[o],False,keep=TM['SkyCloud'])
# texture carriers
for n in('SkyPlaster','SkyTravertine','SkyZellige','SkyBronze','SkyLinen'): o=box('tx',(4,4,.4),Vector((0,0,0)),mat('Plaster'),bevel=0); done('Tex',n,[o],False,keep=TM[n])
# ============================== CHECK, PARK, EXPORT ==============================
items={}
for o in KIT: items.setdefault(o['item'],[]).append(o)
tot=0
for k,v in items.items():
    print(k,{o.name.split('__')[1]:tris(o) for o in v}); tot+=sum(tris(o) for o in v)
    for o in v: assert tris(o)<=20000,(o.name,tris(o))
print('total tris',tot)

if 'export' in sys.argv:
    px=0; meta={}
    order=[k for k in items]
    for k in order:
        xs=[v.co.x for o in items[k] for v in o.data.vertices]; w0,w1=min(xs),max(xs); px+= -w0+6; meta[k]=round(px,3)
        for o in items[k]: o.data.transform(Matrix.Translation((px,0,0)))
        px+=w1+6
    A_=[o for o in KIT if o['item'] in('Tex','Cloud') or o.name=='Floor__Mosaic']; B_=[o for o in KIT if o not in A_]
    for nm,ob in(('GD_Sky_Tex',A_),('GD_Sky_Kit',B_)):
        m1=marker('Origin',(0,0,0)); export(OUT+nm+'.glb',ob+[m1]); bpy.data.objects.remove(m1)
    json.dump(meta,open('/home/claude/sky/meta.json','w')); bpy.ops.wm.save_as_mainfile(filepath='/home/claude/sky/out/GD_Sky_Kit.blend'); print(json.dumps(meta))
