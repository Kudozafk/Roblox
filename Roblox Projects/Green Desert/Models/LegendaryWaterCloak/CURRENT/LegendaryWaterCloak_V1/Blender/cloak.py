"""The Legendary Water Cloak (2027-01-01, owner's board). Sized for a classic torso 2 x 2 x 1 whose middle is the origin of its UPPER part
(1.6 high): top of the shoulders z=.8, feet z=-3.6. Front = -Y, Z up. Skinned to a flat rig: cape C<col>_<row>, front panels L/R<col>_<row>."""
import os, sys
from kit import *
import kit
from math import *
S = kit.S
NC, NR, FR = 9, 7, 6      # cape columns and rows, rows of the front panels
def sm(x): x = max(0., min(1., x)); return x * x * (3 - 2 * x)
def lerp(a, b, t): return a + (b - a) * t
# ------------------------------------------------------------------ shapes
def hem(u): return 4.05 + .20 * sin(u * 9.3 + .8) + .10 * sin(u * 21 + 2) + .10 * u * u
def cape(u, v, off=0., raw=False):
    """u -1..1 from one shoulder round the back to the other, v 0..1 down"""
    fi = radians(lerp(104, 66, sm(v * 4.2))) * u
    rx = 1.20 + .22 * sm(v * 5) + 1.12 * v ** 1.6; rz = .56 + .14 * sm(v * 5) + .98 * v ** 1.35
    c = max(0., cos(fi)) ** .62 if cos(fi) > 0 else -abs(cos(fi))
    x, y = rx * sin(fi), rz * c
    z = .86 - .10 * abs(u) ** 2.5 - hem(u) * (v if v < 1 else v) + .05 * sm(1 - v * 8)
    if raw: return Vector((x, y, z))
    n = Vector((sin(fi) / rx, max(.05, c) / rz, 0)).normalized()
    A = .012 + .15 * sm(v * 1.15) ; ph = .5 * sin(v * 3.1) + .6 * v
    d = A * (sin(u * 7.2 * pi + ph) * .75 + .35 * sin(u * 13.5 * pi + 1.3 - ph * 2)) + .03 * v * nz(u * 4, v * 5, seed=3)
    lip = .22 * max(0, v - .86) ** 1.2 * 3        # the hem kicks out a little
    return Vector((x, y, z)) + n * (d + off + lip)
def panel(side, p, v, off=0.):
    """front panel: p 0 (inner edge) .. 1 (outer edge)"""
    w = lerp(1, .55, sm(v)); L = lerp(3.15, 2.45, abs(p - .25) * 1.3) if v > .0 else 0
    x = lerp(.40, .98, p) ; x = .62 + (x - .62) * w + .10 * v
    fold = (.02 + .035 * v) * sin(p * 3 * pi + 1.2 * v)
    y = -.56 - .05 * sm(v * 3) - .10 * v - fold - off
    L = 3.05 - .9 * abs(p - .38) ** 1.1 * sm((v - .6) * 2.5) * 1.3
    return Vector((side * x, y, .66 - L * v))
# mantle: th 0 = front middle, pi = back middle; w 0 neck .. 1 outer edge
def mantle(sg, th, w, off=0., k=1.):
    f = sm(1 - th / 1.0); b = sm((th - 2.0) / 1.1); s = abs(sin(th)); c = cos(th)
    W = w * k; e = .55
    nx, ny = .53 * s, .46 * (abs(c) ** .8) * (1 if c > 0 else -1)
    ox, oy = 1.60 * s ** e, (.74 + .22 * b) * (abs(c) ** e) * (1 if c > 0 else -1)
    q = W ** .9; x = lerp(nx, ox, q); y = lerp(ny, oy, q)
    fb = max(0., (abs(y) - .50) / (.24 + .22 * b))                      # past the chest or the back it hangs down, on the shoulders it lies
    hang = (.46 + .40 * b - .10 * f) * fb ** 1.5 * (1 - .55 * sm((abs(x) - .75) / .8))
    z = 1.04 - .10 * sm(W * 2.2) - .05 * W - hang - .07 * sm((abs(x) - 1.25) / .35)
    fd = W * (.040 * sin(th * 7.5 + W * 3) + .018 * sin(th * 17 - W * 4))
    return Vector((sg * x, -y, z)) + Vector((sg * s * .35, -c * (.4 + fb), 1 - .6 * min(1, fb))).normalized() * (fd + off)
