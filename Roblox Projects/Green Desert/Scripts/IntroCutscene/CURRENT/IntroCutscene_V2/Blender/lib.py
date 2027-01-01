import bpy, bmesh, math, random, numpy as np, os, sys, json
from mathutils import Vector, noise, Matrix
from skimage import measure
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene; TAU=math.tau
def lin(h): return tuple(((int(h[i:i+2],16)/255)+.055)**2.4/1.055**2.4 if int(h[i:i+2],16)>10 else int(h[i:i+2],16)/255/12.92 for i in (0,2,4))+(1,)
M={}
def mat(n,h=None,rough=.5,metal=0,var=.12,scale=5,wear=.35,dirt=.6,emit=0,bump=0):
    """h: colour, or None to take the vertex colours. Dark in the creases, light on the edges, a little uneven: hand painted."""
    if n in M: return M[n]
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; L=t.links.new; N=t.nodes.new
    p=t.nodes['Principled BSDF']; p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal
    if h: src=N('ShaderNodeRGB'); src.outputs[0].default_value=lin(h); c=src.outputs[0]
    else: src=N('ShaderNodeVertexColor'); src.layer_name='Col'; c=src.outputs[0]
    def mix(a,b,f,kind='MIX'):
        x=N('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=kind
        for sock,v in ((x.inputs[6],a),(x.inputs[7],b),(x.inputs[0],f)):
            if hasattr(v,'node'): L(v,sock)
            else: sock.default_value=v
        return x.outputs[2]
    g=N('ShaderNodeNewGeometry'); nz=N('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=scale; nz.inputs['Detail'].default_value=6; L(g.outputs['Position'],nz.inputs['Vector'])
    r=N('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.3; r.color_ramp.elements[1].position=.7
    r.color_ramp.elements[0].color=(1-var*1.6,)*3+(1,); r.color_ramp.elements[1].color=(1+var,)*3+(1,); L(nz.outputs['Fac'],r.inputs[0]); c=mix(c,r.outputs[0],1.0,'MULTIPLY')
    ao=N('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value=.14; ao.samples=2
    mr=N('ShaderNodeMapRange'); mr.inputs[1].default_value=.35; mr.inputs[2].default_value=.95; mr.inputs[3].default_value=dirt; mr.inputs[4].default_value=0; L(ao.outputs['AO'],mr.inputs[0])
    c=mix(c,mix(c,(.16,.09,.07,1),1.0,'MULTIPLY'),mr.outputs[0])
    ed=N('ShaderNodeAmbientOcclusion'); ed.inside=True; ed.inputs['Distance'].default_value=.05; ed.samples=2
    mr2=N('ShaderNodeMapRange'); mr2.inputs[1].default_value=.25; mr2.inputs[2].default_value=.75; mr2.inputs[3].default_value=wear; mr2.inputs[4].default_value=0; L(ed.outputs['AO'],mr2.inputs[0])
    c=mix(c,mix(c,(1.0,.93,.78,1),.6),mr2.outputs[0]); L(c,p.inputs['Base Color'])
    if emit: L(c,p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value=emit
    if bump:
        b=N('ShaderNodeBump'); b.inputs['Strength'].default_value=bump; b.inputs['Distance'].default_value=.03; n2=N('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=scale*3; n2.inputs['Detail'].default_value=6; L(g.outputs['Position'],n2.inputs['Vector']); L(n2.outputs['Fac'],b.inputs['Height']); L(b.outputs['Normal'],p.inputs['Normal'])
    M[n]=m; return m
gold=mat('gold','e9a82a',.3,.45,.1,4); gold2=mat('gold2','c07a18',.34,.45,.12,5); lapis=mat('lapis','1f4fa8',.25,.05,.15,6,wear=0.12); teal=mat('teal','1f7f94',.25,.05,.15,7,wear=0.15)
bronze=mat('bronze','a8682c',.36,.4,.18,5,bump=.3); bronzeD=mat('bronzeD','7c4719',.45,.3,.2,6,bump=.5,wear=0)
clay=mat('clay','c96a30',.5,0,.12,4,bump=.35); clayD=mat('clayD','8f3f16',.7,0,.1,wear=0); stone=mat('stone','8f9497',.6,0,.18,4,bump=.8,wear=0.35); stoneD=mat('stoneD','5e6367',.7,0,.2,5,bump=.8,wear=0.25)
paper=mat('paper','dcbd7c',.75,0,.14,5,bump=.4); paperD=mat('paperD','a57f45',.8,0,.15,6,wear=0.1); cord=mat('cord','8a4218',.55,0,.15,9,wear=0.08)
black=mat('black','23242c',.22,0,.15,4,wear=.5); alab=mat('alab','d9c39a',.42,0,.12,3,bump=.3); ink=mat('ink','6b4a26',.7,0,.1,wear=0); white=mat('white','f3ead6',.4,0,.05,dirt=.4,wear=0)
kohl=mat('kohl','0d1420',.3,0,.05,wear=0,dirt=0); eyey=mat('eyey','ffc21a',.25,0,.05,emit=.25,dirt=.2,wear=0); iris=mat('iris','1c79d6',.12,0,.12,8,dirt=.3,wear=0); irisD=mat('irisD','123f86',.15,0,.1,wear=0); leafg=mat('leafg','5bab2e',.45,0,.15,wear=0.1); vc=mat('vc',None,.32,.15,.08,4); vcm=mat('vcm',None,.3,.4,.07,4); dark=mat('dark','173d3f',.5,0,.2,6,wear=0); shine=mat('shine','ffffff',.3,0,0,emit=1,dirt=0,wear=0)
ped=mat('ped','a8987f',.8,0,.2,3,wear=.7,dirt=.8,bump=1.0); pedL=mat('pedL','6d5f4e',.9,0,.2,wear=0)
P=[] # pieces of the artifact being made
def add(me,m,smooth=True,name='p'):
    o=bpy.data.objects.new(name,me); S.collection.objects.link(o); me.materials.clear(); me.materials.append(m)
    if smooth:
        for f in me.polygons: f.use_smooth=True
    P.append(o); return o
def raw(v,f,m,smooth=True,bev=0,sub=0,seg=2):
    me=bpy.data.meshes.new('p'); me.from_pydata([tuple(q) for q in v],[],f); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    o=add(me,m,smooth)
    if bev: d=o.modifiers.new('b','BEVEL'); d.width=bev; d.segments=seg; d.limit_method='ANGLE'; d.angle_limit=math.radians(35); d.harden_normals=False
    if sub: d=o.modifiers.new('s','SUBSURF'); d.levels=sub; d.render_levels=sub
    if smooth: d=o.modifiers.new('e','EDGE_SPLIT'); d.split_angle=math.radians(40)
    return o
def lathe(prof,m,n=64,at=(0,0,0),smooth=True,sy=1):
    v=[];f=[]
    for r,z in prof:
        for i in range(n): a=(i+.5)/n*TAU; v.append((at[0]+r*math.cos(a),at[1]+r*math.sin(a)*sy,at[2]+z))
    for j in range(len(prof)-1):
        for i in range(n): a=j*n+i; b=j*n+(i+1)%n; f.append((a,b,b+n,a+n))
    return raw(v,f,m,smooth)
def ball(c,r,m,sub=4,smooth=True):
    if not hasattr(r,'__len__'): r=(r,r,r)
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1); me=bpy.data.meshes.new('b')
    for v in bm.verts: v.co=Vector((v.co.x*r[0]+c[0],v.co.y*r[1]+c[1],v.co.z*r[2]+c[2]))
    bm.to_mesh(me); bm.free(); return add(me,m,smooth)
def slab(pts,y,th,m,bev=.02):
    n=len(pts); v=[(x,y-th/2,z) for x,z in pts]+[(x,y+th/2,z) for x,z in pts]
    return raw(v,[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],m,bev=bev)
def sweep(pts,r,m,cyc=False,flat=1,n=12,seed=Vector((0,1,0))):
    """a tube along pts; r: number or function of t; flat: how thick it is front to back"""
    pts=[Vector(p) for p in pts]; k=len(pts); v=[];f=[]
    for i,p in enumerate(pts):
        d=(pts[(i+1)%k]-pts[i-1]) if cyc else (pts[min(i+1,k-1)]-pts[max(i-1,0)]); d.normalize()
        s=d.cross(seed); s=s.normalized() if s.length>1e-4 else Vector((1,0,0)); u=s.cross(d); R=r(i/(k-1)) if callable(r) else r
        for q in range(n): a=q/n*TAU; v.append(p+s*math.cos(a)*R+u*math.sin(a)*R*flat)
    for i in range(k if cyc else k-1):
        for q in range(n): a=i*n+q; b=i*n+(q+1)%n; c=((i+1)%k)*n; f.append((a,b,c+(q+1)%n,c+q))
    if not cyc: f+=[tuple(range(n-1,-1,-1)),tuple((k-1)*n+q for q in range(n))]
    return raw(v,f,m)
def bez(a,b,c,d,n=16):
    a,b,c,d=map(Vector,(a,b,c,d)); return [(1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c+t**3*d for t in (i/n for i in range(n+1))]
def ringpts(c,rx,rz,n=48,y=None): return [(c[0]+rx*math.cos(i/n*TAU),c[1],c[2]+rz*math.sin(i/n*TAU)) for i in range(n)]
def hring(c,rx,ry,n=48,f=lambda a:0): return [(c[0]+rx*math.cos(i/n*TAU),c[1]+ry*math.sin(i/n*TAU),c[2]+f(i/n*TAU)) for i in range(n)]
# ---------- soft shapes: signed distances joined smoothly
def V3(X,c): return X[0]-c[0],X[1]-c[1],X[2]-c[2]
def ell(X,c,r):
    x,y,z=V3(X,c); k0=np.sqrt((x/r[0])**2+(y/r[1])**2+(z/r[2])**2); k1=np.sqrt((x/r[0]**2)**2+(y/r[1]**2)**2+(z/r[2]**2)**2)+1e-9; return k0*(k0-1)/k1
def cap(X,a,b,ra,rb=None,sx=1,sy=1):
    rb=ra if rb is None else rb; a=np.array(a,float); b=np.array(b,float); d=b-a; x,y,z=V3(X,a); h=np.clip((x*d[0]+y*d[1]+z*d[2])/(d@d),0,1)
    return np.sqrt(((x-d[0]*h)/sx)**2+((y-d[1]*h)/sy)**2+(z-d[2]*h)**2)-(ra+(rb-ra)*h)
def su(a,b,k=.08): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def join(k,*ds):
    d=ds[0]
    for e in ds[1:]: d=su(d,e,k)
    return d
def poly2(x,z,pts):
    d=np.full_like(x,1e9); s=np.ones_like(x); n=len(pts)
    for i in range(n):
        (ax,az),(bx,bz)=pts[i],pts[i-1]; ex,ez=bx-ax,bz-az; wx,wz=x-ax,z-az; t=np.clip((wx*ex+wz*ez)/(ex*ex+ez*ez),0,1); d=np.minimum(d,(wx-ex*t)**2+(wz-ez*t)**2)
        c1=z>=az; c2=z<bz; c3=ex*wz>ez*wx; s=np.where((c1&c2&c3)|(~c1&~c2&~c3),-s,s)
    return s*np.sqrt(d)
def extrude(d2,y,h,r): # rounded slab
    a,b=d2+r,np.abs(y)-h+r; return np.minimum(np.maximum(a,b),0)+np.sqrt(np.maximum(a,0)**2+np.maximum(b,0)**2)-r
def soft(fn,lo,hi,m,color=None,res=.016,keep=None):
    ax=[np.arange(lo[k],hi[k]+res,res) for k in range(3)]; X=np.meshgrid(*ax,indexing='ij'); d=fn(X); v,f,_,_=measure.marching_cubes(d.astype(np.float32),0,spacing=(res,)*3); v=v+np.array(lo)
    me=bpy.data.meshes.new('s'); me.from_pydata(v.tolist(),[],f[:,::-1].tolist()); me.update()
    if color is not None:
        c=np.array([lin(h)[:3] for h in color[0]])[color[1](v[:,0],v[:,1],v[:,2]).astype(int)]; at=me.color_attributes.new('Col','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[c,np.ones(len(c))].ravel().astype(np.float32))
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    return add(me,m)
def move(objs,mx):
    for o in objs: o.data.transform(mx)
