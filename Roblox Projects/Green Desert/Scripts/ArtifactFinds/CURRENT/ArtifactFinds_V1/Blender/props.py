"""Props of the artifact finds (2027-01-01): the dug hole, broken plates and clods (one baked dirt texture), cracks of light, rings of
original glyphs, the swirl, the broken halo, shards. Studs; Z up. Each ring is one mesh, so it turns by itself."""
import math, random, sys, os
from kit import *
import kit
from shapely.geometry import Point, Polygon, LineString, box
from shapely.ops import unary_union
from shapely import affinity as af
kit.OUT = os.path.dirname(os.path.abspath(__file__)) + '/out/'
reset(); random.seed(5)
# ------------------------------------------------------------------ dirt
def earth(name, top):
    m = M(name); big, mid, fine = m.noise(1.1, 5, .6), m.noise(4.5, 6, .65), m.noise(26, 4, .6)
    dark = m.ramp(mid, (.25, '5E3D22'), (.5, '86592F'), (.75, 'A97A45')); sand = m.ramp(big, (.3, 'D2A064'), (.7, 'EBC384'))
    nz_ = m.n('ShaderNodeSeparateXYZ'); m.l(m.geo.outputs['Normal'], nz_.inputs[0]); z = m.n('ShaderNodeSeparateXYZ'); m.l(m.obj, z.inputs[0])
    if top == 'hole':
        d = m.math('SQRT', m.math('ADD', m.math('POWER', z.outputs[0], 2.0), m.math('POWER', z.outputs[1], 2.0)))
        k = m.ramp(m.math('ADD', m.math('MULTIPLY', d, .2), m.math('MULTIPLY', m.math('SUBTRACT', mid, .5), .55)), (.30, 0.), (.52, .8), (.66, 1.))
    else: k = m.ramp(m.math('ADD', m.math('MULTIPLY', z.outputs[2], 2.2), m.math('ADD', .35, m.math('MULTIPLY', mid, .3))), (.44, 0.), (.60, 1.))
    col = m.mix(k, dark, sand); col = m.mix(m.ramp(fine, (.35, .5), (.7, 0.)), col, '4A2F1A'); col = m.mix(m.ramp(m.edge(.05), (.2, 0.), (.9, .55)), col, 'F2D09A')
    return m.done(col, .92, 0., (mid, .5, .12), (fine, .35, .03))
E1, E2 = earth('Hole', 'hole'), earth('Chunk', 'chunk')
g = Geo(); N = 44; rings = [0, .35, .7, 1.0, 1.25, 1.45, 1.62, 1.8, 2.0, 2.2, 2.45, 2.75, 3.1, 3.5, 3.9]
v = []
for j, r in enumerate(rings):
    for i in range(N):
        a = TAU * i / N; x, y = math.cos(a), math.sin(a); w = 1 + .10 * nz(x * 1.3, y * 1.3, 0, s=1.2, seed=3) + .05 * nz(x * 4, y * 4, 1, s=1, seed=8)
        rr = r * w; rim = .62 * math.exp(-((r - 2.05) / .52) ** 2) * (1 + .45 * nz(x * 2.2, y * 2.2, 3, s=1, seed=2)); bowl = -.62 * max(0, 1 - (r / 1.55) ** 2) ** .8
        z = rim + bowl + (.16 * nz(x * rr, y * rr, 0, s=1.9, seed=5) + .09 * nz(x * rr, y * rr, 0, s=4.4, seed=9)) * min(1, (3.9 - r) / 1.0) - .16 * max(0, (r - 2.7) / 1.2) ** 1.3
        v.append((x * rr, y * rr, z))
g.add(v, [f for f in grid_faces(len(rings), N, True, False)][::1]); hole = g.make('Hole', E1, 60)
def rock(name, s, seed, flat=1., n=3):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=n, radius=1); vs = []
    for q in bm.verts:
        p = q.co.copy(); k = 1 + .42 * nz(*p, s=.95, seed=seed) + .14 * nz(*p, s=3.1, seed=seed + 3); p *= k; p = Vector((round(p.x * 2.4) / 2.4 * .35 + p.x * .65, round(p.y * 2.4) / 2.4 * .35 + p.y * .65, p.z * flat)); vs.append(p * s)
    fs = [tuple(x.index for x in f.verts) for f in bm.faces]; bm.free(); g = Geo(); g.add(vs, fs); return g.make(name, E2, 38)
