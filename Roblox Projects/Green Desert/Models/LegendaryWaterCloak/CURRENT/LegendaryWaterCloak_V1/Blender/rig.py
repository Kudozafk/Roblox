"""joins the baked pieces, gives every vertex its bones, writes Cloak.blend and Cloak.glb"""
import bpy, os, re
from mathutils import Vector
O = os.path.dirname(os.path.abspath(__file__)) + '/out/'; bpy.ops.wm.open_mainfile(filepath=O + 'Cloak_baked.blend'); S = bpy.context.scene
src = open(O + '../cloak.py').read(); a = src.index('def sm('); b = src.index('# mantle:'); from math import *; exec("noise=__import__('mathutils').noise\ndef nz(*p, s=1.0, seed=0.0):\n    p=(tuple(p)+(0.,0.))[:3]; return noise.noise(Vector(p)*s+Vector((seed,seed*1.7,seed*2.3)))\nNC, NR, FR = 9, 7, 6\n" + src[a:b])
ob = {o.name: o for o in S.objects if o.type == 'MESH'}
out = {'Cape': ['Cape', 'CapeTrim'], 'Front': ['Front', 'FrontTrim', 'FrontGem'], 'Water': ['Water'], 'Gold': ['Gold', 'Gems']}
arm = bpy.data.armatures.new('Rig'); A = bpy.data.objects.new('Rig', arm); S.collection.objects.link(A); bpy.context.view_layer.objects.active = A; bpy.ops.object.mode_set(mode='EDIT')
root = arm.edit_bones.new('Root'); root.head = (0, 0, .6); root.tail = (0, 0, .3)
def bone(n, p): e = arm.edit_bones.new(n); e.head = p; e.tail = p - Vector((0, 0, .2)); e.parent = root
for c in range(NC):
    for r in range(NR): bone(f'C{c}_{r}', cape(c / (NC - 1) * 2 - 1, r / (NR - 1), 0, True))
for k, sg in ((1, -1), (2, 1)):
    for c in range(2):
        for r in range(FR): bone(f'F{k}{c}_{r}', panel(sg, c, r / (FR - 1)))
bpy.ops.object.mode_set(mode='OBJECT')
def near(k, u, v):
    if k > 8: return {'Root': 1}
    if k < .5: nc, nr, n, x = NC, NR, lambda c, r: f'C{c}_{r}', (u + 1) / 2 * (NC - 1)
    else: nc, nr, n, x = 2, FR, lambda c, r: f'F{int(round(k))}{c}_{r}', u
    x = min(max(x, 0), nc - 1); y = min(max(v, 0), 1) * (nr - 1); c = min(int(x), nc - 2); r = min(int(y), nr - 2); x -= c; y -= r; w = {}
    for dc, wc in ((0, 1 - x), (1, x)):
        for dr, wr in ((0, 1 - y), (1, y)):
            if wc * wr > .004: w[n(c + dc, r + dr)] = wc * wr
    t = sum(w.values()); return {k_: q / t for k_, q in w.items()}
for name, parts in out.items():
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: ob[p].select_set(True)
    o = ob[parts[0]]; bpy.context.view_layer.objects.active = o
    if len(parts) > 1: bpy.ops.object.join()
    o.name = name; o.data.name = name; me = o.data; q = []
    for n in ('sk', 'su', 'sv'): v = [0.] * len(me.vertices); me.attributes[n].data.foreach_get('value', v); q.append(v)
    o.vertex_groups.clear()
    if name != 'Gold':
        g = {}
        for i, (k, u, v) in enumerate(zip(*q)):
            for n, w in near(k, u, v).items():
                if n not in g: g[n] = o.vertex_groups.new(name=n)
                g[n].add([i], w, 'REPLACE')
        o.parent = A; m = o.modifiers.new('a', 'ARMATURE'); m.object = A
    for n in ('sk', 'su', 'sv'): me.attributes.remove(me.attributes[n])
    print(name, sum(len(p.vertices) - 2 for p in me.polygons), 'tris', len(o.vertex_groups), 'bones')
for o in list(S.objects):
    if o.type == 'MESH' and o.name not in out: bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=O + 'Cloak.blend')
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=O + 'Cloak.glb', use_selection=True, export_yup=True, export_image_format='AUTO', export_animations=False)
print('done')

# the water's alpha: nothing where it begins, glassy between the lines, solid on them
import numpy as np
from PIL import Image
g = np.asarray(Image.open(O + 'CloakWater_Glow.png').convert('L')).astype(float) / 255; c = np.asarray(Image.open(O + 'CloakWater_Color.png').convert('RGB'))
al = np.clip(g * 1.45, 0, 1) ** .85
Image.fromarray(np.dstack([c, (al * 255).astype(np.uint8)])).save(O + 'CloakWater_ColorA.png')
