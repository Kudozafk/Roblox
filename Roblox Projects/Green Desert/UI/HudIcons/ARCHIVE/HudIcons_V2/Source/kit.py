import bpy,math,random
from mathutils import Vector,Matrix
pi=math.pi
def hexc(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)+(1,)
MAT={}
def mat(name,col,rough=.45,metal=0,emit=0,noise=0,trans=0,coat=0,scale=6,col2=None):
    if name in MAT: return MAT[name]
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']
    b.inputs['Base Color'].default_value=hexc(col); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if emit: b.inputs['Emission Color'].default_value=hexc(col); b.inputs['Emission Strength'].default_value=emit
    if coat: b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.12
    if trans: b.inputs['Transmission Weight'].default_value=trans
    if noise or col2:
        t=n.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=scale; t.inputs['Detail'].default_value=5
        tc=n.new('ShaderNodeTexCoord'); l.new(tc.outputs['Object'],t.inputs['Vector']); r=n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.35; r.color_ramp.elements[1].position=.65
        c=hexc(col); r.color_ramp.elements[0].color=hexc(col2) if col2 else tuple(x*(1-noise) for x in c[:3])+(1,); r.color_ramp.elements[1].color=c
        l.new(t.outputs['Fac'],r.inputs['Fac']); l.new(r.outputs['Color'],b.inputs['Base Color'])
        bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.12; l.new(t.outputs['Fac'],bp.inputs['Height']); l.new(bp.outputs['Normal'],b.inputs['Normal'])
    MAT[name]=m; return m
def mats():
    return dict(
    bookL=mat('bookL','#d9502c',.45,coat=.3,col2='#c44322',scale=2), bookD=mat('bookD','#9c3218',.5,col2='#8a2a14'),
    gold=mat('gold','#ffc93a',.27,.45,emit=.06,coat=.5), brass=mat('brass','#e8a637',.33,.45,emit=.04,coat=.4), dkbrass=mat('dkbrass','#b06f1c',.45,.4),
    teal=mat('teal','#19c9cf',.12,0,emit=.35,coat=1), tealD=mat('tealD','#0a8ea0',.2,0,coat=1,emit=.1), leaf=mat('leaf','#6fd13a',.4,0,coat=.4,col2='#57bb2c',scale=2), leafD=mat('leafD','#2f8a2a',.45,0,coat=.3,col2='#1f6a20'),
    wood=mat('wood','#a5642f',.6,noise=.35,scale=5), woodD=mat('woodD','#5a3218',.65,noise=.35,scale=5), leather=mat('leather','#b06a33',.5,noise=.2,scale=4), leatherD=mat('leatherD','#6b3a1b',.6,noise=.3,scale=4),
    terra=mat('terra','#e66d35',.45,col2='#cf5a29',scale=2,coat=.2), red=mat('red','#ee3f30',.35,coat=.5), cloth=mat('cloth','#f0dcb0',.8,col2='#ddc08a',scale=5), sand=mat('sand','#eec883',.85,col2='#dcaf66',scale=9),
    stone=mat('stone','#d9b683',.8,col2='#b98f5d',scale=4), stoneD=mat('stoneD','#a77c4e',.85,noise=.3), dark=mat('dark','#33201a',.6), white=mat('white','#fbf6ea',.55), cloud=mat('cloud','#f4fbff',.7), storm=mat('storm','#5b6a8c',.7,col2='#46536f'),
    green=mat('green','#62dc2e',.3,0,coat=.6,emit=.05), water=mat('water','#2fb4ff',.1,0,emit=.18,coat=1), waterL=mat('waterL','#a8ecff',.1,0,emit=.5,coat=1), purple=mat('purple','#a04be0',.12,0,emit=.25,coat=1), bolt=mat('bolt','#ffd23c',.3,0,emit=.55,coat=.6), paper=mat('paper','#f3dfae',.8,col2='#e2c587',scale=3), ink=mat('ink','#6b4422',.8), glass=mat('glass','#d8fbff',.05,0,trans=.9), skin=mat('skin','#e0a46c',.55), portal=mat('portal','#27e0d8',.3,0,emit=1.4))
def fin(o,m,bev=0,seg=3,smooth=True):
    o.data.materials.clear(); o.data.materials.append(m)
    if bev:
        b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=.6
    if smooth and o.type=='MESH':
        for p in o.data.polygons: p.use_smooth=True
        w=o.modifiers.new('w','WEIGHTED_NORMAL') if bev else None
    return o
