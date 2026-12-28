import bpy,bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
bpy.ops.wm.open_mainfile(filepath='/home/claude/world/out/GD_World_Kit.blend')
o=bpy.data.objects['SpringRim']
def run(fix):
    bm=bmesh.new();bm.from_mesh(o.data)
    seen=set();neg=0;bad=0
    for f0 in bm.faces[:]:
        if f0 in seen: continue
        st=[f0];seen.add(f0);c=[]
        while st:
            g=st.pop();c.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen: seen.add(h);st.append(h)
        v=sum(sum(f.verts[0].co.dot(f.verts[i].co.cross(f.verts[i+1].co)) for i in range(1,len(f.verts)-1)) for f in c)/6
        if v<0:
            neg+=1
            if fix: bmesh.ops.reverse_faces(bm,faces=c)
        # every face must look out: a ray from it crosses its own stone an even number of times
        vs={x:i for i,x in enumerate({x for f in c for x in f.verts})}
        t=BVHTree.FromPolygons([x.co for x in vs],[[vs[x] for x in f.verts] for f in c])
        for f in c:
            f.normal_update();n=f.normal;p=f.calc_center_median()+n*1e-3;k=0
            d=(n+Vector((.013,.021,.017))).normalized()
            while k<30:
                h=t.ray_cast(p,d)
                if h[0] is None: break
                k+=1;p=h[0]+d*1e-3
            bad+=k%2
    print('neg',neg,'faces looking in',bad,'of',len(bm.faces))
    if fix: bm.to_mesh(o.data)
    bm.free()
run(True);run(False)
o.data.update()
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/world/out/GD_World_Kit.blend')
bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
bpy.ops.export_scene.gltf(filepath="/mnt/user-data/outputs/GD_World/GD_SpringRim_Fix.glb",export_format='GLB',use_selection=True,export_yup=True,export_apply=True,export_materials='EXPORT')
