"""every texture as a little plane in a GLB (one GLB a set at 2k, two for all the 1k ones), so a few uploads bring them all: python3 pack.py tag"""
import bpy, glob, os, sys
B='/mnt/user-data/outputs/GraphicsV1/'; tag=sys.argv[1]; only=sys.argv[2:]
def pack(files,out):
    bpy.ops.wm.read_homefile(use_empty=True)
    for i,f in enumerate(files):
        n='T_'+os.path.basename(f)[:-4]; bpy.ops.mesh.primitive_plane_add(size=1,location=(i%6*1.2,i//6*1.2,0)); o=bpy.context.object; o.name=n; o.data.name=n
        m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f); m.node_tree.links.new(t.outputs[0],m.node_tree.nodes['Principled BSDF'].inputs[0]); o.data.materials.append(m)
    bpy.ops.export_scene.gltf(filepath=out,export_yup=True); print('PACK',os.path.basename(out),len(files),os.path.getsize(out)//1000000,'MB')
sets=sorted({os.path.basename(f).split('_')[1] for f in glob.glob(B+'tex/*.png')}) if not only else only
for s in sets: pack(sorted(glob.glob(B+f'tex/GDX_{s}_*_2k.png')),B+f'up/{s}_2k_{tag}.glb')
for k in range(0,len(sets),4): pack([f for s in sets[k:k+4] for f in sorted(glob.glob(B+f'tex/GDX_{s}_*_1k.png'))],B+f'up/Small{k//4}_1k_{tag}.glb')
