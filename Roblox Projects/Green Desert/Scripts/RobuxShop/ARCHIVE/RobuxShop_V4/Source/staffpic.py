import sys; sys.path.insert(0,'/home/claude/icons')
import bpy,glob; from kit import *
B='/tmp/repo/Roblox/Roblox Projects/Green Desert/Models/MagicWaterStaff/CURRENT/'
co=setup(2000,40); before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=glob.glob(B+'**/MagicWaterStaff.glb',recursive=True)[0]); new=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
print('OBJ',[(o.name,len(o.data.uv_layers),[m and m.name for m in o.data.materials]) for o in new])
T=lambda n:glob.glob(B+f'**/Staff_{n}.png',recursive=True)[0]
m=bpy.data.materials.new('s'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']
def tex(k,c=True):
    t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(T(k)); t.image.colorspace_settings.name='sRGB' if c else 'Non-Color'; return t.outputs['Color']
l.new(tex('Color'),b.inputs['Base Color']); l.new(tex('Metal',0),b.inputs['Metallic']); l.new(tex('Rough',0),b.inputs['Roughness']); l.new(tex('Glow'),b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=.9
nm=n.new('ShaderNodeNormalMap'); l.new(tex('Normal',0),nm.inputs['Color']); l.new(nm.outputs['Normal'],b.inputs['Normal'])
w=bpy.data.materials.new('w'); w.use_nodes=True; bb=w.node_tree.nodes['Principled BSDF']; bb.inputs['Base Color'].default_value=(.05,.45,.85,1); bb.inputs['Roughness'].default_value=.12; bb.inputs['Emission Color'].default_value=(.05,.55,1,1); bb.inputs['Emission Strength'].default_value=.75
for o in new:
    o.data.materials.clear(); o.data.materials.append(w if o.name.endswith(('Orb','Water','Veins')) else m)
frame(co,-20,6); bpy.context.scene.render.filepath='/home/claude/icons/out/StaffPic.png'; bpy.ops.render.render(write_still=True)
