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

PH = 0.0
V, F, H, A = [], [], [], []
def tongue(x, y, z0, h, rad, sd, inner):
    n, rows = 12, 20; b = len(V)
    for j in range(rows + 1):
        t = j / rows; k = rad * (math.sin(math.pi * min(1, (t * .92 + .10)) ** .62) ** 1.1 * (1 - t) ** .35 + .002)
        sx = (noise.noise(Vector((t * 2.6 - .5 * math.cos(PH), sd + .55 * math.sin(PH), .5 * math.cos(PH)))) * .11 + math.sin(t * 6 + sd - PH) * .018) * t; sy = noise.noise(Vector((t * 2.6 - .5 * math.cos(PH), sd + .55 * math.sin(PH), 9))) * .11 * t
        for i in range(n):
            a = TAU * i / n + t * 1.8; q = k * (1 + .32 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, t * 5 + sd + .5 * math.sin(PH)))))
            V.append((x * (1 - t * .55) + sx + math.cos(a) * q, y * (1 - t * .55) + sy + math.sin(a) * q, z0 + h * t))
            H.append(max(0, min(1, (1.0 if inner else .62) - t * (.55 if inner else .62)))); A.append(min(1, .35 + t * 6) * (1 - t ** 4))
    for j in range(rows):
        for i in range(n): F.append((b + j*n+i, b + j*n+(i+1)%n, b + (j+1)*n+(i+1)%n, b + (j+1)*n+i))

S.render.engine='CYCLES'; S.cycles.samples=24; S.cycles.use_denoising=False; S.cycles.transparent_max_bounces=40; S.render.film_transparent=True
S.view_settings.view_transform='Standard'; S.render.resolution_x=S.render.resolution_y=256
for o in torch.objects: o.hide_render=True
em.inputs[1].default_value=1.25
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); S.camera=co; cam.type='ORTHO'; cam.ortho_scale=.66; co.location=(0,-3,1.835); co.rotation_euler=(math.pi/2,0,0)
RS=[(random.uniform(.24,.50),random.uniform(.042,.062)) for _ in range(9)]
for fr in range(16):
    PH=TAU*fr/16; V.clear();F.clear();H.clear();A.clear()
    tongue(0,0,1.55,.50+.03*math.sin(PH),.082,1,True); tongue(.02,.01,1.55,.36+.05*math.sin(PH+2),.066,2,True)
    for k in range(9):
        a=k*2.399; q=.045+.045*(k%3)/2
        tongue(math.cos(a)*q,math.sin(a)*q,1.545,RS[k][0]*(1-q*2.5)*(1+.22*math.sin(PH+k*1.7)),RS[k][1],10+k*3.7,k%3==0)
    mp.inputs['Location'].default_value=(.5*math.cos(PH),.5*math.sin(PH),-1.1*math.sin(PH))
    fl=obj('F%d'%fr,V,F,FM,flamec)
    for n_,d in (('heat',H),('fade',A)): fl.data.attributes.new(n_,'FLOAT','POINT').data.foreach_set('value',d)
    S.render.filepath=OUT+'flame_%02d.png'%fr; bpy.ops.render.render(write_still=True); fl.hide_render=True
