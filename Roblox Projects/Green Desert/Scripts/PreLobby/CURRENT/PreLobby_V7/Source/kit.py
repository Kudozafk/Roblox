import sys,json; sys.path.insert(0,'/home/claude/gear')
from common import *
from mathutils import noise
OUT='/mnt/user-data/outputs/GD_Sky/'; reset(); T='/home/claude/sky/out/'
COL=dict(Plaster='f1e8d8',Travertine='e2d3b8',Zellige='2aa6a0',Bronze='b98546',Linen='efe9dd',Clay='c4633a',Teal='1a7f86',Leaf='5d8f3a',LeafB='7ba648',LeafDark='3f6b34',Agave='7fa08a',Dry='b89a62',Trunk='8a6a47',Soil='6b4a32',Flower='d63a86',FlowerB='f0a93a',Rock='b98a5c',Sand='e0bd84',Glow='ffd9a0',Aqua='4fd8e8',Emerald='2f9e58',Dates='a8501f',Walnut='6d4528',Glass='bfe6ea',Spine='f3e3b0')
M={}
def mat(n):
    if n not in M: M[n]=flat(n,COL.get(n,'cccccc'))
    return M[n]
def pbr(n,met=False,alpha=False):
    m=bpy.data.materials.new('T_'+n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    def img(f,cs):
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f); t.image.colorspace_settings.name=cs; return t
    if alpha:
        t=img(T+n+'.png','sRGB'); nt.links.new(t.outputs[0],b.inputs['Base Color']); nt.links.new(t.outputs[1],b.inputs['Alpha']); b.inputs['Roughness'].default_value=1; m.blend_method='BLEND' if hasattr(m,'blend_method') else None; return m
    t=img(T+n+'_col.png','sRGB'); nt.links.new(t.outputs[0],b.inputs['Base Color'])
    # rough in G, metal in B
    import numpy as np,cv2
    r=cv2.imread(T+n+'_rgh.png',0); me=cv2.imread(T+n+'_met.png',0) if met else np.zeros_like(r); cv2.imwrite(T+n+'_mr.png',np.dstack([me,r,np.full_like(r,255)]))
    q=img(T+n+'_mr.png','Non-Color'); s=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(q.outputs[0],s.inputs[0]); nt.links.new(s.outputs[1],b.inputs['Roughness']); nt.links.new(s.outputs[2],b.inputs['Metallic'])
    k=img(T+n+'_nrm.png','Non-Color'); nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(k.outputs[0],nm.inputs['Color']); nt.links.new(nm.outputs[0],b.inputs['Normal']); return m
KIT=[]; META={}; lay=[0]
def done(item,mt,objs,smooth=True,uvs=False,keep=None):
    """joins objs into the mesh item__material, parked on its own spot"""
    objs=[o for o in (objs if isinstance(objs,list) else [objs])]
    o=join(f'{item}__{mt}',objs); o.data.materials.clear(); o.data.materials.append(keep or mat(mt))
    for p in o.data.polygons: p.material_index=0; p.use_smooth=smooth
    if smooth: 
        bm=bmesh.new(); bm.from_mesh(o.data)
        for e in bm.edges: e.smooth=not(len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(38))
        bm.to_mesh(o.data); bm.free()
    if item not in META: META[item]=(lay[0]*0,0) ; 
    o['item']=item; KIT.append(o); return o
def P(r,a,z=0): return Vector((r*sin(math.radians(a)),r*cos(math.radians(a)),z))   # a: 0 north, clockwise
def solid(name,rings,mt,closed_u=True,caps=True):
    """rings: list of closed loops (lists of Vector, same length) skinned one after the other; ends capped"""
    n=len(rings[0]); V=[p for r in rings for p in r]; F=[]
    for j in range(len(rings)-1):
        for i in range(n if closed_u else n-1):
            a=j*n+i; b=j*n+(i+1)%n; F.append((a,b,b+n,a+n))
    if caps: F.append(tuple(range(n))[::-1]); F.append(tuple((len(rings)-1)*n+i for i in range(n)))
    me=bpy.data.meshes.new(name); me.from_pydata(V,[],F); me.uv_layers.new(name='w'); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return recalc(o)
