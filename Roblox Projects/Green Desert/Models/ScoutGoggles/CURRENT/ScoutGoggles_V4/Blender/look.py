"""quick pictures: python look.py file.blend out.png [parts per picture...]"""
import bpy, sys, math
from mathutils import Vector
blend, out = sys.argv[1:3]; sets = [s.split(',') for s in sys.argv[3:]]
bpy.ops.wm.open_mainfile(filepath=blend); S = bpy.context.scene
S.render.engine = 'CYCLES'; S.cycles.samples = 40; S.cycles.use_denoising = True; S.render.resolution_x = S.render.resolution_y = 520
w = bpy.data.worlds.new('sky'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.45, .6, .8, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
S.view_settings.view_transform = 'Standard'
me = bpy.data.meshes.new('h'); import bmesh; bm = bmesh.new(); bmesh.ops.create_cube(bm, size=.98); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.24, segments=6, affect='EDGES'); bm.to_mesh(me); hd = bpy.data.objects.new('HEAD', me); S.collection.objects.link(hd)
m = bpy.data.materials.new('skin'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.5, .3, .18, 1); me.materials.append(m)
l = bpy.data.lights.new('s', 'SUN'); l.energy = 3.2; l.angle = .1; lo = bpy.data.objects.new('s', l); lo.rotation_euler = (math.radians(48), 0, math.radians(-38)); S.collection.objects.link(lo)
for mt in bpy.data.materials:
    if mt.name.startswith(('glass', 'amberglass')) and mt.use_nodes:
        for n in mt.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED': n.inputs['Alpha'].default_value = .28
cam = bpy.data.cameras.new('c'); cam.lens = 70; co = bpy.data.objects.new('c', cam); S.collection.objects.link(co); S.camera = co
parts = [o for o in S.objects if o.type == 'MESH' and o.name != 'HEAD']; files = []
views = [(-1.9, -3.6, .5), (1.9, -3.5, .35), (2.6, 2.6, .5)]
for i, st in enumerate(sets):
    for o in parts: o.hide_render = not (o.name in st)
    for j, v in enumerate(views[:int(__import__('os').environ.get('VIEWS', 3))]):
        co.location = v; co.rotation_euler = (Vector((0, 0, -.06)) - co.location).to_track_quat('-Z', 'Y').to_euler(); f = f'/tmp/claude-0/s/158557298287/scratchpad/lk_{i}_{j}.png'; S.render.filepath = f; bpy.ops.render.render(write_still=True); files.append(f)
from PIL import Image
n = int(__import__('os').environ.get('VIEWS', 3)) if len(sets) < 3 or True else 3
W = 520; cols = max(3, n) if n > 1 else min(5, len(sets)); rows = -(-len(files) // cols); im = Image.new('RGB', (W * cols, W * rows))
for k, f in enumerate(files): im.paste(Image.open(f).convert('RGB'), (k % cols * W, k // cols * W))
im.save(out)
