"""every texture as a little plane in one GLB, so one upload brings them all"""
import bpy, glob, os, shutil
B='/mnt/user-data/outputs/ExoV1/'; bpy.ops.wm.read_homefile(use_empty=True); S=bpy.context.scene
for g in ('head','torso','arm','leg'): shutil.copy(B+f'out/Exo_{g}_Glow.png',B+f'fx/Suit_{g}.png')
for i,f in enumerate(sorted(glob.glob(B+'fx/*.png'))):
    n='T_'+os.path.basename(f)[:-4]; bpy.ops.mesh.primitive_plane_add(size=1,location=(i%6*1.2,i//6*1.2,0)); o=bpy.context.object; o.name=n; o.data.name=n
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f); p=m.node_tree.nodes['Principled BSDF']; m.node_tree.links.new(t.outputs[0],p.inputs[0]); m.node_tree.links.new(t.outputs[1],p.inputs['Alpha']); o.data.materials.append(m)
bpy.ops.export_scene.gltf(filepath=B+'out/ExoTex.glb',export_yup=True); print('ok')