def arc(name,prof,a0,a1,step=2.0,mt=None,full=False):
    """sweeps a closed (r,z) profile round the centre from a0 to a1 degrees"""
    n=max(2,int(abs(a1-a0)/step)); 
    if full:
        k=len(prof); V=[];F=[]
        for i in range(n):
            for r,z in prof: V.append(P(r,360*i/n,z))
        for i in range(n):
            for j in range(k): a=i*k+j; b=i*k+(j+1)%k; c=((i+1)%n)*k; F.append((a,b,c+(j+1)%k,c+j))
        me=bpy.data.meshes.new(name); me.from_pydata(V,[],F); me.uv_layers.new(name='w'); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return recalc(o)
    return solid(name,[[P(r,a0+(a1-a0)*i/n,z) for r,z in prof] for i in range(n+1)],mt)
def rect(r0,r1,z0,z1,b=.0):
    if not b: return [(r0,z0),(r1,z0),(r1,z1),(r0,z1)]
    return [(r0,z0),(r1,z0),(r1,z1-b),(r1-b*.3,z1-b*.3),(r1-b,z1),(r0+b,z1),(r0+b*.3,z1-b*.3),(r0,z1-b)]
def tri(name,V,F):
    me=bpy.data.meshes.new(name); me.from_pydata(V,[],F); me.uv_layers.new(name='w'); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def tube(name,pts,rad,n=8,flat_=1.):
    rings=[]; up=Vector((0,0,1)); prev=None
    for i,p in enumerate(pts):
        t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); x=(prev-t*prev.dot(t)).normalized() if prev else (t.orthogonal().normalized()); prev=x; y=t.cross(x); r=rad(i/(len(pts)-1)) if callable(rad) else rad
        rings.append([p+x*cos(k/n*2*pi)*r+y*sin(k/n*2*pi)*r*flat_ for k in range(n)])
    return solid(name,rings,None)

def flipit(o):
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.reverse_faces(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); o.data.update(); return o
def pair(a,b):
    """two grids with the same layout, a on the outside of b and the other way round: each is turned to face away from the other"""
    a.data.update(); b.data.update(); s=0
    for p,q in zip(a.data.polygons,b.data.polygons): s+=p.normal.dot(p.center-q.center)*p.area
    if s<0: flipit(a)
    else: flipit(b)
    return [a,b]
def up(o):
    o.data.update()
    if sum(p.normal.z*p.area for p in o.data.polygons)<0: flipit(o)
    return o
# ============================== FLOOR ==============================
def flatring(name,r0,r1,z,n=128,uv=None):
    V=[];F=[];U=[]
    for i in range(n): V+=[P(r0,360*i/n,z),P(r1,360*i/n,z)]
    for i in range(n): a=2*i; b=2*((i+1)%n); F.append((a,b,b+1,a+1))
    me=bpy.data.meshes.new(name); me.from_pydata(V,[],F); l=me.uv_layers.new(name='w')
    if uv:
        reps=uv
        for i,p in enumerate(me.polygons):
            for li,k in zip(p.loop_indices,((i/n*reps,0),((i+1)/n*reps,0),((i+1)/n*reps,1),(i/n*reps,1))): l.data[li].uv=k
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    return o
TM={n:pbr(n,met=n in('SkyBronze','SkyMosaic')) for n in('SkyPlaster','SkyTravertine','SkyZellige','SkyBronze','SkyLinen','SkyMosaic')}; TM['SkyCloud']=pbr('SkyCloud',alpha=True)
o=flatring('m',32.5,47.5,.06,128,uv=16); done('Floor','Mosaic',o,False,keep=TM['SkyMosaic'])
done('Floor','Travertine',[flatring('a',48.1,99.6,.05)],False)
done('Floor','TravertineDark',[flatring('a',100.6,168,.05)],False)
inl=[arc('i',rect(47.5,48.1,-.2,.10),0,360,2.8,full=True),arc('i',rect(99.6,100.6,-.2,.10),0,360,2.8,full=True),arc('i',rect(73.6,74,-.2,.09),0,360,2.8,full=True),arc('i',rect(134.6,135,-.2,.09),0,360,2.8,full=True)]
for k in range(16): 
    a=22.5*k+11.25
    inl.append(box('b',(.4,51.5,.3),P(73.9,a,-.06),mat('Bronze'),rot=Matrix.Rotation(-math.radians(a),3,'Z'),bevel=0)); inl.append(box('b',(.4,33.6,.3),P(117.5,a,-.06),mat('Bronze'),rot=Matrix.Rotation(-math.radians(a),3,'Z'),bevel=0))
