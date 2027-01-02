import sys; sys.argv=['x']
exec(open('pics.py').read().split("if sys.argv[1]")[0])
import bpy, math, os
bpy.ops.wm.open_mainfile(filepath=OUT+'Scarab_OneOfAKind.blend'); S=bpy.context.scene; setup(S,'8A7868',1.0,16)
light(S,(-2.6,-3.0,3.4),230,'FFE6C4',1.6); light(S,(2.8,1.8,2.8),240,'BFD4FF',1.4); light(S,(3,-2.6,1),90,'FFCB94',2.4); light(S,(0,0,4),70,'FFFFFF',3)
g=bpy.data.meshes.new('g'); g.from_pydata([(-9,-9,-.115),(9,-9,-.115),(9,9,-.115),(-9,9,-.115)],[],[(0,1,2,3)]); m=bpy.data.materials.new('g'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=hexl('B98E5A'); g.materials.append(m); S.collection.objects.link(bpy.data.objects.new('gg',g))
c=camera(S,(0,-4.4,1.7),(0,0,.55),58,640,480); os.makedirs(OUT+'turn',exist_ok=True); S.render.use_persistent_data=True
for i in range(48):
    a=2*math.pi*i/48; p=Vector((4.3*math.sin(a),-4.3*math.cos(a),1.7)); c.location=p; c.rotation_euler=(Vector((0,0,.55))-p).to_track_quat('-Z','Y').to_euler(); S.render.filepath=OUT+f'turn/{i:03d}.png'; bpy.ops.render.render(write_still=True)
print('TURNDONE')
