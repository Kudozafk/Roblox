"""Meshes of the charged water bomb and its blast. out/ExoBomb.glb   (python3 fxbomb.py)"""
from kit import *
import kit
from math import *
S = kit.S; rng = random.Random(21); HERE = os.path.dirname(OUT[:-1]); made = []
def mat(n, f):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{HERE}/fx/{f}.png'); m.node_tree.links.new(t.outputs[0], m.node_tree.nodes['Principled BSDF'].inputs[0]); return m
M = {'flow': mat('flow', 'Flow'), 'surge': mat('surge', 'Surge')}; lerp = lambda a, b, t: a + (b - a) * t; fb = lambda a, s: sum(sin(a * k + s * k * 1.7) / (i + 1.4) for i, k in enumerate((3, 7, 12, 19, 31)))
def mesh(name, V, F, UV, m):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V], [], F); u = me.uv_layers.new(name='UVMap')
    for l in me.loops: u.data[l.index].uv = UV[l.vertex_index]
    me.materials.append(M[m])
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o); made.append(o); print(name, sum(len(p.vertices) - 2 for p in me.polygons), [round(c, 2) for c in o.dimensions]); return o
class B:                                   # gathers pieces of one mesh
    def __init__(s): s.V, s.F, s.U = [], [], []
    def ribbon(s, path, n, w, uvk, K=5, dent=.16):
        """path(t) -> (point, across, outward, width share)"""
        b = len(s.V)
        for i in range(n):
            t = i / (n - 1); p, ac, nr, sh = path(t)
            for k in range(K): q = k / (K - 1) * 2 - 1; s.V.append(p + ac * q * w * sh * .5 - nr * (q * q) * w * sh * dent); s.U.append((t * uvk, (q + 1) / 2))
        for i in range(n - 1):
            for k in range(K - 1): a = b + i * K + k; s.F.append((a, a + 1, a + K + 1, a + K))
    def tube(s, pts, rad, sides, uvk):
        b = len(s.V); n = len(pts); up = Vector((.3, .2, 1)).normalized()
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized(); x = d.cross(up).normalized(); y = d.cross(x)
            for j in range(sides + 1): a = TAU * j / sides; s.V.append(p + (x * cos(a) + y * sin(a)) * rad(i / (n - 1))); s.U.append((i / (n - 1) * uvk, j / sides))
        for i in range(n - 1):
            for j in range(sides): a = b + i * (sides + 1) + j; s.F.append((a, a + 1, a + sides + 2, a + sides + 1))
    def ball(s, c, r, n=8, k=6, sq=1.):
        b = len(s.V)
        for j in range(k + 1):
            for i in range(n + 1): a, e = TAU * i / n, pi * j / k; s.V.append(c + Vector((cos(a) * sin(e), sin(a) * sin(e), cos(e) * sq)) * r); s.U.append((i / n * .3, j / k * .3))
        for j in range(k):
            for i in range(n): a = b + j * (n + 1) + i; s.F.append((a, a + 1, a + n + 2, a + n + 1))
    def turned(s, prof, n, mod, uv):
        """prof: (r, z) foot to lip; mod(a, q) -> (dr, z share, twist)"""
        b = len(s.V); K = len(prof)
        for i in range(n + 1):
            a = TAU * i / n
            for k, (r, z) in enumerate(prof): q = k / (K - 1); dr, dz, tw = mod(a, q); s.V.append(Vector((cos(a + tw) * (r + dr), sin(a + tw) * (r + dr), z * dz))); s.U.append(uv(i / n, q))
        for i in range(n):
            for k in range(K - 1): a = b + i * K + k; s.F.append((a, a + 1, a + K + 1, a + K))
    def out(s, name, m): return mesh(name, s.V, s.F, s.U, m)