done('Floor','Bronze',inl,False)
# ============================== FOUNTAIN ==============================
done('Fountain','Plaster',[arc('rim',[(28,-.5),(32.6,-.5),(32.6,1.9),(32.2,2.5),(31.6,2.75),(28.8,2.75),(28.2,2.5),(28,2.1)],0,360,3,full=True)])
done('Fountain','Bronze',[arc('r',rect(32.5,32.85,1.55,1.8),0,360,3,full=True),arc('r',rect(28.1,28.6,2.65,2.9),0,360,3,full=True),
    lathe('dishrim',[(8.9,3.9),(9.35,4.0),(9.45,4.35),(9.1,4.5),(8.8,4.3)],48,mat('Bronze'),Matrix.Identity(4),closed=True),
    lathe('d2',[(16.9,1.8),(17.4,1.9),(17.5,2.2),(17.1,2.35),(16.8,2.15)],64,mat('Bronze'),Matrix.Identity(4),closed=True)])
done('Fountain','Zellige',[up(flatring('fl',0.01,28.2,.12,64)),lathe('dish',[(0,3.4),(6.5,3.5),(8.8,4.2),(9.3,4.15),(8.0,3.0),(4.2,2.0),(3.4,.1)],48,mat('Zellige'),Matrix.Identity(4)),
    lathe('dish2',[(0,1.5),(14,1.55),(16.8,2.1),(17.3,2.05),(15.4,1.1),(12.4,.6),(12,0)],64,mat('Zellige'),Matrix.Identity(4))])
# the sprout: two leaves on curved stems, open in the middle so the far gate stays in sight
H=46
def spine(s,t): return Vector((s*(2.2+13.2*sin(pi*min(1,t*.86+.04))),(-1.8+3.6*t)*s*.8,3.6+H*t))
stems=[];veins=[];blades=[]
for s in(-1,1):
    stems.append(tube('st',[spine(s,i/40) for i in range(41)],lambda t:1.25*(1-t)**.7+.16,10))
    def fr(t,s=s):
        p=spine(s,t); d=(spine(s,min(1,t+.01))-spine(s,max(0,t-.01))).normalized(); w=d.cross(Vector((.42*s,1,0))).normalized(); n=w.cross(d).normalized(); return p,d,w,n
    def leaf(u,v,off=0,s=s):
        t=.30+.70*v; p,d,w,n=fr(t); W=8.6*max(0,sin(pi*v**.72))**.85*(1-.12*v)+.02; x=u*2-1; q=p+w*(x*W)+n*(-1.9*(x*x)*W/8.6*2+.25*sin(v*pi)*sin(x*9)*.5+off); q+=d*(-abs(x)*W*.18); return q
    a=grid('lf',lambda u,v:leaf(u,v,.17),18,34,mat('Emerald')); b=grid('lb',lambda u,v:leaf(u,v,-.17),18,34,mat('Emerald'))
    rm=[]
    for x in(0,1): rm.append(tube('rim',[leaf(x,.004+.992*i/44) for i in range(45)],.30,6))
    blades+= pair(a,b); veins+=rm
    for k in range(7):
        v=.12+.105*k
        for sg in(-1,1): veins.append(tube('v',[leaf(.5+sg*.5*q/8*.97,min(.985,v+.13*q/8)) + fr(min(1,.30+.70*min(.985,v+.13*q/8)))[3]*0 for q in range(9)],lambda t:.24*(1-t*.6),6))
done('Fountain','EmeraldLeaf',blades); done('Fountain','GoldStem',stems+veins)
# ============================== SPAWN TERRACE (south) ==============================
st=[]; N0,N1=151,209
for i in range(16): st.append(arc('s',rect(104+i*1.15,104+(i+1)*1.15+.02 if i<15 else 157.9,0 if i<15 else 0,.5*(i+1),0),N0,N1,2.2))
done('Terrace','Travertine',st,False)
done('Terrace','Bronze',[arc('n',rect(104+i*1.15-.05,104+i*1.15+.12,.5*(i+1)-.12,.5*(i+1)+.03),N0,N1,2.2) for i in(0,15)],False)
ck=[]
for a in(N0,N1):
    s=-1 if a==N0 else 1; ck.append(arc('ck',[(102,0),(157.5,0),(157.5,10.6),(122,10.6),(118,9.6),(104.5,3.2),(102,2.6)],a-(1.5 if s<0 else 0),a+(1.5 if s>0 else 0),.75))
