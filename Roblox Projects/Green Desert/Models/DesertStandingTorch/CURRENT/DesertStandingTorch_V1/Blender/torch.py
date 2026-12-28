"""Desert Standing Torch - builds every part, bakes one texture atlas, exports the game GLB, saves the .blend.
Units: metres, Z up, tip of the stake at Z = 0, front = -Y."""
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix, noise
random.seed(11)
OUT = '/tmp/work/torch/out/'
os.makedirs(OUT, exist_ok=True)
RES = int(sys.argv[1]) if len(sys.argv) > 1 else 512
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
TAU = math.tau
P = {}   # name -> object

# ------------------------------------------------------------------ helpers
def nz(*p, s=1.0, seed=0.0):
    return noise.noise(Vector(p) * s + Vector((seed, seed * 1.7, seed * 2.3)))

def newobj(name, verts, faces, mat, smooth=40, uv=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    pat = me.uv_layers.new(name='pat')
    if uv:
        for l in me.loops: pat.data[l.index].uv = uv[l.vertex_index]
    me.materials.append(mat)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = smooth > 0
    if smooth: me.set_sharp_from_angle(angle=math.radians(smooth))
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    return o

class Geo:
    """collects pieces that end up in one named object"""
    def __init__(self): self.v, self.f, self.uv = [], [], []
    def add(self, v, f, uv=None):
        n = len(self.v); self.v += [Vector(p) for p in v]
        self.f += [tuple(i + n for i in q) for q in f]
        self.uv += uv or [(0, 0)] * len(v)
    def make(self, name, mat, smooth=40):
        P[name] = newobj(name, self.v, self.f, mat, smooth, self.uv); return P[name]

def grid_faces(rows, cols, wrap=True, cap=True):
    f = []
    for j in range(rows - 1):
        for i in range(cols if wrap else cols - 1):
            a, b = j * cols + i, j * cols + (i + 1) % cols
            f.append((a, b, b + cols, a + cols))
    if cap and wrap:
        f.append(tuple(range(cols))[::-1]); f.append(tuple((rows - 1) * cols + i for i in range(cols)))
    return f

def lathe(prof, n, jit=0.0, seed=0, js=22, centre=(0, 0), tilt=(0, 0)):
    v = []
    for r, z in prof:
        for i in range(n):
            a = TAU * i / n
            x, y = math.cos(a), math.sin(a)
            k = r + jit * nz(x, y, z * 3, s=js / 10, seed=seed) if r > .001 else r
            v.append((centre[0] + x * k, centre[1] + y * k, z + x * r * tilt[0] + y * r * tilt[1]))
    return v, grid_faces(len(prof), n)

def sweep(path, section, closed=False, frame=None):
    """section(t, i) -> list of (side, out) offsets; frame(i) -> (pos, side, out)"""
    v = []; m = 0
    for i, p in enumerate(path):
        pos, side, out = frame(i)
        sec = section(i / max(1, len(path) - 1), i); m = len(sec)
        v += [pos + side * a + out * b for a, b in sec]
    f = grid_faces(len(path), m, True, not closed)
    if closed:
        n = len(path)
        f += [((n - 1) * m + i, (n - 1) * m + (i + 1) % m, (i + 1) % m, i) for i in range(m)]
    return v, f

def ringpoint(a, r, z): return Vector((math.cos(a) * r, math.sin(a) * r, z))
def outward(a): return Vector((math.cos(a), math.sin(a), 0))
def tangent(a): return Vector((-math.sin(a), math.cos(a), 0))
UP = Vector((0, 0, 1))

def bevrect(w, t, b):
    w, t = w / 2, t / 2
    return [(-w + b, -t), (w - b, -t), (w, -t + b), (w, t - b), (w - b, t), (-w + b, t), (-w, t - b), (-w, -t + b)]

def rivet(g, pos, out, r=.0075, h=.0055):
    out = out.normalized(); q = out.to_track_quat('Z', 'Y'); n = 7
    v = []
    for rr, hh in ((1.0, -.35), (1.0, .25), (.72, .8)):
        for i in range(n):
            a = TAU * i / n + pos.z * 40
            v.append(pos + q @ Vector((math.cos(a) * r * rr, math.sin(a) * r * rr, hh * h)))
    v.append(pos + out * h)
    f = grid_faces(3, n, True, False) + [(2 * n + i, 2 * n + (i + 1) % n, 3 * n) for i in range(n)]
    g.add(v, f)

# ------------------------------------------------------------------ procedural materials (baked later)
def hexl(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((v + .055) / 1.055) ** 2.4 if v > .04045 else v / 12.92 for v in c) + (1,)

class M:
    """small node-graph helper; every material ends in colour / rough / metal / normal sockets"""
    def __init__(self, name):
        self.m = bpy.data.materials.new(name); self.m.use_nodes = True
        self.nt = self.m.node_tree; self.nt.nodes.clear()
        self.tc = self.n('ShaderNodeTexCoord'); self.obj = self.tc.outputs['Object']
        self.geo = self.n('ShaderNodeNewGeometry')
    def n(self, t, **kw):
        x = self.nt.nodes.new(t)
        for k, v in kw.items(): setattr(x, k, v)
        return x
    def l(self, a, b): self.nt.links.new(a, b)
    def put(self, sock, v):
        if isinstance(v, bpy.types.NodeSocket): self.l(v, sock)
        else: sock.default_value = v
    def math(self, op, a, b=0.0, c=0.0, clamp=False):
        x = self.n('ShaderNodeMath', operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b, c)): self.put(x.inputs[i], v)
        return x.outputs[0]
    def scale(self, s, src=None):
        x = self.n('ShaderNodeMapping'); x.inputs['Scale'].default_value = s; self.l(src or self.obj, x.inputs[0]); return x.outputs[0]
    def noise(self, sc, det=5, rough=.6, vec=None, dist=0):
        x = self.n('ShaderNodeTexNoise'); self.l(vec or self.obj, x.inputs['Vector'])
        x.inputs['Scale'].default_value = sc; x.inputs['Detail'].default_value = det
        x.inputs['Roughness'].default_value = rough; x.inputs['Distortion'].default_value = dist
        return x.outputs['Fac'] if 'Fac' in x.outputs else x.outputs[0]
    def voro(self, sc, vec=None, feature='F1'):
        x = self.n('ShaderNodeTexVoronoi', feature=feature); self.l(vec or self.obj, x.inputs['Vector'])
        x.inputs['Scale'].default_value = sc; return x.outputs['Distance']
    def ramp(self, f, *stops):
        x = self.n('ShaderNodeValToRGB'); e = x.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for el, (p, c) in zip(e, stops):
            el.position = p; el.color = hexl(c) if isinstance(c, str) else (c, c, c, 1)
        self.l(f, x.inputs[0]); return x.outputs[0]
    def mix(self, f, a, b, mode='MIX'):
        x = self.n('ShaderNodeMix', data_type='RGBA', blend_type=mode)
        self.put(x.inputs[0], f)
        for i, v in ((6, a), (7, b)): self.put(x.inputs[i], hexl(v) if isinstance(v, str) else v)
        return x.outputs[2]
    def edge(self, rad, lo=.02, hi=.22):
        b = self.n('ShaderNodeBevel', samples=6); b.inputs['Radius'].default_value = rad
        d = self.n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); self.l(b.outputs[0], d.inputs[0]); self.l(self.geo.outputs['Normal'], d.inputs[1])
        k = self.math('SUBTRACT', 1.0, d.outputs['Value'])
        r = self.n('ShaderNodeMapRange'); self.l(k, r.inputs[0]); r.inputs[1].default_value = lo; r.inputs[2].default_value = hi
        return r.outputs[0]
    def cavity(self, dist):
        a = self.n('ShaderNodeAmbientOcclusion', samples=8); a.inputs['Distance'].default_value = dist
        return a.outputs['AO']
    def done(self, col, rough, metal, *bumps):
        nrm = None
        for h, st, di in bumps:
            b = self.n('ShaderNodeBump'); b.inputs['Strength'].default_value = st; b.inputs['Distance'].default_value = di
            self.l(h, b.inputs['Height'])
            if nrm: self.l(nrm, b.inputs['Normal'])
            nrm = b.outputs[0]
        p = self.n('ShaderNodeBsdfPrincipled'); o = self.n('ShaderNodeOutputMaterial')
        self.put(p.inputs['Base Color'], col); self.put(p.inputs['Roughness'], rough); self.put(p.inputs['Metallic'], metal)
        if nrm: self.l(nrm, p.inputs['Normal'])
        self.l(p.outputs[0], o.inputs[0])
        self.p, self.o, self.col, self.rough, self.metal = p, o, col, rough, metal
        MATS.append(self); return self.m
