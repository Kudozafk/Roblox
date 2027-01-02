import bpy, sys, math, os
from mathutils import Vector
from PIL import Image, ImageDraw
blend, out = sys.argv[1:3]; items = [a.split(':') for a in sys.argv[3].split(',')]; view = sys.argv[4] if len(sys.argv) > 4 else 'q'; R = int(os.environ.get('RES', 300)); cols = int(os.environ.get('COLS', 7))
bpy.ops.wm.open_mainfile(filepath=blend); S = bpy.context.scene; A = bpy.data.objects['ExoRig']
S.render.engine = 'CYCLES'; S.cycles.samples = 8; S.cycles.use_denoising = True; S.render.resolution_x = R; S.render.resolution_y = int(R * 1.15); S.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('sky'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.16, .24, .42, 1)
for r, e, c in (((50, 0, -38), 3.2, (1, .97, .93)), ((62, 0, 150), 2.2, (.6, .8, 1))):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = c; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(a) for a in r]; S.collection.objects.link(o)
bpy.ops.mesh.primitive_plane_add(size=40); g = bpy.context.object; m = bpy.data.materials.new('g'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.32, .24, .15, 1); g.data.materials.append(m)
V = {'q': (-8.5, -15, 5.2), 'f': (0, -18, 3.6), 's': (-18, -2, 3.6), 'b': (7, 16, 5)}
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); S.collection.objects.link(co); S.camera = co; cam.lens = 62; T = []
for it in items:
    n, t = it[0], float(it[1]); k = it[2] if len(it) > 2 else view; pitch = float(it[3]) if len(it) > 3 else 0; A.animation_data.action = bpy.data.actions[n]
    if hasattr(A.animation_data, 'action_slot') and bpy.data.actions[n].slots: A.animation_data.action_slot = bpy.data.actions[n].slots[0]
    S.frame_set(int(1 + t * 30)); lift = 2.5 if pitch or n in ('Hover', 'Rise', 'Sink') else 0; A.location = (0, 0, lift); A.rotation_euler = (math.radians(pitch), 0, 0)
    if pitch: A.location = (0, 2.3, 2.3)
    up = n in ('Hover', 'Fly', 'Boost', 'Rise', 'Sink', 'BeamFire', 'BeamCharge', 'TakeOff', 'BeamEnd') or n.startswith('Bomb')
    for s in 'LR':
        o_ = up and not (n.startswith('Beam') and s == 'L'); bpy.data.objects['Palm' + s].hide_render = not o_; bpy.data.objects['Fist' + s].hide_render = o_
    c = Vector(V[k]); tg = Vector((0, 0, 3.1 + (lift if not pitch else 0))); co.location = c + Vector((0, 0, lift if not pitch else 0)); co.rotation_euler = (tg - co.location).to_track_quat('-Z', 'Y').to_euler()
    f = '/tmp/claude-0/s/158557298287/scratchpad/ES/p.png'; S.render.filepath = f; bpy.ops.render.render(write_still=True); im = Image.open(f).convert('RGB').copy(); ImageDraw.Draw(im).text((6, 4), f'{n} {t}', fill=(255, 255, 0)); T.append(im)
rows = -(-len(T) // cols); W, H = T[0].size; sh = Image.new('RGB', (W * min(cols, len(T)), H * rows))
for i, im in enumerate(T): sh.paste(im, ((i % cols) * W, (i // cols) * H))
sh.save(out, quality=88)