done('Terrace','Plaster',ck)
# ============================== RAISED PLANTERS, BENCHES ==============================
beds=[(57,66),(114,147),(213,246),(294,303)]; pl=[];cap=[];soil=[];ben=[];cush=[];led=[]
for a,b in beds:
    pl.append(arc('p',[(138,0),(139.2,0),(139.2,3.4),(138,3.4)],a,b,1.5)); pl.append(arc('p',[(152.8,0),(154,0),(154,3.4),(152.8,3.4)],a,b,1.5))
    for e in(a,b): pl.append(arc('p',rect(138,154,0,3.4),e-.25,e+.25,.25))
    cap.append(arc('c',rect(137.7,139.5,3.4,3.75,.1),a-.4,b+.4,1.5)); cap.append(arc('c',rect(152.5,154.3,3.4,3.75,.1),a-.4,b+.4,1.5))
    for e in(a,b): cap.append(arc('c',rect(137.7,154.3,3.4,3.74),e-.45,e+.45,.45))
    soil.append(arc('s',[(139,.5),(153,.5),(153,2.9),(149,3.5),(143,3.6),(139,2.9)],a,b,1.5)); led.append(arc('l',rect(137.80,137.95,3.0,3.3),a,b,1.5))
    if b-a>20:
        ben.append(arc('bn',rect(134.4,137.9,1.25,1.95,.15),a+2,b-2,1.5)); led.append(arc('l',rect(134.9,135.1,1.05,1.25),a+2,b-2,1.5))
        k=int((b-a-4)/3.2)
        for i in range(k): q=a+2+(b-a-4)*i/k; cush.append(arc('cu',rect(134.7,137.8,1.95,2.45,.22),q+.08,q+(b-a-4)/k-.08,.8))
        ben.append(arc('leg',rect(135.6,137.9,0,1.25),a+2.4,b-2.4,1.5))
done('Beds','Plaster',pl); done('Beds','Bronze',cap); done('Beds','Soil',soil); done('Beds','Travertine',ben); done('Beds','ClayLinen',cush); done('Beds','Glow',led,False)
# ============================== INFINITY POOL (west) ==============================
X0,X1,Y0=-206,-108,30; w=2.6; box_=lambda n,x0,x1,y0,y1,z0,z1,b=.18:box(n,(x1-x0,y1-y0,z1-z0),Vector(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2)),mat('Plaster'),bevel=b)
done('Pool','Plaster',[box_('p',X1-w,X1,-Y0+w,Y0-w,-.5,3.89),box_('p',X0,X1,Y0-w,Y0,-9,3.9),box_('p',X0,X1,-Y0,-Y0+w,-9,3.9),box_('p',X0,X0+1.4,-Y0+w,Y0-w,-9,2.9,.1)])
done('Pool','Zellige',[box_('f',X0,X1-w,-Y0+w,Y0-w,-1,.25,0),box_('i',X1-w-.1,X1-w,-Y0+w,Y0-w,0,3.7,0),box_('i',X0+1.4,X1-w,Y0-w-.1,Y0-w,0,3.7,0),box_('i',X0+1.4,X1-w,-Y0+w,-Y0+w+.1,0,3.7,0),box_('lip',X0-.3,X0+1.6,-Y0+w,Y0-w,2.0,3.02,.12)],False)
sp=[]
for i in range(4): sp.append(box_('s',X1-.1,X1+4.8-1.2*i,-9+.03*i,9-.03*i,-.1-.05*i,.95*(i+1),.06))
for i in range(3): sp.append(box_('s',X1-w-1.3*(3-i),X1-w,-9+.03*i,9-.03*i,-.1-.05*i,.95*(i+1)+.1,.06))
sp.append(box_('d',-168,-150,-9,9,0,3.55,.12)); sp.append(box_('d2',-150.05,X1-w+.05,-2.6,2.6,-.3,3.54,.12))
done('Pool','Travertine',sp); done('Pool','Bronze',[box_('b',X1-w-.12,X1+.12,-Y0-.12,Y0+.12,3.35,3.6,0),box_('b',X0,X1+.1,Y0-.1,Y0+.12,3.35,3.6,0),box_('b',X0,X1+.1,-Y0-.12,-Y0+.1,3.35,3.6,0)],False)
# ============================== COLONNADE BAY (r 160, 9 degrees) ==============================
HW=2*160*sin(math.radians(4.5))/2+.05; TOP=37.; D2=2.4; n=54
def inner(t,o=0.):
    w=9.4+o; sp=15.; ap=30.5+o*1.1
    if t<.30: return (-w,sp*t/.30)
    if t>.70: return (w,sp*(1-t)/.30)
    q=(t-.30)/.40; a=pi*(1-q); x=w*cos(a); 
    h=(ap-sp)*(1-(abs(x)/w)**2.1)**(1/1.55); return (x,sp+h)
def outer(t):
    if t<=1/3: return (-HW,TOP*t*3)
    if t>=2/3: return (HW,TOP*(1-t)*3)
    return (-HW+2*HW*(t-1/3)*3,TOP)
