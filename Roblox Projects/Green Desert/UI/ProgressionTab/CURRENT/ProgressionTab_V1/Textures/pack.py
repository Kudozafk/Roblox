import bpy,glob,os
B='/mnt/user-data/outputs/MenuV1/'
def pack(files,out):
    bpy.ops.wm.read_homefile(use_empty=True)
    for i,f in enumerate(files):
        n='T_'+os.path.basename(f)[:-4]; bpy.ops.mesh.primitive_plane_add(size=1,location=(i%6*1.2,i//6*1.2,0)); o=bpy.context.object; o.name=n; o.data.name=n
        m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f); m.node_tree.links.new(t.outputs[0],m.node_tree.nodes['Principled BSDF'].inputs[0]); o.data.materials.append(m)
    bpy.ops.export_scene.gltf(filepath=out,export_yup=True); print('PACK',os.path.basename(out),len(files),os.path.getsize(out)/1e6,'MB')
pack(sorted(glob.glob(B+'tex/Prog_*.*')+glob.glob(B+'tex/Journal_*.png')+glob.glob(B+'tex/Icon_*.png')),B+'up/Art_1.glb')