# ---- the bomb: currents that wind round it from pole to pole, and two rings of water about it (ball radius 1)
b = B()
for i in range(5):
    def f(t, ph=i * TAU / 5, k=.9 + .12 * (i % 3)):
        e = pi * (.06 + .88 * t); a = ph + t * k * TAU; d = Vector((cos(a) * sin(e), sin(a) * sin(e), cos(e))); e2, a2 = e + .01, a + .01 * k * TAU / (pi * .88); d2 = Vector((cos(a2) * sin(e2), sin(a2) * sin(e2), cos(e2))); tg = (d2 - d).normalized()
        return d * (1.13 + .05 * sin(t * 9 + ph)), d.cross(tg).normalized(), d, sin(pi * t) ** .55
    b.ribbon(f, 46, .44, 2.2)
b.out('BombShell', 'flow')
b = B()
for r, tl, w, ph in ((1.62, .42, .20, 0), (1.92, -.55, .14, 1.3), (1.42, 1.25, .13, 2.2)):
    def f(t, r=r, tl=tl, ph=ph): a = ph + t * TAU * .93; o = Vector((cos(a), sin(a), 0)); R_ = Matrix.Rotation(tl, 3, 'X'); return R_ @ (o * (r + .05 * sin(a * 3))), R_ @ Vector((0, 0, 1)), R_ @ o, sin(pi * min(1, t * .98 + .01)) ** .4
    b.ribbon(f, 54, w, 3)
b.out('BombRings', 'flow')
# ---- the blast. dome: the pressure front (radius 1)
b = B(); P_ = [(sin(q * pi / 2 * 1.04 + .02), 0) for q in range(1)]
prof = [(cos(q / 11 * pi / 2 * .99), sin(q / 11 * pi / 2 * .99)) for q in range(12)]; b.turned(prof, 56, lambda a, q: (.035 * fb(a, 1) * (1 - q), 1 + .06 * fb(a * 1, 2) * (1 - q), q * .5), lambda u, q: (q * 1.4 + u * 2, u * 5)); b.out('Dome', 'surge')
# tower: a trunk of water that twists upward and tears open in fingers (foot radius .5, 3 high)
b = B(); prof = [(.95, 0), (.66, .16), (.50, .42), (.42, .85), (.39, 1.3), (.41, 1.75), (.47, 2.1), (.58, 2.42), (.74, 2.7)]
b.turned(prof, 54, lambda a, q: (.05 * fb(a, 3) * (.35 + q) + .035 * sin(a * 5 + q * 9), 1 + q ** 3 * (.42 * abs(sin(a * 4.5 + .5)) ** 2 + .06 * fb(a, 6)), q * 1.5), lambda u, q: (q * 3.2 + u, u * 3))
for i in range(13):
    a0 = TAU * i / 13 + rng.uniform(-.2, .2); hi = rng.uniform(.8, 1.75); far = rng.uniform(.35, 1.0); z0 = 2.25 + rng.uniform(-.1, .2); r0 = .52; n = 11; pts = []
    for j in range(n): t = j / (n - 1); r = r0 + far * t ** .9; z = z0 + hi * 1.9 * t - hi * .95 * t * t; a = a0 + .5 * t; pts.append(Vector((cos(a) * r, sin(a) * r, z)))
    w = rng.uniform(.075, .12); b.tube(pts, lambda t, w=w: w * (1 - t) ** .6 * (1 + .25 * sin(t * 14)) + .006, 6, 1.6); b.ball(pts[-1] + (pts[-1] - pts[-3]) * .7, w * rng.uniform(.45, .75), 10, 7, 1.3)
