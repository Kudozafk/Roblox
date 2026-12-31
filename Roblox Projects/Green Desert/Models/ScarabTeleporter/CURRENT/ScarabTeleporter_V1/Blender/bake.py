import bpy,math
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath='tele.blend'); sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=False
o=bpy.data.objects['Teleporter_Body']; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
o.data.uv_layers.new(name='UV'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.004); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.004); bpy.ops.object.mode_set(mode='OBJECT')
S=1024
def img(n,cs):
    im=bpy.data.images.new(n,S,S); im.colorspace_settings.name=cs; return im
I={'Color':img('Color','sRGB'),'Normal':img('Normal','Non-Color'),'Roughness':img('Roughness','Non-Color'),'Metalness':img('Metalness','Non-Color')}
def target(im):
    for sl in o.material_slots:
        t=sl.material.node_tree; n=t.nodes.get('BK') or t.nodes.new('ShaderNodeTexImage'); n.name='BK'; n.image=im; t.nodes.active=n
def save(k): I[k].filepath_raw=f'/home/claude/tele/Teleporter_{k}.png'; I[k].file_format='PNG'; I[k].save()
B=dict(margin=10,use_clear=True)
target(I['Normal']); bpy.ops.object.bake(type='NORMAL',**B); save('Normal')
target(I['Roughness']); bpy.ops.object.bake(type='ROUGHNESS',**B); save('Roughness')
def emit(fn):
    for sl in o.material_slots:
        t=sl.material.node_tree; b=t.nodes['Principled BSDF']; e=t.nodes.get('EM') or t.nodes.new('ShaderNodeEmission'); e.name='EM'; fn(t,b,e); t.links.new(e.outputs[0],t.nodes['Material Output'].inputs[0])
emit(lambda t,b,e: t.links.new(b.inputs['Base Color'].links[0].from_socket,e.inputs[0])); target(I['Color']); bpy.ops.object.bake(type='EMIT',**B); save('Color')
def met(t,b,e):
    for l in list(e.inputs[0].links): t.links.remove(l)
    v=b.inputs['Metallic'].default_value; e.inputs[0].default_value=(v,v,v,1)
emit(met); target(I['Metalness']); bpy.ops.object.bake(type='EMIT',**B); save('Metalness')
# export with the colour picture on it
m=bpy.data.materials.new('Body'); m.use_nodes=True; t=m.node_tree; n=t.nodes.new('ShaderNodeTexImage'); n.image=I['Color']; t.links.new(n.outputs[0],t.nodes['Principled BSDF'].inputs['Base Color']); o.data.materials.clear(); o.data.materials.append(m)
for p in o.data.polygons: p.material_index=0
bpy.ops.object.select_all(action='DESELECT')
for k in('Body','Lens','Pin','Gems'):
    q=bpy.data.objects['Teleporter_'+k]; q.select_set(True)
    if not q.data.uv_layers: q.data.uv_layers.new(name='UV')
bpy.ops.export_scene.gltf(filepath='/home/claude/tele/Teleporter.glb',use_selection=True,export_format='GLB',export_yup=True)
print('BAKED')