MATS = []

def wood():
    m = M('MAT_Wood_Aged')
    long = m.scale((34, 34, 1.5)); fib = m.noise(3.2, 8, .7, long, .5); fine = m.noise(11, 5, .65, long)
    crack = m.ramp(m.noise(1.5, 4, .55, m.scale((30, 30, .95)), 1.1), (.40, 1), (.455, 0), (.50, 0), (.54, 0))
    patch = m.noise(7, 4)
    c = m.ramp(fib, (.25, '3A2012'), (.45, '6E4021'), (.62, '95602F'), (.8, 'B98448'))
    c = m.mix(m.ramp(patch, (.42, 0), (.7, .75)), c, m.mix(.5, c, '3B2417'))
    c = m.mix(m.ramp(fine, (.55, 0), (.75, .5)), c, 'C79A62')
    c = m.mix(m.math('MULTIPLY', m.edge(.006, .01, .12), .55), c, 'D0A26A')
    c = m.mix(crack, c, '1A0D07')
    h = m.math('SUBTRACT', m.math('ADD', fib, m.math('MULTIPLY', fine, .35)), m.math('MULTIPLY', crack, 1.3))
    return m.done(c, m.ramp(fib, (.3, .92), (.75, .72)), 0.0, (h, .9, .0045))

def iron():
    m = M('MAT_Iron_Forged')
    big, mid, pit = m.noise(16, 6, .65), m.noise(60, 5, .6), m.voro(120)
    ham = m.voro(42)
    c = m.ramp(mid, (.3, '322E2C'), (.55, '4D4744'), (.75, '6A635D'))
    rust = m.ramp(big, (.5, 0), (.64, .85))
    c = m.mix(rust, c, m.ramp(mid, (.35, '4E2C1C'), (.65, '85502B')))
    e = m.math('MULTIPLY', m.edge(.004, .03, .3), m.ramp(mid, (.3, .35), (.6, 1)))
    c = m.mix(e, c, 'B5AA9C')
    pits = m.ramp(pit, (.10, 1), (.26, 0))
    c = m.mix(m.math('MULTIPLY', pits, .6), c, '120F0E')
    r = m.math('ADD', m.math('MULTIPLY', rust, .28), m.ramp(mid, (.3, .62), (.7, .46)))
    r = m.math('SUBTRACT', r, m.math('MULTIPLY', e, .12))
    met = m.math('SUBTRACT', .70, m.math('MULTIPLY', rust, .50))
    h = m.math('SUBTRACT', m.math('ADD', m.math('MULTIPLY', ham, .9), m.math('MULTIPLY', mid, .35)), m.math('MULTIPLY', pits, .5))
    return m.done(c, r, met, (h, .75, .0032))

