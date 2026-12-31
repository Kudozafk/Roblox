# The camel's sign: weathered planks hung by rope from a beam between two posts, a camel cut out of brass on top. Front = -Y. 1 unit = 1 stud.
import sys; sys.argv=[sys.argv[0]]+[a for a in sys.argv[1:]]
import bpy,math,random,bmesh
from mathutils import Vector,Matrix,noise
bpy.ops.wm.read_factory_settings(use_empty=True); pi=math.pi; rr=random.Random(3); P={}
def lin(h): c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)+(1,)
COL=dict(Post='6b4526',Plank='a87443',Frame='7d5230',Rope='d9b878',Brass='e0a93e',Stone='8f7453')
def link(me,part):
    o=bpy.data.objects.new(part,me); bpy.context.collection.objects.link(o); P.setdefault(part,[]).append(o); return o
def beam(part,size,loc,rot=(0,0,0),rough=.05,seg=6,bev=.05):   # a hand-cut length of wood: wavy long edges, chipped ends
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); ax=max(range(3),key=lambda i:size[i]); es=[e for e in bm.edges if abs((e.verts[0].co-e.verts[1].co)[ax])>.5]; bmesh.ops.subdivide_edges(bm,edges=es,cuts=seg); s=rr.uniform(0,90)
    for v in bm.verts:
        v.co=Vector((v.co.x*size[0],v.co.y*size[1],v.co.z*size[2])); t=v.co[ax]
        for k in range(3):
            if k!=ax: v.co[k]+=noise.noise(Vector((t*.9,k*7+s,v.co[(k+1)%3]*3)))*rough*1.6
            elif abs(t)>size[ax]*.49: v.co[k]+=rr.uniform(-1,1)*rough*1.6
    bmesh.ops.bevel(bm,geom=[e for e in bm.edges if e.calc_face_angle(0)>.7],offset=bev,segments=1,affect='EDGES'); me=bpy.data.meshes.new('b'); bm.to_mesh(me); bm.free(); o=link(me,part); o.rotation_euler=[math.radians(a) for a in rot]; o.location=loc; return o
def tube(part,pts,r,n=8,tw=0):
    V=[];F=[]; prev=None
    for i,p in enumerate(pts):
        t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); x=(prev-t*prev.dot(t)).normalized() if prev else t.orthogonal().normalized(); prev=x; y=t.cross(x)
        for k in range(n): a=k/n*2*pi+i*tw; q=r*(1+(.22 if k%2 else -.06) if tw else 1); V.append(p+(x*math.cos(a)+y*math.sin(a))*q)
    for i in range(len(pts)-1):
        for k in range(n): F.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    F+=[tuple(range(n))[::-1],tuple((len(pts)-1)*n+k for k in range(n))]; me=bpy.data.meshes.new('t'); me.from_pydata(V,[],F); return link(me,part)
def coil(x,z,R,turns,part='Rope',ax='z',y=0):
    m=turns*12; pts=[Vector((x+R*math.cos(2*pi*i/12),y+R*math.sin(2*pi*i/12),z+i/12*.17)) if ax=='z' else Vector((x+i/12*.17,y+R*math.cos(2*pi*i/12),z+R*math.sin(2*pi*i/12))) for i in range(m+1)]; tube(part,pts,.095,5)
for s in(-1,1):
    beam('Post',(.78,.78,9.4),(s*4.35,0,3.7),(0,s*.8,0),.07,9,.09); beam('Brass',(.95,.95,.22),(s*4.35,0,8.35),(0,0,0),.01,1,.05); coil(s*4.35,6.95,.60,4)
    for k in range(5): a=k*1.3+s; o=bpy.data.meshes.new('r'); bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=rr.uniform(.34,.56)); [setattr(v,'co',Vector((v.co.x*1.2,v.co.y,v.co.z*.8))*rr.uniform(.85,1.12)) for v in bm.verts]; bm.to_mesh(o); bm.free(); ob=link(o,'Stone'); ob.location=(s*4.35+.62*math.cos(a),.62*math.sin(a),.12)
