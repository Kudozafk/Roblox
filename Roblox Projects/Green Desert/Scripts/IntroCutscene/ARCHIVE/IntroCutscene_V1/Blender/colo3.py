exec(open('/home/claude/art/v2/base.py').read())
# the owner's Colosseum: 104 bays, 3 storeys and an attic. Bays missing in his file (R1_S1.. R1_Attic): the same ones are missing here
MISS=[(52,67),(50,69),(47,71),(45,74)]; K=.42; NB=52; rnd_=random.Random(4)
RX_,RY_=196*K,163*K; H=[0,18*K,36*K,54*K,74*K]
F={k:([],[]) for k in('Stone','Trim','Dark')}
def quad(k,*p): v,f=F[k]; i=len(v); v+=[tuple(q) for q in p]; f.append(tuple(range(i,i+len(p))))
def pt(a,off,z): c,s=math.cos(a),math.sin(a); nx,ny=c/RX_,s/RY_; l=math.hypot(nx,ny); return (RX_*c+nx/l*off,RY_*s+ny/l*off,z)
def bay(i,rx,j,cut=1.0,th=3.2,top=None):
    a0,a1=i/NB*TAU,(i+1)/NB*TAU; z0,z1=H[j],top or H[j+1]; g=lambda u,o,z:pt(a0+(a1-a0)*u,rx+o,z); W=lambda u,o,z:g(u,o,z0+(z1-z0)*z)
    if j<3:
        e=[(.24,0),(.24,.46)]+[(.5-.26*math.cos(t),.46+.26*math.sin(t)*1.05) for t in [math.pi*q/8 for q in range(1,8)]]+[(.76,.46),(.76,0)]
        for o,k in((0,'Stone'),(-th,'Dark')):
            quad(k,W(0,o,0),W(.24,o,0),W(.24,o,.46),W(0,o,.46)); quad(k,W(.76,o,0),W(1,o,0),W(1,o,.46),W(.76,o,.46)); ar=e[1:-1]; tp=[(q/ (len(ar)-1),1) for q in range(len(ar))]; tp[0]=(0,.46); tp[-1]=(1,.46)
            for q in range(len(ar)-1):
                A,B=ar[q],ar[q+1]; C,D=(q/(len(ar)-1),1),((q+1)/(len(ar)-1),1)
                if q==0: quad(k,W(0,o,.46),W(*[A[0]],o,A[1]),W(B[0],o,B[1]),W(D[0],o,1),W(0,o,1))
                elif q==len(ar)-2: quad(k,W(A[0],o,A[1]),W(B[0],o,B[1]),W(1,o,.46),W(1,o,1),W(C[0],o,1))
                else: quad(k,W(A[0],o,A[1]),W(B[0],o,B[1]),W(D[0],o,1),W(C[0],o,1))
        for q in range(len(e)-1): A,B=e[q],e[q+1]; quad('Trim',W(A[0],0,A[1]),W(A[0],-th,A[1]),W(B[0],-th,B[1]),W(B[0],0,B[1])) # reveal
        ar=e[1:-1]
        for q in range(len(ar)-1): # a raised arch ring
            A,B=ar[q],ar[q+1]; s=lambda P,k_:(.5+(P[0]-.5)*k_,.46+(P[1]-.46)*k_); quad('Trim',W(*[s(A,1)[0]],.35,s(A,1)[1]),W(s(B,1)[0],.35,s(B,1)[1]),W(s(B,1.22)[0],.35,s(B,1.22)[1]),W(s(A,1.22)[0],.35,s(A,1.22)[1]))
    else:
        for o,k in((0,'Stone'),(-th*.7,'Dark')): quad(k,W(0,o,0),W(1,o,0),W(1,o,1),W(0,o,1))
        if i%2==0: quad('Dark',W(.38,.12,.34),W(.62,.12,.34),W(.62,.12,.66),W(.38,.12,.66)); 
        quad('Stone',W(0,0,1),W(1,0,1),W(1,-th*.7,1),W(0,-th*.7,1))
    for u0,u1 in((-.07,.07),): # half column on the seam, with a foot and a head
        for z0_,z1_,o,w in((0,.05,1.3,.11),(.05,.86,.95,.07),(.86,.93,1.25,.10)):
            quad('Trim',W(-w,o,z0_),W(w,o,z0_),W(w,o,z1_),W(-w,o,z1_)); quad('Trim',W(-w,0,z0_),W(-w,o,z0_),W(-w,o,z1_),W(-w,0,z1_)); quad('Trim',W(w,o,z0_),W(w,0,z0_),W(w,0,z1_),W(w,o,z1_)); quad('Trim',W(-w,o,z1_),W(w,o,z1_),W(w,0,z1_),W(-w,0,z1_))
    for z0_,z1_,o in((.93,.965,1.0),(.965,1.0,1.7)): quad('Trim',W(0,o,z0_),W(1,o,z0_),W(1,o,z1_),W(0,o,z1_)); quad('Trim',W(0,o,z1_),W(1,o,z1_),W(1,-th,z1_),W(0,-th,z1_)); quad('Dark',W(0,0,z0_),W(1,0,z0_),W(1,o,z0_),W(0,o,z0_))
    for u in(0,1): quad('Stone',W(u,0,0),W(u,-th,0),W(u,-th,1),W(u,0,1))