# ------------------------------------------------------------------ geometry with skin data
class G2(Geo):
    def __init__(s): super().__init__(); s.k = []
    def put(s, v, f, uv, k): s.add(v, f, uv); s.k += k
    def make(s, name, mat, smooth=50):
        o = super().make(name, mat, smooth); me = o.data
        for i, n in enumerate(('sk', 'su', 'sv')):
            a = me.attributes.new(n, 'FLOAT', 'POINT'); a.data.foreach_set('value', [float(q[i]) for q in s.k])
        return o
def sheet(g, fn, us, vs, kind, thick=.03, uvf=None, back=True):
    """a cloth sheet; with back=True it has two sides and a closed rim"""
    nu, nv = len(us), len(vs); lay = [(0, 1), (thick, 0)] if back else [(0, 1)]; V, U, K = [], [], []
    for off, top in lay:
        for v in vs:
            for u in us:
                V.append(fn(u, v, -off)); U.append((uvf or (lambda a, b: (a, b)))(u, v) if top else ((uvf or (lambda a, b: (a, b)))(u, v)[0] + 10, v)); K.append((kind, u, v))
    F = []
    for l in range(len(lay)):
        for j in range(nv - 1):
            for i in range(nu - 1):
                a = l * nu * nv + j * nu + i; q = (a, a + 1, a + nu + 1, a + nu); F.append(q if l == 0 else q[::-1])
    if back:
        o = nu * nv; rim = [i for i in range(nu)] + [j * nu + nu - 1 for j in range(1, nv)] + [(nv - 1) * nu + i for i in range(nu - 2, -1, -1)] + [j * nu for j in range(nv - 2, 0, -1)]
        for a, b in zip(rim, rim[1:] + rim[:1]): F.append((b, a, a + o, b + o))
    g.put(V, F, U, K)
def cord(g, pts, keys, r, flat=.6, n=8, ends=True, twist=None, uvx=20, uvy=None):
    """a gold cord or band along pts; r(t) radius"""
    m = len(pts); V, U, K = [], [], []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]).normalized(); up = (twist[i] if twist else Vector((p.x, p.y, 0.001))).normalized()
        sd = t.cross(up).normalized(); up = sd.cross(t); rr = r(i / (m - 1)) if callable(r) else r
        for k in range(n):
            a = TAU * k / n; V.append(p + sd * cos(a) * rr + up * sin(a) * rr * flat); U.append((uvx, i / m * 20) if uvy is None else (uvx + k / n * .12, uvy + i / m * .3)); K.append(keys[i])
    g.put(V, grid_faces(m, n, True, ends), U, K)
fr = lambda a, b, n: [a + (b - a) * i / (n - 1) for i in range(n)]
CAPE, FRONT, WATER = G2(), G2(), G2(); TRIM, TRIM2, GOLD, GEMS = G2(), G2(), G2(), G2()
RIG = (9, 0, 0)     # kind 9: moves with the torso
# cape
sheet(CAPE, cape, fr(-1, 1, 78), [0, .02, .045, .075, .11] + fr(.15, 1, 36), 0, .035)
def line(fn, a, b, n): return [fn(t) for t in fr(a, b, n)]
for sg in (-1, 1):
    vs = fr(.015, .992, 64)
    cord(TRIM, [cape(sg * .992, v, .0) for v in vs], [(0, sg * .992, v) for v in vs], lambda t: .034 + .012 * sin(t * pi))      # outer edges
    sv = lambda v: sg * (.30 + .05 * sin(v * 5) + .10 * v)
    cord(TRIM, [cape(sv(v), v, .034) for v in fr(.03, .93, 58)], [(0, sv(v), v) for v in fr(.03, .93, 58)], lambda t: .026 * (1 - .75 * t ** 3))   # the two seams beside the water
    for v0 in (.30, .52, .74, .9):        # small thorns growing off the outer edges
        q0 = cape(sg * .99, v0, .02); inw = (cape(sg * .86, v0 + .05, .05) - q0)
        cord(TRIM, [q0 + inw * t + Vector((0, 0, .05 * sin(t * pi))) for t in fr(0, 1, 7)], [(0, sg * (.99 - .13 * t), v0 + .05 * t) for t in fr(0, 1, 7)], lambda t: .026 * (1 - t) + .002, n=6)