beam('Post',(10.6,.62,.62),(0,0,7.35),(0,-.6,0),.06,9,.08)
for i in range(4): beam('Plank',(7.15+rr.uniform(-.12,.12),.34,.985),(rr.uniform(-.05,.05),-.30,3.12+i*1.0),(0,rr.uniform(-.25,.25),0),.025,8,.045)
for z in(2.52,6.22): beam('Frame',(7.7,.52,.36),(0,-.36,z),(0,rr.uniform(-.5,.5),0),.03,8,.05)
for s in(-1,1): beam('Frame',(.36,.50,3.75),(s*3.62,-.36,4.37),(0,rr.uniform(-.5,.5),0),.03,5,.05)
for s in(-1,1):
    for z in(2.52,6.22): bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6,radius=.15,location=(s*3.62,-.64,z)); P.setdefault('Brass',[]).append(bpy.context.object)
    tube('Rope',[Vector((s*2.7,-.05,6.0)),Vector((s*2.72,-.02,6.6)),Vector((s*2.7,0,7.3))],.12,6,.5); coil(s*2.7-.25,7.35,.45,3,ax='x')
C=[(-1.95,0),(-1.70,0),(-1.62,1.0),(-1.50,1.55),(-1.05,1.72),(-.55,1.62),(-.1,1.60),(.35,1.55),(.42,.95),(.40,0),(.66,0),(.74,.95),(.86,1.60),(1.12,1.85),(1.38,2.05),(1.62,2.45),(1.72,2.95),(1.95,2.98),(2.32,2.84),(2.46,2.92),(2.44,3.12),(2.18,3.30),(1.90,3.42),(1.80,3.58),(1.66,3.42),(1.45,3.30),(1.32,2.95),(1.18,2.62),(.92,2.52),(.62,2.62),(.30,2.98),(-.05,3.30),(-.42,3.30),(-.78,2.98),(-1.12,2.70),(-1.55,2.52),(-1.86,2.15),(-2.12,1.70),(-2.30,1.12),(-2.12,1.08),(-1.98,1.42),(-1.88,1.30)]
bm=bmesh.new(); vs=[bm.verts.new((x*.62,-.12,z*.62+7.62)) for x,z in C]; f=bm.faces.new(vs); r=bmesh.ops.extrude_face_region(bm,geom=[f]); [setattr(v,'co',v.co+Vector((0,.24,0))) for v in r['geom'] if isinstance(v,bmesh.types.BMVert)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bmesh.ops.bevel(bm,geom=[e for e in bm.edges if e.calc_face_angle(0)>1.3],offset=.035,segments=1,affect='EDGES'); bmesh.ops.triangulate(bm,faces=bm.faces); me=bpy.data.meshes.new('c'); bm.to_mesh(me); bm.free(); link(me,'Brass')
OB=[]
for part,obs in P.items():
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active=obs[0]
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); bpy.ops.object.join(); o=bpy.context.object; o.name='CamelSign__'+part; o.data.name=o.name; o.data.materials.clear(); m=bpy.data.materials.new(part); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value=lin(COL[part]); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.7; o.data.materials.append(m)
    if not o.data.uv_layers: o.data.uv_layers.new(name='UV')
    OB.append(o); print(part,len(o.data.polygons),[round(x,2) for x in o.dimensions])
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath='/home/claude/trees/CamelSign.glb',use_selection=True,export_format='GLB',export_yup=True)
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=16; sc.cycles.use_denoising=True; sc.render.resolution_x=900; sc.render.resolution_y=760; sc.view_settings.view_transform='Standard'; w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.6,.8,1,1)
l=bpy.data.lights.new('s','SUN'); l.energy=3; lo=bpy.data.objects.new('s',l); lo.rotation_euler=(.8,0,-.6); sc.collection.objects.link(lo); c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co; co.location=(5,-21,7); co.rotation_euler=(Vector((0,0,4.6))-co.location).to_track_quat('-Z','Y').to_euler(); c.lens=42; sc.render.filepath='/home/claude/trees/sign.png'; bpy.ops.render.render(write_still=True)