def weave(m, sc):
    uv = m.n('ShaderNodeUVMap', uv_map='pat').outputs[0]
    sp = m.n('ShaderNodeSeparateXYZ'); m.l(uv, sp.inputs[0])
    a = m.math('SINE', m.math('MULTIPLY', sp.outputs[0], sc * TAU)); b = m.math('SINE', m.math('MULTIPLY', sp.outputs[1], sc * TAU))
    return m.math('MULTIPLY', a, b), sp

def cloth_rust():
    """rust-red desert textile: stepped concentric diamonds, border bars, worn dye. pat uv is in units of the strip width"""
    m = M('MAT_Cloth_Rust')
    w, sp = weave(m, 44); u, v = sp.outputs[0], sp.outputs[1]
    wob = m.math('MULTIPLY', m.math('SUBTRACT', m.noise(26, 3), .5), .035)
    st = lambda x: m.math('DIVIDE', m.math('FLOOR', m.math('MULTIPLY', x, 26)), 26)
    au = m.math('ABSOLUTE', m.math('SUBTRACT', st(m.math('ADD', u, wob)), .5))
    fv = m.math('ABSOLUTE', m.math('SUBTRACT', m.math('FRACT', m.math('DIVIDE', st(v), 1.05)), .5))
    d = m.math('ADD', au, m.math('MULTIPLY', fv, 1.0))
    ring = m.math('LESS_THAN', m.math('FRACT', m.math('MULTIPLY', d, 5.2)), .36)
    inside = m.math('LESS_THAN', au, .40)
    edgebar = m.math('MULTIPLY', m.math('GREATER_THAN', au, .43), m.math('LESS_THAN', au, .47))
    pat = m.math('MAXIMUM', m.math('MULTIPLY', ring, inside), edgebar)
    worn = m.ramp(m.noise(30, 6, .7), (.36, 0), (.5, 1))
    dye = m.noise(9, 5, .6)
    red = m.ramp(dye, (.3, '561C16'), (.55, '863227'), (.8, 'A04C38'))
    sand = m.ramp(dye, (.3, 'B08A58'), (.7, 'D9B981'))
    c = m.mix(m.math('MULTIPLY', pat, worn), red, sand)
    c = m.mix(m.ramp(m.noise(14, 6, .7), (.56, 0), (.72, .6)), c, 'B58E60')
    c = m.mix(m.math('MULTIPLY', m.edge(.004, .02, .25), .5), c, 'D8BC8C')
    h = m.math('ADD', m.math('MULTIPLY', w, .3), m.math('ADD', m.noise(24, 4), m.math('MULTIPLY', pat, .25)))
    return m.done(c, .93, 0.0, (h, .55, .0022))

def cloth_sand():
    m = M('MAT_Cloth_Dusty')
    f = m.noise(20, 6, .65); lines = m.noise(6, 4, .6, m.scale((10, 10, 60)))
    c = m.ramp(f, (.25, '6E5236'), (.5, 'A98457'), (.75, 'CFAE79'))
    c = m.mix(m.math('MULTIPLY', m.ramp(lines, (.5, 0), (.65, 1)), .45), c, '7E3A26')
    c = m.mix(m.math('MULTIPLY', m.edge(.005, .02, .25), .5), c, 'E0C594')
    return m.done(c, .95, 0.0, (m.math('ADD', f, m.math('MULTIPLY', lines, .8)), .7, .003))

def rope():
    m = M('MAT_Rope')
    uv = m.n('ShaderNodeUVMap', uv_map='pat').outputs[0]
    f = m.noise(9, 4, .6, m.scale((1, 5, 1), uv)); g = m.noise(40, 4)
    c = m.ramp(f, (.28, '5A4026'), (.5, '9C7746'), (.75, 'CDA96E'))
    c = m.mix(m.ramp(g, (.55, 0), (.7, .5)), c, '6B4C2C')
    return m.done(c, .95, 0.0, (m.math('ADD', f, m.math('MULTIPLY', g, .4)), .8, .0025))

def leather():
    m = M('MAT_Leather')
    f, v = m.noise(22, 6, .65), m.voro(170)
    c = m.ramp(f, (.3, '24140C'), (.55, '442817'), (.8, '6B4427'))
    c = m.mix(m.math('MULTIPLY', m.edge(.004, .02, .25), .7), c, '94683F')
    return m.done(c, m.ramp(f, (.3, .6), (.7, .8)), 0.0, (m.math('ADD', f, m.math('MULTIPLY', v, .5)), .6, .002))

def coal():
    m = M('MAT_Coal')
    f = m.noise(45, 6, .7); hot = m.ramp(m.noise(28, 5, .6, dist=.6), (.5, 0), (.6, 1))
    c = m.mix(hot, m.ramp(f, (.3, '0D0A09'), (.7, '2E2623')), m.ramp(f, (.35, 'C93A08'), (.65, 'FFA02E')))
    return m.done(c, .95, 0.0, (f, .9, .006))

WOOD, IRON, RUST, DUSTY, ROPE, LEATHER, COAL = wood(), iron(), cloth_rust(), cloth_sand(), rope(), leather(), coal()

# ------------------------------------------------------------------ 1-2 post and stake
def axis(z):  # a whisper of natural bend, zero at both ends
    k = math.sin(max(0, min(1, (z - .3) / 1.2)) * math.pi)
    return .004 * k * math.sin(z * 5), .0035 * k * math.cos(z * 4)
def post_r(z):
    if z < 1.24: return .0430 + .0025 * math.sin(z * 7) + (.003 if z < .4 else 0)
    t = min(1, (z - 1.24) / .25); return .0455 + .0245 * t * t * (3 - 2 * t)

