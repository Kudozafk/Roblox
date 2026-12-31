# Sun Scarab Teleporter. 1 unit = 1 stud, front = -Y, up = Z, grip centre = origin.
import bpy,bmesh,math,random,sys
from mathutils import Vector,Matrix
bpy.ops.wm.read_factory_settings(use_empty=True); pi=math.pi; rr=random.Random(4)
sc=bpy.context.scene
def lin(h): c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)+(1,)
OBJ=[]
def add(me,mat,smooth=True):
    o=bpy.data.objects.new(mat,me); sc.collection.objects.link(o); me.materials.append(M[mat]); 
    for p in me.polygons: p.use_smooth=smooth
    OBJ.append(o); return o
def mat(name,col,met,rough,kind):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; n=t.nodes; l=t.links; b=n['Principled BSDF']
    ao=n.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value=.22; ao.samples=16
    ns=n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value={'gold':5,'enamel':7,'wrap':16}.get(kind,6); ns.inputs['Detail'].default_value=4
    tc=n.new('ShaderNodeTexCoord'); l.new(tc.outputs['Object'],ns.inputs['Vector'])
    cr=n.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.3; cr.color_ramp.elements[1].position=.72
    dark,light={'gold':('d08c1c','ffcf52'),'enamel':('0c7a45','27c46b'),'wrap':('6e4a28','b98a52'),'dark':('0c2f22','14523a'),'scarab':('0a8f4a','3fe07c')}[kind]
    cr.color_ramp.elements[0].color=lin(dark); cr.color_ramp.elements[1].color=lin(light); l.new(ns.outputs['Fac'],cr.inputs[0])
    mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MIX'
    shade={'gold':'7a3f0c','enamel':'04351f','wrap':'2c1a0c','dark':'04160f','scarab':'053d22'}[kind]
    rp=n.new('ShaderNodeValToRGB'); rp.color_ramp.elements[0].position=.25; rp.color_ramp.elements[1].position=.85; l.new(ao.outputs['AO'],rp.inputs[0])
    mx.inputs[6].default_value=lin(shade); l.new(rp.outputs['Color'],mx.inputs[0]); l.new(cr.outputs['Color'],mx.inputs[7])
    # light catching the edges
    ge=n.new('ShaderNodeNewGeometry'); er=n.new('ShaderNodeValToRGB'); er.color_ramp.elements[0].position=.54; er.color_ramp.elements[1].position=.64; l.new(ge.outputs['Pointiness'],er.inputs[0])
    m2=n.new('ShaderNodeMix'); m2.data_type='RGBA'; l.new(mx.outputs[2],m2.inputs[6]); m2.inputs[7].default_value=lin({'gold':'ffe59a','enamel':'8df0b0','wrap':'dcb680','dark':'2c7d58','scarab':'b6ffd0'}[kind]); mt=n.new('ShaderNodeMath'); mt.operation='MULTIPLY'; mt.inputs[1].default_value=.7; l.new(er.outputs['Color'],mt.inputs[0]); l.new(mt.outputs[0],m2.inputs[0])
    l.new(m2.outputs[2],b.inputs['Base Color']); b.inputs['Metallic'].default_value=met; b.inputs['Roughness'].default_value=rough
    bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value={'gold':.18,'wrap':.5}.get(kind,.05); bp.inputs['Distance'].default_value=.03
    n2=n.new('ShaderNodeTexNoise' ); n2.inputs['Scale'].default_value={'gold':9,'wrap':40}.get(kind,6); l.new(tc.outputs['Object'],n2.inputs['Vector']); l.new(n2.outputs['Fac'],bp.inputs['Height']); l.new(bp.outputs['Normal'],b.inputs['Normal'])
    return m