for i in range(4): rock('Clod%d' % (i + 1), (.34, .26, .42, .30)[i], 11 + i * 7, (1, .85, .7, .95)[i], 2)
def plate(name, seed):
    random.seed(seed); n = 6; pts = [(math.cos(TAU * i / n + random.uniform(-.25, .25)) * random.uniform(.75, 1.15), math.sin(TAU * i / n + random.uniform(-.25, .25)) * random.uniform(.55, .85)) for i in range(n)]
    V_ = []; lay = ((-.20, .80), (-.13, .97), (.06, 1.0), (.12, .93)); sub = 4
    for z, k in lay:
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            for s in range(sub):
                u = s / sub; x, y = a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u; j = 1 + .07 * nz(x * 5, y * 5, z * 9, s=1, seed=seed); V_.append((x * k * j, y * k * j, z + .04 * nz(x, y, 0, s=2.5, seed=seed)))
    g = Geo(); m = n * sub; top = len(V_); F = grid_faces(len(lay), m, True, False); V_ += [(0, 0, .13), (0, 0, -.22)]
    F += [(3 * m + i, 3 * m + (i + 1) % m, top) for i in range(m)] + [((i + 1) % m, i, top + 1) for i in range(m)]; g.add(V_, F); return g.make(name, E2, 35)
for i in range(3): plate('Plate%d' % (i + 1), 21 + i)
if '--nobake' not in sys.argv: bake_all('FindDirt', 1024, ao_floor=.5, ao_samples=40)
# ------------------------------------------------------------------ light (plain; Roblox makes them neon)
def lit(name, hexa):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = hexl(hexa); b.inputs['Emission Color'].default_value = hexl(hexa); b.inputs['Emission Strength'].default_value = 2; return m
L = lit('Light', 'FFD070')
def solid(name, geoms, ex=.03, bev=.02):
    ps = []
    for q in geoms: ps += [q] if q.geom_type == 'Polygon' else list(q.geoms)
    ps = [p.simplify(.004) for p in ps if p.area > 1e-4]; v, f = curve_mesh(ps, ex, bev, 0); g = Geo(); g.add(v, f); return g.make(name, L, 0)
def crack(name, seed, length=4.6):
    random.seed(seed); parts = []
    def run(p, a, ln, w, depth):
        n = max(3, int(ln / .42)); last = None
        for i in range(n):
            a2 = a + random.uniform(-.55, .55); q = (p[0] + math.sin(a2) * ln / n, p[1] + math.cos(a2) * ln / n); w2 = w * (1 - (i + 1) / n) ** .8 + .008
            d = math.hypot(q[0] - p[0], q[1] - p[1]); nx, ny = (q[1] - p[1]) / d, -(q[0] - p[0]) / d; w1 = w * (1 - i / n) ** .8 + .008
            parts.append(Polygon([(p[0] + nx * w1, p[1] + ny * w1), (q[0] + nx * w2, q[1] + ny * w2), (q[0] - nx * w2, q[1] - ny * w2), (p[0] - nx * w1, p[1] - ny * w1)])); parts.append(Point(q).buffer(w2, 4))
            if depth < 2 and i > 0 and random.random() < (.55 if depth == 0 else .3): run(q, a + random.choice((-1, 1)) * random.uniform(.6, 1.1), ln * random.uniform(.25, .45) * (1 - i / n * .5), w2 * .7, depth + 1)
            p = q; a = a * .8
    run((0, 0), 0, length, .15, 0); solid(name, [unary_union([x.buffer(0) for x in parts])], .02, .012)
