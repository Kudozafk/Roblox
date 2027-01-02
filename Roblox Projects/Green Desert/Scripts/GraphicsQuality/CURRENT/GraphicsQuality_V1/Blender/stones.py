"""GraphicsV1: the loose stones and pebbles that lie about in the enhanced desert. Chiselled by plane cuts, edges bevelled, light meshes."""
import bpy, bmesh, math, random
from mathutils import Vector, noise
B='/mnt/user-data/outputs/GraphicsV1/'; bpy.ops.wm.read_homefile(use_empty=True)
def stone(bm0,rng,size,at=Vector(),cuts=9,bevel=.06,sub=2):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1)
    for v in bm.verts: v.co*=1+.18*noise.noise(v.co*1.3+Vector((rng.random()*50,0,0)))
    for _ in range(cuts):
        n=Vector((rng.gauss(0,1),rng.gauss(0,1),rng.gauss(0,.8))).normalized(); d=rng.uniform(.55,.86)
        r=bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=n*d,plane_no=n,clear_outer=True); e=[g for g in r['geom_cut'] if isinstance(g,bmesh.types.BMEdge)]
        if e: bmesh.ops.contextual_create(bm,geom=e)
    bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(14),verts=bm.verts[:],edges=bm.edges[:])
    if bevel: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bevel,segments=1,affect='EDGES',clamp_overlap=True)
    bmesh.ops.triangulate(bm,faces=bm.faces[:]); bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.02)
    for v in bm.verts: v.co=Vector((v.co.x*size[0],v.co.y*size[1],v.co.z*size[2]))+at
    me=bpy.data.meshes.new('t'); bm.to_mesh(me); bm0.from_mesh(me); bm.free()
def done(name,bm,x,smooth=35):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); o.location.x=x
    bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(smooth)); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.cube_project(cube_size=4); bpy.ops.object.mode_set(mode='OBJECT'); o.select_set(False)
    print('MESH',name,len(me.polygons),[round(v,2) for v in o.dimensions])
x=0
for k,(size,cuts) in enumerate([((1.5,1.1,.8),9),((1.1,.9,1.0),11),((2.0,1.3,.45),8),((1.0,.7,.55),7)]):
    rng=random.Random(40+k); bm=bmesh.new(); stone(bm,rng,size,cuts=cuts); done(f'Stone{k+1}',bm,x); x+=5
for k in range(2):   # a handful of pebbles
    rng=random.Random(80+k); bm=bmesh.new()
    for i in range(9):
        r=rng.random()**.7*2.3; a=rng.random()*6.28; s=rng.uniform(.12,.34); stone(bm,rng,(s*rng.uniform(.9,1.4),s,s*.7),Vector((math.cos(a)*r,math.sin(a)*r,0)),cuts=4,bevel=0,sub=1)
    done(f'Pebbles{k+1}',bm,x,50); x+=6
bpy.ops.wm.save_as_mainfile(filepath=B+'Stones.blend'); bpy.ops.export_scene.gltf(filepath=B+'up/Stones_a.glb',export_yup=True)