def ring(off,z0,z1,k,a=0,b=1):
    for i in range(int(a*NB),int(b*NB)): p,q=i/NB*TAU,(i+1)/NB*TAU; quad(k,pt(p,off,z0),pt(q,off,z0),pt(q,off,z1),pt(p,off,z1))
def make(tag,ruined):
    for k in F: F[k]=([],[])
    for j in range(4):
        lo,hi=MISS[j]
        for i in range(NB):
            m=lo<=2*i+.5<=hi
            if ruined and m: continue
            t=None
            if ruined and (lo-3<=2*i<=hi+3): # broken edge
                t=H[j]+(H[j+1]-H[j])*rnd_.uniform(.80,.97) if j==3 else None
            bay(i,0,j,top=t)
    if ruined:
        for i in range(NB): # the second ring stands in the gap, one storey lower, its top crumbled
            if 42<=2*i<=78:
                for j in range(3):
                    if j==2 and 54<=2*i<=64: continue
                    bay(i,-11,j,th=2.2,top=H[3]-rnd_.uniform(.5,4) if j==2 else None)
        for q in range(46): # fallen blocks
            a=rnd_.uniform(45,74)/104*TAU; o=rnd_.uniform(2,15); s=rnd_.uniform(.7,2.4)*(1-o/26); c=Vector(pt(a,o,s*.4)); R_=Matrix.Rotation(rnd_.uniform(0,6),3,'Z')@Matrix.Rotation(rnd_.uniform(-.5,.5),3,'X'); p=[c+R_@Vector((x*s*1.3,y*s,z*s*.8)) for x,y,z in((-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1))]
            for f in((3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)): quad('Stone' if q%3 else 'Trim',*[p[i] for i in f])
        ring(-19,0,H[2]*.96,'Dark')
    else:
        ring(-9,0,H[3]*.98,'Dark')
        for i in range(0,NB,4): # banners in green and gold
            pass
    out=[]
    for k,(v,f) in F.items():
        me=bpy.data.meshes.new(f'{tag}_{k}'); me.from_pydata(v,[],f); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(f'{tag}_{k}',me); S.collection.objects.link(o); m=bpy.data.materials.new(tag+k); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=dict(Stone=(.62,.45,.24,1),Trim=(.76,.62,.40,1),Dark=(.16,.09,.05,1))[k]; me.materials.append(m); out.append(o); print(tag,k,len(me.polygons))
    return out
W_=make('ColW',False); R__=make('ColR',True); S.view_layers[0].update()
bpy.ops.object.select_all(action='DESELECT')
for o in W_+R__: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+'Colosseum2.glb',use_selection=True,export_yup=True)
for tag,ang in(('ColW',200),('ColR',200),('ColR',225)):
    for o in W_+R__: o.hide_render=not o.name.startswith(tag)
    a=math.radians(ang); c=bpy.data.cameras.new('c'); C=bpy.data.objects.new('c',c); S.collection.objects.link(C); S.camera=C; c.lens=42; c.clip_end=2000; C.location=(210*math.cos(a),210*math.sin(a),24); C.rotation_euler=(Vector((0,0,14))-C.location).to_track_quat('-Z','Y').to_euler(); S.render.resolution_x,S.render.resolution_y=800,340; S.cycles.samples=10; S.render.filepath=OUT+f'{tag}_{ang}.png'; bpy.ops.render.render(write_still=True)