def build_post():
    g = Geo(); n = 16; rows = 34; v = []
    groove = [.0032 * nz(i * 1.9, 3.1, 0) + (-.0042 if i in (2, 7, 12) else 0) for i in range(n)]
    for j in range(rows):
        z = .285 + (1.50 - .285) * j / (rows - 1); cx, cy = axis(z)
        for i in range(n):
            a = TAU * i / n + .05 * nz(i, z * 6, 1)
            r = post_r(z) + groove[i] * (1 + .8 * nz(i * 3, z * 3.2, 5)) + .0026 * nz(math.cos(a) * 2, math.sin(a) * 2, z * 9)
            v.append((cx + math.cos(a) * r, cy + math.sin(a) * r, z))
    g.add(v, grid_faces(rows, n));
    # raised splinters along the grain
    for k in range(9):
        a, z0, L = random.uniform(0, TAU), random.uniform(.42, 1.08), random.uniform(.05, .12)
        cx, cy = axis(z0); r = post_r(z0) - .001; w = random.uniform(.004, .007); o = outward(a); t = tangent(a); c = Vector((cx, cy, 0))
        base = [c + o * r - t * w + UP * z0, c + o * r + t * w + UP * z0, c + o * r + t * w * .3 + UP * (z0 + L), c + o * r - t * w * .3 + UP * (z0 + L)]
        top = [c + o * (r + .0045) + UP * (z0 + L * .12), c + o * (r + .0022) + UP * (z0 + L * .9)]
        g.add(base + top, [(0, 1, 4), (1, 2, 5, 4), (2, 3, 5), (3, 0, 4, 5)])
    g.make('Torch_Wood_Post', WOOD, 50)

def build_stake():
    g = Geo(); n = 8; v = []; rows = [0, .03, .075, .13, .19, .25, .32]
    for z in rows:
        r = .0022 + .0408 * (z / .32) ** .82 * 1.10
        for i in range(n):
            a = TAU * i / n + .2
            k = r * (1 + .10 * nz(i * 2.3, z * 14, 2) + (.05 if i % 2 else -.03))
            v.append((math.cos(a) * k, math.sin(a) * k, z))
    g.add(v, grid_faces(len(rows), n)); g.make('Torch_Ground_Stake', WOOD, 25)

# ------------------------------------------------------------------ 3, 6 iron
bands, rivs = Geo(), Geo()
def band(z, h, r, double=True, n=22, rv=5, seed=0, tilt=(0, 0), turn=0.0, lip=.0055):
    c = axis(z); q = h / 2; e = min(.016, h * .24)
    prof = [(r - .012, z - q), (r + lip * .5, z - q), (r + lip, z - q + .003), (r + lip, z - q + e - .002), (r, z - q + e + .001),
            (r, z + q - e - .001), (r + lip, z + q - e + .002), (r + lip, z + q - .003), (r + lip * .5, z + q), (r - .012, z + q)] if double else \
           [(r - .012, z - q), (r + .001, z - q), (r + .004, z - q + .003), (r + .004, z + q - .003), (r + .001, z + q), (r - .012, z + q)]
    v, f = lathe(prof, n, .0035, seed, 26, c, tilt); bands.add(v, f)
    for k in range(rv):
        a = turn + TAU * k / rv + random.uniform(-.07, .07); rr = r + (.0012 if double else .004)
        rivet(rivs, Vector((c[0], c[1], 0)) + ringpoint(a, rr, z + rr * (math.cos(a) * tilt[0] + math.sin(a) * tilt[1])), outward(a), random.uniform(.0066, .0082))

def build_bands():
    band(.345, .100, .0560, True, 24, 6, 1, turn=.25, lip=.0090)                 # the heavy collar over the stake
    band(.735, .092, .0525, True, 22, 5, 2, (.03, -.02), turn=.9, lip=.0070)
    band(1.030, .066, .0515, True, 22, 5, 3, (-.04, .02), turn=.2)
    band(1.172, .070, .0525, True, 22, 5, 4, (.03, .05), turn=1.4)
    # forged sleeve: torn iron plates hugging the stake below the collar
    n = 32; v = [];
    low = [.145 + .055 * abs(nz(i * .9, 4.4, 0)) * 2 + (.045 if i % 8 in (0, 1) else 0) for i in range(n)]
    for lay in (0, 1):
        for j in range(5):
            for i in range(n):
                a = TAU * i / n; z = .312 + (low[i] - .312) * j / 4
                r = .0022 + .0408 * (z / .32) ** .82 * 1.10 + (.0068 if lay == 0 else -.001) + (.0016 * nz(i * .7, z * 30, 7) if lay == 0 else 0)
                v.append((math.cos(a) * r, math.sin(a) * r, z))
    f = grid_faces(5, n, True, False) + [tuple(x + 5 * n for x in q[::-1]) for q in grid_faces(5, n, True, False)]
    f += [(4 * n + i, 4 * n + (i + 1) % n, 9 * n + (i + 1) % n, 9 * n + i) for i in range(n)]
    bands.add(v, f)
    for k in range(8):
        a = TAU * k / 8 + .3; z = .262 + .02 * (k % 2); r = .0022 + .0408 * (z / .32) ** .82 * 1.10 + .0068
        rivet(rivs, ringpoint(a, r, z), outward(a) + UP * -.12, .0058)

def cage_r(z):  # basket flare
    t = max(0, min(1, (z - 1.505) / .22)); return .116 + .064 * t ** .8