M=dict(gold=mat('gold','',.62,.32,'gold'),enamel=mat('enamel','',.25,.22,'enamel'),wrap=mat('wrap','',0,.8,'wrap'),dark=mat('dark','',.3,.4,'dark'),scarab=mat('scarab','',.35,.18,'scarab'))
def emis(name,h,s):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=lin(h); b.inputs['Emission Color'].default_value=lin(h); b.inputs['Emission Strength'].default_value=s; return m
M['lens']=emis('lens','17d95b',.9); M['pin']=emis('pin','d8ffe0',2); M['gem']=emis('gem','35f27f',.5)
def lathe(prof,mt,n=28,smooth=True,squash=1,loc=(0,0,0)):
    bm=bmesh.new(); rings=[]
    for r,z in prof: rings.append([bm.verts.new((r*math.cos(2*pi*k/n),r*squash*math.sin(2*pi*k/n),z)) for k in range(n)])
    for a,b in zip(rings,rings[1:]):
        for k in range(n): bm.faces.new((a[k],a[(k+1)%n],b[(k+1)%n],b[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); me=bpy.data.meshes.new('l'); bm.to_mesh(me); bm.free(); me.shade_smooth()
    o=add(me,mt,smooth); o.location=loc; return o
def tube(pts,rad,mt,n=8):
    V=[];F=[];prev=None
    for i,p in enumerate(pts):
        p=Vector(p); t=(Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)])).normalized(); x=(prev-t*prev.dot(t)).normalized() if prev else t.orthogonal().normalized(); prev=x; y=t.cross(x); r=rad(i/(len(pts)-1)) if callable(rad) else rad
        for k in range(n): a=k/n*2*pi; V.append(p+(x*math.cos(a)+y*math.sin(a))*r)
    for i in range(len(pts)-1):
        for k in range(n): F.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    F+=[tuple(range(n))[::-1],tuple((len(pts)-1)*n+k for k in range(n))]; me=bpy.data.meshes.new('t'); me.from_pydata(V,[],F); return add(me,mt)
def smooth(P,n=3):
    P=[Vector(p) for p in P]; Q=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]; O=[]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3]
        for k in range(n): t=k/n; O.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return O+[P[-1]]
def ring(R,r,mt,loc,n=44,m=10,sy=1):   # ring facing front (axis Y)
    V=[];F=[]
    for i in range(n):
        a=2*pi*i/n
        for k in range(m): b=2*pi*k/m; q=R+r*math.cos(b); V.append((q*math.cos(a),r*sy*math.sin(b),q*math.sin(a)))
    for i in range(n):
        for k in range(m): F.append((i*m+k,((i+1)%n)*m+k,((i+1)%n)*m+(k+1)%m,i*m+(k+1)%m))
    me=bpy.data.meshes.new('r'); me.from_pydata(V,[],F); o=add(me,mt); o.location=loc; return o
def plate(pts,y0,y1,mt,bev=.02,seg=2,M_=None):  # flat outline (x,z), thick from y0 to y1
    bm=bmesh.new(); f=bm.faces.new([bm.verts.new((x,y0,z)) for x,z in pts]); g=bmesh.ops.extrude_face_region(bm,geom=[f]); 
    for v in g['geom']:
        if isinstance(v,bmesh.types.BMVert): v.co.y=y1
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if bev: bmesh.ops.bevel(bm,geom=[e for e in bm.edges if e.calc_face_angle(0)>1.2],offset=bev,segments=seg,affect='EDGES',profile=.6)
    bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); me=bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free(); o=add(me,mt)
    for p in me.polygons: p.use_smooth=True
    if M_: o.matrix_world=M_
    return o
def ball(loc,s,mt,u=16,v=10,cut=None,rot=(0,0,0)):
    bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=u,v_segments=v,radius=1)
    if cut: cut(bm)
    me=bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free(); o=add(me,mt); o.matrix_world=Matrix.Translation(loc)@Matrix.Rotation(rot[2],4,'Z')@Matrix.Rotation(rot[1],4,'Y')@Matrix.Rotation(rot[0],4,'X')@Matrix.Diagonal((*s,1)); return o
C=1.62   # centre of the lens
# ---- handle ----
lathe([(.05,-1.02),(.24,-1.0),(.33,-.93),(.335,-.84),(.30,-.79)],'gold')
lathe([(.275,-.80),(.275,-.62)],'enamel'); lathe([(.29,-.64),(.325,-.60),(.325,-.54),(.27,-.50)],'gold')
lathe([(.205,-.55),(.20,.0),(.205,.55)],'wrap')
for k in range(15): # hemp cord wound round the grip
    z=-.485+k*.0695; tube([(.232*math.cos(a),.232*math.sin(a),z+.0695*i/16) for i,a in [(i,2*pi*i/16) for i in range(17)]],.041,'wrap',5)
lathe([(.25,.53),(.32,.56),(.34,.62),(.29,.68)],'gold'); lathe([(.262,.66),(.262,.74)],'enamel'); lathe([(.29,.73),(.36,.78),(.38,.86),(.30,.93),(.20,1.02)],'gold')
# gem on the pommel band (front) and two at the sides
def gem(loc,s,rot=0,mt='gem'):
    bm=bmesh.new(); vs=[bm.verts.new((s*.72*math.cos(a),0,s*math.sin(a))) for a in [pi/2+k*pi/2 for k in range(4)]]; c=bm.verts.new((0,-s*.45,0)); inn=[bm.verts.new((v.co.x*.5,-s*.38,v.co.z*.5)) for v in vs]
    for k in range(4): bm.faces.new((vs[k],vs[(k+1)%4],inn[(k+1)%4],inn[k]))
    bm.faces.new(inn); bmesh.ops.delete(bm,geom=[c],context='VERTS'); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); me=bpy.data.meshes.new('g'); bm.to_mesh(me); bm.free(); o=add(me,mt,False); o.matrix_world=Matrix.Rotation(rot,4,'Z')@Matrix.Translation(loc); return o
