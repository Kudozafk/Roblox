import bpy, sys, math, os
from mathutils import Vector
blend, out = sys.argv[1:3]; res = int(os.environ.get('RES', 560)); views = {'f': (-2.2, -9, 1.2), 's': (9.2, .6, .8), 'b': (1.5, 9.2, 1.4), 'q': (-6.5, 6.5, 2.0), 'c': (-.5, -3.2, .9), 'd': (.8, 3.6, 1.2)}
use = os.environ.get('V', 'fsb'); bpy.ops.wm.open_mainfile(filepath=blend); S = bpy.context.scene
S.render.engine = 'CYCLES'; S.cycles.samples = int(os.environ.get('SMP', 28)); S.cycles.use_denoising = True; S.render.resolution_x = res; S.render.resolution_y = int(res * 1.15); S.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('sky'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.16, .2, .32, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9
m = bpy.data.materials.new('body'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.03, .03, .035, 1)
for c, s in (((0, 0, 0), (2, 1, 1.6)), ((0, 0, -1), (2, 1, .4)), ((0, 0, 1.4), (1.15, 1.15, 1.15)), ((-.5, 0, -2.4), (.98, 1, 2.4)), ((.5, 0, -2.4), (.98, 1, 2.4)), ((-1.5, 0, -.2), (.98, 1, 2)), ((1.5, 0, -.2), (.98, 1, 2))):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c); o = bpy.context.object; o.scale = s; o.data.materials.append(m)
for mt in bpy.data.materials:       # raw materials: show the glow
    nt = mt.node_tree
    if not nt: continue
    p = [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED']
    if mt.name in ('cape', 'front', 'gem', 'water') and p:
        p = p[0]; c = p.inputs['Base Color'].links
        g = [n for n in nt.nodes if n.name == 'GLOWOUT']
        if c: nt.links.new(c[0].from_socket, p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = {'gem': .8, 'water': .3}.get(mt.name, .25)
        if mt.name == 'water': p.inputs['Alpha'].default_value = .5
for r, e, col in (((math.radians(50), 0, math.radians(-35)), 3, (1, .95, .88)), ((math.radians(60), 0, math.radians(150)), 2, (.7, .8, 1))):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = col; lo = bpy.data.objects.new('s', l); lo.rotation_euler = r; S.collection.objects.link(lo)
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); S.collection.objects.link(co); S.camera = co; fs = []
for k in use:
    co.location = views[k]; t = Vector((0, 0, .45)) if k in 'cd' else Vector((0, 0, -1.05)); cam.lens = 50 if k in 'cd' else 46; co.rotation_euler = (t - co.location).to_track_quat('-Z', 'Y').to_euler(); f = f'/tmp/claude-0/s/158557298287/scratchpad/ck_{k}.png'; S.render.filepath = f; bpy.ops.render.render(write_still=True); fs.append(f)
from PIL import Image
I = [Image.open(f).convert('RGB') for f in fs]; im = Image.new('RGB', (sum(i.width for i in I), I[0].height)); x = 0
for i in I: im.paste(i, (x, 0)); x += i.width
im.save(out, quality=90)
