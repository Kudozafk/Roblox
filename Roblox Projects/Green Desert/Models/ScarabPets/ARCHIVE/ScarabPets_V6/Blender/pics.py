import bpy, sys, math
from mathutils import Vector, Matrix
OUT='/tmp/work/scarab/out/'; W=['Common','Uncommon','Rare','Legendary','OneOfAKind']
def hexl(h): return tuple(((int(h[i:i+2],16)/255)+.055)**2.4/1.055**2.4 for i in (0,2,4))+(1,)
def light(S,loc,en,col,size,tgt=(0,0,.5)):
    l=bpy.data.lights.new('l','AREA'); l.energy=en; l.color=hexl(col)[:3]; l.size=size; o=bpy.data.objects.new('L',l); S.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
def setup(S,world='6E5A48',st=.9,samples=48):
    S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=samples; S.cycles.use_denoising=True; S.view_settings.view_transform='Standard'
    if not S.world: S.world=bpy.data.worlds.new('w')
    S.world.use_nodes=True; b=S.world.node_tree.nodes['Background']; b.inputs[0].default_value=hexl(world); b.inputs[1].default_value=st
def camera(S,pos,tgt,lens,x,y):
    c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('cam',c); S.collection.objects.link(o); S.camera=o; o.location=pos; o.rotation_euler=(Vector(tgt)-Vector(pos)).to_track_quat('-Z','Y').to_euler(); c.lens=lens; S.render.resolution_x,S.render.resolution_y=x,y; return o
def icon(w):
    bpy.ops.wm.open_mainfile(filepath=OUT+f'Scarab_{w}.blend'); S=bpy.context.scene; setup(S,'8A7868',1.1); S.render.film_transparent=True; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'
    light(S,(-2.6,-3.0,3.4),230,'FFE6C4',1.6); light(S,(2.8,1.8,2.8),240,'BFD4FF',1.4); light(S,(3,-2.6,1),90,'FFCB94',2.4); light(S,(0,0,4),70,'FFFFFF',3)
    camera(S,(-2.75,-3.3,1.75),(0.02,-.06,.45+(.06 if w in W[3:] else .0)),70 if w not in W[3:] else 64,512,512); S.render.filepath=OUT+f'Icon_{w}.png'; bpy.ops.render.render(write_still=True)
def lineup():
    bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; x=0; sc=dict(Common=1.9,Uncommon=2.2,Rare=2.5,Legendary=2.9,OneOfAKind=5.6); xs=dict(Common=-10.4,Uncommon=-6.9,Rare=-3.0,Legendary=1.2,OneOfAKind=8.2)
    for w in W:
        with bpy.data.libraries.load(OUT+f'Scarab_{w}.blend') as (a,b): b.objects=[o for o in a.objects]
        root=bpy.data.objects.new('R_'+w,None); S.collection.objects.link(root)
        for o in b.objects:
            if o and o.type=='MESH' and not o.name.startswith(('ground','High','Bake')) and o.name.split('.')[0].split('_')[-1] not in ('Femur','Tibia','Foot','Wing'): S.collection.objects.link(o); m=o.matrix_basis.copy(); o.parent=root; o.matrix_parent_inverse=Matrix.Identity(4); o.matrix_local=m
        s=sc[w]; root.scale=(s,)*3; root.rotation_euler=(0,0,math.radians(-38)); root.location=(xs[w],(1.6 if w=='OneOfAKind' else 0),.115*s)
    g=bpy.data.meshes.new('g'); g.from_pydata([(-80,-40,0),(80,-40,0),(80,60,0),(-80,60,0)],[],[(0,1,2,3)]); m=bpy.data.materials.new('g'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=hexl('C79A62'); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.95; g.materials.append(m); S.collection.objects.link(bpy.data.objects.new('g',g))
    setup(S,'D9B58C',.75,64); light(S,(-14,-16,18),5200,'FFE2B8',8); light(S,(16,10,14),5200,'BFD4FF',8); light(S,(14,-14,6),1500,'FFCB94',8)
    camera(S,(-.6,-36,8.0),(-.6,0,3.1),44,1920,860); S.render.filepath=OUT+'Lineup.png'; bpy.ops.render.render(write_still=True)
if sys.argv[1]=='lineup': lineup()
else:
    for w in sys.argv[1:]: icon(w)
