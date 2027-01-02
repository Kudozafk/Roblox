"""look.py blend out [views]: the left parts mirrored to the right, studio light"""
import bpy, sys, os, math
from mathutils import Vector
blend, out, use = sys.argv[1], sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else 'fsb'); R = int(os.environ.get('RES', 620))
bpy.ops.wm.open_mainfile(filepath=blend); S = bpy.context.scene
for o in list(S.objects):
    if o.type != 'MESH': continue
    n = o.name.split('.')[0]
    if n == os.environ.get('HIDE', 'PalmL'): o.hide_render = True; continue
    if n.endswith('L'):
        q = o.copy(); q.data = o.data; q.scale = (-1, 1, 1); S.collection.objects.link(q)
S.render.engine = 'CYCLES'; S.cycles.samples = int(os.environ.get('SMP', 24)); S.cycles.use_denoising = True; S.render.resolution_x = R; S.render.resolution_y = int(R * 1.35); S.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('sky'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.10, .16, .34, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
for mt in bpy.data.materials:
    if mt.name in ('cyan', 'core', 'red', 'deep') and mt.node_tree:
        p = [n for n in mt.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'][0]; mt.node_tree.links.new(p.inputs['Base Color'].links[0].from_socket, p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = {'red': .25, 'deep': .5}.get(mt.name, 1.3)
for r, e, c in (((50, 0, -38), 3.2, (1, .97, .93)), ((62, 0, 150), 2.6, (.6, .8, 1)), ((75, 0, 70), 1.2, (.7, .85, 1))):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = c; l.angle = .2; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(a) for a in r]; S.collection.objects.link(o)
V = {'f': ((0, -19, 3.4), (0, 0, 3.4), 70), 's': ((-19, 0, 3.4), (0, 0, 3.4), 70), 'b': ((0, 19, 3.4), (0, 0, 3.4), 70), 'q': ((-8.5, -16, 4.6), (0, 0, 3.35), 70), 'r': ((9, 15, 4.6), (0, 0, 3.35), 70),
     'h': ((-2.6, -6.6, 5.7), (0, 0, 5.55), 75), 'c': ((-1.6, -7, 4.2), (0, 0, 3.9), 70), 'a': ((6.6, -4, 3.9), (1.25, 0, 3.55), 70), 'l': ((4.4, -7, 1.7), (.3, 0, 1.3), 70), 'k': ((1.8, 7, 4.6), (0, .2, 4.0), 70), 'u': ((3, -5, -3.5), (.5, 0, .6), 60)}
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); S.collection.objects.link(co); S.camera = co; fs = []
for k in use:
    a, t, le = V[k]; co.location = a; cam.lens = le; co.rotation_euler = (Vector(t) - Vector(a)).to_track_quat('-Z', 'Y').to_euler(); f = f'/tmp/claude-0/s/158557298287/scratchpad/ES/k_{k}.png'; S.render.filepath = f; bpy.ops.render.render(write_still=True); fs.append(f)
from PIL import Image
I = [Image.open(f).convert('RGB') for f in fs]; im = Image.new('RGB', (sum(i.width for i in I), I[0].height)); x = 0
for i in I: im.paste(i, (x, 0)); x += i.width
im.save(out, quality=92)
