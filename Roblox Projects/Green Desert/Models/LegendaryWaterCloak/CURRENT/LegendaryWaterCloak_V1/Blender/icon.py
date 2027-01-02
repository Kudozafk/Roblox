import bpy, math
from mathutils import Vector
import numpy as np
from PIL import Image, ImageFilter
O='/mnt/user-data/outputs/CloakV1/out/'; bpy.ops.wm.open_mainfile(filepath=O+'Cloak.blend'); S=bpy.context.scene
S.render.engine='CYCLES'; S.cycles.samples=90; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=1024; S.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('s'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.5,.65,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
for m in bpy.data.materials:
    if not m.name.startswith('MAT_'): continue
    nt=m.node_tree; p=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0]; tag=m.name[4:]
    im=bpy.data.images.load(O+tag+'_Glow.png'); im.colorspace_settings.name='Non-Color'; g=nt.nodes.new('ShaderNodeTexImage'); g.image=im
    if tag=='CloakWater':
        ca=nt.nodes.new('ShaderNodeTexImage'); ca.image=bpy.data.images.load(O+'CloakWater_ColorA.png'); nt.links.new(ca.outputs['Alpha'],p.inputs['Alpha'])
    mul=nt.nodes.new('ShaderNodeMath'); mul.operation='MULTIPLY'; mul.inputs[1].default_value=.55; nt.links.new(g.outputs[0],mul.inputs[0]); nt.links.new(mul.outputs[0],p.inputs['Emission Strength']); nt.links.new(p.inputs['Base Color'].links[0].from_socket,p.inputs['Emission Color'])
for r,e,c in (((50,0,-35),3.2,(1,.95,.88)),((60,0,150),3.2,(.9,.95,1)),((70,0,215),1.5,(1,.9,.7))):
    l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in r]; S.collection.objects.link(o)
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); S.camera=co; cam.lens=43
def shot(at,t,f): co.location=at; co.rotation_euler=(Vector(t)-co.location).to_track_quat('-Z','Y').to_euler(); S.render.filepath=f; bpy.ops.render.render(write_still=True)
shot((-3.6,7.6,.6),(0,.5,-1.15),O+'i_back.png'); shot((-2.4,-7.8,.4),(0,.3,-1.15),O+'i_front.png')
for n in ('back','front'):
    im=Image.open(O+f'i_{n}.png').convert('RGBA'); a=im.split()[3]; out=a.filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, max(0, (v - 26) * 12))); base=Image.new('RGBA',im.size,(18,26,58,255)); base.putalpha(out); base.alpha_composite(im); bb=base.getbbox(); base=base.crop(bb); s=max(base.size)+20; q=Image.new('RGBA',(s,s)); q.paste(base,((s-base.width)//2,(s-base.height)//2)); q.resize((512,512),Image.LANCZOS).save(O+f'Icon_{n}.png')
