"""Adds the flame and the presentation scene to DesertTorch.blend, renders the views."""
import bpy, math, random, sys
from mathutils import Vector, noise
random.seed(5)
OUT = '/tmp/work/torch/out/'
bpy.ops.wm.open_mainfile(filepath=OUT + 'DesertTorch.blend')
S = bpy.context.scene; TAU = math.tau
lin = lambda h: tuple(((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)) + (1,)
mode = sys.argv[1]; Q = float(sys.argv[2]) if len(sys.argv) > 2 else .5

def coll(n):
    c = bpy.data.collections.new(n); S.collection.children.link(c); return c
torch, flamec, stage = coll('Torch'), coll('Flame (hide to switch off)'), coll('Presentation')
for o in [o for o in S.collection.objects]:
    torch.objects.link(o); S.collection.objects.unlink(o)

def obj(n, v, f, m, c, smooth=True):
    me = bpy.data.meshes.new(n); me.from_pydata([tuple(p) for p in v], [], f); me.materials.append(m)
    for p in me.polygons: p.use_smooth = smooth
    o = bpy.data.objects.new(n, me); c.objects.link(o); return o

# ---- flame: layered twisted tongues, hot in the middle, thin at the rim
FM = bpy.data.materials.new('MAT_Flame'); FM.use_nodes = True; nt = FM.node_tree; nt.nodes.clear()
N = lambda t, **k: (lambda x: ([setattr(x, a, b) for a, b in k.items()], x)[1])(nt.nodes.new(t))
at = N('ShaderNodeAttribute', attribute_name='heat'); r = N('ShaderNodeValToRGB'); e = r.color_ramp.elements
e[0].position = 0; e[0].color = lin('E03A06'); e[1].position = 1; e[1].color = lin('FFE48A')
for p, c in ((.35, 'FF6A0C'), (.68, 'FFB22E')): x = e.new(p); x.color = lin(c)
nt.links.new(at.outputs['Fac'], r.inputs[0])
lw = N('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .5
tc = N('ShaderNodeTexCoord'); mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (16, 16, 5); nz = N('ShaderNodeTexNoise'); nz.inputs['Detail'].default_value = 4; nz.inputs['Distortion'].default_value = 1.2; nz.inputs['Scale'].default_value = 1.3
nt.links.new(tc.outputs['Object'], mp.inputs[0]); nt.links.new(mp.outputs[0], nz.inputs['Vector'])
def mth(op, a, b):
    m = N('ShaderNodeMath', operation=op, use_clamp=True)
    for i, v in enumerate((a, b)):
        if hasattr(v, 'links'): nt.links.new(v, m.inputs[i])
        else: m.inputs[i].default_value = v
    return m.outputs[0]
face = mth('SUBTRACT', 1.0, lw.outputs['Facing'])
al = mth('MULTIPLY', mth('POWER', face, 1.6), mth('MULTIPLY', mth('SUBTRACT', nz.outputs[0], .30), 3.2))
at2 = N('ShaderNodeAttribute', attribute_name='fade'); al = mth('MULTIPLY', al, at2.outputs['Fac'])
em = N('ShaderNodeEmission'); em.inputs[1].default_value = 1.55; nt.links.new(r.outputs[0], em.inputs[0])
tr = N('ShaderNodeBsdfTransparent'); mx = N('ShaderNodeMixShader'); o = N('ShaderNodeOutputMaterial')
nt.links.new(al, mx.inputs[0]); nt.links.new(tr.outputs[0], mx.inputs[1]); nt.links.new(em.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], o.inputs[0])

V, F, H, A = [], [], [], []
def tongue(x, y, z0, h, rad, sd, inner):
    n, rows = 12, 20; b = len(V)
    for j in range(rows + 1):
        t = j / rows; k = rad * (math.sin(math.pi * min(1, (t * .92 + .10)) ** .62) ** 1.1 * (1 - t) ** .35 + .002)
        sx = (noise.noise(Vector((t * 2.6, sd, 0))) * .11 + math.sin(t * 6 + sd) * .018) * t; sy = noise.noise(Vector((t * 2.6, sd, 9))) * .11 * t
        for i in range(n):
            a = TAU * i / n + t * 1.8; q = k * (1 + .32 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, t * 5 + sd))))
            V.append((x * (1 - t * .55) + sx + math.cos(a) * q, y * (1 - t * .55) + sy + math.sin(a) * q, z0 + h * t))
            H.append(max(0, min(1, (1.0 if inner else .62) - t * (.55 if inner else .62)))); A.append(min(1, .35 + t * 6) * (1 - t ** 4))
    for j in range(rows):
        for i in range(n): F.append((b + j*n+i, b + j*n+(i+1)%n, b + (j+1)*n+(i+1)%n, b + (j+1)*n+i))
