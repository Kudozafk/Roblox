import bpy, math, os
from mathutils import Vector
from PIL import Image, ImageFilter
O='/mnt/user-data/outputs/ExoV1/out/'; bpy.ops.wm.open_mainfile(filepath=O+'AquaExoSuit.blend'); S=bpy.context.scene; A=bpy.data.objects['ExoRig']
S.render.engine='CYCLES'; S.cycles.samples=70; S.cycles.use_denoising=True; S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=1024; S.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('s'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.5,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
for r,e,c in (((50,0,-40),3.4,(1,.97,.93)),((60,0,150),4,(.35,.75,1)),((70,0,60),1.6,(.4,.8,1))):
    l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in r]; S.collection.objects.link(o)
def pose(n,t,palmR,palmL):
    ac=bpy.data.actions[n]; A.animation_data.action=ac
    if getattr(ac,'slots',None): A.animation_data.action_slot=ac.slots[0]
    S.frame_set(int(1+t*30))
    for s,p in (('R',palmR),('L',palmL)): bpy.data.objects['Palm'+s].hide_render=not p; bpy.data.objects['Fist'+s].hide_render=p
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); S.camera=co
def shot(at,t,lens,f): co.location=at; cam.lens=lens; co.rotation_euler=(Vector(t)-Vector(at)).to_track_quat('-Z','Y').to_euler(); S.render.filepath=f; bpy.ops.render.render(write_still=True)
pose('Idle',1.0,False,False); shot((-4.6,-11.6,3.9),(-.02,0,4.72),92,O+'i1.png')
im0=Image.open(O+'i1.png'); im0.crop((0,0,1024,985)).save(O+'i1.png')
im=Image.open(O+'i1.png').convert('RGBA'); a=im.split()[3]; out=a.filter(ImageFilter.GaussianBlur(9)).point(lambda v:min(255,max(0,(v-26)*12))); b=Image.new('RGBA',im.size,(10,20,48,255)); b.putalpha(out); b.alpha_composite(im); b=b.crop(b.getbbox()); s=max(b.size)+20; q=Image.new('RGBA',(s,s)); q.paste(b,((s-b.width)//2,(s-b.height)//2)); q.resize((512,512),Image.LANCZOS).save('/mnt/user-data/outputs/ExoV1/fx/Icon.png')