us = fr(-.99, .99, 150)
# front panels
for sg, kd in ((-1, 1), (1, 2)):
    sheet(FRONT, lambda p, v, off, sg=sg: panel(sg, p, v, off), fr(0, 1, 11), fr(0, 1, 34), kd, .03, lambda p, v: (.3 + p * .4, v * .8))
    for pe in (.015, .985):
        cord(TRIM2, [panel(sg, pe, v, .012) for v in fr(0, 1, 40)], [(kd, pe, v) for v in fr(0, 1, 40)], lambda t: .026, n=6, twist=[Vector((0, -1, 0))] * 40)
    cord(TRIM2, [panel(sg, p, .995, .012) for p in fr(0, 1, 12)], [(kd, p, .995) for p in fr(0, 1, 12)], .027, twist=[Vector((0, -1, 0))] * 12)
# mantle, two layers, and its bands
for sg in (-1, 1):
    for k, off, a in ((1., 0, 0), (.60, .035, 1)):
        sheet(FRONT, lambda th, w, o, sg=sg, k=k, off=off: mantle(sg, th, w, off + o, k), fr(.02, pi, 42), fr(0, 1, 11 if k == 1 else 7), 9, .03, lambda th, w, a=a: (th / pi * 1.6 + 2 + a * 2, w * .42 + .06 + a * .22))
        th = fr(.03, pi, 58); cord(TRIM2, [mantle(sg, t, 1., off + .004, k) for t in th], [RIG] * 58, .034 if k == 1 else .024, n=6, twist=[Vector((sg * sin(t), -cos(t), .7)) for t in th])
    th = fr(.10, pi, 48); cord(FRONT, [mantle(sg, t, .02, .03) for t in th], [RIG] * 48, .075, .8, 10, uvx=3, twist=[Vector((0, 0, 1))] * 48)     # rolled collar
    cord(TRIM2, [mantle(sg, t, .09, .07) for t in th], [RIG] * 48, .018, n=5, twist=[Vector((0, 0, 1))] * 48)
# ------------------------------------------------------------------ ornaments (rigid)
def thorn(g, pts, w, d, n=22, sharp=True):
    """a blade-like gold prong along a smooth curve: ridge in the middle, thin edges, pointed end"""
    from mathutils.geometry import interpolate_bezier as ib
    P_ = []
    for i in range(0, len(pts) - 1, 3): P_ += ib(*[Vector(p) for p in pts[i:i + 4]], n)[(1 if i else 0):]
    m = len(P_); V = []
    for i, p in enumerate(P_):
        t = (P_[min(i + 1, m - 1)] - P_[max(i - 1, 0)]).normalized(); up = Vector((p.x * .5, p.y, .15)).normalized(); sd = t.cross(up).normalized(); up = sd.cross(t)
        q = i / (m - 1); k = (sin(min(1, q * 3.2 + .35) * pi / 2)) * (1 - q ** 2.2) + .03
        for a, b in ((-1, 0), (-.45, .55), (0, 1), (.45, .55), (1, 0), (0, -.7)): V.append(p + sd * a * w * k + up * b * d * k)
    g.put(V, grid_faces(m, 6, True, True), [(20, 0)] * len(V), [RIG] * len(V))