ts=[i/n for i in range(n+1)]
def loop(f,y): return [Vector((f(t)[0],y,f(t)[1])) for t in ts]
def sheet(loops,name='s'):
    V=[p for l in loops for p in l]; k=n+1; F=[(j*k+i,j*k+i+1,(j+1)*k+i+1,(j+1)*k+i) for j in range(len(loops)-1) for i in range(n)]; return tri(name,V,F)
def closed(loops):
    return recalc(sheet(loops+[loops[0]]))
body=closed([loop(outer,-D2),loop(lambda t:inner(t,1.5),-D2),loop(lambda t:inner(t,1.45),-D2+.7),loop(lambda t:inner(t,.35),-D2+.75),loop(lambda t:inner(t,.0),-D2+1.1),loop(lambda t:inner(t,.0),D2-1.1),loop(lambda t:inner(t,.35),D2-.75),loop(lambda t:inner(t,1.45),D2-.7),loop(lambda t:inner(t,1.5),D2),loop(outer,D2)])
corn=[box('c',(2*HW+.35,D2*2+2.2,1.5),Vector((0,0,TOP+.75)),mat('Plaster'),bevel=.25),box('c',(2*HW+.2,D2*2+1.0,.8),Vector((0,0,TOP-.2)),mat('Plaster'),bevel=.15)]
for sx in(-1,1):
    corn.append(box('ft',(HW-9.4+.55,D2*2+.7,1.5),Vector((sx*(HW+9.4)/2+sx*0,0,.75)),mat('Plaster'),bevel=.2))
done('Bay','Plaster',[body]+corn)
trim=[recalc(sheet([loop(lambda t:inner(t,1.52),y),loop(lambda t:inner(t,1.52),y+s*.16),loop(lambda t:inner(t,1.22),y+s*.16),loop(lambda t:inner(t,1.22),y),loop(lambda t:inner(t,1.52),y)])) for y,s in((-D2+.72,-1),(D2-.72,1))]
trim+=[box('t',(2*HW+.3,D2*2+2.4,.3),Vector((0,0,TOP+.95)),mat('Bronze'),bevel=0),box('t',(2*HW+.25,D2*2+1.1,.18),Vector((0,0,TOP-.62)),mat('Bronze'),bevel=0)]
done('Bay','Bronze',trim,False); done('Bay','Glow',[box('g',(2*HW,.18,.25),Vector((0,-D2-.62,TOP-.05)),mat('Glow'),bevel=0)],False)
# mashrabiya in the head of the arch: bars at four angles, cut to the opening
def inside(x,z): 
    w=9.4; 
    if abs(x)>=w or z<16.2: return False
    return z<=15+15.5*(1-(abs(x)/w)**2.1)**(1/1.55)
bars=[]
for ang in(0,45,90,135):
    d=Vector((cos(math.radians(ang)),0,sin(math.radians(ang)))); nn=Vector((-d.z,0,d.x)); step=2.35 if ang%90==0 else 2.35/math.sqrt(2)*1.0
    for k in range(-14,15):
        c=Vector((0,0,23))+nn*k*step; run=[]
        for i in range(-120,121):
            p=c+d*i*.15
            if inside(p.x,p.z): run.append(i*.15)
        if len(run)>4:
            a,b=run[0]-.1,run[-1]+.1; m=c+d*(a+b)/2; m.y=(0 if ang%90 else .12); bars.append(box('b',(b-a,.34,.26),m,mat('Walnut'),rot=Matrix.Rotation(-math.radians(ang),3,'Y'),bevel=0))
bars.append(box('b',(18.9,.9,.8),Vector((0,0,16.2)),mat('Walnut'),bevel=.08)); done('Lattice','Walnut',bars,False)
# ============================== BLOOM CANOPY ==============================
prof=[(0,0),(3.0,0),(3.05,.5),(2.4,1.1),(1.75,3),(1.35,7),(1.2,12),(1.3,16),(1.75,19.5),(2.6,21.8),(3.2,22.6),(0,22.9)]
pet=[];rib=[];gl=[]
def petal(u,v,off,k):
    R0,R1=2.2,27.5; x=u*2-1; half=math.radians(22.2)*(1 if v<.55 else max(.0,1-((v-.55)/.45)**2.3)**.62); r=R0+(R1-R0)*v; a=x*half+k*pi/4; h=21.4+14.5*v**.62-2.2*v**5; cup=1.15*(x*x)*(v**.8)*(1.1 if v<.8 else 1.1*(1-(v-.8)/.2*.7)); return Vector((sin(a)*r,cos(a)*r,h+cup+off))