b.out('Tower', 'surge')
# petals: broad tongues thrown out of the middle that bend over (to radius ~1.7, 1 high)
b = B()
for i in range(13):
    a0 = TAU * i / 13 + rng.uniform(-.14, .14); L = rng.uniform(.95, 1.45); H = rng.uniform(.75, 1.2); sw = rng.uniform(-.25, .25)
    def f(t, a0=a0, L=L, H=H, sw=sw):
        r = .22 + L * t ** 1.05; z = H * (2.9 * t - 2.35 * t * t) * .95; a = a0 + sw * t * t; o = Vector((cos(a), sin(a), 0)); dz = H * (2.9 - 4.7 * t) * .95; tg = (o * L + Vector((0, 0, dz))).normalized(); ac = Vector((-sin(a), cos(a), 0)); nr = tg.cross(ac) * -1
        return o * r + Vector((0, 0, z)), ac, nr, (.42 + .9 * sin(pi * min(1, t * .85 + .1)) ** 1.0) * max(.03, (1 - t ** 3.2))
    b.ribbon(f, 15, .50, 1.3, 7, .22)
    e = f(1)[0]
    for k in range(2): b.ball(e + Vector((cos(a0) * (.10 + .13 * k), sin(a0) * (.10 + .13 * k), .03 - .09 * k)) + Vector((rng.uniform(-.06, .06), rng.uniform(-.06, .06), 0)), rng.uniform(.022, .046), 10, 7, 1.3)
b.out('Petals', 'surge')
# breaker: the wave that runs out over the ground, its lip falling forward (radius ~1.2, .6 high)
b = B(); prof = [(.46, 0), (.66, .04), (.82, .13), (.93, .27), (1.00, .42), (1.07, .54), (1.16, .60), (1.245, .575), (1.30, .49), (1.315, .39)]
b.turned(prof, 108, lambda a, q: (.05 * q * fb(a, 1) + (q > .85) * .05 * sin(a * 27), 1 + q * (.22 * fb(a, 2) + .12 * abs(sin(a * 13 + .4 * sin(a * 3)))), .10 * q), lambda u, q: (q * 1.5 + u * 1, u * 9)); b.out('Breaker', 'surge')
# beads: solid drops flung in all upward directions (to radius 1)
b = B()
for i in range(48):
    a = i * 2.39996; z = rng.uniform(.12, .98); r = sqrt(1 - z * z) * rng.uniform(.75, 1.05); s_ = rng.uniform(.009, .026) * (1.4 if rng.random() < .2 else 1); b.ball(Vector((cos(a) * r, sin(a) * r, z * rng.uniform(.7, 1.1))), s_, 10, 7, rng.uniform(1.1, 1.7))
b.out('Beads', 'surge')
for o in S.objects: o.select_set(o in made)
bpy.ops.export_scene.gltf(filepath=OUT + 'ExoBomb.glb', use_selection=True, export_yup=True, export_animations=False)
at = {'BombShell': (0, 0, 5.2), 'BombRings': (0, 0, 5.2), 'Dome': (5, 0, 4), 'Tower': (-5, 0, 3.4), 'Petals': (-5, 0, 0), 'Breaker': (0, 0, 0), 'Beads': (5, 0, 0)}
for o in made: o.location = at[o.name]
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'ExoBomb.blend')
if os.environ.get('SHOT'):
    for m in M.values():
        p = m.node_tree.nodes['Principled BSDF']; t = [n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE'][0]; m.node_tree.links.new(t.outputs[1], p.inputs['Alpha']); m.node_tree.links.new(t.outputs[0], p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value = .35; p.inputs['Roughness'].default_value = .3
    S.render.engine = 'CYCLES'; S.cycles.samples = 24; S.cycles.use_denoising = True; S.render.resolution_x, S.render.resolution_y = 1200, 840; S.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('s'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.20, .22, .30, 1)
    l = bpy.data.lights.new('s', 'SUN'); l.energy = 3; q = bpy.data.objects.new('s', l); q.rotation_euler = (.8, .2, -.5); S.collection.objects.link(q)
    c = bpy.data.cameras.new('c'); c.lens = 50; q = bpy.data.objects.new('c', c); q.location = (0, -19, 8.5); q.rotation_euler = (Vector((0, 0, 3)) - q.location).to_track_quat('-Z', 'Y').to_euler(); S.collection.objects.link(q); S.camera = q
    S.render.filepath = os.environ['SHOT']; bpy.ops.render.render(write_still=True)