def kite(g, gem, c, nrm, W, H1, H2, fr_=.30, dep=.10):
    """pointed diamond frame with a cut stone. c centre, nrm outwards"""
    nrm = Vector(nrm).normalized(); sd = Vector((0, 0, 1)).cross(nrm).normalized(); up = nrm.cross(sd); c = Vector(c)
    def ring(s, out):
        pts = []
        for x, y in ((0, H1), (.42 * W, .42 * H1), (W, 0), (.42 * W, -.42 * H2), (0, -H2), (-.42 * W, -.42 * H2), (-W, 0), (-.42 * W, .42 * H1)): pts.append(c + sd * x * s + up * y * s + nrm * out)
        return pts
    R = [ring(1, -dep * .7), ring(1.04, 0), ring(.94, dep * .75), ring(.80, dep * .55), ring(.70, dep * .05), ring(.66, -dep * .2)]
    V = [p for r in R for p in r]; F = []
    for j in range(5):
        for i in range(8): F.append((j * 8 + i, j * 8 + (i + 1) % 8, (j + 1) * 8 + (i + 1) % 8, (j + 1) * 8 + i))
    F.append(tuple(range(8))[::-1]); g.put(V, F, [(20, 0)] * len(V), [RIG] * len(V))
    A, B = ring(.71, -dep * .1), ring(.40, dep * .85); V = A + B + [c + nrm * dep * 1.05]; F = [(i, (i + 1) % 8, 8 + (i + 1) % 8, 8 + i) for i in range(8)] + [(8 + i, 8 + (i + 1) % 8, 16) for i in range(8)]
    gem.put(V, F, [(30, 0)] * 17, [RIG] * 17)
FY = -.80
kite(GOLD, GEMS, (0, FY, .52), (0, -1, .10), .20, .36, .32, dep=.11)
for s in (-1, 1):
    thorn(GOLD, [(s * .12, FY, .66), (s * .30, FY - .02, .72), (s * .52, -.72, .74), (s * .74, -.62, .86)], .070, .05)                 # up along the collar
    thorn(GOLD, [(s * .16, FY, .58), (s * .44, FY - .05, .54), (s * .72, -.80, .46), (s * 1.02, -.66, .54)], .085, .055)              # along the shoulder
    thorn(GOLD, [(s * .15, FY, .46), (s * .34, FY - .03, .42), (s * .40, FY - .02, .30), (s * .34, FY + .02, .20)], .062, .045)        # hook
    thorn(GOLD, [(s * .05, FY + .02, .84), (s * .10, FY + .02, .96), (s * .20, FY + .05, 1.02), (s * .30, FY + .12, 1.00)], .034, .03)
    thorn(GOLD, [(s * .07, FY, .26), (s * .12, FY - .01, .16), (s * .09, FY, .07), (s * .02, FY, .01)], .032, .028)
# the pendant on two rings
for z, r in ((.155, .034), (.095, .028)):
    V, F = [], []
    for i in range(14):
        a = TAU * i / 14; c = Vector((cos(a) * r, FY + .0, z + sin(a) * r)); o = Vector((cos(a), 0, sin(a)))
        for k in range(6): b = TAU * k / 6; V.append(c + o * cos(b) * .011 + Vector((0, 1, 0)) * sin(b) * .011)
    GOLD.put(V, [((i * 6 + k), i * 6 + (k + 1) % 6, ((i + 1) % 14) * 6 + (k + 1) % 6, ((i + 1) % 14) * 6 + k) for i in range(14) for k in range(6)], [(20, 0)] * len(V), [RIG] * len(V))
kite(GOLD, GEMS, (0, FY, -.16), (0, -1, 0), .105, .20, .24, dep=.06)
# back: a smaller one where the mantle comes to its point
by = 1.03; kite(GOLD, GEMS, (0, by, .40), (0, 1, .28), .12, .27, .25, dep=.07)
for s in (-1, 1):
    thorn(GOLD, [(s * .08, by, .50), (s * .24, by + .03, .52), (s * .46, by - .02, .60), (s * .74, .88, .82)], .055, .04)
    thorn(GOLD, [(s * .08, by, .34), (s * .22, by + .04, .28), (s * .40, by + .03, .34), (s * .58, by - .04, .48)], .045, .035)
thorn(GOLD, [(0, by + .01, .18), (0, by + .03, .06), (0, by + .03, -.04), (0, by + .03, -.16)], .04, .03)
# shoulder studs and the stones at the panels' points
for s in (-1, 1):
    kite(GOLD, GEMS, (s * 1.16, -.02, .74), (s * .75, 0, 1), .10, .17, .17, dep=.05)