def T(o,loc=(0,0,0),rot=(0,0,0),s=None):
    o.location=loc; o.rotation_euler=[math.radians(a) for a in rot]
    if s is not None: o.scale=(s,)*3 if isinstance(s,(int,float)) else s
    return o
def box(m,size,loc=(0,0,0),rot=(0,0,0),bev=.06):
    bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.object; o.data.transform(Matrix.Diagonal((*size,1))); T(o,loc,rot); return fin(o,m,bev)
def cyl(m,r,h,loc=(0,0,0),rot=(0,0,0),bev=.04,n=48,r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=h); o=bpy.context.object; T(o,loc,rot); return fin(o,m,bev)
def disc(m,r,h,loc=(0,0,0),bev=.04,n=64,rot=(90,0,0)): return cyl(m,r,h,loc,rot,bev,n)   # faces the camera (-Y)
def ball(m,r,loc=(0,0,0),s=None,sub=4,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40,ring_count=24,radius=r); o=bpy.context.object; T(o,loc,rot,s); return fin(o,m)
def tor(m,R,r,loc=(0,0,0),rot=(90,0,0),s=None,n=64):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=n,minor_segments=16); o=bpy.context.object; T(o,loc,rot,s); return fin(o,m)
def poly(m,pts,d,loc=(0,0,0),rot=(0,0,0),bev=.05,seg=3,s=None):   # an x-z outline, d thick in y
    n=len(pts); v=[(x,-d/2,z) for x,z in pts]+[(x,d/2,z) for x,z in pts]
    a=sum(pts[i][0]*pts[(i+1)%n][1]-pts[(i+1)%n][0]*pts[i][1] for i in range(n))
    f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
    if a<0: f=[tuple(reversed(q)) for q in f]
    me=bpy.data.meshes.new('p'); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new('p',me); bpy.context.collection.objects.link(o); T(o,loc,rot,s); return fin(o,m,bev,seg)
def lathe(m,prof,loc=(0,0,0),rot=(0,0,0),n=56,s=None):   # (r,z) points
    v=[];f=[];k=len(prof)
    for i in range(n):
        a=2*pi*i/n
        for r,z in prof: v.append((r*math.cos(a),r*math.sin(a),z))
    for i in range(n):
        for j in range(k-1): f.append((i*k+j,((i+1)%n)*k+j,((i+1)%n)*k+j+1,i*k+j+1))
    me=bpy.data.meshes.new('l'); me.from_pydata(v,[],f); me.validate(); me.update(); o=bpy.data.objects.new('l',me); bpy.context.collection.objects.link(o); T(o,loc,rot,s); fin(o,m)
    bpy.context.view_layer.objects.active=o; e=o.modifiers.new('e','EDGE_SPLIT'); e.split_angle=.8; return o
def tube(m,pts,r,loc=(0,0,0),rot=(0,0,0),taper=None,cyc=False,s=None):
    c=bpy.data.curves.new('c','CURVE'); c.dimensions='3D'; sp=c.splines.new('NURBS'); sp.points.add(len(pts)-1)
    for i,p in enumerate(pts): sp.points[i].co=(*p,1); sp.points[i].radius=1 if not taper else taper[i]
    sp.use_endpoint_u=not cyc; sp.use_cyclic_u=cyc; sp.order_u=3; c.bevel_depth=r; c.bevel_resolution=6; c.use_fill_caps=True; sp.resolution_u=10
    o=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(o); T(o,loc,rot,s); o.data.materials.append(m); return o
def leafshape(m,L,W,loc,rot,curl=.25,thick=.05):
    v=[];f=[];N=14;K=7
    for i in range(N+1):
        t=i/N; w=W*math.sin(pi*t**.75)**.9*(1-.15*t)+.002
        for j in range(K):
            u=(j/(K-1)-.5)*2; v.append((u*w,-abs(u)*w*.35+curl*t*t*L*-.6,t*L))
    for i in range(N):
        for j in range(K-1): a=i*K+j; f.append((a,a+1,a+K+1,a+K))
    me=bpy.data.meshes.new('lf'); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new('lf',me); bpy.context.collection.objects.link(o); T(o,loc,rot); fin(o,m)
    s=o.modifiers.new('s','SOLIDIFY'); s.thickness=thick; s.offset=0; b=o.modifiers.new('b','BEVEL'); b.width=thick*.4; b.segments=2; return o