for rot in (0,pi):
    gem((0,-.315,-.71),.15,rot); plate([(.145*math.cos(a)*.95,.20*math.sin(a)-.71) for a in [pi/2+k*pi/2 for k in range(4)]],-.315,-.25,'gold',.02,1,Matrix.Rotation(rot,4,'Z'))
# ankh on the grip
an=[]; 
ring(.082,.026,'gold',(0,-.285,.24),20,8); 
plate([(-.030,.17),(-.045,-.2),(.045,-.2),(.030,.17)],-.315,-.25,'gold',.012,1); plate([(-.14,.055),(-.14,.145),(-.03,.115),(.03,.115),(.14,.145),(.14,.055),(.03,.085),(-.03,.085)],-.318,-.25,'gold',.010,1)
# ---- the disc ----
ring(.60,.115,'gold',(0,0,C),44,10,1.35); ring(.735,.055,'enamel',(0,0,C),44,6,1.5); ring(.80,.05,'gold',(0,0,C),44,6,1.5); ring(.49,.035,'gold',(0,-.11,C),40,6)
for s in(-1,1):   # front bowl, back plate
    pass
o=lathe([(.03,0),(.3,.01),(.52,.03),(.56,.1),(.5,.14)],'dark',40); o.matrix_world=Matrix.Translation((0,.05,C))@Matrix.Rotation(-pi/2,4,'X')
for k in range(12): # sun studs on the rim
    a=2*pi*(k+.5)/12; 
    for y in(-1,1): ball((.60*math.cos(a),y*.148,C+.60*math.sin(a)),(.04,.026,.04),'gold',7,4)
# lens dome and the portal pin
L=ball((0,-.02,C),(.485,.17,.485),'lens',36,18,lambda bm: bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y>.02],context='VERTS'))
# the pin: a map pin holding a little palm
pin=[]; 
for k in range(25): a=-math.radians(38)+ (pi+2*math.radians(38))*k/24; pin.append((.125*math.cos(a),.09+.125*math.sin(a)))
pin.append((0,-.17)); pin=[(x*1.35,z*1.35) for x,z in pin]; plate(pin,-.225,-.19,'pin',.008,1,Matrix.Translation((0,0,C)))
for a in(-100,-50,0,50,100): plate([(x*.9,z) for x,z in [(0,0),(.022,.035),(.018,.075),(0,.105),(-.018,.075),(-.022,.035)]],-.245,-.22,'dark',0,1,Matrix.Translation((0,0,C+.125))@Matrix.Rotation(math.radians(a),4,'Y'))
plate([(-.013,0),(-.018,-.12),(.018,-.12),(.013,0)],-.243,-.22,'dark',0,1,Matrix.Translation((0,0,C+.125)))
# ---- palm frond wings ----
def leaf(L_,W,n=9):
    P=[]
    for k in range(n+1): t=k/n; P.append((W*math.sin(pi*min(1,t*1.02))**.75*(1-.25*t),L_*t))
    Q=[(-x,z) for x,z in P[::-1][1:-1]]
    return P+Q
def bend(o,c,L_):   # the frond droops outward
    for v in o.data.vertices:
        t=v.co.z/L_; v.co.x+=c*t*t*L_; v.co.y*=1-.35*t
for s in(-1,1):
    for k in range(5):
        ang=math.radians(33+k*21.5); L_=[1.20,1.12,.98,.80,.60][k]; W=[.20,.20,.19,.17,.145][k]; r0=.70
        X=Matrix.Translation((0,0,C))@Matrix.Rotation(s*(ang),4,'Y')@Matrix.Translation((0,-.055+.04*k,r0))@Matrix.Rotation(s*-.0,4,'Y')
        for (mt,w,l0,y,b) in (('gold',W+.03,L_+.05,.055,.018),('enamel',W-.012,L_-.03,.078,.012)):
            o=plate(leaf(l0,w),-y,y,mt,b,1); bend(o,-s*.24,l0); o.matrix_world=X@Matrix.Translation((0,0,.015 if mt=='enamel' else 0))
        o=tube([(0,-.0,0.02),(0,0,L_*.5),(0,0,L_*.92)],lambda t:.018*(1-.6*t),'gold',6); 
        for v in o.data.vertices: v.co.y*=1; 
        for sy in(-1,1):
            q=tube([(0,sy*.083*(1-.35*t),L_*t) for t in [i/7*.92 for i in range(8)]],lambda t:.020*(1-.6*t),'gold',5)
            for v in q.data.vertices: t=v.co.z/L_; v.co.x-=s*.24*t*t*L_
            q.matrix_world=X
        bpy.data.objects.remove(o); OBJ.remove(o) if False else None