def tip(sg, kd):
    c = panel(sg, .38, 1.0); n0, m0 = len(TRIM2.v), len(TRIM2.k); t, e = G2(), G2(); kite(t, e, c + Vector((0, -.02, -.13)), (0, -1, 0), .085, .17, .22, dep=.05)
    for g, h in ((TRIM2, t), (WATER_GEM, e)): g.put(h.v, h.f, h.uv, [(kd, .38, 1.0)] * len(h.v))
WATER_GEM = G2(); tip(-1, 1); tip(1, 2)
# ------------------------------------------------------------------ the water: a second skin over the lower cape, tongues, curls and drops
def wfn(u, v, off): 
    e = .30 * max(0, v - 1) * (1 + .9 * sin(u * 17) + .5 * nz(u * 9, seed=5))
    p = cape(u, min(v, 1.0), .055 + .03 * sin(u * 31 + v * 9) * v + off)
    if v > 1: q = cape(u, 1.0) - cape(u, .97); p += Vector((p.x * .25, abs(p.y) * .32, 0)).normalized() * (v - 1) * 1.5 * (1 + .5 * sin(u * 17)) + Vector((0, 0, -(v - 1) * 1.5 * (1 - 1.2 * (v - 1) * 4) * (1 + .8 * sin(u * 17 + .6)))); 
    return p
sheet(WATER, wfn, fr(-.97, .97, 76), fr(.30, 1.0, 20) + [1.03, 1.06, 1.09, 1.12, 1.15], 0, back=False)
random.seed(4)
def curl(u, size, turn, v0=.97):
    """a tendril that leaves the hem, swings out and rolls up at its end"""
    p0 = cape(u, v0, .02); out = Vector((p0.x * .6, p0.y, 0)).normalized(); sd = Vector((-out.y, out.x, 0)) * turn; pts = []; n = 26
    for i in range(n):      # out along a slow arc, then a loose roll that closes in on itself
        t = i / (n - 1); roll = sm((t - .45) / .55); a = roll * 4.4; rr = .17 * (1 - .55 * roll)
        base = out * (.62 * min(t, .62) + .10 * t) + sd * .30 * t + Vector((0, 0, -.20 * sin(min(t, .62) * 2.6) + .10 * t))
        pts.append(p0 + (base + out * sin(a) * rr + Vector((0, 0, 1)) * (1 - cos(a)) * rr) * size)
    cord(WATER, pts, [(0, u, v0 if v0 < .9 else 1.0)] * n, lambda t: size * (.155 * (1 - t) ** .75 + .012),   .30, 8, uvx=u, uvy=.9, twist=[out * .3 + Vector((0, 0, 1))] * n)
for u, z, t in ((-.95, 1.25, -1), (-.74, .8, 1), (-.52, 1.05, -1), (-.27, .7, 1), (.02, .95, -1), (.30, .75, 1), (.55, 1.1, -1), (.78, .8, 1), (.95, 1.2, 1)): curl(u, z, t)
for s in (-1, 1): curl(s * .97, .8, s, .62)
def drop_(c, r, key):
    V, F = [], []; n = 7
    for j in range(5):
        a = pi * j / 4; rr = sin(a) * r; zz = cos(a) * r * (1.5 if cos(a) > 0 else 1)
        for i in range(n): V.append(c + Vector((cos(TAU * i / n) * rr, sin(TAU * i / n) * rr, zz)))
    WATER.put(V, grid_faces(5, n, True, False), [(.5, .95)] * len(V), [key] * len(V))
for i in range(46):
    u = random.uniform(-1, 1); v = random.choice((1, 1, 1, .8, .6)); p = cape(u * .98, v); out = Vector((p.x * .6, p.y, 0)).normalized()
    drop_(p + out * random.uniform(.15, .75) + Vector((random.uniform(-.2, .2), random.uniform(-.1, .2), random.uniform(-.25, .35))), random.uniform(.016, .048), (0, u * .98, v))
