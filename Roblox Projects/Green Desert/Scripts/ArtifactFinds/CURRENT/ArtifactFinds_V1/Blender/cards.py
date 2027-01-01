"""The five reward nameplates (2027-01-01): each rarity has its own shape, not only its own colour. Rendered see-through, 1024 x 512."""
import bpy, math, sys, os, random
from mathutils import Vector, Matrix
from kit import *
import kit
from shapely.geometry import Polygon, Point, box, LineString
from shapely.ops import unary_union
from shapely import affinity as af
HERE = os.path.dirname(os.path.abspath(__file__)); TAUR = math.tau
def mat(name, col, rough=.35, metal=0., emit=0., trans=0., bump=0.):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree; b = n.nodes['Principled BSDF']; c = hexl(col)
    b.inputs['Base Color'].default_value = c; b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if emit: b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = emit
    if trans: b.inputs['Coat Weight'].default_value = 1; b.inputs['Coat Roughness'].default_value = .03
    if bump:
        t = n.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = 3.2; t.inputs['Detail'].default_value = 8; u = n.nodes.new('ShaderNodeBump'); u.inputs['Strength'].default_value = bump; u.inputs['Distance'].default_value = .12
        n.links.new(t.outputs[0], u.inputs['Height']); n.links.new(u.outputs[0], b.inputs['Normal'])
        r = n.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position = .3; r.color_ramp.elements[1].position = .7; r.color_ramp.elements[0].color = tuple(x * .55 for x in c[:3]) + (1,); r.color_ramp.elements[1].color = tuple(min(1, x * 1.25) for x in c[:3]) + (1,)
        n.links.new(t.outputs[0], r.inputs[0]); n.links.new(r.outputs[0], b.inputs['Base Color'])
    return m