for k in range(8):
    pet+=pair(grid('pt',lambda u,v,k=k:petal(u,v,.18,k),10,18,mat('Linen')),grid('pb',lambda u,v,k=k:petal(u,v,-.18,k),10,18,mat('Linen')))
    rib.append(tube('r',[petal(.5,i/22*.995,-.30,k) for i in range(23)],lambda t:.42*(1-t)+.10,6))
    for x in(0,1): rib.append(tube('e',[petal(x,i/26,0,k) for i in range(27)],.22,5))
done('Canopy','Shell',pet); done('Canopy','Bronze',rib+[lathe('c',[(3.0,.9),(3.3,1.0),(3.3,1.3),(2.6,1.45)],24,mat('Bronze'),Matrix.Identity(4),closed=True)]); done('Canopy','Plaster',[lathe('tr',prof,32,mat('Plaster'),Matrix.Identity(4))]); done('Canopy','Glow',[lathe('g',[(3.3,22.1),(3.75,22.3),(3.75,22.6),(3.3,22.7)],32,mat('Glow'),Matrix.Identity(4),closed=True)],False)
# round planter and sofa ring under it, open at two sides
done('Lounge','Plaster',[arc('p',rect(5.6,6.8,0,2.9,.2),0,360,8,full=True)]+[arc('b',[(9.6,0),(14.6,0),(14.6,1.3),(9.6,1.3)],a,a+130,5) for a in(25,205)]); done('Lounge','Soil',[up(lathe('s',[(0,2.6),(6,2.4)],24,mat('Soil'),Matrix.Identity(4)))]); done('Lounge','Bronze',[arc('p',rect(5.5,6.9,2.9,3.1),0,360,8,full=True)]+[arc('b',rect(9.5,14.7,.12,.34),a-.3,a+130.3,5) for a in(25,205)],False)
cu=[];pil=[]
for a in(25,205):
    for i in range(5): cu.append(arc('c',rect(9.4,13.2,1.3,2.35,.35),a+26*i+.5,a+26*i+25.5,4)); cu.append(arc('c',[(13.0,1.3),(14.5,1.3),(14.8,3.6),(14.5,4.1),(13.9,4.1),(13.4,3.7)],a+26*i+.5,a+26*i+25.5,4))
    for i,q in enumerate((8,34,60,97,122)):
        m=Matrix.Translation(P(12.6,a+q,3.15))@Matrix.Rotation(-math.radians(a+q),4,'Z')@Matrix.Rotation(math.radians(-18),4,'X')
        def pf(u,v,sg):
            x,z=u*2-1,v*2-1; h=max(0,(1-x**4)*(1-z**4))**.5; return Vector((x*1.05*(1-.07*(1-z*z)),sg*.42*h,z*1.0*(1-.07*(1-x*x))))
        g=pair(grid('pl',lambda u,v:pf(u,v,1),8,8,mat('Clay')),grid('pl',lambda u,v:pf(u,v,-1),8,8,mat('Clay')))
        for q_ in g: q_.data.transform(m)
        pil+=g
done('Lounge','Linen',cu); done('Lounge','ClayLinen',pil)
# ============================== FIRE BOWL, TABLE, LANTERNS, DAYBED ==============================
done('FireBowl','Bronze',[lathe('f',[(0,2.2),(2.2,2.3),(2.9,3.0),(3.15,3.05),(3.0,2.5),(2.2,1.55),(1.0,1.1),(.8,.8),(1.5,.25),(1.6,0),(0,0)],28,mat('Bronze'),Matrix.Identity(4))]); 
emb=[]; rr=random.Random(3)
for i in range(16):
    a,q=rr.uniform(0,6.28),rr.uniform(0,1.9); emb.append(box('e',(.8,.6,.5),Vector((cos(a)*q,sin(a)*q,2.55+.2*rr.random())),mat('Rock'),rot=Matrix.Rotation(rr.uniform(0,3),3,Vector((rr.random(),rr.random(),1)).normalized()),bevel=.12))