# ------------------------------------------------------------------ materials
def uvn(m, sx, sy, ox=0):
    u = m.n('ShaderNodeUVMap'); u.uv_map = 'pat'; x = m.n('ShaderNodeMapping'); x.inputs['Scale'].default_value = (sx, sy, 1); x.inputs['Location'].default_value = (ox, 0, 0); m.l(u.outputs[0], x.inputs[0]); return u.outputs[0], x.outputs[0]
def sep(m, v): s = m.n('ShaderNodeSeparateXYZ'); m.l(v, s.inputs[0]); return s.outputs
def warp(m, vec, sc, amt):
    n = m.n('ShaderNodeTexNoise'); m.l(vec, n.inputs['Vector']); n.inputs['Scale'].default_value = sc; n.inputs['Detail'].default_value = 3
    a = m.n('ShaderNodeVectorMath', operation='SUBTRACT'); m.l(n.outputs['Color'], a.inputs[0]); a.inputs[1].default_value = (.5, .5, .5)
    b = m.n('ShaderNodeVectorMath', operation='SCALE'); m.l(a.outputs[0], b.inputs[0]); b.inputs['Scale'].default_value = amt
    c = m.n('ShaderNodeVectorMath', operation='ADD'); m.l(vec, c.inputs[0]); m.l(b.outputs[0], c.inputs[1]); return c.outputs[0]
def web(m, sx, sy, w, seed=0, sc=1):
    """caustic lines, long along the flow"""
    _, v = uvn(m, sx, sy, seed); d = m.voro(sc, warp(m, v, 1.3, 1.1), 'DISTANCE_TO_EDGE'); return m.ramp(d, (0, 1.), (w * .22, .55), (w * .5, .16), (w, 0.))
MU = lambda m, a, b: m.math('MULTIPLY', a, b, clamp=True)
def cloth(name, water=True):
    m = M(name); raw, _ = uvn(m, 1, 1); s = sep(m, raw); v = s[1]
    isback = m.math('GREATER_THAN', s[0], 5.); uu = m.math('SUBTRACT', s[0], m.math('MULTIPLY', isback, 10.))
    d = m.noise(1.1, 4, .55); low = m.ramp(m.math('ADD', v, m.math('MULTIPLY', m.math('SUBTRACT', d, .5), .55)), (.50, 0.), (1.06, 1.))
    if water:       # the stream down the middle of the back
        c = m.math('ABSOLUTE', uu); wd = m.math('ADD', .30, m.math('MULTIPLY', v, .11)); mid = m.ramp(m.math('SUBTRACT', wd, m.math('ADD', c, m.math('MULTIPLY', m.math('SUBTRACT', d, .5), .10))), (.0, 0.), (.07, 1.))
        low = m.math('MAXIMUM', low, m.math('MULTIPLY', mid, m.math('ADD', .45, m.math('MULTIPLY', v, .6))))
    big = web(m, 5.2, 1.9, .085); small = web(m, 12, 4.6, .09, 3); lines = m.math('MAXIMUM', big, m.math('MULTIPLY', small, .42))
    navy = m.ramp(m.noise(2.2, 6, .65), (.3, '050d33'), (.55, '0b1d5c'), (.8, '173a93')); sea = m.ramp(m.math('ADD', m.noise(1.7, 5, .6), m.math('MULTIPLY', v, .25)), (.32, '0838ac'), (.58, '0a63dc'), (.86, '12a2fa'))
    weave = m.noise(1, 2, .5, m.scale((60, 60, 220)))
    col = m.mix(low, navy, sea); ln = MU(m, lines, m.math('ADD', .10, m.math('MULTIPLY', low, .95))); col = m.mix(ln, col, '9beaff'); col = m.mix(m.math('MULTIPLY', isback, .55), col, '040a26')
    m.glow = m.math('MULTIPLY', m.math('SUBTRACT', 1., m.math('MULTIPLY', isback, .7)), m.math('ADD', MU(m, ln, .9), m.math('MULTIPLY', low, .22)), clamp=True)
    return m.done(col, m.mix(low, m.ramp(weave, (.3, .62), (.7, .78)), m.ramp(d, (.3, .12), (.7, .28))), 0., (weave, .12, .01), (lines, .35, .02), (m.noise(3, 4), .25, .05))