for i, s in enumerate((3, 14, 27)): crack('Crack%d' % (i + 1), s, (4.6, 3.8, 4.2)[i])
# the glyphs, each about 1 high: my own little signs of sun, water, eye, sprout ...
C = lambda x, y, r: Point(x, y).buffer(r, 8)
def ell(x, y, a, b, rot=0): return af.translate(af.rotate(af.scale(C(0, 0, 1), a, b), rot, origin=(0, 0)), x, y)
def line(pts, w): return LineString(pts).buffer(w, 2, cap_style=1, join_style=1)
def sun(): return unary_union([C(0, 0, .2)] + [af.rotate(Polygon([(-.05, .27), (.05, .27), (.02, .5), (-.02, .5)]), k * 45, origin=(0, 0)) for k in range(8)])
def water(): return unary_union([line([(-.45 + .15 * i, y + (.08 if i % 2 else -.08)) for i in range(7)], .045) for y in (-.25, 0, .25)])
def eye(): a = C(0, -.38, .62).intersection(C(0, .38, .62)); return unary_union([a.difference(a.buffer(-.075)), C(0, 0, .13), line([(.05, -.22), (.12, -.48)], .04), line([(-.1, -.2), (-.25, -.42), (-.38, -.36)], .035)])
def sprout(): return unary_union([line([(0, -.5), (0, .05)], .05), ell(-.2, .2, .26, .12, -40), ell(.2, .2, .26, .12, 40), C(0, .38, .08)])
def drop(): return unary_union([C(0, -.14, .28), Polygon([(-.26, -.04), (.26, -.04), (0, .5)])]).difference(C(.08, -.16, .1))
def star(): return Polygon([(math.sin(TAU * i / 10) * (.5 if i % 2 == 0 else .21), math.cos(TAU * i / 10) * (.5 if i % 2 == 0 else .21)) for i in range(10)])
def peak(): a = Polygon([(-.5, -.4), (.5, -.4), (0, .46)]); return unary_union([a.difference(a.buffer(-.08)), C(0, -.14, .09)])
def moon(): return C(0, 0, .44).difference(C(.2, .1, .38))
def beetle(): b = ell(0, -.06, .25, .32); return unary_union([b.difference(box(-.025, -.4, .025, .2)), C(0, .32, .14)] + [line([(s * .2, y), (s * .42, y + d)], .035) for s in (-1, 1) for y, d in ((.12, .16), (-.06, 0), (-.24, -.16))])
def palm(): return unary_union([line([(0, -.5), (.04, .1)], .055)] + [line([(.04, .12), (.04 + math.cos(a) * .25, .16 + math.sin(a) * .22), (.04 + math.cos(a) * .46, .06 + math.sin(a) * .26)], .05) for a in (.2, .95, 1.57, 2.2, 2.95)])
GL = [sun, water, eye, sprout, drop, star, peak, moon, beetle, palm]
def band(r0, r1): return Point(0, 0).buffer(r1, 24).difference(Point(0, 0).buffer(r0, 24))
def put(shape, a, r, s): return af.rotate(af.translate(af.scale(shape, s, s, origin=(0, 0)), 0, r), -math.degrees(a), origin=(0, 0))
def glyphring(name, r0, r1, n, order, extra=(), ticks=0):
    parts = [band(r0, r0 + .07), band(r1 - .07, r1)] + list(extra); mid, h = (r0 + r1) / 2, (r1 - r0) * .66
    for i in range(n): parts.append(put(GL[order[i % len(order)]](), TAU * i / n, mid, h))
    for i in range(ticks): parts.append(put(Polygon([(-.05, 0), (.05, 0), (0, .22)]), TAU * (i + .5) / ticks, r1 + .05, 1))
    solid(name, [p.buffer(0) for p in parts], .025, .012)
glyphring('GlyphRing1', 2.1, 3.0, 8, [0, 4, 3, 1]); glyphring('GlyphRing2', 3.35, 4.45, 12, [2, 8, 5, 9, 6, 7], ticks=36)
glyphring('GlyphRing3', 5.05, 5.75, 24, [5, 1, 7, 3, 0, 6], extra=[band(4.86, 4.90)], ticks=48)
def ribbon(name, arcs, sec):
    g = Geo()
    for pts in arcs:
        n = len(pts); 
        def frame(i):
            p = pts[i]; t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized(); out = Vector((p.x, p.y, 0)).normalized(); return p, t.cross(out).normalized(), out
        g.add(*sweep(pts, lambda t, i: sec(t), frame=frame))
    return g.make(name, L, 0)