NB = 8
def build_cage():
    g = Geo()
    # dish that seats the basket on the post
    v, f = lathe([(.05, 1.462), (.064, 1.462), (.068, 1.472), (.066, 1.484), (.085, 1.492), (.112, 1.500), (.124, 1.506), (.126, 1.518), (.118, 1.522), (.03, 1.514)], 28, .004, 8, 26)
    g.add(v, f)
    # three hammered hoops
    for z, h, th, sd in ((1.534, .030, .012, 1), (1.594, .042, .013, 2), (1.694, .048, .014, 3)):
        n = 32
        def fr(i, z=z, sd=sd):
            a = TAU * i / n; r = cage_r(z) + .0035 * nz(math.cos(a) * 2, math.sin(a) * 2, z * 9, seed=sd)
            return ringpoint(a, r, z + .0035 * nz(math.cos(a) * 1.5, math.sin(a) * 1.5, z * 5, seed=sd + 4)), UP + outward(a) * .22, outward(a)
        v, f = sweep(range(n), lambda t, i: bevrect(h, th, .0028), True, fr); g.add(v, f)
    # vertical straps, riveted outside the hoops
    zs = [1.500, 1.522, 1.538, 1.565, 1.592, 1.625, 1.660, 1.692, 1.722]
    sp = Geo()
    for b in range(NB):
        a0 = TAU * b / NB - math.pi / 2; lean = random.uniform(-.012, .012); w = random.uniform(.037, .042)
        def fr(i):
            z = zs[i]; a = a0 + lean * i / 8
            return ringpoint(a, cage_r(z) + .0115 + .0012 * nz(b * 3, z * 20, 1), z), tangent(a), outward(a) - UP * .24
        v, f = sweep(zs, lambda t, i: bevrect(w * (1 + .10 * nz(b * 5, i * 1.3, 2)), .0095, .0025), False, fr); g.add(v, f)
        for z in (1.592, 1.692):
            a = a0 + lean * .7; rivet(rivs, ringpoint(a, cage_r(z) + .0163, z), outward(a) - UP * .24, .0108, .0090)
        if b % 2 == 0: rivet(rivs, ringpoint(a0, cage_r(1.538) + .0160, 1.538), outward(a0) - UP * .2, .0065)
        # spear point: shouldered, four-sided, slightly bent
        a = a0 + lean; H = random.uniform(.106, .124); W = random.uniform(.0275, .0310)
        o, t = outward(a), tangent(a); base = ringpoint(a, cage_r(1.722) + .0115, 1.718); d = (UP + o * random.uniform(.10, .22) + t * random.uniform(-.07, .07)).normalized()
        out = (o - d * o.dot(d)).normalized(); v = []
        secs = ((0, w * .48, .0052), (.08, w * .44, .0055), (.16, W * .98, .0085), (.26, W, .0125), (.62, W * .56, .0090), (.90, W * .16, .003), (1, .0008, .0008))
        for k, sw, so in secs:
            c = base + d * H * k
            v += [c - t * sw, c + out * so * -1 , c + t * sw, c + out * so]
        sp.add(v, grid_faces(len(secs), 4))
    # inner ring of bars closing the floor
    for b in range(4):
        a = math.pi * b / 4 + .2; c = [ringpoint(a, x, 1.524) for x in (-.115, 0, .115)]
        v, f = sweep(c, lambda t, i: bevrect(.012, .008, .002), False, lambda i: (c[i], tangent(a), UP)); g.add(v, f)
    g.make('Torch_Iron_Cage', IRON, 35); sp.make('Torch_Iron_Spikes', IRON, 22)

def build_coals():
    g = Geo()
    for k in range(13):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
        r = 0 if k == 0 else (.045 if k < 5 else .083); a = k * 2.399
        c = ringpoint(a, r, 1.548 + (.018 if k < 5 else 0)); s = random.uniform(.024, .032)
        v = [c + Vector((p.co.x * s * 1.15, p.co.y * s, p.co.z * s * .85)) * (1 + .3 * nz(*(p.co * 1.7), seed=k)) for p in bm.verts]
        g.add(v, [tuple(x.index for x in f.verts) for f in bm.faces]); bm.free()
    g.make('Torch_Coals', COAL, 0)