OBJ=[o for o in sc.collection.objects]
# ---- the sun scarab on top (same family as the scarab pets) and its gold twin on the back ----
def scarab(X,shell,s=1,legs=True):
    parts=[]
    def B(loc,sz,mt,cut=None,rot=(0,0,0)): 
        o=ball(loc,sz,mt,16,10,cut,rot); parts.append(o)
    half=lambda sgn: (lambda bm: bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x*sgn<-.12],context='VERTS'))
    for g in(-1,1): B((g*.014,0,0),(.255,.20,.33),shell,half(g))      # wing cases
    B((0,.02,-.0),(.235,.15,.34),'gold')                                      # belly rim
    B((0,-.02,.30),(.215,.165,.125),shell); B((0,-.02,.415),(.13,.11,.085),'gold')
    for g in(-1,1): B((g*.085,-.075,.455),(.032,.032,.032),'gem')
    parts.append(tube([(0,-.205,-.26),(0,-.215,0),(0,-.19,.22)],.016,'gold',6)); parts.append(tube([(.2*math.cos(a),-.02-.17*math.sin(a),.215) for a in [pi*i/10 for i in range(11)]],.018,'gold',6))
    if legs:
        for g in(-1,1):
            parts.append(tube(smooth([(g*.17,0,.32),(g*.37,-.02,.36),(g*.44,-.03,.54),(g*.35,-.03,.72),(g*.17,-.03,.80)]),lambda t:.066*(1-.55*t),'gold',8))
            parts.append(tube(smooth([(g*.22,0,.10),(g*.40,-.02,.14),(g*.47,-.04,.0)]),lambda t:.05*(1-.6*t),'gold',7)); parts.append(tube(smooth([(g*.2,0,-.12),(g*.37,-.02,-.16),(g*.42,-.05,-.32)]),lambda t:.05*(1-.6*t),'gold',7))
    for o in parts: o.matrix_world=X@Matrix.Scale(s,4)@o.matrix_world
scarab(Matrix.Translation((0,-.03,C+.96)),'scarab',1.0)
# Soalar's sun between its arms
ball((0,-.05,C+1.80),(.165,.09,.165),'gold',18,10); 
for k in range(10):
    a=2*pi*k/10; plate([(-.045,.175),(.045,.175),(0,.31 if k%2==0 else .26)],-.075,-.025,'gold',.006,1,Matrix.Translation((0,0,C+1.80))@Matrix.Rotation(a,4,'Y'))
scarab(Matrix.Translation((0,.17,C-.03))@Matrix.Rotation(pi,4,'Z'),'scarab',.98)
# ---- join by role ----
OBJ=[o for o in sc.collection.objects if o.type=='MESH']
groups={'Body':[],'Lens':[],'Pin':[],'Gems':[]}
for o in OBJ: groups[{'lens':'Lens','pin':'Pin','gem':'Gems'}.get(o.data.materials[0].name,'Body')].append(o)
for g,obs in groups.items():
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active=obs[0]
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    if len(obs)>1: bpy.ops.object.join()
    o=bpy.context.object; o.name=o.data.name='Teleporter_'+g
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
    print(g,len(o.data.polygons),[round(x,2) for x in o.dimensions])
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/tele/tele.blend')
# ---- look ----
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=True; sc.render.resolution_x=620; sc.render.resolution_y=900; sc.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.62,.72,1); w.node_tree.nodes['Background'].inputs[1].default_value=.8
for rot,e in(((.9,0,-.5),3.2),((1.1,0,2.4),1.2)): l=bpy.data.lights.new('s','SUN'); l.energy=e; q=bpy.data.objects.new('s',l); q.rotation_euler=rot; sc.collection.objects.link(q)
c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co; c.lens=60
for nm,p in(('front',(1.2,-9.5,1.6)),('back',(-2,9.3,1.8))):
    co.location=p; co.rotation_euler=(Vector((0,0,1.2))-co.location).to_track_quat('-Z','Y').to_euler(); sc.render.filepath=f'/home/claude/tele/{nm}.png'; bpy.ops.render.render(write_still=True)
