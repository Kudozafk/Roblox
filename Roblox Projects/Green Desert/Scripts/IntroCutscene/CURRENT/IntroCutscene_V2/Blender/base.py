import sys; ARGS=list(sys.argv); sys.path.insert(0,'/home/claude/art')
WHO,MODE=sys.argv[1],sys.argv[2]; _src=open('/home/claude/art/keeper.py').read()
_h=_src.split("sets={}\ndef done(n)")[0].replace("MODE=sys.argv[1]; sys.argv","sys.argv").replace("cage_extrusion=.06,max_ray_distance=.16","cage_extrusion=.05,max_ray_distance=.13")
exec(_h); OUT='/home/claude/art/v2/out/'
from mathutils.kdtree import KDTree
T=Matrix.Translation; RX=lambda a:Matrix.Rotation(a,4,'X'); RY=lambda a:Matrix.Rotation(a,4,'Y'); RZ=lambda a:Matrix.Rotation(a,4,'Z')
def xf(k,mx): move(P[k:],mx)
cloth=mat('clothv',None,.85,0,.05,1.4,wear=.10,dirt=.5,bump=.12); gl=mat('glV','eeb038',.3,.4,.08,3,wear=.45,dirt=.5); glD=mat('glD','b9781f',.4,.35,.1,3,wear=.3,dirt=.5); leaf=mat('leV','4faa36',.5,0,.18,3,wear=.3,dirt=.35); leafL=mat('leLV','93d650',.5,0,.15,3,wear=.3,dirt=.3); inkb=mat('inkV','120c0b',.2,0,0,wear=0,dirt=0); belt=mat('beltV','5a3524',.55,0,.12,2,wear=.35,dirt=.5,bump=.2); cy=mat('cyV','27d8e6',.15,0,.05,2,emit=.5,wear=.2,dirt=.1); red=mat('mouthV','4a1512',.5,0,.05,wear=0,dirt=.3); tongue=mat('tongV','b5473f',.5,0,.05,wear=0,dirt=.2)
C_={k:np.array(lin(h)[:3]) for k,h in dict(cream='f6ead0',rust='c25a2c',rustD='9b3f1c',gold='f0b33a',teal='1f8f98',tealD='14626b',green='1f7a4a',greenD='14583a',tan='d99a4a',white='fbf4e2',wine='a83238').items()}
def band(d,u,base,s=1.,dia=.52): # the regular villager's trim: d = how far above the hem, u = how far along it
    d=d/s; c=np.array(C_[base]) if isinstance(base,str) else base
    if d<.09: return C_['cream']
    if d<.60:
        q=abs((u/s/dia)%1-.5)*dia*1.9+abs(d-.345); return C_['rust'] if q>.215 else (C_['gold'] if q>.10 else C_['rustD'])
    if d<.68: return C_['cream']
    if d<.86: return C_['teal']
    if d<.93: return C_['cream']
    return c
BONES={}; WF={}; SETS={}
def bone(n,p,parent=None): BONES[n]=(Vector(p),parent)
def wt(k,fn): # which bones move the pieces made since k: a name, or a function of the place
    for o in P[k:]: WF[o.name]=fn if callable(fn) else (lambda p,n=fn:{n:1})
def grid(fn,nu,nv,col,closed=False,th=.06,m=None):
    v=[];c=[];f=[]; w=nu if closed else nu+1
    for j in range(nv+1):
        for i in range(w): p,q=fn(i/nu,j/nv); v.append(tuple(p)); c.append(col(*q))
    for j in range(nv):
        for i in range(nu): a=j*w+i; b=j*w+(i+1)%w; f.append((a,b,b+w,a+w))
    me=bpy.data.meshes.new('g'); me.from_pydata(v,[],f); at=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[np.array(c),np.ones(len(c))].ravel().astype(np.float32))
    o=add(me,m or cloth); d=o.modifiers.new('t','SOLIDIFY'); d.thickness=th; d.offset=0; return o