# ------------------------------------------------------------------ 4-5 cloth, leather, rope
def helix(g, z0, z1, turns, r_of, width, thick, a0=0.0, seg=22, lump=.002, seed=0, rowsec=None, tail=.25):
    n = int(seg * turns) + 1
    def fr(i):
        t = i / (n - 1); a = a0 + TAU * turns * t; z = z0 + (z1 - z0) * t; cx, cy = axis(z)
        r = r_of(z, t, a) + lump * nz(math.cos(a) * 3, math.sin(a) * 3, z * 25, seed=seed)
        return Vector((cx, cy, 0)) + ringpoint(a, r, z + .004 * nz(a * .9, seed, 0)), UP, outward(a)
    def sec(t, i):
        k = min(1, min(t, 1 - t) / tail * 2 + .35); w = width * k * (1 + .25 * nz(i * .35, seed * 3, 1))
        return [(-w / 2, -thick * .4), (w / 2, -thick * .4), (w * .46, thick * .25), (w * .2, thick * .55), (-.1 * w, thick * .36), (-w * .3, thick * .6), (-w * .48, thick * .2)][:7] if width > .02 else [(-w / 2, -thick * .4), (w / 2, -thick * .4), (w * .42, thick * .5), (-w * .42, thick * .5)]
    v, f = sweep(range(n), sec, False, fr)
    L = TAU * .06 * turns
    g.add(v, f, [(j / 9 * .5, L * i / (n - 1) * 6) for i in range(n) for j in range(len(v) // n)])

def build_wraps():
    g = Geo()
    # under-sleeve so no gap shows, then overlapping strips
    prof = [(post_r(z) + .004 + .003 * math.sin(z * 160), z) for z in [1.215 + .0215 * i for i in range(12)]]
    v, f = lathe([(prof[0][0] - .008, prof[0][1])] + prof + [(prof[-1][0] - .008, prof[-1][1])], 20, .004, 3); g.add(v, f)
    helix(g, 1.225, 1.330, 2.4, lambda z, t, a: post_r(z) + .0095, .052, .011, .4, 20, .004, 1)
    helix(g, 1.400, 1.300, 2.1, lambda z, t, a: post_r(z) + .0125, .046, .011, 2.2, 20, .004, 2)
    helix(g, 1.380, 1.452, 1.7, lambda z, t, a: post_r(z) + .0115, .044, .011, 4.0, 20, .004, 3)
    helix(g, .415, .452, 1.8, lambda z, t, a: post_r(z) + .0065, .026, .009, 1.0, 20, .003, 4)     # small rag above the collar
    g.make('Torch_Cloth_Wrap', DUSTY, 60)
    s = Geo()
    helix(s, 1.262, 1.300, 1.15, lambda z, t, a: post_r(z) + .0190, .013, .006, 2.4, 20, .001, 5, tail=.02)
    helix(s, 1.345, 1.315, 1.15, lambda z, t, a: post_r(z) + .0195, .012, .006, 3.6, 20, .001, 6, tail=.02)
    helix(s, .900, .925, 2.2, lambda z, t, a: post_r(z) + .0040, .014, .006, .5, 16, .001, 7, tail=.05)
    # leather tails with a knot
    for a, z, L in ((4.02, 1.285, .13), (4.20, 1.283, .10), (4.55, .912, .085)):
        n = 7; r0 = post_r(z) + (.022 if z > 1.2 else .008)
        pts = [ringpoint(a + .10 * math.sin(i * .9) * i / n, r0 + .004 * math.sin(i * 1.3), z - L * i / (n - 1)) for i in range(n)]
        v, f = sweep(pts, lambda t, i: bevrect(.0095 * (1 - .45 * t), .0036, .001), False, lambda i: (pts[i], tangent(a), outward(a))); s.add(v, f)
    for a, z, k in ((4.11, 1.288, .020), (4.55, .914, .008)):
        v, f = lathe([(.002, -.008), (.0085, -.005), (.0105, 0), (.0085, .005), (.002, .008)], 9)
        c = ringpoint(a, post_r(z) + k + .003, z); s.add([c + Vector(p) for p in v], f)
    s.make('Torch_Leather_Straps', LEATHER, 45)

def strip(g, a0, width, z_top, length, r0, cols, rows, seed, folds, swing=0.0, torn=.10, rake=.0):
    """a hanging strip: gathered under the rope, opening into folds, torn along the bottom"""
    ends = [length * (1 - torn * (.5 + .9 * nz(i * .83, seed * 5.1, 0)) - (torn * 1.1 if (i * 7 + seed) % 5 == 0 else 0) - rake * i / (cols - 1)) for i in range(cols)]
    front, uv = [], []
    for j in range(rows):
        t = j / (rows - 1)
        for i in range(cols):
            u = i / (cols - 1); L = ends[i] * t if t > .8 else length * .8 * t / .8 * 1.0
            if t > .8: L = length * .8 * (1 - (t - .8) / .2) + ends[i] * (t - .8) / .2
            L = max(L, length * .8 * min(1, t / .8))
            spread = .42 + .58 * min(1, t * 2.6) ** .7
            s = (u - .5) * width * spread * (1 - .12 * t)
            fold = math.sin(u * folds * TAU + seed + t * 1.1) * (.009 + .008 * t) * (1.25 - .35 * t) + .006 * nz(u * 3, t * 4, seed)
            r = r0 + fold + .012 * math.sin(min(1, t * 1.6) * math.pi) * .6 + .010 * t
            a = a0 + swing * t; o, tn = outward(a), tangent(a)
            wrapk = s * s / (2 * .095)                                   # curls round the post
            z = z_top - L + (.010 * nz(u * 7, t * 9, seed) if t > .75 else 0)
            front.append(o * (r - wrapk * .75) + tn * s + UP * z); uv.append((u, L / width))
    n = len(front); th = .0022; back = []
    for j in range(rows):
        for i in range(cols):
            p = front[j * cols + i]
            du = front[j * cols + min(cols - 1, i + 1)] - front[j * cols + max(0, i - 1)]
            dv = front[min(rows - 1, j + 1) * cols + i] - front[max(0, j - 1) * cols + i]
            nn = du.cross(dv); nn = nn.normalized() if nn.length > 1e-9 else outward(a0)
            back.append(p + nn * (th if nn.dot(outward(a0)) < 0 else -th))
    q = grid_faces(rows, cols, False, False)
    f = q + [tuple(x + n for x in y[::-1]) for y in q]
    rim = [i for i in range(cols)] + [j * cols + cols - 1 for j in range(1, rows)] + [(rows - 1) * cols + i for i in range(cols - 2, -1, -1)] + [j * cols for j in range(rows - 2, 0, -1)]
    f += [(rim[k], rim[(k + 1) % len(rim)], rim[(k + 1) % len(rim)] + n, rim[k] + n) for k in range(len(rim))]
    g.add(front + back, f, uv + uv)
    # loose threads
    for k in range(5):
        i = random.randrange(cols); p = front[(rows - 1) * cols + i]; L = random.uniform(.02, .05)
        tn = tangent(a0); w = .0016
        g.add([p - tn * w + UP * .004, p + tn * w + UP * .004, p + tn * random.uniform(-.01, .01) - UP * L, p + outward(a0) * .002 + UP * .004], [(0, 1, 2), (1, 3, 2), (3, 0, 2), (0, 3, 1)], [(.05, .05)] * 4)

def build_hanging():
    g = Geo()
    strip(g, -.80, .215, 1.468, .660, .093, 16, 22, 1, 2.3, .16, .11, .20)      # the long patterned strip, front right
    strip(g, .55, .150, 1.462, .430, .092, 11, 15, 4, 1.7, -.06, .15, -.12)     # shorter, tucked behind it
    strip(g, 2.45, .130, 1.458, .330, .092, 10, 13, 7, 1.6, .05, .16, .10)      # back
    g.make('Torch_Cloth_Hanging', RUST, 75)

def build_rope():
    g = Geo()
    def coil(z0, z1, turns, r_of, rad, a0, seed, seg=22, sag=0.0):
        n = int(turns * seg) + 1
        def fr(i):
            t = i / (n - 1); a = a0 + TAU * turns * t; z = z0 + (z1 - z0) * t; cx, cy = axis(z)
            return Vector((cx, cy, 0)) + ringpoint(a, r_of(z) + .0022 * nz(a * .8, seed, 0), z + .0045 * nz(a * .7, seed, 3) - sag * max(0, math.cos(a + .8))), UP, outward(a)
        def sec(t, i):   # three twisted strands
            tw = i * .62
            return [(math.cos(b + tw) * rad * (1.2 if k % 2 else .74), math.sin(b + tw) * rad * (1.2 if k % 2 else .74)) for k, b in enumerate([TAU * k / 6 for k in range(6)])]
        v, f = sweep(range(n), sec, False, fr)
        g.add(v, f, [(((j / 6 * 3) % 1), i * .12) for i in range(n) for j in range(6)])
    coil(1.424, 1.474, 3.6, lambda z: post_r(z) + .030, .0088, 0.0, 1)
    coil(1.440, 1.400, 1.35, lambda z: post_r(z) + .036, .0082, 2.6, 2, sag=.016)
    coil(.462, .482, 2.0, lambda z: post_r(z) + .0065, .0062, .6, 3, 18)
    coil(.795, .812, 2.0, lambda z: post_r(z) + .0060, .0058, 2.0, 4, 18)
    # knot and frayed ends hanging over the cloth
    for a, z, L, s in ((-1.18, 1.435, .150, 1), (-1.02, 1.432, .110, -1)):
        n = 11; pts = [ringpoint(a + s * .13 * math.sin(i / n * 2.2), .108 + .006 * math.sin(i * .8) + .004 * i / n, z - L * i / (n - 1)) for i in range(n)]
        def sec(t, i): return [(math.cos(TAU * k / 9 + i * .7) * .0072 * (1.14 if k % 3 == 1 else .8), math.sin(TAU * k / 9 + i * .7) * .0072 * (1.14 if k % 3 == 1 else .8)) for k in range(9)]
        v, f = sweep(pts, sec, False, lambda i: (pts[i], tangent(a), outward(a))); g.add(v, f, [((j / 9 * 3) % 1, i * .12) for i in range(n) for j in range(9)])
        for k in range(6):
            p = pts[-1]; b = TAU * k / 6; d = Vector((math.cos(b) * .009, math.sin(b) * .009, -random.uniform(.018, .032)))
            q = p + Vector((math.cos(b) * .004, math.sin(b) * .004, 0)); t = tangent(b) * .0018
            g.add([q - t, q + t, q + d, q + Vector((0, 0, .004))], [(0, 1, 2), (1, 3, 2), (3, 0, 2), (0, 3, 1)], [(.2, .1)] * 4)
    c = ringpoint(-1.10, .108, 1.440); o, t = outward(-1.10), tangent(-1.10)
    for rx, ry, rot, off in ((.021, .013, .6, .002), (.020, .012, -.7, .007), (.011, .016, 0, .010)):
        n = 14; ax, ay = t * math.cos(rot) + UP * math.sin(rot), UP * math.cos(rot) - t * math.sin(rot)
        pts = [c + o * (off + .004 * math.sin(2 * TAU * i / n)) + ax * rx * math.cos(TAU * i / n) + ay * ry * math.sin(TAU * i / n) for i in range(n)]
        def kf(i):
            d = (pts[(i + 1) % n] - pts[i - 1]).normalized(); return pts[i], o, d.cross(o).normalized()
        v, f = sweep(pts, lambda tt, i: [(math.cos(TAU * k / 6 + i * .9) * .0085 * (1.15 if k % 2 else .8), math.sin(TAU * k / 6 + i * .9) * .0085 * (1.15 if k % 2 else .8)) for k in range(6)], True, kf)
        g.add(v, f, [((j / 2) % 1, i * .12) for i in range(n) for j in range(6)])
    g.make('Torch_Rope', ROPE, 60)

build_post(); build_stake(); build_bands(); build_cage(); build_coals(); build_wraps(); build_hanging(); build_rope()
bands.make('Torch_Iron_Bands', IRON, 35); rivs.make('Torch_Rivets', IRON, 50)
tris = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
print('TRIS', {k: tris(o) for k, o in P.items()}, 'TOTAL', sum(map(tris, P.values())))

# ------------------------------------------------------------------ atlas: join, unwrap, bake, split back into the named parts
names = list(P)
for idx, k in enumerate(names):
    at = P[k].data.attributes.new('part', 'INT', 'FACE')
    at.data.foreach_set('value', [idx] * len(P[k].data.polygons))
    P[k].data.uv_layers.new(name='atlas')
bpy.ops.object.select_all(action='DESELECT')
for o in P.values(): o.select_set(True)
J = P['Torch_Wood_Post']; bpy.context.view_layer.objects.active = J
bpy.ops.object.join()
J.name = 'joined'; J.data.uv_layers.active = J.data.uv_layers['atlas']; J.data.uv_layers['atlas'].active_render = True
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0016, area_weight=.2, scale_to_bounds=False)
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(margin=.0016, rotate=True, shape_method='CONCAVE' if RES > 600 else 'AABB')
bpy.ops.object.mode_set(mode='OBJECT')

S.render.engine = 'CYCLES'; S.cycles.device = 'CPU'
S.render.bake.margin = 6; S.render.bake.use_clear = True
imgs = {}
def bake(tag, setup, typ, samples, cs='sRGB'):
    im = bpy.data.images.new('Torch_' + tag, RES, RES, alpha=False, float_buffer=False)
    im.colorspace_settings.name = cs; imgs[tag] = im
    for h in MATS:
        t = h.nt.nodes.get('BAKE') or h.n('ShaderNodeTexImage', name='BAKE'); t.image = im; h.nt.nodes.active = t
        setup(h)
    S.cycles.samples = samples
    bpy.ops.object.select_all(action='DESELECT'); J.select_set(True); bpy.context.view_layer.objects.active = J
    bpy.ops.object.bake(type=typ)
    im.filepath_raw = OUT + 'Torch_%s.png' % tag; im.file_format = 'PNG'; im.save(); print('baked', tag, flush=True)
def emit(sock):
    def f(h):
        e = h.nt.nodes.get('EMIT') or h.n('ShaderNodeEmission', name='EMIT')
        for l in list(e.inputs['Color'].links): h.nt.links.remove(l)
        v = getattr(h, sock)
        if isinstance(v, bpy.types.NodeSocket): h.l(v, e.inputs['Color'])
        else: e.inputs['Color'].default_value = (v, v, v, 1)
        h.l(e.outputs[0], h.o.inputs[0])
    return f
def surf(h): h.l(h.p.outputs[0], h.o.inputs[0])
bake('Color', emit('col'), 'EMIT', 8)
bake('Roughness', emit('rough'), 'EMIT', 4, 'Non-Color')
bake('Metalness', emit('metal'), 'EMIT', 4, 'Non-Color')
bake('Normal', surf, 'NORMAL', 8, 'Non-Color')
S.world = bpy.data.worlds.new('w'); bake('AO', surf, 'AO', 48, 'Non-Color')

import numpy as np
def px(im): a = np.empty(RES * RES * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(-1, 4)
c, ao = px(imgs['Color']), px(imgs['AO'])[:, :1]
c[:, :3] *= .42 + .58 * np.clip(ao * 1.12, 0, 1) ** .9
imgs['Color'].pixels.foreach_set(c.ravel()); imgs['Color'].update(); imgs['Color'].save()

# final game material
G = bpy.data.materials.new('MAT_Torch_Baked'); G.use_nodes = True; nt = G.node_tree; b = nt.nodes['Principled BSDF']
def tex(tag):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = imgs[tag]; return t.outputs[0]
nt.links.new(tex('Color'), b.inputs['Base Color'])
nt.links.new(tex('Roughness'), b.inputs['Roughness']); nt.links.new(tex('Metalness'), b.inputs['Metallic'])
nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tex('Normal'), nm.inputs['Color']); nt.links.new(nm.outputs[0], b.inputs['Normal'])
COALMAT = G.copy(); COALMAT.name = 'MAT_Coal_Hot'; nb = COALMAT.node_tree.nodes['Principled BSDF']
src = nb.inputs['Base Color'].links[0].from_socket; COALMAT.node_tree.links.new(src, nb.inputs['Emission Color']); nb.inputs['Emission Strength'].default_value = 2.2

ids = np.empty(len(J.data.polygons), np.int32); J.data.attributes['part'].data.foreach_get('value', ids)
for idx, k in enumerate(names):
    me = J.data.copy(); me.name = k; o = bpy.data.objects.new(k, me); S.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if ids[f.index] != idx], context='FACES');
    for f in bm.faces: f.material_index = 0
    bm.to_mesh(me); bm.free()
    me.materials.clear(); me.materials.append(COALMAT if k == 'Torch_Coals' else G)
    me.uv_layers.remove(me.uv_layers['pat']); me.attributes.remove(me.attributes['part']); P[k] = o
