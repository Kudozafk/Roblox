# The storm cloud at full size: the bottle's lobed cloud, sculpted 28 studs wide in three shades (base, body, top). Z up.
import bpy,math,random
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); rr=random.Random(12); sc=bpy.context.scene
def lin(h): c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)+(1,)
def layer(name,balls,tris,col):
    import bmesh
    from mathutils import Matrix
    bm=bmesh.new()
    for x,y,z,r,sq in balls: bmesh.ops.create_icosphere(bm,subdivisions=4,radius=1,matrix=Matrix.Translation((x,y,z))@Matrix.Diagonal((r,r,r*sq,1)))
    me=bpy.data.meshes.new('Storm_'+name); bm.to_mesh(me); bm.free(); q=bpy.data.objects.new('Storm_'+name,me); sc.collection.objects.link(q); bpy.context.view_layer.objects.active=q; q.select_set(True)
    v=q.modifiers.new('v','REMESH'); v.mode='VOXEL'; v.voxel_size=.24; bpy.ops.object.convert(target='MESH'); me=q.data
    s=q.modifiers.new('s','SMOOTH'); s.iterations=3; s.factor=.5; d=q.modifiers.new('d','DECIMATE'); d.ratio=min(1,tris/max(1,len(me.polygons)*2))
    bpy.ops.object.convert(target='MESH'); me=q.data; [setattr(p,'use_smooth',True) for p in me.polygons]
    m=bpy.data.materials.new(name); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value=lin(col); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.95; me.materials.clear(); me.materials.append(m)
    if not me.uv_layers: me.uv_layers.new(name='UV')
    q.select_set(False); print(name,len(me.polygons),[round(v,1) for v in q.dimensions]); return q
W=13.2
body=[(-11.6,.4,-.2,2.5,.9),(-9.0,-2.2,.7,3.2,.92),(-8.6,2.6,.6,3.0,.92),(-5.4,-4.0,.9,3.7,.92),(-5.0,3.9,1.0,3.6,.92),(-5.6,0,2.0,4.0,.95),(-1.2,-5.2,.6,3.9,.92),(-.6,5.0,.8,3.8,.92),(0,0,2.4,5.0,.95),(3.6,-4.5,1.1,3.8,.92),(4.0,4.2,1.0,3.6,.92),(5.4,0,1.9,4.1,.95),(8.0,-2.8,.6,3.2,.92),(8.4,2.4,.7,3.1,.92),(11.4,-.2,-.1,2.6,.9)]
top=[(-7.4,.2,3.9,2.4,.95),(-4.2,-1.8,5.2,3.0,.98),(-3.6,2.3,4.9,2.7,.98),(-.2,-.4,7.0,3.9,1),(1.0,-3.6,4.6,2.6,.98),(.6,3.4,5.0,2.6,.98),(3.6,.8,5.8,3.1,.98),(5.2,-2.0,4.6,2.5,.98),(7.6,.4,3.6,2.3,.95)]
base=[(-9.4,.2,-1.5,2.5,.7),(-6.6,-2.6,-1.8,3.0,.7),(-6.2,2.6,-1.8,2.9,.7),(-2.8,-3.8,-2.0,3.1,.7),(-2.6,3.6,-2.0,3.0,.7),(-1.4,0,-2.3,3.6,.7),(1.8,-3.4,-2.1,3.1,.7),(2.2,3.6,-2.0,3.0,.7),(4.6,.2,-2.2,3.3,.7),(6.4,-2.6,-1.8,2.9,.7),(6.8,2.2,-1.7,2.8,.7),(9.4,-.2,-1.4,2.4,.7)]
layer('Base',base,3600,'2c4278'); layer('Body',body,5200,'4668b2'); layer('Top',top,4200,'8cb6f8')
obs=[o for o in sc.collection.objects if o.type=='MESH']; [o.select_set(True) for o in obs]; bpy.ops.export_scene.gltf(filepath='StormCloud.glb',use_selection=True,export_format='GLB',export_yup=True); bpy.ops.wm.save_as_mainfile(filepath='/home/claude/cloud/StormCloud.blend')
sc.render.engine='CYCLES'; sc.cycles.samples=16; sc.cycles.use_denoising=True; sc.render.resolution_x=900; sc.render.resolution_y=560; sc.view_settings.view_transform='Standard'; w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.45,.7,.95,1)
l=bpy.data.lights.new('s','SUN'); l.energy=3; lo=bpy.data.objects.new('s',l); lo.rotation_euler=(.7,0,-.5); sc.collection.objects.link(lo); c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co; co.location=(-8,-44,-16); co.rotation_euler=(Vector((0,0,1.5))-co.location).to_track_quat('-Z','Y').to_euler(); c.lens=48; sc.render.filepath='/home/claude/cloud/look.png'; bpy.ops.render.render(write_still=True)
