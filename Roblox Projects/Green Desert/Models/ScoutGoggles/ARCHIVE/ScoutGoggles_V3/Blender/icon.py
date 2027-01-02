import bpy, math
from mathutils import Vector
O='/mnt/user-data/outputs/GogglesV2/out/'; bpy.ops.wm.open_mainfile(filepath=O+'Goggles.blend'); S=bpy.context.scene
show=('Wrap','Frame','Iris','Lens','Core2')
ms=[o for o in S.objects if o.type=='MESH']
for o in ms: o.hide_render=o.name not in show
for o in list(S.objects):
    if o.type in('LIGHT','CAMERA'): bpy.data.objects.remove(o)
for mt in bpy.data.materials:
    if mt.name.startswith('glass') and mt.use_nodes:
        for n in mt.node_tree.nodes:
            if n.type=='BSDF_PRINCIPLED': n.inputs['Alpha'].default_value=.2
c=bpy.data.objects.new('C',bpy.data.cameras.new('C')); S.collection.objects.link(c); S.camera=c; c.data.type='ORTHO'
d=Vector((-.62,-1,.16)).normalized(); c.location=d*8; c.rotation_euler=d.to_track_quat('Z','Y').to_euler(); bpy.context.view_layer.update()
inv=c.matrix_world.inverted(); p=[inv@(o.matrix_world@v.co) for o in ms if o.name in show for v in o.data.vertices]
x0,x1=min(a.x for a in p),max(a.x for a in p); y0,y1=min(a.y for a in p),max(a.y for a in p)
c.location+=c.matrix_world.to_3x3()@Vector(((x0+x1)/2,(y0+y1)/2,0)); c.data.ortho_scale=max(x1-x0,y1-y0)*1.05
for n,r,e in(('K1',(.95,0,-.7),2.7),('K2',(1.1,0,1.2),1.6),('K3',(-1,0,2.6),3)):
    l=bpy.data.lights.new(n,'SUN'); l.energy=e; l.angle=.15; o=bpy.data.objects.new(n,l); o.rotation_euler=r; S.collection.objects.link(o)
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.75,.8,.9,1); w.node_tree.nodes['Background'].inputs[1].default_value=.65
S.render.engine='CYCLES'; S.cycles.samples=64; S.cycles.use_denoising=True; S.render.film_transparent=True; S.view_settings.view_transform='Standard'
S.render.resolution_x=S.render.resolution_y=512; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=O+'Icon_ScoutGoggles.png'; bpy.ops.render.render(write_still=True)