bpy.data.objects.remove(J)
for h in MATS: h.m.use_fake_user = True     # keep the editable procedural materials in the file

# ------------------------------------------------------------------ export: four meshes for Roblox (1 m = 1 unit)
groups = {'TorchWood': ['Torch_Wood_Post', 'Torch_Ground_Stake'], 'TorchIron': ['Torch_Iron_Cage', 'Torch_Iron_Spikes', 'Torch_Iron_Bands', 'Torch_Rivets'],
          'TorchCloth': ['Torch_Cloth_Wrap', 'Torch_Cloth_Hanging', 'Torch_Leather_Straps', 'Torch_Rope'], 'TorchCoals': ['Torch_Coals']}
tmp = []
for gname, parts in groups.items():
    cs = []
    for k in parts:
        o = P[k].copy(); o.data = P[k].data.copy(); S.collection.objects.link(o); cs.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in cs: o.select_set(True)
    bpy.context.view_layer.objects.active = cs[0]
    if len(cs) > 1: bpy.ops.object.join()
    cs[0].name = gname; cs[0].data.name = gname; tmp.append(cs[0])
    lo = [min(v.co[i] for v in cs[0].data.vertices) for i in range(3)]; hi = [max(v.co[i] for v in cs[0].data.vertices) for i in range(3)]
    print('GROUP', gname, tris(cs[0]), 'centre', [round((a + b) / 2, 4) for a, b in zip(lo, hi)], 'size', [round(b - a, 4) for a, b in zip(lo, hi)])
bpy.ops.object.select_all(action='DESELECT')
for o in tmp: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT + 'DesertTorch.glb', use_selection=True, export_format='GLB', export_materials='PLACEHOLDER', export_apply=True)
for o in tmp: bpy.data.objects.remove(o)
for i in imgs.values(): i.pack()
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'DesertTorch.blend')
print('OK')