done('FireBowl','Ember',emb)
done('Table','Travertine',[lathe('t',[(0,1.7),(2.2,1.7),(2.35,1.6),(2.35,1.35),(2.2,1.25),(.7,1.2),(.55,.3),(1.2,.0),(0,0)],28,mat('Travertine'),Matrix.Identity(4))])
def lantern(z,s):
    m=Matrix.Translation((0,0,z))@Matrix.Scale(s,4); B=[];n6=8
    B.append(lathe('l',[(0,0),(1.0,0),(1.1,.12),(1.1,.3),(.95,.4)],n6,mat('Bronze'),m)); B.append(lathe('l',[(1.0,2.6),(1.15,2.7),(1.1,2.9),(.7,3.4),(.35,3.65),(.22,4.0),(.3,4.1),(0,4.2)],n6,mat('Bronze'),m))
    for k in range(8):
        a=k/8*2*pi; b=box('l',(.10,.10,2.3),Vector((cos(a)*.98,sin(a)*.98,1.5)),mat('Bronze'),bevel=0); b.data.transform(m); B.append(b)
        for sg in(-1,1):
            c=(a+pi/8); b=box('l',(.05,.74,.06),Vector((cos(c)*.92,sin(c)*.92,1.5)),mat('Bronze'),rot=Matrix.Rotation(c,3,'Z')@Matrix.Rotation(sg*math.radians(58),3,'X')@Matrix.Scale(2.6,3,Vector((0,1,0))),bevel=0); b.data.transform(m); B.append(b)
    g=lathe('g',[(0,.3),(.78,.35),(.8,2.6),(0,2.7)],n6,mat('Glow'),m); return B,g
b,g=lantern(-7.6,1.0); b.append(tube('ch',[Vector((0,0,-3.5)),Vector((0,0,-1.5)),Vector((0,0,0))],.07,5)); done('HangLantern','Bronze',b,False); done('HangLantern','Glow',[g],False)
b,g=lantern(0,.8); done('FloorLantern','Bronze',b,False); done('FloorLantern','Glow',[g],False)
fr=[];
for sx in(-1,1):
    for sy in(-1,1): fr.append(box('p',(.35,.35,9),Vector((sx*4.6,sy*3.4,4.5)),mat('Walnut'),bevel=.05))
    fr.append(box('p',(.35,7.1,.4),Vector((sx*4.6,0,9)),mat('Walnut'),bevel=.05))
for sy in(-1,1): fr.append(box('p',(9.6,.35,.4),Vector((0,sy*3.4,9)),mat('Walnut'),bevel=.05))
for i in range(9): fr.append(box('s',(.22,7.3,.3),Vector((-4+i,0,9.35)),mat('Walnut'),bevel=0))
fr.append(box('b',(9.5,7,.8),Vector((0,0,.9)),mat('Walnut'),bevel=.08)); done('Daybed','Walnut',fr)
def soft(sz,at,r=.35,rot=None): return box('s',sz,Vector(at),mat('Linen'),rot=rot,bevel=r,seg=3)
def drape(sx,sy):
    def f(u,v): a=u*2*pi; z=8.8*(1-v)+.2; t=1-math.exp(-((v-.5)/.14)**2)*.55; rr_=.62*t*(1+.18*sin(a*6)); return Vector((sx*4.5+cos(a)*rr_*.7,sy*3.3+sin(a)*rr_*.7,z))
    o=grid('dr',f,36,12,mat('Linen'),closed_u=True); o.data.update()
    if sum(p.normal.dot(p.center-Vector((sx*4.5,sy*3.3,p.center.z)))*p.area for p in o.data.polygons)<0: flipit(o)
    return o
done('Daybed','Linen',[soft((9,6.6,1.1),(0,0,1.8))]+[drape(a,b) for a in(-1,1) for b in(-1,1)]); done('Daybed','ClayLinen',[soft((1.0,2.4,2.1),(3.7,-1.6,3.0),.4,Matrix.Rotation(.35,3,'Y')),soft((1.0,2.4,2.1),(3.7,1.4,3.0),.4,Matrix.Rotation(.35,3,'Y')),soft((2.6,6.7,.12),(-2.4,0,2.40),.05)])
# ============================== SPRING GATE ==============================
def ringxz(R,r,d,cz,n=72,bev=.25):
    pr=[(r,-d/2+bev),(r+bev,-d/2),(R-bev,-d/2),(R,-d/2+bev),(R,d/2-bev),(R-bev,d/2),(r+bev,d/2),(r,d/2-bev)]; V=[];F=[];k=len(pr)
    for i in range(n):
        a=i/n*2*pi
        for q,y in pr: V.append(Vector((cos(a)*q,y,cz+sin(a)*q)))
    for i in range(n):
        for j in range(k): F.append((i*k+j,i*k+(j+1)%k,((i+1)%n)*k+(j+1)%k,((i+1)%n)*k+j))
    return recalc(tri('rg',V,F))