def taper(w, th): return lambda t: [(-w * k, -th), (w * k, -th), (w * k, th), (-w * k, th)] if (k := max(.02, math.sin(math.pi * min(1, t * 1.0)) ** .7)) else None
# the swirl: two bands winding up and in
def helix(r0, r1, h, turns, a0): return [Vector((math.cos(a0 + TAU * turns * u) * (r0 + (r1 - r0) * u), math.sin(a0 + TAU * turns * u) * (r0 + (r1 - r0) * u), h * u ** .9)) for u in (i / 70 for i in range(71))]
ribbon('Swirl', [helix(2.3, .55, 4.6, 1.75, 0), helix(2.3, .55, 4.6, 1.75, math.pi)], taper(.16, .012))
arc = lambda r, a0, a1, z=0, dz=0: [Vector((math.cos(a0 + (a1 - a0) * i / 40) * r, math.sin(a0 + (a1 - a0) * i / 40) * r, z + dz * math.sin(math.pi * i / 40))) for i in range(41)]
ribbon('Halo', [arc(2.2, k * TAU / 3, k * TAU / 3 + 1.75) for k in range(3)] + [arc(2.45, k * TAU / 3 + .9, k * TAU / 3 + 1.9) for k in range(3)], taper(.13, .012))
ribbon('Crest', [arc(2.2, .1, 3.6, 0, .5), arc(2.5, 3.3, 6.5, .2, -.4)], taper(.24, .012))
def shard(name, h, w, seed):
    random.seed(seed); n = 5; v = [(0, 0, h)]; prof = ((h * .35, w), (-h * .25, w * .8))
    for z, r in prof: v += [(math.cos(TAU * i / n) * r * random.uniform(.8, 1.2), math.sin(TAU * i / n) * r * random.uniform(.8, 1.2), z * random.uniform(.85, 1.15)) for i in range(n)]
    v.append((0, 0, -h)); f = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + i, 6 + i, 6 + (i + 1) % n, 1 + (i + 1) % n) for i in range(n)] + [(11, 6 + (i + 1) % n, 6 + i) for i in range(n)]; g = Geo(); g.add(v, f); g.make(name, L, 0)
for i in range(3): shard('Shard%d' % (i + 1), (.5, .36, .28)[i], (.16, .15, .12)[i], 40 + i)
for k, o in P.items(): print(k, tris(o), [round(x, 2) for x in o.dimensions])
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=kit.OUT + 'FindProps.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=True)
bpy.ops.wm.save_as_mainfile(filepath=kit.OUT + 'FindProps.blend', compress=True)
# a look at everything
for o in P.values(): o.hide_render = False
pos = dict(Hole=(0, 0, 0), GlyphRing1=(12, 0, .3), GlyphRing2=(12, 0, .3), GlyphRing3=(12, 0, .3), Swirl=(0, 9, 0), Halo=(-6, 9, 1), Crest=(-6, 9, 3)); k = 0
for n, o in P.items():
    if n in pos: o.location = pos[n]
    else: o.location = (-9 + (k % 4) * 1.9, -5.5 + (k // 4) * 2.2 - 1, .5); k += 1
sc = kit.S; c = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(c); sc.camera = c; c.location = (3, -24, 21); c.rotation_euler = (Vector((2.5, 2, 0)) - c.location).to_track_quat('-Z', 'Y').to_euler(); c.data.lens = 36
l = bpy.data.lights.new('s', 'SUN'); l.energy = 3.5; o = bpy.data.objects.new('s', l); o.rotation_euler = (.8, .3, .5); sc.collection.objects.link(o)
w = bpy.data.worlds.new('w2'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.1, .12, .2, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 16; sc.cycles.use_denoising = True; sc.render.resolution_x = 1300; sc.render.resolution_y = 800; sc.render.filepath = '/tmp/claude-0/s/158557298287/scratchpad/props.png'; bpy.ops.render.render(write_still=True)