tongue(0, 0, 1.55, .47, .075, 1, True); tongue(.02, .01, 1.55, .33, .062, 2, True)
for k in range(9):
    a = k * 2.399; q = .045 + .045 * (k % 3) / 2
    tongue(math.cos(a)*q, math.sin(a)*q, 1.545, random.uniform(.22, .48) * (1 - q * 2.5), random.uniform(.040, .058), 10 + k * 3.7, k % 3 == 0)
fl = obj('Torch_Flame', V, F, FM, flamec)
for n_, d in (('heat', H), ('fade', A)): fl.data.attributes.new(n_, 'FLOAT', 'POINT').data.foreach_set('value', d)
fl.visible_shadow = False
def light(kind, loc, en, col, size, c, tgt=None):
    l = bpy.data.lights.new(kind, kind); l.energy = en; l.color = lin(col)[:3]
    if kind == 'AREA': l.size = size
    else: l.shadow_soft_size = size
    o = bpy.data.objects.new('L_' + kind, l); c.objects.link(o); o.location = loc
    if tgt: o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o
fire = light('POINT', (0, 0, 1.70), 9, 'FF8A2E', .07, flamec)
sp = bpy.data.meshes.new('sparks'); SV = []; SF = []
for k in range(26):
    c = Vector((random.gauss(0, .07), random.gauss(0, .07), random.uniform(1.75, 2.15))); s = random.uniform(.0012, .0026); b = len(SV)
    SV += [c + Vector(p) * s for p in ((1,0,0),(0,1,0),(-1,0,0),(0,-1,0),(0,0,1.6),(0,0,-1.6))]
    SF += [(b+i, b+(i+1)%4, b+4) for i in range(4)] + [(b+(i+1)%4, b+i, b+5) for i in range(4)]
SM = bpy.data.materials.new('MAT_Sparks'); SM.use_nodes = True; pb = SM.node_tree.nodes['Principled BSDF']; pb.inputs['Emission Color'].default_value = lin('FF8A20'); pb.inputs['Emission Strength'].default_value = 9
obj('Torch_Sparks', SV, SF, SM, flamec)

# ---- presentation ground: sand mound, pebbles, dry grass (stake sunk 14 cm)
G = .14
def mat(n, a, b, sc, bump, dist):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; p = t.nodes['Principled BSDF']; p.inputs['Roughness'].default_value = .95
    c = t.nodes.new('ShaderNodeTexCoord'); q = t.nodes.new('ShaderNodeTexNoise'); q.inputs['Scale'].default_value = sc; q.inputs['Detail'].default_value = 9; q.inputs['Roughness'].default_value = .7
    t.links.new(c.outputs['Object'], q.inputs['Vector']); r = t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position = .32; r.color_ramp.elements[1].position = .68
    r.color_ramp.elements[0].color = lin(a); r.color_ramp.elements[1].color = lin(b); t.links.new(q.outputs[0], r.inputs[0]); t.links.new(r.outputs[0], p.inputs['Base Color'])
    u = t.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value = bump; u.inputs['Distance'].default_value = dist; t.links.new(q.outputs[0], u.inputs['Height']); t.links.new(u.outputs[0], p.inputs['Normal']); return m
sandm, rockm, grassm = mat('MAT_Sand', 'A87443', 'DDB27A', 16, .7, .02), mat('MAT_Rock', '6B4A33', 'B38A62', 14, .9, .02), mat('MAT_Dry_Grass', 'A9843F', 'DDBB6E', 30, 0, .01)
def gz(x, y):
    d = math.hypot(x, y); return G + .035 * math.exp(-(d / .10) ** 2) - .012 * math.exp(-(d / .045) ** 2) + .03 * noise.noise(Vector((x * 2.2, y * 2.2, 0))) * min(1, d * 3) + .008 * noise.noise(Vector((x * 9, y * 9, 3))) - .05 * max(0, d - .55) ** 2 * 3
n = 120; R = 1.5
gv = [(R*(2*i/n-1), R*(2*j/n-1), gz(R*(2*i/n-1), R*(2*j/n-1))) for j in range(n+1) for i in range(n+1)]
obj('Presentation_Desert_Ground', gv, [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(n) for i in range(n)], sandm, stage)
def rock(v, f, x, y, s):
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1); b = len(v); sd = random.uniform(0, 99); sq = (random.uniform(.8, 1.3), random.uniform(.8, 1.2), random.uniform(.5, .8))
    for p in bm.verts:
        q = p.co * (1 + .34 * noise.noise(p.co * 1.4 + Vector((sd, 0, 0)))); v.append((x + q.x*s*sq[0], y + q.y*s*sq[1], gz(x, y) + q.z*s*sq[2] + s*.25))
    f += [tuple(b + w.index for w in q.verts) for q in bm.faces]; bm.free()