def gold(name):
    m = M(name); n = m.noise(7, 6, .65); e = m.edge(.014); c = m.cavity(.06)
    base = m.ramp(n, (.3, '9a6224'), (.55, 'd2953f'), (.8, 'f0bf6a')); base = m.mix(e, base, 'ffe3a6'); base = m.mix(m.ramp(c, (.35, .85), (.85, 0.)), base, '2c1710')
    return m.done(base, m.ramp(m.noise(16, 4), (.3, .2), (.7, .42)), .95, (m.noise(40, 3), .08, .01), (n, .15, .02))
def gem(name):
    m = M(name); fz = m.n('ShaderNodeFresnel'); fz.inputs[0].default_value = 1.25; d = m.noise(9, 3)
    f = m.n('ShaderNodeSeparateXYZ'); m.l(m.geo.outputs['Normal'], f.inputs[0]); k = m.math('ADD', .5, m.math('MULTIPLY', f.outputs[2], .55))
    m.glow = m.ramp(m.math('ADD', k, m.math('MULTIPLY', d, .25)), (.2, .25), (.95, 1.)); return m.done(m.ramp(m.math('ADD', k, m.math('MULTIPLY', d, .3)), (.15, '0546c8'), (.55, '12a4ff'), (.95, 'c8f8ff')), .06, 0.)
def water(name):
    m = M(name); raw, _ = uvn(m, 1, 1); v = sep(m, raw)[1]; big = web(m, 6, 2.4, .11, 6); small = web(m, 14, 6, .12, 9); ln = m.math('MAXIMUM', big, m.math('MULTIPLY', small, .6))
    col = m.ramp(m.math('ADD', m.math('MULTIPLY', m.noise(2, 5), .7), m.math('MULTIPLY', v, .3)), (.3, '0a50d4'), (.55, '0f86f4'), (.8, '35bcff')); fade = m.ramp(m.math('ADD', v, m.math('MULTIPLY', m.math('SUBTRACT', m.noise(1.4, 3), .5), .25)), (.30, 0.), (.56, 1.)); m.glow = m.math('MULTIPLY', fade, m.math('ADD', .30, m.math('MULTIPLY', ln, .7)))   # also the alpha of the colour map (rig.py)
    return m.done(m.mix(ln, col, 'c6f6ff'), .05, 0., (ln, .4, .03))
mg = gold('gold'); mc = cloth('cape'); mf = cloth('front', False); mw = water('water'); me_ = gem('gem')
CAPE.make('Cape', mc, 60); TRIM.make('CapeTrim', mg); FRONT.make('Front', mf, 60); TRIM2.make('FrontTrim', mg); WATER_GEM.make('FrontGem', me_, 0); GOLD.make('Gold', mg, 32); GEMS.make('Gems', me_, 0); WATER.make('Water', mw, 70)
for k, o in P.items(): print(k, tris(o))
if not os.environ.get('BAKE'):
    bpy.ops.wm.save_as_mainfile(filepath=OUT + 'Cloak_raw.blend'); sys.exit()
every = dict(P); used = list(MATS)
def part(names, tag, res, seen=()):
    P.clear(); P.update({k: every[k] for k in names}); own = {m for k in names for m in every[k].data.materials}; MATS[:] = [h for h in used if h.m in own]
    for k, o in every.items(): o.hide_render = not (k in names or k in seen)
    bake_all(tag, res, ao_floor=.45, ao_samples=24); every.update(P)
    for o in every.values(): o.hide_render = False
part(['Gold', 'Gems'], 'CloakGold', 512); part(['Front', 'FrontTrim', 'FrontGem'], 'CloakFront', 1024, ['Gold'])
mw_ = [h for h in used if h.m == mw][0]; part(['Water'], 'CloakWater', 1024); part(['Cape', 'CapeTrim'], 'CloakCape', 1024, ['Front'])
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'Cloak_baked.blend')