def lf(l,w,m,c=.18):
    v=[];f=[]
    for j in range(7):
        t=j/6; q=w*math.sin(math.pi*min(1,t*.94+.06))**.8*(1 if t<1 else 0); z=c*l*math.sin(math.pi*t)*.5; v+=[(-q,t*l,z+q*.35),(0,t*l,z),(q,t*l,z+q*.35)]
    for j in range(6):
        for i in range(2): a=j*3+i; f.append((a,a+1,a+4,a+3))
    o=raw(v,f,m); d=o.modifiers.new('t','SOLIDIFY'); d.thickness=.05; return o
def ray(w,l,d,m): return raw([(-w,0,0),(0,0,d),(w,0,0),(0,0,-d*.5),(0,l,0)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4),(3,2,1,0)],m,False)
def gem(at,r,mx,m,rim=None,rays=0,sq=1): # a round jewel in gold; mx turns its face (it looks to +z)
    k=len(P); lathe([(0,-.04),(r*1.5,-.04),(r*1.5,.05),(r*1.18,.13),(r*1.0,.13),(0,.10)],rim or gl,28)
    for i in range(rays): ray(r*.28,r*.95,.06,gl).data.transform(RZ(i*TAU/rays)@T((0,r*1.4,.02)))
    xf(k,T(at)@mx); k=len(P); ball((0,0,.09),(r,r,r*.45),m,3); xf(k,T(at)@mx); return P[-1]
def lerpw(names,x): # x in 0..len-1
    x=max(0,min(len(names)-1,x)); i=min(int(x),len(names)-2); f=x-i; f=f*f*(3-2*f); return {names[i]:1-f,names[i+1]:f}
def merge(*ws):
    o={}
    for w,k in ws:
        for n,x in w.items(): o[n]=o.get(n,0)+x*k
    return o
def done(n): SETS.setdefault(n,[]).extend(P); P.clear()
def armw(s,sh,el,wr,chest='Chest'):
    S_,E_,W_=[Vector((s*q[0],q[1],q[2])) for q in(sh,el,wr)]; n='R' if s<0 else 'L'
    def fn(p):
        a=(p-S_).dot((E_-S_).normalized()); b=(p-E_).dot((W_-E_).normalized()); c=(p-W_).dot((W_-E_).normalized())
        if c>-.10: return {'Hand'+n:1} if c>.06 else merge(({'Hand'+n:1},(c+.10)/.16),({'Lower'+n:1},1-(c+.10)/.16))
        if b>-.30: t=min(1,(b+.30)/.60); t=t*t*(3-2*t); return {'Upper'+n:1-t,'Lower'+n:t}
        t=max(0,min(1,(a+.35)/.55)); return {chest:1-t,'Upper'+n:t}
    return fn
def hand(h,u,s,m,k=1,fist=False,palm=Vector((0,-1,0))):
    """a chunky mitten like the regular villager's. h: middle, u: the way the fingers point"""
    u=u.normalized(); th_=(palm-u*palm.dot(u)).normalized(); side=u.cross(th_)
    def fn(X):
        a=cap(X,tuple(h-u*.10*k),tuple(h+u*.10*k),.27*k,.29*k)
        for i in range(4):
            b=h+th_*(.24-.16*i)*k+u*.20*k
            if fist: e=b+side*(-s*.20)*k+u*.02*k; e2=e+side*(-s*.02)*k-u*.20*k; a=su(a,cap(X,tuple(b),tuple(e),.115*k,.11*k),.05*k); a=su(a,cap(X,tuple(e),tuple(e2),.11*k,.10*k),.05*k)
            else: e=b+u*(.22,.30,.28,.20)[i]*k; a=su(a,cap(X,tuple(b),tuple(e),.112*k,.095*k),.05*k)
        t0=h+th_*.24*k-u*.02*k; t1=t0+th_*(.10 if fist else .17)*k+u*(.12 if fist else .22)*k+side*(-s*(.24 if fist else .05))*k; return su(a,cap(X,tuple(t0),tuple(t1),.13*k,.11*k),.09*k)
    c=np.array(h); return soft(fn,tuple(c-.95*k),tuple(c+.95*k),m,res=.026)