v, f = [], []
for x, y, s in ((.36, -.06, .075), (-.34, .08, .065), (-.24, -.16, .035), (.22, -.24, .04), (.50, .12, .05), (-.10, -.30, .028)): rock(v, f, x, y, s)
for k in range(70): a, d = random.uniform(0, TAU), random.uniform(.10, .75); rock(v, f, math.cos(a)*d, math.sin(a)*d, random.uniform(.004, .016))
obj('Presentation_Pebbles', v, f, rockm, stage)
v, f = [], []
for cx, cy, cnt, h in ((.22, .12, 75, .30), (-.21, .06, 90, .36), (.42, .26, 40, .24)):
    for k in range(cnt):
        a = random.uniform(0, TAU); q = random.gauss(0, .03); x, y = cx + math.cos(a)*q, cy + math.sin(a)*q; L = h*random.uniform(.45, 1.1); bd = random.uniform(.12, .6); w = .0019; b = len(v); d = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-d.y, d.x, 0))
        for j in range(5):
            u = j/4; p = Vector((x, y, gz(x, y) - .01)) + d*L*bd*u*u + Vector((0, 0, L*(u - .25*bd*u*u))); v += [p - t*w*(1-u*.9), p + t*w*(1-u*.9)]
        f += [(b+j*2, b+j*2+1, b+j*2+3, b+j*2+2) for j in range(4)]
obj('Presentation_Dry_Grass', v, f, grassm, stage)

# ---- render setup
S.render.engine = 'CYCLES'; S.cycles.device = 'CPU'; S.cycles.use_adaptive_sampling = True; S.cycles.adaptive_threshold = .03; S.cycles.use_denoising = True
S.cycles.max_bounces = 5; S.cycles.transparent_max_bounces = 40; S.render.use_persistent_data = True
S.view_settings.view_transform = 'Standard'; S.view_settings.look = 'None'; S.view_settings.exposure = 0
w = S.world or bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = lin('2A2522'); bg.inputs[1].default_value = .55
key = light('AREA', (-1.7, -2.2, 2.4), 150, 'FFE8CC', 1.2, stage, (0, 0, 1)); rim = light('AREA', (1.6, 1.8, 2.2), 120, 'B9CCFF', .8, stage, (0, 0, 1)); fil = light('AREA', (2.4, -1.8, .7), 45, 'FFD0A0', 1.6, stage, (0, 0, .8))
cam = bpy.data.cameras.new('cam'); co = bpy.data.objects.new('cam', cam); stage.objects.link(co); S.camera = co
ground = [o for o in stage.objects if o.name.startswith('Presentation')]
def shot(name, pos, tgt, lens, wd, ht, smp, ortho=None, gr=True, transp=False):
    for o in ground: o.hide_render = not gr
    S.render.film_transparent = transp; cam.type = 'ORTHO' if ortho else 'PERSP'
    if ortho: cam.ortho_scale = ortho
    cam.lens = lens; co.location = pos; co.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    S.render.resolution_x, S.render.resolution_y = int(wd*Q), int(ht*Q); S.cycles.samples = int(smp*max(.5, Q)); S.render.filepath = OUT + name + '.png'; bpy.ops.render.render(write_still=True); print('done', name, flush=True)
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'DesertStandingTorch.blend')
if mode in ('draft', 'all'):
    shot('beauty', (.95, -3.3, 1.25), (0, 0, 1.07), 50, 900, 1500, 64)
    shot('front', (0, -4, 1.02), (0, 0, 1.02), 50, 420, 1500, 64, 2.12, False)
if mode in ('draft', 'all'):
    shot('close_basket', (.42, -.95, 1.80), (0, 0, 1.68), 50, 900, 900, 64, gr=False)
    shot('close_cloth', (.42, -.85, 1.42), (.01, 0, 1.24), 50, 900, 900, 64, gr=False)
    shot('close_stake', (.35, -.80, .38), (0, 0, .22), 50, 900, 900, 64, gr=False)
if mode == 'all':
    shot('side', (4, 0, 1.02), (0, 0, 1.02), 50, 420, 1500, 64, 2.12, False)
    shot('back', (0, 4, 1.02), (0, 0, 1.02), 50, 420, 1500, 64, 2.12, False)