def irid(name, rough=.16):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree; b = n.nodes['Principled BSDF']; tc = n.nodes.new('ShaderNodeTexCoord'); mp = n.nodes.new('ShaderNodeMapping'); n.links.new(tc.outputs['Object'], mp.inputs[0]); mp.inputs['Rotation'].default_value = (0, 0, .5)
    w = n.nodes.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value = .16; w.inputs['Distortion'].default_value = 1.6; n.links.new(mp.outputs[0], w.inputs[0]); r = n.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    for p, c in ((.5, 'FFFFFF'), (.6, 'FFFFFF'), (.7, 'FFFFFF')): e.new(p)
    for el, (p, c) in zip(e, ((0, '8A3CFF'), (.28, 'D45CFF'), (.5, '38D6FF'), (.75, '7C5CFF'), (1, 'FFC65A'))): el.position = p; el.color = hexl(c)
    n.links.new(w.outputs[0], r.inputs[0]); n.links.new(r.outputs[0], b.inputs['Base Color']); b.inputs['Metallic'].default_value = .75; b.inputs['Roughness'].default_value = rough; n.links.new(r.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .35; return m
def slab(name, geom, m, z, ex, bev, res=3):
    ps = [geom] if geom.geom_type == 'Polygon' else list(geom.geoms); v, f = curve_mesh(ps, ex, bev, res); g = Geo(); g.add([(x, y, q + z) for x, y, q in v], f); return g.make(name, m, 35)
def rrect(w, h, r, x=0, y=0): return box(x - w / 2 + r, y - h / 2 + r, x + w / 2 - r, y + h / 2 - r).buffer(r, 12)
def gem(x, y, r, n, m, z=.5, squash=1., name='gem', star=0):
    """a cut stone: table, crown, girdle"""
    g = Geo(); V_ = []; R = ((.52, .34), (.86, .16), (1.0, 0), (1.0, -.1))
    for k, h in R:
        for i in range(n): a = TAUR * (i + (.5 if k == .86 else 0)) / n + math.pi / 2; V_.append((x + math.cos(a) * r * k, y + math.sin(a) * r * k * squash, z + h * r))
    V_.append((x, y, z + .36 * r)); F = []
    for j in range(2):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            if j == 0: F += [(a, n + i, b), (b, n + i, n + (i + 1) % n)]
            else: F += [(a, 2 * n + (i + 1) % n, b), (a, 2 * n + i, 2 * n + (i + 1) % n)]
    F += [(2 * n + i, 2 * n + (i + 1) % n, 3 * n + (i + 1) % n, 3 * n + i) for i in range(n)] + [(i, (i + 1) % n, 4 * n) for i in range(n)]
    g.add(V_, F); return g.make(name + str(len(P)), m, 0)
def crown(x, y, s, m, jewels, z=.5, points=5):
    w = 1.5 * s; h = 1.05 * s; pts = [(-w * .86, 0)]
    for i in range(points):
        u = -1 + 2 * i / (points - 1); k = .82 + .18 * (1 - abs(u)) * 1.4; pts.append((w * u * 1.04, h * k)); 
        if i < points - 1: pts.append((w * (u + 1 / (points - 1)) * .98, h * .42))
    pts.append((w * .86, 0)); slab('crown%d' % len(P), af.translate(Polygon(pts).buffer(.04 * s, 3), x, y), m, z, .10 * s, .06 * s); slab('cband%d' % len(P), rrect(w * 1.86, .26 * s, .1 * s, x, y + .02 * s), m, z + .08 * s, .10 * s, .05 * s)
    for i in range(points): u = -1 + 2 * i / (points - 1); k = .82 + .18 * (1 - abs(u)) * 1.4; gem(x + w * u * 1.04, y + h * k + .06 * s, .15 * s, 8, jewels[i % len(jewels)], z + .1 * s)
    for i in range(3): gem(x + (i - 1) * w * .52, y + .02 * s, .11 * s, 6, jewels[(i + 1) % len(jewels)], z + .24 * s)
def wing(side, x, y, s, m, feathers=7, z=.2):
    for i in range(feathers):
        u = i / (feathers - 1); a = math.radians(8 + 50 * (1 - u)); L = (2.5 - 1.25 * u) * s; w = .24 * s; f = Polygon([(0, -w * .6), (L * .3, -w), (L * .8, -w * .8), (L, 0), (L * .8, w * .75), (L * .3, w), (0, w * .6)]).buffer(.03 * s, 2)
        f = af.translate(af.rotate(f, math.degrees(a) - 12, origin=(0, 0)), 0, (.25 - .95 * u) * s + .35 * s); f = af.scale(f, side, 1, origin=(0, 0)); slab('wing%d' % len(P), af.translate(f, x, y), m, z - .035 * i, .03 * s, .035 * s, 2)
def leaf(x, y, L, rot, m, z=.35):
    f = Point(0, -.42 * L).buffer(.65 * L, 16).intersection(Point(0, .42 * L).buffer(.65 * L, 16)); f = unary_union([f.difference(LineString([(-L * .5, 0), (L * .42, 0)]).buffer(.018 * L))]); slab('leaf%d' % len(P), af.translate(af.rotate(f, rot, origin=(0, 0)), x, y), m, z, .03, .04, 2)
def card(kind):
    reset(); S = kit.S; W, H = 9.6, 2.7
    dark = mat('dark', dict(Common='2B2723', Uncommon='0E2A18', Rare='0B1E3E', Legendary='2C1B06', OneOfAKind='1B0B38')[kind], .55)
    def frame(shape, m, inner=.34, z=0, th=.16): slab('frame', shape.difference(shape.buffer(-inner)), m, z + .1, th, .09); slab('plate', shape.buffer(-inner * .7), dark, z - .05, .08, .02)
    top = H / 2
    if kind == 'Common': # a slab of sandstone, chipped; a plain round pebble of quartz
        random.seed(4); stone = mat('stone', 'B9AFA2', .85, bump=.6); q = rrect(W, H, .18).exterior; n = 30; pts = [q.interpolate(i / n, normalized=True) for i in range(n)]
        sh = Polygon([(p.x + random.uniform(-.09, .09), p.y + random.uniform(-.10, .10)) for p in pts]).buffer(.1, 3).buffer(-.1, 3); frame(sh, stone, .36)
        for x, y in ((-4.45, 1.0), (4.45, 1.0), (-4.45, -1.0), (4.45, -1.0)): gem(x, y, .17, 7, stone, .25)
        gem(0, top + .05, .62, 8, mat('quartz', 'E4E8EE', .12, .1, .12, 1), .35, name='em')
    elif kind == 'Uncommon': # bronze with leaves; a six-sided green stone
        br = mat('bronze', 'B8763A', .32, 1.); gr = mat('leafm', '37C05A', .35, .2, .12, 1); sh = rrect(W, H, .75); frame(sh, br)
        for s in (-1, 1):
            for dx, dy, L, r in ((4.55, .75, 1.15, 62), (4.9, .1, 1.25, 8), (4.55, -.6, 1.15, -50)): leaf(s * dx, dy, L, r if s > 0 else 180 - r, gr)
            leaf(s * 1.25, top + .12, 1.0, 20 if s > 0 else 160, gr)
        slab('seat', Point(0, top + .08).buffer(.78, 24), br, .15, .12, .08); gem(0, top + .08, .62, 6, mat('emerald', '2BE070', .08, .15, .35, 1), .35, name='em')
    elif kind == 'Rare': # silver, cut corners and crystal points; a tall blue diamond with rays
        si = mat('silver', 'C9D8EA', .2, 1.); bl = mat('sapph', '2E9BFF', .07, .15, .45, 1); w, h = W / 2, H / 2; sh = Polygon([(-w + .6, -h), (w - .6, -h), (w, -h + .6), (w + .35, 0), (w, h - .6), (w - .6, h), (-w + .6, h), (-w, h - .6), (-w - .35, 0), (-w, -h + .6)]).buffer(.04); frame(sh, si, .3)
        for s in (-1, 1):
            for a, L in ((0, 1.5), (34, 1.05), (-34, 1.05)):
                f = Polygon([(0, -.2), (L * .6, -.26), (L, 0), (L * .6, .26), (0, .2)]); slab('pt%d' % len(P), af.translate(af.scale(af.rotate(f, a, origin=(0, 0)), s, 1, origin=(0, 0)), s * 4.75, 0), bl, .1, .05, .07, 1)
            gem(s * 4.55, 0, .36, 4, bl, .3, 1.5)
        for a in (-52, -26, 26, 52): f = af.rotate(Polygon([(-.13, 0), (.13, 0), (0, 1.45)]), a, origin=(0, 0)); slab('ray%d' % len(P), af.translate(f, 0, top - .1), si, 0, .04, .04, 1)
        gem(0, top + .18, .68, 4, bl, .35, 1.45, name='em'); gem(-1.15, top + .0, .24, 4, bl, .25, 1.4); gem(1.15, top + .0, .24, 4, bl, .25, 1.4)
    elif kind == 'Legendary': # gold, a sun with spread wings and a crown
        go = mat('gold', 'F2B233', .22, 1.); rb = mat('ruby', 'FF5A2A', .07, .1, .5, 1); tq = mat('turq', '2FD6C8', .1, .1, .35, 1); w, h = W / 2, H / 2
        sh = unary_union([rrect(W, H, .35), rrect(W + .7, H * .55, .3)]); frame(sh, go, .36)
        for s in (-1, 1):
            wing(s, s * .95, top + .25, 1.0, go, 7, .12)
            for y in (-.85, 0, .85): gem(s * (w + (.16 if y == 0 else -.18)), y, .24 if y == 0 else .17, 8, (rb if y == 0 else tq), .35)
        slab('disc', Point(0, top + .35).buffer(.82, 32), go, .2, .14, .1); gem(0, top + .30, .5, 12, rb, .45, name='em'); crown(0, top + .98, .62, go, [rb, tq], .5)
    else: # one of a kind: violet, cyan and gold running into each other; great wings, a seven pointed crown, orbiting rings
        ir = irid('iri'); go = mat('gold', 'FFC24A', .2, 1.); cy = mat('cyan', '4CE6FF', .06, .1, .9, 1); vi = mat('violet', 'C05CFF', .06, .1, .9, 1); w, h = W / 2, H / 2
        sh = unary_union([rrect(W, H, .9), Polygon([(-w - .75, 0), (-w + .8, -h * .8), (-w + .8, h * .8)]), Polygon([(w + .75, 0), (w - .8, -h * .8), (w - .8, h * .8)])]).buffer(.05); frame(sh, ir, .32); inn = sh.buffer(-.34); slab('line', inn.difference(inn.buffer(-.09)), go, .2, .05, .03)
        for s in (-1, 1):
            wing(s, s * .95, top + .30, 1.12, ir, 9, .05); wing(s, s * .9, top + .12, .8, go, 6, .32); gem(s * (w + .28), 0, .40, 6, cy, .4, 1.3); gem(s * (w - .55), -h + .1, .2, 6, vi, .35); gem(s * (w - .55), h - .1, .2, 6, vi, .35)
            f = Polygon([(0, -.22), (1.0, 0), (0, .22)]); slab('fin%d' % len(P), af.translate(af.scale(f, s, 1, origin=(0, 0)), s * (w + .75), 0), go, .1, .05, .06, 1)
        for a in (24, -24): e = af.rotate(af.scale(Point(0, 0).buffer(1, 48), 1.75, .58), a, origin=(0, 0)); slab('orb%d' % len(P), af.translate(e.difference(e.buffer(-.07)), 0, top + .45), go, .34, .03, .025, 1)
        slab('disc', Point(0, top + .42).buffer(.86, 32), ir, .25, .14, .1); gem(0, top + .42, .62, 6, cy, .45, 1.25, name='em'); gem(0, -h - .02, .34, 4, cy, .3, 1.3); crown(0, top + 1.28, .72, go, [vi, cy], .5, 7)
    c = bpy.data.objects.new('C', bpy.data.cameras.new('C')); S.collection.objects.link(c); S.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = 13.4; c.location = (0, 1.25, 20)
    def area(loc, e, size, col=(1, 1, 1)): l = bpy.data.lights.new('a', 'AREA'); l.energy = e; l.size = size; l.color = col; o = bpy.data.objects.new('a', l); o.location = loc; o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); S.collection.objects.link(o)
    area((-5, 7, 8), 900, 5); area((7, 3, 6), 350, 4, (.8, .9, 1)); area((0, -8, 5), 260, 6, (1, .85, .7))
    w_ = bpy.data.worlds.new('w'); S.world = w_; w_.use_nodes = True; n = w_.node_tree; g = n.nodes.new('ShaderNodeTexGradient'); t = n.nodes.new('ShaderNodeTexCoord'); mp = n.nodes.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value = (0, 0, 1.57); mp.inputs['Location'].default_value = (.5, 0, 0); n.links.new(t.outputs['Generated'], mp.inputs[0]); n.links.new(mp.outputs[0], g.inputs[0]); r = n.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].color = (.12, .10, .12, 1); r.color_ramp.elements[1].color = (.95, .97, 1, 1); n.links.new(g.outputs[0], r.inputs[0]); n.links.new(r.outputs[0], n.nodes['Background'].inputs[0]); n.nodes['Background'].inputs[1].default_value = .75
    S.render.engine = 'CYCLES'; S.cycles.device = 'CPU'; S.cycles.samples = 48; S.cycles.use_denoising = True; S.render.film_transparent = True; S.view_settings.view_transform = 'Standard'; S.render.resolution_x = 1024; S.render.resolution_y = 512; S.render.image_settings.file_format = 'PNG'; S.render.image_settings.color_mode = 'RGBA'; S.render.filepath = HERE + '/out/Card_' + kind + '.png'; bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=HERE + '/out/Card_' + kind + '.blend', compress=True)
for k in (sys.argv[1:] or ('Common', 'Uncommon', 'Rare', 'Legendary', 'OneOfAKind')): card(k)