CZ=13.6; GY=11.5 # the ring stands 11.5 studs behind the pool's centre
g=[ringxz(16.2,13.4,4.2,CZ),box('ft',(17,5.6,2.4),Vector((0,0,.2)),mat('Plaster'),bevel=.3)]
for o in g: o.data.transform(Matrix.Translation((0,GY,0)))
step=[lathe('b',[(0,.02),(14.6,.02),(14.6,.45),(14.4,.6),(0,.6)],56,mat('Travertine'),Matrix.Identity(4))]
done('Gate','Plaster',g+[lathe('rim',[(9.3,.3),(11.3,.3),(11.3,1.05),(11.1,1.3),(9.5,1.3),(9.3,1.1)],56,mat('Plaster'),Matrix.Identity(4),closed=True)]); done('Gate','Travertine',step)
g=[ringxz(13.5,12.9,4.6,CZ,bev=.1),ringxz(16.45,16.1,1.4,CZ,bev=.1)]
g+=[box('sf',(18.6,.5,.45),Vector((0,-.9,CZ+3.4+5.2)),mat('Bronze'),bevel=.08),box('sf',(18.6,.5,.45),Vector((0,-.9,CZ+3.4-5.2)),mat('Bronze'),bevel=.08)]+[box('sf',(.45,.5,10.8),Vector((s*9.1,-.9,CZ+3.4)),mat('Bronze'),bevel=.08) for s in(-1,1)]
for o in g: o.data.transform(Matrix.Translation((0,GY,0)))
done('Gate','Bronze',g+[lathe('r',[(9.2,1.2),(9.5,1.25),(9.5,1.42),(9.2,1.42)],56,mat('Bronze'),Matrix.Identity(4),closed=True)])
a=ringxz(12.95,12.65,1.0,CZ,bev=.08); a.data.transform(Matrix.Translation((0,GY-1.2,0))); done('Gate','Accent',[a,arc('l',rect(11.32,11.5,.65,.9),0,360,6.5,full=True)],False)
done('Gate','Bowl',[up(lathe('z',[(0,.62),(9.35,.64)],48,mat('Zellige'),Matrix.Identity(4)))])
# ============================== LEADERBOARD SLAB (front -Y) ==============================
done('Board','Plaster',[box('s',(23,3.4,31.5),Vector((0,.9,15.7)),mat('Plaster'),bevel=.5,seg=2),box('b',(27,8,1.2),Vector((0,0,.6)),mat('Plaster'),bevel=.2),box('b',(25,6.4,1.1),Vector((0,.2,1.7)),mat('Plaster'),bevel=.2)])
fr=[box('f',(20.4,.7,.7),Vector((0,-1.0,z)),mat('Bronze'),bevel=.12) for z in(2.95+.2,29.9)]+[box('f',(.7,.7,27.4),Vector((x,-1.0,16.5)),mat('Bronze'),bevel=.12) for x in(-9.85,9.85)]+[box('f',(27.2,8.2,.2),Vector((0,0,1.05)),mat('Bronze'),bevel=0)]
# a small sprout for a crown
for s in(-1,1):
    def cl(u,v,s=s,o=0): t=v; W=1.7*max(0,sin(pi*v**.75))**.9+.01; x=u*2-1; c=Vector((s*(.2+3.1*sin(t*1.5)),0,31.6+3.4*t)); d=Vector((s*3.1*1.5*cos(t*1.5),0,3.4)).normalized(); wv=Vector((-d.z,0,d.x)); return c+wv*x*W+Vector((0,.9+o-.4*x*x,0))
    fr+= pair(grid('cl',lambda u,v:cl(u,v,s,.12),8,14,mat('Bronze')),grid('cl',lambda u,v:cl(u,v,s,-.12),8,14,mat('Bronze')))
done('Board','Bronze',fr); done('Board','Glow',[box('g',(20.9,.12,28.2),Vector((0,-.86,16.5)),mat('Glow'),bevel=0)],False)
# ============================== GLASS BALUSTRADE (r 199, 6 degrees) ==============================
done('Rail','Glass',[arc('g',rect(199,199.2,.4,3.9),-2.9,2.9,1.45)],False); done('Rail','Bronze',[arc('g',rect(198.8,199.4,3.9,4.15,.08),-3,3,1.5),arc('g',rect(198.85,199.35,0,.45),-3,3,1.5)]+[box('p',(.25,.5,4),P(199.1,a,2),mat('Bronze'),rot=Matrix.Rotation(-math.radians(a),3,'Z'),bevel=0) for a in(-2.95,2.95)])
json.dump({},open('/dev/null','w'))
exec(open('/home/claude/sky/kit2.py').read())