# ---------- eyes that can blink: an oval on the face, two lids that turn out from inside the head
def eye(s,x,y,z,w,h,skin,oval,glow=None,lash=0):
    n='R' if s<0 else 'L'; D=.46; c=Vector((x,y+D,z)); R_=D+.115
    bone('Eye'+n,(x,y,z),'Head'); bone('LidU'+n,c,'Head'); bone('LidD'+n,c,'Head')
    k=len(P); ball((x,y-.005,z),(w,.085,h),oval,4); wt(k,'Eye'+n)
    if glow: k=len(P); ball((x,y-.035,z-.01),(w*.80,.072,h*.82),glow,4); wt(k,'Eye'+n); k=len(P); ball((x,y-.066,z-.01),(w*.56,.055,h*.62),oval,3); wt(k,'Eye'+n)
    k=len(P); ball((x-.05,y-(.118 if glow else .082),z+h*.34),(w*.24,.02,h*.17),shine,2); wt(k,'Eye'+n)
    done('Eyes')
    up=math.atan2(h*1.30,D)+.10
    for nm,a0,a1 in(('LidU',-.10,up),('LidD',-up,-.02)): # made shut, half and half; the rig opens them
        k=len(P); W=w*1.42; v=[];f=[]; nu,nv=14,10
        for j in range(nv+1):
            a=a0+(a1-a0)*j/nv
            for i in range(nu+1): q=i/nu*2-1; r=R_*(1-.10*q*q); v.append((c.x+q*W,c.y-r*math.cos(a),c.z+r*math.sin(a)))
        for j in range(nv):
            for i in range(nu): p=j*(nu+1)+i; f.append((p,p+1,p+nu+2,p+nu+1))
        o=raw(v,f,skin); o.modifiers.new('t','SOLIDIFY').thickness=.05
        row=0 if nm=='LidU' else nv; sweep([Vector(v[row*(nu+1)+i])+Vector((0,-.02,0)) for i in range(nu+1)],(.034+lash) if nm=='LidU' else .024,inkb if nm=='LidU' else skin,n=6)
        wt(k,nm+n); done('Lids'+nm[-1])
    return math.degrees(up)
