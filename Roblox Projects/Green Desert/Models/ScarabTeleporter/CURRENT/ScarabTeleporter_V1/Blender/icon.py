import bpy
from mathutils import Vector
from PIL import Image,ImageFilter
bpy.ops.wm.open_mainfile(filepath='tele.blend'); sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.samples=64; sc.cycles.use_denoising=True; sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=900; sc.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.7,.75,.8,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.05
for rot,e in(((.9,0,-.5),3.4),((1.1,0,2.4),1.5)): l=bpy.data.lights.new('s','SUN'); l.energy=e; q=bpy.data.objects.new('s',l); q.rotation_euler=rot; sc.collection.objects.link(q)
E_=bpy.data.objects.new('piv',None); sc.collection.objects.link(E_)
for k in('Body','Lens','Pin','Gems'): bpy.data.objects['Teleporter_'+k].parent=E_
E_.rotation_euler=(0,.42,.28)
c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=5.1; co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co
co.location=(.55,-12,2.6); co.rotation_euler=(Vector((.55,0,1.25))-co.location).to_track_quat('-Z','Y').to_euler(); sc.render.filepath='/home/claude/tele/icon_raw.png'; bpy.ops.render.render(write_still=True)
a=Image.open('icon_raw.png').convert('RGBA'); al=a.split()[3]; ol=al.filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(1.5)); base=Image.new('RGBA',a.size,(38,24,12,0)); base.putalpha(ol); base.alpha_composite(a); bb=base.getbbox(); k=base.crop(bb); s=max(k.size); q=Image.new('RGBA',(s+20,s+20)); q.alpha_composite(k,((s+20-k.width)//2,(s+20-k.height)//2)); q.resize((512,512),Image.LANCZOS).save('Icon_Handheld.png'); print('ICON')
