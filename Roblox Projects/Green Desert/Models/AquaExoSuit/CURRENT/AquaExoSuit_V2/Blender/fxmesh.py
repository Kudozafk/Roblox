"""Meshes for the suit's effects. out/ExoFx.glb"""
from kit import *
import kit
from math import *
S = kit.S; rng = random.Random(5)
m = bpy.data.materials.new('fx'); m.use_nodes = True; t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(os.path.dirname(OUT[:-1]) + '/fx/Flow.png'); m.node_tree.links.new(t.outputs[0], m.node_tree.nodes['Principled BSDF'].inputs[0]); made = []
def mesh(name, V, F, UV):
    """UV per vertex"""
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V], [], F); u = me.uv_layers.new(name='UVMap')
    for l in me.loops: u.data[l.index].uv = UV[l.vertex_index]
    me.materials.append(m)
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o); made.append(o); print(name, sum(len(p.vertices) - 2 for p in me.polygons), [round(c, 2) for c in o.dimensions]); return o
def ribbon(paths, n, w, uvk):
    """paths: f(t) -> (point, across, width share); crescent section"""
    V, F, U = [], [], []
    for path in paths:
        b = len(V); K = 5
        for i in range(n):
            t = i / (n - 1); p, ac, nr, s = path(t)
            for k in range(K): q = k / (K - 1) * 2 - 1; V.append(p + ac * q * w * s * .5 - nr * (q * q) * w * s * .16); U.append((t * uvk, (q + 1) / 2))
        for i in range(n - 1):
            for k in range(K - 1): a = b + i * K + k; F.append((a, a + 1, a + K + 1, a + K))
    return V, F, U
# vortex: three sheets of water climbing round an axis, 8 high
def vor(ph, r0, r1, h, turns, lean):
    def f(t):
        a = ph + t * turns * TAU; r = lerp(r0, r1, t) + .18 * sin(a * 2.3 + ph); out = Vector((cos(a), sin(a), 0)); return out * r + Vector((0, 0, t * h + .2 * sin(a * 1.7))), (Vector((0, 0, 1)) + out * lean).normalized(), out, sin(pi * min(1, t * 1.05 + .02)) ** .6
    return f
lerp = lambda a, b, t: a + (b - a) * t
mesh('Vortex', *ribbon([vor(0, 3.6, 2.5, 7.2, 1.35, .5), vor(2.1, 3.2, 2.9, 6.4, 1.2, .3), vor(4.2, 4.1, 2.2, 7.8, 1.5, .6)], 64, 1.7, 3)); mesh('Orbit', *ribbon([vor(0, 3.3, 3.5, 1.5, .92, .9), vor(3.1, 3.0, 3.2, -1.2, .85, .9)], 44, .75, 2))
# helix round a unit beam: 10 long, along -Y (forward)
def hel(ph, r, turns, k):
    def f(t): a = ph + t * turns * TAU; out = Vector((cos(a), 0, sin(a))); rr = r * (.55 + .45 * min(1, t * 6)); return out * rr + Vector((0, -10 * t, 0)), Vector((-sin(a) * .35, -1, cos(a) * .35)).normalized(), out, k * sin(pi * min(1, max(0, t * .97 + .015))) ** .35
    return f
mesh('Helix', *ribbon([hel(0, .62, 3.2, 1), hel(pi, .62, 3.2, 1), hel(pi / 2, .80, 2.1, .6)], 72, .62, 5))
# wave ring: a breaker that runs outward, radius 1 at its foot
def turned(name, prof, n, mod, uvk):
    V, F, U = [], [], []; K = len(prof)
    for i in range(n + 1):
        a = TAU * i / n
        for k, (r, z) in enumerate(prof): dr, dz = mod(a, k / (K - 1)); V.append(Vector((cos(a) * (r + dr), sin(a) * (r + dr), z * dz))); U.append((i / n * uvk, k / (K - 1)))
    for i in range(n):
        for k in range(K - 1): a = i * K + k; F.append((a, a + 1, a + K + 1, a + K))
    return mesh(name, V, F, U)
fb = lambda a, s: sum(sin(a * k + s * k * 1.7) / (i + 1.4) for i, k in enumerate((3, 7, 12, 19, 31)))
turned('Wave', [(.60, 0), (.76, .05), (.88, .13), (.96, .24), (1.03, .33), (1.10, .36), (1.15, .32), (1.16, .25)], 84, lambda a, q: (.05 * q * fb(a, 1), 1 + .35 * q * fb(a, 2)), 8)
turned('Crown', [(.62, 0), (.68, .16), (.76, .36), (.88, .58), (1.04, .80), (1.22, .98)], 96, lambda a, q: (.10 * q * fb(a, 3), 1 + q ** 2 * (.85 * abs(sin(a * 9 + .6 * sin(a * 2))) ** 3 + .28 * fb(a, 5))), 7)
# burst: thin spikes of water in all directions
V, F, U = [], [], []
for i in range(54):
    z = 1 - 2 * (i + .5) / 54; a = i * 2.39996 + rng.uniform(-.2, .2); d = Vector((cos(a) * sqrt(1 - z * z), sin(a) * sqrt(1 - z * z), z)); L = rng.uniform(.45, 1.) ** 1.2 * 1.05; w = rng.uniform(.05, .11); s = d.orthogonal().normalized(); t_ = d.cross(s); b = len(V)
    for q, k in ((.06, .5), (.35, 1.), (.72, .5), (1., 0.02)):
        for j in range(4): an = TAU * j / 4; V.append(d * L * q + (s * cos(an) + t_ * sin(an)) * w * k); U.append((q * .8, .3 + .4 * (j % 2)))
    for r in range(3):
        for j in range(4): F.append((b + r * 4 + j, b + r * 4 + (j + 1) % 4, b + (r + 1) * 4 + (j + 1) % 4, b + (r + 1) * 4 + j))
mesh('Burst', V, F, U)
# the bomb: a ball of water that is never quite round (radius 1)
V, F, U = [], [], []; n, k = 28, 18
for j in range(k + 1):
    for i in range(n + 1): a, b = TAU * i / n, pi * j / k; d = Vector((cos(a) * sin(b), sin(a) * sin(b), cos(b))); V.append(d * (1 + .10 * noise.noise(d * 1.7) + .05 * noise.noise(d * 4))); U.append((i / n * 2, j / k))
for j in range(k):
    for i in range(n): a = j * (n + 1) + i; F.append((a, a + 1, a + n + 2, a + n + 1))
mesh('Orb', V, F, U)
# slabs of broken ground
for q in range(4):
    n = rng.randint(5, 7); P_ = []; 
    for i in range(n): a = TAU * (i + rng.uniform(-.25, .25)) / n; r = rng.uniform(.72, 1.1); P_.append((cos(a) * r * 1.25, sin(a) * r))
    V = [Vector((x * .86, y * .86, -.34 + rng.uniform(-.08, .05))) for x, y in P_] + [Vector((x, y, .02)) for x, y in P_] + [Vector((x * .93, y * .93, .16 + rng.uniform(-.02, .05))) for x, y in P_]; f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(2) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(2 * n, 3 * n))]
    o = mesh('Slab' + str(q + 1), V, f, [(v.x, v.y) for v in V])
    for p in o.data.polygons: p.use_smooth = False
for o in S.objects: o.select_set(o in made)
bpy.ops.export_scene.gltf(filepath=OUT + 'ExoFx.glb', use_selection=True, export_yup=True, export_animations=False)
for i, o in enumerate(made): o.location = (i % 5 * 12, i // 5 * -14, 0)
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'ExoFx.blend')