def cached(h,lo,nm,size,n):
    f=OUT+nm+'.png'
    if n in ARGS or not os.path.exists(f): return bake(h,lo,nm,size)
    m=bpy.data.materials.new('T_'+nm); m.use_nodes=True; t=m.node_tree; q=t.nodes.new('ShaderNodeTexImage'); q.image=bpy.data.images.load(f); lo.data.materials.clear(); lo.data.materials.append(m); p=t.nodes['Principled BSDF']; t.links.new(q.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=1
    for g in lo.data.polygons: g.material_index=0
def finish(name,LIST):
    look=MODE=='look'; hi={}; trees={}
    for n,ob in SETS.items():
        fns=[WF[o.name] for o in ob]; pcs=real(ob); pts=[]; own=[]
        for o,fn in zip(pcs,fns): 
            step=max(1,len(o.data.vertices)//4000)
            for v in list(o.data.vertices)[::step]: pts.append(v.co.copy()); own.append(fn)
        kd=KDTree(len(pts)); [kd.insert(p,i) for i,p in enumerate(pts)]; kd.balance(); trees[n]=(kd,own); hi[n]=joined(pcs,n+'_hi')
    S.cycles.use_adaptive_sampling=True
    def cam_at(loc,tgt,lens,nm,res=(520,620),smp=20):
        c=bpy.data.cameras.new('c'); C=bpy.data.objects.new('c',c); S.collection.objects.link(C); S.camera=C; c.lens=lens; C.location=loc; C.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); S.render.resolution_x,S.render.resolution_y=res; S.cycles.samples=smp; S.render.filepath=OUT+nm; bpy.ops.render.render(write_still=True)
    H=max(p.z for p,_ in BONES.values())
    if look:
        if 'Lids' in hi: # shown open
            pass
        [setattr(hi[q],'hide_render','shut' not in ARGS) for q in('LidsU','LidsD')]
        cam_at((-7,-22,H*.72),(0,0,H*.52),58,name+'_front.png',(560,720),16); cam_at((-3.2,-8.5,H*.93),(0,0,H*.86),62,name+'_face.png',(560,560),16); cam_at((9,17,H*.7),(0,0,H*.52),58,name+'_back.png',(480,640),12); sys.exit()
    parts=[]; info={}
    for n,size,tris in LIST:
        for m,h in hi.items(): h.hide_render=m!=n
        lo=lowof(hi[n],name+'_'+n,tris); cached(hi[n],lo,name+'_'+n,size,n); lo.hide_render=True; lo.data.name=name+'_'+n; parts.append(lo); info[n]=sum(len(p.vertices)-2 for p in lo.data.polygons); print('DONE',n,info[n],flush=True)
    for h in hi.values(): h.hide_render=True
    ar=bpy.data.armatures.new(name+'Rig'); A=bpy.data.objects.new(name+'Rig',ar); S.collection.objects.link(A); bpy.context.view_layer.objects.active=A; bpy.ops.object.mode_set(mode='EDIT')
    for n,(p,_) in BONES.items(): b=ar.edit_bones.new(n); b.head=p; b.tail=p+Vector((0,0,.2)); b.use_connect=False
    for n,(_,q) in BONES.items():
        if q: ar.edit_bones[n].parent=ar.edit_bones[q]
    bpy.ops.object.mode_set(mode='OBJECT')
    for (n,_,_),o in zip(LIST,parts):
        while o.data.color_attributes: o.data.color_attributes.remove(o.data.color_attributes[0])
        kd,own=trees[n]; gs={}
        for v in o.data.vertices:
            w=own[kd.find(v.co)[1]](v.co); w=sorted(((x,b) for b,x in w.items() if x>.004),reverse=True)[:4]; t=sum(x for x,_ in w)
            for x,b in w:
                assert b in BONES,b
                if b not in gs: gs[b]=o.vertex_groups.new(name=b)
                gs[b].add([v.index],x/t,'REPLACE')
        o.parent=A; o.modifiers.new('a','ARMATURE').object=A
    bpy.ops.object.select_all(action='DESELECT'); A.select_set(True)
    for o in parts: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',use_selection=True,export_yup=True,export_skins=True,export_animations=False,export_image_format='AUTO',export_all_influences=False)
    json.dump({n:[list(p),q] for n,(p,q) in BONES.items()},open(OUT+name+'_bones.json','w'))
    for o in parts: o.hide_render=False
    # a bent test pose shows whether the weights are right
    bpy.context.view_layer.objects.active=A; bpy.ops.object.mode_set(mode='POSE')
    def rot(b,ax,a):
        if b in A.pose.bones: q=A.pose.bones[b]; q.rotation_mode='XYZ'; setattr(q.rotation_euler,ax,a)
    for s in 'RL': rot('LidU'+s,'x',-.9); rot('LidD'+s,'x',.9)
    rot('UpperR','x',-1.2); rot('LowerR','x',-1.0); rot('Head','y',.35); rot('Spine','x',.12); rot('LegL','x',-.4)
    for b in BONES:
        if b.startswith('Cape') or b.startswith('Veil') or b.startswith('Sk'): rot(b,'x',.10)
    bpy.ops.object.mode_set(mode='OBJECT'); cam_at((-9,-20,H*.75),(0,0,H*.52),58,name+'_posed.png',(560,720),16); print('EXPORTED',info,sum(info.values()),len(BONES),'bones')