def gem(m,r,h,loc=(0,0,0),rot=(0,0,0),n=8,s=None,top=.55,flat=True):   # brilliant cut, table up +Z
    v=[(r*top*math.cos(2*pi*i/n),r*top*math.sin(2*pi*i/n),h*.38) for i in range(n)]+[(r*math.cos(2*pi*(i+.5)/n),r*math.sin(2*pi*(i+.5)/n),h*.12) for i in range(n)]+[(0,0,-h*.62)]
    f=[tuple(range(n))]+[(i,n+i,(i+1)%n) for i in range(n)]+[(n+i,n+(i+1)%n,(i+1)%n) for i in range(n)]+[(2*n,n+(i+1)%n,n+i) for i in range(n)]
    me=bpy.data.meshes.new('g'); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new('g',me); bpy.context.collection.objects.link(o); T(o,loc,rot,s); fin(o,m,.015,2,False); return o
def crystal(m,r,h,loc,rot,n=6):
    v=[(r*.75*math.cos(2*pi*i/n),r*.75*math.sin(2*pi*i/n),0) for i in range(n)]+[(r*math.cos(2*pi*i/n),r*math.sin(2*pi*i/n),h*.7) for i in range(n)]+[(0,0,h)]
    f=[tuple(range(n-1,-1,-1))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[(n+i,n+(i+1)%n,2*n) for i in range(n)]
    me=bpy.data.meshes.new('k'); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new('k',me); bpy.context.collection.objects.link(o); T(o,loc,rot); return fin(o,m,.02,2,False)
def drop(m,r,loc=(0,0,0),s=None,rot=(0,0,0)):
    pr=[(0,-r)]+[(r*math.sin(a),-r*math.cos(a)) for a in [pi*i/20 for i in range(1,12)]]+[(r*x,r*z) for x,z in((.9,.42),(.7,.85),(.45,1.3),(.22,1.7),(.07,2.0),(0,2.12))]
    o=lathe(m,pr,loc,rot,s=s); o.modifiers.clear(); return o
def star(n,R,r,off=90): return [((R if i%2==0 else r)*math.cos(math.radians(off+180*i/n)),(R if i%2==0 else r)*math.sin(math.radians(off+180*i/n))) for i in range(2*n)]
def setup(res,spp):
    bpy.ops.wm.read_factory_settings(use_empty=True); MAT.clear(); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.max_bounces=5
    sc.render.resolution_x=sc.render.resolution_y=res; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; sc.view_settings.look='Medium High Contrast' if False else 'None'
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; n=w.node_tree.nodes; bg=n['Background']
    g=n.new('ShaderNodeTexGradient'); tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=(0,-pi/2,0); r=n.new('ShaderNodeValToRGB'); l=w.node_tree.links
    l.new(tc.outputs['Generated'],mp.inputs['Vector']); l.new(mp.outputs['Vector'],g.inputs['Vector']); l.new(g.outputs['Color'],r.inputs['Fac']); l.new(r.outputs['Color'],bg.inputs['Color'])
    r.color_ramp.elements[0].color=(.35,.2,.1,1); r.color_ramp.elements[1].color=(.75,.9,1,1); e=r.color_ramp.elements.new(.5); e.color=(1,.86,.66,1); bg.inputs['Strength'].default_value=.95
    def area(loc,size,en,col):
        d=bpy.data.lights.new('a','AREA'); d.energy=en; d.size=size; d.color=col; o=bpy.data.objects.new('a',d); sc.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector((0,0,0))-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    area((-3.2,-4.2,5),2.2,330,(1,.95,.86)); area((4.5,-2.5,1.2),3,90,(.75,.92,1)); area((2.5,4,3.5),2,260,(1,.9,.7))
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co; return co
def frame(co,az=-16,el=14,pad=1.1):
    a,e=math.radians(az),math.radians(el); d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); co.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get(); M=co.matrix_world.to_3x3().inverted(); xs=[];ys=[]
    for o in bpy.context.scene.objects:
        if o.type in('MESH','CURVE'):
            ev=o.evaluated_get(dg); me=ev.to_mesh(); R=M@ev.matrix_world.to_3x3(); t=M@ev.matrix_world.translation
            for v in me.vertices: p=R@v.co+t; xs.append(p.x); ys.append(p.y)
            ev.to_mesh_clear()
    cx,cy=(min(xs)+max(xs))/2,(min(ys)+max(ys))/2; right,up=co.rotation_euler.to_matrix()@Vector((1,0,0)),co.rotation_euler.to_matrix()@Vector((0,1,0))
    co.location=d*12+right*cx+up*cy; co.data.ortho_scale=max(max(xs)-min(xs),max(ys)-min(ys))*pad
