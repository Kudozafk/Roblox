"""AQUA EXO-SUIT (2027-01-01, owner's board). Z up, front = -Y, the wearer's left = +X. 1 unit = 1 stud; 6 studs to the crown.
Every piece is its own named object; left pieces are modelled, right ones are their mirror image (same texture).
  exo.py            out/Exo_raw.blend (materials as made)          BAKE=1 exo.py     out/Exo_baked.blend (4 atlases)"""
import os, sys
from kit import *
import kit
from math import *
from mathutils.geometry import delaunay_2d_cdt
S = kit.S
def sgp(v, p): return copysign(abs(v) ** p, v)
def lerp(a, b, t): return a + (b - a) * t
# ------------------------------------------------------------------ joints (rest pose)
J = {'Hips': (0, 0, 2.72), 'Chest': (0, .02, 3.02), 'Head': (0, .02, 4.60),
     'Shoulder': (1.06, 0, 4.22), 'UpperArm': (1.27, 0, 4.18), 'Forearm': (1.30, .0, 3.44), 'Hand': (1.30, -.01, 2.74),
     'Thigh': (.52, 0, 2.48), 'Shin': (.56, .02, 1.42), 'Boot': (.57, .05, .50)}
# ------------------------------------------------------------------ body forms
class Form:
    """a stack of rounded-box cross sections: (height, centre x, centre y, half width, half depth, squareness)"""
    def __init__(s, secs, frame=None): s.s = secs; s.m = frame or Matrix()
    def at(s, z):
        q = s.s
        if z <= q[0][0]: return q[0][1:]
        for a, b in zip(q, q[1:]):
            if z <= b[0]: t = (z - a[0]) / (b[0] - a[0]); return [lerp(u, v, t) for u, v in zip(a[1:], b[1:])]
        return q[-1][1:]
    def p(s, a, z, off=0.):
        """a in degrees: 0 front, 90 the wearer's left, 180 back"""
        cx, cy, rx, ry, n = s.at(z); r = radians(a); e = 2 / n; x, y = rx * sgp(sin(r), e), -ry * sgp(cos(r), e)
        v = Vector((cx + x, cy + y, z))
        if off:
            d = .02; _, _, ax, ay, _ = s.at(z + d); _, _, bx, by, _ = s.at(z - d)
            g = Vector((sgp(sin(r), 2 - e) / max(rx, .01), -sgp(cos(r), 2 - e) / max(ry, .01), 0)).normalized()
            sl = ((ax - bx) * abs(g.x) + (ay - by) * abs(g.y)) / (2 * d); v = v + Vector((g.x, g.y, -max(-1.6, min(1.6, sl)))).normalized() * off
        return v
    def solid(s, g, n=20, z0=None, z1=None, k=1, off=0.):
        zs = [q[0] for q in s.s]; z0 = zs[0] if z0 is None else z0; z1 = zs[-1] if z1 is None else z1
        L = [z0] + [z for z in zs if z0 < z < z1] + [z1]; R = []
        for a, b in zip(L, L[1:]): R += [lerp(a, b, i / k) for i in range(k)]
        R.append(z1); V = [s.m @ s.p(360 * i / n, z, off) for z in R for i in range(n)]
        g.add(V, grid_faces(len(R), n))
def plate(g, F, outline, ridge=(), t=.07, base=-.03, step=26, inset=None, mirror=False):
    """an armour plate on a form. outline: (angle, height[, thickness]) in order; ridge: inner points (angle, height, thickness)"""
    P2 = []
    for i, a in enumerate(outline):
        b = outline[(i + 1) % len(outline)]; n = max(1, ceil(abs(b[0] - a[0]) / step))
        for k in range(n): P2.append([lerp(u, v, k / n) for u, v in zip((a + (t,))[:3], (b + (t,))[:3])])
    n = len(P2); pts = P2 + [list(r) for r in ridge]; co = [Vector((p[0] / 90, p[1])) for p in pts]
    ov, _, of, *_ = delaunay_2d_cdt(co, [], [list(range(n))], 1, 1e-5)
    near = lambda v: min(range(len(co)), key=lambda i: (co[i] - v).length); idx = [near(v) for v in ov]
    for sg in ((1, -1) if mirror else (1,)):
        pt = lambda p, o: F.m @ F.p(p[0] * sg, p[1], o)
        V = [pt(p, p[2]) for p in pts] + [pt(p, base) for p in P2]; f = [tuple(idx[i] for i in q) for q in of]
        m = len(pts); f += [(i, (i + 1) % n, m + (i + 1) % n, m + i) for i in range(n)]; f.append(tuple(m + i for i in range(n)))
        g.add(V, f)
def prism(g, poly, axis, c0, c1, m=None, taper=1., mirror=False):
    """a flat polygon pushed along an axis ('x','y','z') from c0 to c1"""
    def v3(a, b, c): return Vector({'x': (c, a, b), 'y': (a, c, b), 'z': (a, b, c)}[axis])
    cx = sum(p[0] for p in poly) / len(poly); cy = sum(p[1] for p in poly) / len(poly); n = len(poly)
    for sg in ((1, -1) if mirror else (1,)):
        V = [v3(p[0], p[1], c0) for p in poly] + [v3(cx + (p[0] - cx) * taper, cy + (p[1] - cy) * taper, c1) for p in poly]
        V = [(m or Matrix()) @ v for v in V]; V = [Vector((v.x * sg, v.y, v.z)) for v in V]
        g.add(V, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(n, 2 * n))])
def tube(g, a, b, r0, r1=None, n=12):
    a, b = Vector(a), Vector(b); q = (b - a).to_track_quat('Z', 'Y'); r1 = r0 if r1 is None else r1
    V = [c + q @ Vector((cos(TAU * i / n) * r, sin(TAU * i / n) * r, 0)) for c, r in ((a, r0), (b, r1)) for i in range(n)]; g.add(V, grid_faces(2, n))
def rings(g, a, b, prof, n=14):
    """turned piece along a..b: prof = (share of the way, radius)"""
    a, b = Vector(a), Vector(b); q = (b - a).to_track_quat('Z', 'Y')
    V = [a.lerp(b, t) + q @ Vector((cos(TAU * i / n) * r, sin(TAU * i / n) * r, 0)) for t, r in prof for i in range(n)]; g.add(V, grid_faces(len(prof), n))
def ball(g, c, r, n=12, m=8): 
    c = Vector(c); V = [c + Vector((cos(TAU * i / n) * sin(pi * (j + .5) / m), sin(TAU * i / n) * sin(pi * (j + .5) / m), cos(pi * (j + .5) / m))) * r for j in range(m) for i in range(n)]; g.add(V, grid_faces(m, n))
# ------------------------------------------------------------------ materials
def mat(name, top, low, rough, metal, edge='ffffff', ek=.5, glow=0., bump=0.):
    m = M(name); z = m.n('ShaderNodeSeparateXYZ'); m.l(m.geo.outputs['Normal'], z.inputs[0]); up = m.math('MULTIPLY_ADD', z.outputs[2], .5, .5)
    col = m.ramp(up, (.1, low), (.85, top)); v = m.noise(2.2, 3); col = m.mix(m.math('MULTIPLY', v, .22), col, low)
    e = m.edge(.022, .03, .3); col = m.mix(m.math('MULTIPLY', e, ek), col, edge); r = m.math('ADD', rough, m.math('MULTIPLY', m.math('SUBTRACT', m.noise(9, 4), .5), .16))
    m.glow = glow; m.done(col, r, metal, *(((m.noise(60, 2), .06, .004),) if bump else ())); return m
WHITE = mat('white', 'eef1fb', 'aab0cc', .34, .35, 'ffffff', .8)
CHAR = mat('charcoal', '4b4f63', '232634', .42, .55, '8b93b4', .6)
BLACK = mat('undersuit', '23252f', '0d0e14', .62, .15, '4a4e60', .45, bump=1)
DARK = mat('glass', '1b1f2d', '05070d', .12, .5, '56607e', .35)
STEEL = mat('steel', '9aa2bb', '4c5268', .3, .85, 'e6ecff', .6)
RED = mat('red', 'ff3a4c', 'b0101f', .3, .2, 'ff9aa2', .5, glow=.12)
def glowmat(name, a, b, k=1.):
    m = M(name); v = m.noise(3.2, 3, dist=1.2); col = m.ramp(v, (.3, a), (.62, b)); e = m.edge(.03, .05, .5); col = m.mix(m.math('MULTIPLY', e, .6), col, 'e9fdff'); m.glow = k; m.done(col, .18, 0.); return m
CYAN = glowmat('cyan', '12a8f4', '5fe4ff')
CORE = glowmat('core', '18b6ff', 'c4f8ff')
DEEP = glowmat('deep', '0638a8', '0f6fe6', .55)
MATS_ = dict(O=DEEP, W=WHITE, C=CHAR, B=BLACK, D=DARK, S=STEEL, R=RED, G=CYAN, K=CORE)
BEV = dict(O=.0, W=.020, C=.016, B=.0, D=.012, S=.010, R=.008, G=.006, K=.0); parts = {}
class Part:
    def __init__(s, name, group): s.g = {}; s.name = name; parts[name] = s; s.group = group
    def __getattr__(s, k):
        if k in MATS_: s.g.setdefault(k, Geo()); return s.g[k]
        raise AttributeError(k)
# ================================================================== HEAD
H = Form([(4.56, 0, -.02, .34, .40, 2.6), (4.74, 0, -.04, .47, .60, 2.6), (5.02, 0, -.03, .58, .72, 2.7), (5.34, 0, .0, .625, .755, 2.7), (5.62, 0, .03, .575, .71, 2.5), (5.84, 0, .05, .43, .55, 2.3), (5.97, 0, .06, .22, .30, 2.1), (6.0, 0, .06, .06, .09, 2)])
h = Part('Helmet', 'head'); H.solid(h.B, 28)
neck = Form([(4.36, 0, .03, .36, .36, 2.4), (4.62, 0, .02, .33, .34, 2.4)]); neck.solid(h.B, 20)
for z in (4.40, 4.47, 4.54): rings(h.C, (0, .03, z), (0, .03, z + .045), ((0, .345), (.3, .375), (.7, .375), (1, .345)), 20)
# the crown: one dark glass stripe from the brow over the top to the nape
plate(h.D, H, [(-20, 5.56), (20, 5.56), (27, 5.72), (40, 5.90), (90, 5.965), (-90, 5.965), (-40, 5.90), (-27, 5.72)], [(0, 5.62, .075), (0, 5.8, .07)], .045)
plate(h.C, H, [(157, 4.86), (203, 4.86), (207, 5.3), (212, 5.7), (222, 5.91), (262, 5.965), (98, 5.965), (138, 5.91), (148, 5.7), (153, 5.3)], [(180, 5.0, .08), (180, 5.35, .085), (180, 5.72, .08)], .05)
plate(h.C, H, [(160, 4.63), (200, 4.63), (202, 4.80), (158, 4.80)], [(180, 4.72, .07)], .05)
# face: black wedge, pointed chin
plate(h.D, H, [(-48, 5.42), (-25, 5.36), (0, 5.26), (25, 5.36), (48, 5.42), (43, 5.06), (30, 4.86), (19, 4.62), (-19, 4.62), (-30, 4.86), (-43, 5.06)], [(0, 5.10, .125), (0, 4.84, .12), (0, 4.68, .085)], .05)
plate(h.W, H, [(-15, 4.60), (15, 4.60), (20, 4.69), (9, 4.72), (0, 4.80), (-9, 4.72), (-20, 4.69)], [(0, 4.66, .15)], .11, .04)       # chin
for z in (4.86, 4.93): plate(h.S, H, [(-7, z), (7, z), (8, z + .022), (-8, z + .022)], (), .135, .08)
# brow: the white V that runs back over the temples
plate(h.W, H, [(0, 5.195, .20), (14, 5.265, .165), (28, 5.315, .135), (45, 5.355, .11), (60, 5.42), (74, 5.38), (95, 5.50), (112, 5.70), (97, 5.83), (66, 5.87), (44, 5.82), (27, 5.68), (11, 5.52), (0, 5.42, .22)], [(16, 5.42, .23), (44, 5.62, .155), (78, 5.66, .135)], .085, mirror=True)
# cheek guards and rear shells
plate(h.W, H, [(33, 4.70, .07), (29, 4.90, .09), (40, 5.06), (56, 5.15), (74, 5.20), (84, 5.02), (80, 4.82), (66, 4.68), (48, 4.60, .06)], [(50, 4.90, .15), (68, 4.98, .14)], .085, mirror=True)
plate(h.W, H, [(104, 4.78), (100, 5.00), (106, 5.36), (120, 5.62), (136, 5.70), (143, 5.40), (147, 5.05), (142, 4.80), (124, 4.70)], [(122, 5.02, .15), (126, 5.36, .135)], .09, mirror=True)
plate(h.C, H, [(74, 4.98), (72, 5.16), (78, 5.36), (102, 5.40), (106, 5.16), (98, 4.96)], (), .05, mirror=True)
for z in (4.80, 4.88): plate(h.G, H, [(56, z), (72, z + .03), (72, z + .058), (56, z + .028)], (), .128, .05, mirror=True)
for sg in (1, -1):      # ear hubs the fins turn on
    rings(h.C, (sg * .58, .04, 5.20), (sg * .76, .04, 5.20), ((0, .22), (.55, .22), (.8, .19), (1, .15)), 16); rings(h.S, (sg * .70, .04, 5.20), (sg * .79, .04, 5.20), ((0, .125), (.7, .125), (1, .095)), 14)
v = Part('Visor', 'head')
plate(v.G, H, [(2, 5.075, .128), (15, 5.135, .098), (28, 5.195, .078), (43, 5.285, .066), (43.5, 5.30, .066), (28, 5.262, .075), (15, 5.222, .09), (2, 5.172, .128)], (), .07, .03, step=12, mirror=True)
plate(v.G, H, [(-2.5, 5.075, .128), (2.5, 5.075, .128), (2.5, 5.172, .128), (-2.5, 5.172, .128)], (), .125, .03)
# fins: a swept main blade with a short second blade behind it, red inlay, a light at the root
f = Part('FinL', 'head'); tilt = Matrix.Translation((.80, .04, 5.20)) @ Matrix.Rotation(radians(13), 4, 'Y') @ Matrix.Rotation(radians(-10), 4, 'Z') @ Matrix.Rotation(radians(-9), 4, 'X') @ Matrix.Diagonal((1.25, 1.22, .84, 1))
blade = [(-.19, -.20), (-.21, .08), (-.02, .62), (.20, 1.22), (.36, 1.62), (.44, 1.66), (.49, 1.56), (.46, 1.05), (.35, .48), (.20, .02), (.02, -.24)]
prism(f.C, blade, 'x', -.045, .045, tilt); inlay = [(.02, .30), (.16, .72), (.33, 1.28), (.415, 1.48), (.405, 1.04), (.31, .54), (.19, .16), (.08, .06)]
prism(f.R, inlay, 'x', -.060, .060, tilt, .97); prism(f.S, [(-.235, -.02), (-.245, .12), (-.045, .68), (.18, 1.28), (.345, 1.66), (.37, 1.63), (.215, 1.22), (0, .62), (-.19, .10)], 'x', -.052, .052, tilt)
prism(f.C, [(.20, -.10), (.34, .22), (.56, .74), (.70, .98), (.70, .80), (.58, .34), (.40, -.02), (.26, -.16)], 'x', -.032, .032, tilt); prism(f.R, [(.36, .16), (.55, .62), (.645, .80), (.56, .38), (.42, .08)], 'x', -.042, .042, tilt, .95)
prism(f.G, [(-.06, -.06), (-.03, .10), (.05, .20), (.06, .05), (.01, -.08)], 'x', -.066, .066, tilt); rings(f.S, tilt @ Vector((-.07, 0, -.06)), tilt @ Vector((.075, 0, -.06)), ((0, .10), (.9, .10), (1, .07)), 12)
# ================================================================== CHEST
T = Form([(2.96, 0, .02, .50, .36, 2.8), (3.12, 0, .02, .54, .40, 2.8), (3.40, 0, .01, .63, .47, 2.9), (3.72, 0, 0, .78, .55, 3.1), (4.02, 0, 0, .87, .60, 3.3), (4.26, 0, .01, .86, .56, 3.2), (4.44, 0, .03, .70, .47, 2.8), (4.56, 0, .04, .46, .38, 2.4)])
c = Part('Chest', 'torso'); T.solid(c.B, 30)
for i, (z0, z1, w) in enumerate(((3.02, 3.15, 21), (3.17, 3.31, 23), (3.33, 3.50, 25))):       # belly plates
    plate(c.C, T, [(-w, z0 + .03), (-w * .55, z0), (0, z0 - .02), (w * .55, z0), (w, z0 + .03), (w * 1.05, z1), (0, z1 - .025), (-w * 1.05, z1)], [(0, (z0 + z1) / 2, .085)], .05)
for i, (z0, z1, a, b) in enumerate(((3.05, 3.20, 30, 66), (3.25, 3.43, 32, 70), (3.50, 3.70, 38, 76))):      # ribs, a light in the seam
    plate(c.C, T, [(a, z0), (b, z0 + .05), (b + 8, z1 + .04), (a + 3, z1)], [((a + b) / 2, (z0 + z1) / 2 + .03, .085)], .055, mirror=True)
plate(c.G, T, [(46, 3.452), (68, 3.515), (67, 3.555), (45, 3.492)], (), .062, 0, mirror=True); plate(c.G, T, [(30, 3.215), (48, 3.245), (47, 3.275), (29, 3.245)], (), .05, 0, mirror=True)
plate(c.C, T, [(15, 3.70), (19, 4.10), (27, 4.20), (58, 4.18), (74, 4.05), (78, 3.84), (60, 3.68), (36, 3.60)], [(38, 3.90, .15), (62, 3.95, .125)], .075, mirror=True)     # breast plates
plate(c.W, T, [(14, 4.27, .10), (24, 4.13, .115), (44, 4.18), (70, 4.16), (88, 4.18), (96, 4.34), (84, 4.50), (52, 4.545), (24, 4.545), (12, 4.42)], [(34, 4.33, .15), (62, 4.34, .155), (82, 4.34, .14)], .10, mirror=True)      # collar plates over the shoulders
plate(c.C, T, [(20, 4.50), (60, 4.50), (70, 4.60), (20, 4.60)], (), .13, mirror=True)
for z in (4.285, 4.335): plate(c.D, T, [(50, z), (64, z + .005), (64, z + .03), (50, z + .025)], (), .158, .08, mirror=True)
plate(c.W, T, [(0, 3.28, .12), (9, 3.38, .11), (17, 3.56), (27, 3.80), (20, 3.84), (11, 3.72), (0, 3.66, .13), (-11, 3.72), (-20, 3.84), (-27, 3.80), (-17, 3.56), (-9, 3.38, .11)], [(0, 3.50, .175), (14, 3.66, .13), (-14, 3.66, .13)], .09)      # the V under the core
plate(c.D, T, [(-2.4, 3.36), (2.4, 3.36), (2.4, 3.55), (-2.4, 3.55)], (), .165, .05); plate(c.G, T, [(-1.5, 3.37), (1.5, 3.37), (1.5, 3.42), (-1.5, 3.42)], (), .176, .1)
Y0 = -.60; cz = 3.995      # the core's housing: a tall six-sided frame
hx = lambda s, k=1.: [(0, .30 * s * k), (.215 * s, .145 * s), (.215 * s, -.125 * s), (0, -.315 * s * k), (-.215 * s, -.125 * s), (-.215 * s, .145 * s)]
def hexring(g, s0, s1, y0, y1, y2):
    A = [(p[0], y0, cz + p[1]) for p in hx(s0)] + [(p[0], y1, cz + p[1]) for p in hx(s0)] + [(p[0], y1, cz + p[1]) for p in hx(s1)] + [(p[0], y2, cz + p[1]) for p in hx(s1 * .96)]
    g.add(A, [(j * 6 + i, j * 6 + (i + 1) % 6, (j + 1) * 6 + (i + 1) % 6, (j + 1) * 6 + i) for j in range(3) for i in range(6)] + [tuple(range(18, 24))])
hexring(c.C, 1.24, 1.04, Y0 + .10, Y0 - .10, Y0 - .02); hexring(c.S, 1.05, .90, Y0 + .02, Y0 - .135, Y0 - .03)
for sg in (1, -1):      # braces from the housing to the collar
    prism(c.S, [(sg * .10, 4.33), (sg * .17, 4.28), (sg * .30, 4.47), (sg * .23, 4.53)], 'y', -.66, -.44)
# back: shoulder blades, spine
plate(c.W, T, [(108, 3.82), (104, 4.20), (112, 4.46), (136, 4.52), (150, 4.40), (152, 4.0), (140, 3.70), (122, 3.66)], [(128, 4.0, .145), (130, 4.28, .14)], .085, mirror=True)
plate(c.C, T, [(100, 3.52), (98, 3.78), (118, 3.60), (142, 3.62), (150, 3.42), (128, 3.34)], [(122, 3.48, .10)], .06, mirror=True)
for z0, w in ((3.04, 20), (3.20, 21), (3.36, 22)): plate(c.C, T, [(180 - w, z0), (180 + w, z0), (180 + w, z0 + .13), (180 - w, z0 + .13)], [(180, z0 + .065, .10)], .055)
for sg in (1, -1): rings(c.B, (sg * .74, 0, 4.18), (sg * 1.02, 0, 4.18), ((0, .30), (.6, .30), (1, .24)), 18); rings(c.C, (sg * .80, 0, 4.18), (sg * .93, 0, 4.18), ((0, .33), (.2, .345), (.8, .345), (1, .32)), 18)
# the water core: a cut drop in its own part
k = Part('Core', 'torso')
def drop(g, s, y0, d, n=14):
    def prof(a): r = .135 * s * (1 - .30 * max(0, cos(a)) ** 3 * 0); x = r * sin(a) * (1 - .55 * max(0, cos(a)) ** 1.5); z = -.055 * s + r * cos(a) * (1.75 if cos(a) > 0 else 1.12); return x, z
    V = [(prof(TAU * i / n)[0], y0, cz + prof(TAU * i / n)[1]) for i in range(n)] + [(prof(TAU * i / n)[0] * .62, y0 - d, cz - .02 * s + prof(TAU * i / n)[1] * .58) for i in range(n)] + [(0, y0 - d * 1.35, cz - .02 * s)]
    g.add(V, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)])
drop(k.K, 1.15, Y0 - .03, .085)
pl = [(p[0], p[1] + cz) for p in hx(.90)]; prism(k.O, pl, 'y', Y0 + .0, Y0 - .035)
for sg in (1, -1): prism(k.G, [(sg * .155, cz - .10), (sg * .175, cz - .10), (sg * .175, cz + .13), (sg * .155, cz + .12)], 'y', Y0 - .02, Y0 - .05)
# ================================================================== BACK UNIT
b = Part('BackUnit', 'torso'); by = .56
spine = [(-.25, 3.56), (.25, 3.56), (.33, 3.78), (.33, 4.22), (.22, 4.46), (-.22, 4.46), (-.33, 4.22), (-.33, 3.78)]
prism(b.C, spine, 'y', by - .08, by + .24, None, .80); prism(b.D, [(-.12, 3.80), (.12, 3.80), (.15, 4.0), (.10, 4.24), (-.10, 4.24), (-.15, 4.0)], 'y', by + .20, by + .275, None, .9)
prism(b.G, [(-.05, 3.90), (0, 3.85), (.05, 3.90), (.05, 4.10), (0, 4.15), (-.05, 4.10)], 'y', by + .26, by + .295)
prism(b.W, [(-.20, 4.36), (.20, 4.36), (.14, 4.50), (-.14, 4.50)], 'y', by - .06, by + .22, None, .85)
for sg in (1, -1):
    rings(b.C, (sg * .30, by + .10, 4.02), (sg * .36, by + .15, 3.50), ((0, .11), (.12, .145), (.6, .15), (.74, .125), (.8, .125), (1, .155)), 16); rings(b.S, (sg * .335, by + .13, 3.72), (sg * .342, by + .136, 3.66), ((0, .15), (.2, .165), (.8, .165), (1, .15)), 16)
    rings(b.G, (sg * .352, by + .143, 3.57), (sg * .361, by + .151, 3.485), ((0, .09), (1, .128)), 16)
    prism(b.W, [(sg * .20, 4.10), (sg * .40, 4.02), (sg * .44, 4.26), (sg * .30, 4.42), (sg * .18, 4.36)], 'y', by - .02, by + .25, None, .82)
w = Part('WingL', 'torso'); wm = Matrix.Translation((.38, .74, 4.24)) @ Matrix.Rotation(radians(24), 4, 'Z') @ Matrix.Rotation(radians(-16), 4, 'Y')
prism(w.W, [(0, .07), (.20, .16), (.50, .10), (.62, -.10), (.58, -.34), (.40, -.60), (.28, -.66), (.30, -.34), (.18, -.10), (.02, -.08)], 'y', -.03, .035, wm, .96); prism(w.C, [(.06, .02), (.20, .09), (.44, .05), (.53, -.11), (.50, -.30), (.38, -.47), (.38, -.28), (.26, -.06), (.10, -.03)], 'y', -.05, .055, wm, .96)
prism(w.G, [(.30, -.30), (.35, -.28), (.40, -.50), (.33, -.58)], 'y', -.06, .065, wm, .95); rings(w.S, wm @ Vector((.03, -.07, 0)), wm @ Vector((.03, .07, 0)), ((0, .07), (1, .07)), 10)
# ================================================================== HIPS
W = Form([(2.16, 0, .02, .16, .22, 2.6), (2.34, 0, .02, .30, .32, 2.7), (2.56, 0, .02, .54, .40, 3), (2.80, 0, .02, .60, .42, 3), (2.96, 0, .02, .55, .40, 2.9), (3.06, 0, .02, .48, .35, 2.7)])
p = Part('Hips', 'torso'); W.solid(p.B, 28)
plate(p.C, W, [(-22, 2.94), (-25, 2.74), (-17, 2.48), (-14, 2.28), (0, 2.18), (14, 2.28), (17, 2.48), (25, 2.74), (22, 2.94)], [(0, 2.80, .11), (0, 2.45, .13)], .07)
plate(p.G, W, [(-10, 2.855), (10, 2.855), (7, 2.805), (-7, 2.805)], (), .118, .03); plate(p.S, W, [(-15, 2.66), (15, 2.66), (14, 2.62), (-14, 2.62)], (), .125, .05)
plate(p.W, W, [(30, 2.80, .08), (28, 2.96), (52, 3.02), (84, 3.03), (88, 2.86), (78, 2.74), (48, 2.70)], [(46, 2.87, .15), (70, 2.88, .14)], .09, mirror=True)        # belt
plate(p.C, W, [(84, 2.60), (86, 3.0), (128, 3.0), (132, 2.64), (110, 2.54)], [(108, 2.80, .11)], .07, mirror=True); plate(p.W, W, [(134, 2.78), (132, 2.99), (166, 2.99), (168, 2.80)], [(150, 2.89, .11)], .07, mirror=True)
plate(p.C, W, [(150, 2.50), (148, 2.74), (212, 2.74), (210, 2.50), (194, 2.32), (166, 2.32)], [(180, 2.62, .13), (180, 2.44, .11)], .07); plate(p.G, W, [(174, 2.86), (186, 2.86), (186, 2.90), (174, 2.90)], (), .085, 0)
for sg in (1, -1): ball(p.C, (sg * .50, 0, 2.48), .27, 14, 9)
# ================================================================== ARM
ax = 1.28
U = Form([(3.40, ax, 0, .215, .22, 2.6), (3.56, ax, 0, .235, .25, 2.7), (3.86, ax, 0, .25, .27, 2.8), (4.12, ax, 0, .27, .28, 2.5), (4.34, ax, 0, .21, .23, 2.2), (4.44, ax, 0, .08, .1, 2)])
u = Part('UpperArmL', 'arm'); U.solid(u.B, 20); ball(u.C, (ax, 0, 3.44), .215, 14, 9)
plate(u.C, U, [(-48, 3.60), (-52, 3.92), (-30, 4.04), (30, 4.04), (52, 3.92), (48, 3.60), (20, 3.54), (-20, 3.54)], [(0, 3.82, .12), (0, 3.66, .10)], .06)
plate(u.C, U, [(66, 3.66), (62, 3.98), (118, 3.98), (114, 3.66), (90, 3.58)], [(90, 3.84, .11)], .06); plate(u.C, U, [(130, 3.62), (128, 4.0), (232, 4.0), (230, 3.62), (180, 3.55)], [(180, 3.82, .11)], .06)
plate(u.G, U, [(-16, 3.505), (16, 3.505), (18, 3.585), (-18, 3.585)], (), .075, 0); plate(u.S, U, [(-30, 3.475), (30, 3.475), (32, 3.51), (-32, 3.51)], (), .07, 0)
# shoulder plate: a broad wedge with a glass window; the window is a hatch of its own
Q = Form([(3.84, 1.40, 0, .40, .50, 2.6), (4.00, 1.42, 0, .45, .54, 2.8), (4.24, 1.38, 0, .45, .55, 2.9), (4.48, 1.28, 0, .40, .49, 2.7), (4.66, 1.16, .0, .30, .38, 2.5), (4.74, 1.10, .0, .12, .18, 2.2)])
s = Part('ShoulderL', 'arm')
plate(s.C, Q, [(8, 4.06), (6, 4.50), (174, 4.50), (172, 4.06), (130, 3.94), (50, 3.94)], (), .03, -.05, 20)
for sg in (0, 1): plate(s.W, Q, [((180 - a_ if sg else a_), z_, t_) for a_, z_, t_ in ((16, 4.16, .15), (12, 4.36, .16), (22, 4.50, .15), (36, 4.44, .17), (40, 4.22, .19))], (), .17, .06, 20)
for sg in (0, 1): plate(s.G, Q, [((180 - a_ if sg else a_), z_) for a_, z_ in ((20, 4.19), (17, 4.34), (21, 4.345), (24, 4.20))], (), .185, .1, 20)
plate(s.W, Q, [(12, 4.10, .08), (2, 4.34, .09), (10, 4.58, .07), (40, 4.70, .05), (70, 4.60), (58, 4.34), (58, 4.12), (46, 3.96, .10)], [(32, 4.32, .165), (34, 4.52, .13)], .10, step=20)
plate(s.W, Q, [(168, 4.10, .08), (178, 4.34, .09), (170, 4.58, .07), (140, 4.70, .05), (110, 4.60), (122, 4.34), (122, 4.12), (134, 3.96, .10)], [(148, 4.32, .165), (146, 4.52, .13)], .10, step=20)
plate(s.W, Q, [(46, 3.96, .10), (58, 4.12, .12), (90, 4.10, .13), (122, 4.12, .12), (134, 3.96, .10), (112, 3.83, .07), (90, 3.80, .07), (68, 3.83, .07)], [(90, 3.98, .17)], .10, step=20)
plate(s.G, Q, [(64, 4.16), (116, 4.16), (112, 4.52), (68, 4.52)], (), .04, -.02, 14)
rings(s.C, (1.02, 0, 4.24), (1.22, 0, 4.28), ((0, .20), (.5, .24), (1, .20)), 14)
q = Part('HatchL', 'arm')
plate(q.D, Q, [(61, 4.145), (59, 4.36), (70, 4.585), (110, 4.585), (121, 4.36), (119, 4.145), (90, 4.125)], [(90, 4.32, .165), (90, 4.48, .13)], .085, .045, 16)
plate(q.G, Q, [(66, 4.20), (64, 4.34), (72, 4.50), (78, 4.50), (74, 4.34), (77, 4.20)], (), .112, .05); plate(q.G, Q, [(114, 4.20), (116, 4.34), (108, 4.50), (102, 4.50), (106, 4.34), (103, 4.20)], (), .112, .05)
# forearm: a thick gauntlet
fx = 1.30
A = Form([(2.72, fx, 0, .205, .20, 2.6), (2.80, fx, 0, .26, .26, 3), (3.00, fx, 0, .29, .30, 3.1), (3.24, fx, 0, .285, .30, 3), (3.42, fx, 0, .225, .24, 2.6), (3.52, fx, 0, .13, .14, 2.2)])
a = Part('ForearmL', 'arm'); A.solid(a.B, 20)
plate(a.C, A, [(-58, 2.84), (-60, 3.34), (-36, 3.44), (36, 3.44), (52, 3.32), (48, 2.84)], [(0, 3.26, .13), (0, 3.0, .12)], .07)
plate(a.C, A, [(138, 2.84), (134, 3.36), (222, 3.36), (226, 2.84)], [(180, 3.14, .12)], .065); plate(a.C, A, [(238, 2.86), (236, 3.32), (292, 3.32), (290, 2.86)], [(265, 3.1, .10)], .055)
plate(a.W, A, [(-54, 2.77), (-56, 2.92), (0, 2.955), (56, 2.92), (54, 2.77), (0, 2.74)], [(0, 2.85, .15)], .10); plate(a.W, A, [(126, 2.77), (124, 2.92), (236, 2.92), (234, 2.77)], [(180, 2.85, .13)], .09)
plate(a.G, A, [(54, 2.93), (58, 3.34), (72, 3.40), (68, 2.93)], (), .09, 0); plate(a.G, A, [(126, 2.93), (122, 3.34), (108, 3.40), (112, 2.93)], (), .09, 0); plate(a.C, A, [(70, 2.80), (68, 3.42), (112, 3.42), (110, 2.80)], (), .075, 0)
plate(a.G, A, [(-14, 3.02), (14, 3.02), (18, 3.20), (-18, 3.20)], (), .135, .03); plate(a.S, A, [(-22, 2.985), (22, 2.985), (28, 3.235), (-28, 3.235)], (), .118, .03)
t = Part('VentL', 'arm')       # the gauntlet's outer blade: it lifts when the beam fires
plate(t.W, A, [(64, 2.80, .15), (56, 3.06, .17), (60, 3.36, .17), (74, 3.56, .20), (90, 3.74, .25), (106, 3.56, .20), (120, 3.36, .17), (124, 3.06, .17), (116, 2.80, .15), (90, 2.74, .15)], [(90, 2.98, .27), (90, 3.30, .31), (90, 3.54, .29)], .17, .09, 16)
plate(t.C, A, [(84, 2.86), (82, 3.10), (90, 3.24), (98, 3.10), (96, 2.86)], (), .285, .15); plate(t.G, A, [(87, 2.90), (86, 3.08), (90, 3.15), (94, 3.08), (93, 2.90)], (), .297, .2)
# hands: a closed fist and an open palm with the emitter
def hand(P_, open_):
    hx_, hz = fx, 2.74; ball(P_.C, (hx_, 0, hz), .16, 12, 8)
    palm = [(-.20, .0), (-.21, -.20), (-.17, -.36), (.17, -.36), (.21, -.20), (.18, .0)]      # (y, z)
    prism(P_.B, [(y, hz + z) for y, z in palm], 'x', hx_ - .115, hx_ + .10)
    prism(P_.C, [(-.17, hz - .05), (-.18, hz - .24), (-.10, hz - .32), (.12, hz - .32), (.17, hz - .22), (.15, hz - .05)], 'x', hx_ + .08, hx_ + .155, None, .86)        # back of the hand
    prism(P_.G, [(-.06, hz - .12), (-.07, hz - .22), (.06, hz - .22), (.05, hz - .12)], 'x', hx_ + .12, hx_ + .168, None, .9)
    for i in range(4):
        y = -.145 + i * .097; L = (.15, .165, .16, .135)[i]; r = .046
        if open_: path = [Vector((hx_ - .0, y, hz - .35)), Vector((hx_ - .03, y * 1.10, hz - .35 - L)), Vector((hx_ - .09, y * 1.18, hz - .35 - L * 1.75))]
        else: path = [Vector((hx_ + .02, y, hz - .35)), Vector((hx_ - .01, y, hz - .50)), Vector((hx_ - .17, y, hz - .49)), Vector((hx_ - .175, y, hz - .33))]
        for p0, p1 in zip(path, path[1:]): d = (p1 - p0).normalized() * .03; tube(P_.C if p0 is path[0] else P_.B, p0 - d, p1 + d, r * 1.06, r * (.98 if p1 is not path[-1] else .8), 8)
    if open_: th = [Vector((hx_ - .05, -.18, hz - .10)), Vector((hx_ - .11, -.30, hz - .22)), Vector((hx_ - .15, -.33, hz - .36))]
    else: th = [Vector((hx_ - .02, -.12, hz - .16)), Vector((hx_ - .10, -.19, hz - .30)), Vector((hx_ - .20, -.14, hz - .40)), Vector((hx_ - .225, -.0, hz - .42))]
    for p0, p1 in zip(th, th[1:]): d = (p1 - p0).normalized() * .03; tube(P_.C, p0 - d, p1 + d, .066, .058, 8)
    if open_:
        rings(P_.S, (hx_ - .09, 0, hz - .19), (hx_ - .145, 0, hz - .19), ((0, .135), (.6, .135), (1, .11)), 16); rings(P_.G, (hx_ - .12, 0, hz - .19), (hx_ - .158, 0, hz - .19), ((0, .09), (.7, .09), (1, .06)), 16)
hand(Part('FistL', 'arm'), False); hand(Part('PalmL', 'arm'), True)
# ================================================================== LEG
lx = .55
G_ = Form([(1.40, .56, .02, .235, .25, 2.6), (1.60, .56, .01, .26, .29, 2.7), (1.95, lx, 0, .315, .345, 2.8), (2.30, .53, 0, .335, .375, 2.8), (2.56, .50, 0, .27, .31, 2.5), (2.68, .48, 0, .14, .17, 2.2)])
g1 = Part('ThighL', 'leg'); G_.solid(g1.B, 22); ball(g1.C, (.56, .02, 1.42), .235, 14, 9)
plate(g1.C, G_, [(-66, 1.72), (-70, 2.16), (-40, 2.34), (-22, 2.20), (-20, 1.80), (-40, 1.62)], [(-45, 1.98, .10)], .055)
plate(g1.W, G_, [(-16, 1.80, .07), (-20, 2.22), (-4, 2.50, .08), (40, 2.62), (88, 2.64), (116, 2.50), (118, 2.14), (100, 1.84), (62, 1.68), (20, 1.62, .07)], [(20, 2.22, .165), (22, 1.88, .14), (70, 2.24, .15), (66, 1.92, .12)], .09, step=20)
plate(g1.W, G_, [(-8, 2.24, .15), (4, 2.44, .14), (40, 2.55, .14), (58, 2.44, .15), (50, 2.20, .17), (20, 2.06, .19)], [(24, 2.30, .215)], .15, .06, 20)
plate(g1.S, G_, [(4, 1.74), (24, 1.69), (58, 1.75), (57, 1.785), (24, 1.73), (5, 1.78)], (), .15, .06, 20)
plate(g1.D, G_, [(78, 2.06), (74, 2.34), (84, 2.50), (98, 2.46), (102, 2.20), (92, 2.04)], (), .145, .05); plate(g1.G, G_, [(84, 2.12), (82, 2.32), (88, 2.38), (94, 2.30), (94, 2.14)], (), .156, .08)
plate(g1.C, G_, [(128, 1.72), (126, 2.34), (180, 2.42), (232, 2.34), (230, 1.72), (180, 1.60)], [(180, 2.12, .12), (180, 1.84, .10)], .06)
plate(g1.S, G_, [(2, 1.50), (-20, 1.56), (-22, 1.63), (20, 1.58), (62, 1.64), (62, 1.57)], (), .07, 0)
K_ = Form([(1.02, .57, .0, .25, .27, 2.7), (1.22, .57, .0, .28, .31, 2.8), (1.44, .57, .0, .29, .33, 2.8), (1.66, .57, .0, .25, .30, 2.6), (1.76, .57, .0, .20, .25, 2.5)])
kn = Part('KneeL', 'leg')
plate(kn.W, K_, [(-30, 1.22, .10), (-56, 1.46, .09), (-40, 1.74, .08), (-14, 1.70, .12), (0, 1.80, .10), (14, 1.70, .12), (40, 1.74, .08), (56, 1.46, .09), (30, 1.22, .10), (0, 1.00, .12)], [(-16, 1.48, .22), (16, 1.48, .22), (0, 1.20, .22)], .11, step=40)
plate(kn.D, K_, [(-13, 1.34), (-19, 1.56), (0, 1.64), (19, 1.56), (13, 1.34), (0, 1.24)], (), .235, .1); plate(kn.G, K_, [(-7.5, 1.38), (-11, 1.54), (0, 1.59), (11, 1.54), (7.5, 1.38), (0, 1.32)], (), .248, .15)
for sg in (1, -1): rings(kn.C, (.57 + sg * .22, .02, 1.42), (.57 + sg * .36, .02, 1.42), ((0, .17), (.6, .17), (1, .12)), 14); rings(kn.S, (.57 + sg * .32, .02, 1.42), (.57 + sg * .385, .02, 1.42), ((0, .08), (.6, .08), (1, .05)), 10)
N = Form([(.44, .57, .05, .19, .21, 2.5), (.58, .57, .04, .225, .25, 2.7), (.80, .57, .05, .28, .32, 2.8), (1.06, .57, .07, .30, .345, 2.8), (1.28, .57, .05, .255, .29, 2.7), (1.42, .57, .03, .20, .22, 2.4)])
n_ = Part('ShinL', 'leg'); N.solid(n_.B, 22)
plate(n_.W, N, [(-26, .58, .08), (-50, .94, .08), (-22, 1.0, .12), (0, 1.12, .12), (22, 1.0, .12), (50, .94, .08), (26, .58, .08)], [(0, .92, .20), (0, .68, .16)], .09, step=40)
plate(n_.C, N, [(-9, .62), (9, .62), (13, .80), (0, .87), (-13, .80)], (), .19, .1); plate(n_.G, N, [(-5, .66), (5, .66), (7, .77), (0, .81), (-7, .77)], (), .20, .1)
plate(n_.W, N, [(56, .72), (50, .98), (60, 1.22), (88, 1.34), (116, 1.22), (126, .98), (118, .72), (88, .60)], [(70, .98, .13), (106, .98, .13)], .085, step=20)
plate(n_.D, N, [(76, .84), (70, 1.0), (88, 1.20), (106, 1.0), (100, .84), (88, .76)], (), .145, .05); plate(n_.G, N, [(80, .88), (76, 1.0), (88, 1.13), (100, 1.0), (96, .88), (88, .82)], (), .157, .08)
plate(n_.C, N, [(-120, .74), (-126, 1.16), (-88, 1.26), (-54, 1.14), (-58, .76), (-88, .64)], [(-88, .96, .11)], .06, step=20)
plate(n_.W, N, [(138, .84), (134, 1.14), (156, 1.28), (204, 1.28), (226, 1.14), (222, .84), (200, .74), (160, .74)], [(180, 1.06, .16)], .09, step=18); plate(n_.G, N, [(168, .86), (192, .86), (190, .92), (170, .92)], (), .125, .03); plate(n_.C, N, [(144, .56), (140, .72), (220, .72), (216, .56)], [(180, .64, .10)], .06)
plate(n_.S, N, [(-62, .53), (62, .53), (60, .60), (-60, .60)], (), .05, 0)
# boot
bo = Part('BootL', 'leg'); bx = .58
B_ = Form([(-.44, bx, .30, .22, .16, 3.2), (-.34, bx, .28, .27, .25, 3.4), (-.05, bx, .30, .285, .29, 3.4), (.22, bx, .235, .285, .215, 3.4), (.50, bx, .175, .27, .155, 3.2), (.66, bx, .14, .21, .11, 2.8)], None)
M_ = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))        # the form's height runs forward (-Y); its depth is up
M_ = Matrix(((1, 0, 0, 0), (0, 0, -1, .0), (0, 1, 0, 0), (0, 0, 0, 1))); B_.m = M_
B_.solid(bo.B, 22)
sole = [(bx - .24, .47), (bx - .30, .30), (bx - .30, -.30), (bx - .26, -.58), (bx - .14, -.72), (bx + .14, -.72), (bx + .26, -.58), (bx + .30, -.30), (bx + .30, .30), (bx + .24, .47)]
prism(bo.C, sole, 'z', .0, .11, None, .97); prism(bo.B, [(x if abs(y) < .6 else x, y * .96) for x, y in sole], 'z', .10, .15, None, .96)
# a = 180 is up here
plate(bo.W, B_, [(112, .30, .05), (106, .50, .05), (130, .70, .04), (180, .76, .04), (230, .70, .04), (254, .50, .05), (248, .30, .05), (214, .25), (180, .22), (146, .25)], [(180, .52, .12), (150, .46, .10), (210, .46, .10)], .09, step=18)      # toe cap
plate(bo.W, B_, [(140, -.02), (136, .20), (180, .17), (224, .20), (220, -.02)], [(180, .09, .14)], .09, step=18); plate(bo.G, B_, [(162, .16), (160, .235), (200, .235), (198, .16)], (), .07, 0)
plate(bo.W, B_, [(84, -.38, .05), (82, .02, .05), (96, .22, .05), (128, .12), (134, -.16), (122, -.40)], [(106, -.12, .11)], .08, step=18, mirror=False)
plate(bo.W, B_, [(276, -.38, .05), (278, .02, .05), (264, .22, .05), (232, .12), (226, -.16), (238, -.40)], [(254, -.12, .11)], .08, step=18)
prism(bo.W, [(bx - .17, .10), (bx + .17, .10), (bx + .21, .30), (bx + .12, .47), (bx - .12, .47), (bx - .21, .30)], 'y', .38, .53, None, .80); prism(bo.C, [(bx - .09, .19), (bx + .09, .19), (bx + .11, .32), (bx - .11, .32)], 'y', .48, .545)
prism(bo.G, [(bx - .06, .22), (bx + .06, .22), (bx + .075, .29), (bx - .075, .29)], 'y', .52, .555)
rings(bo.C, (bx, .05, .58), (bx, .05, .44), ((0, .20), (.4, .25), (1, .27)), 18)
for y, r in ((-.28, .17), (.24, .14)): rings(bo.S, (bx, y, .03), (bx, y, -.025), ((0, r), (.6, r), (1, r * .9)), 16); rings(bo.G, (bx, y, .0), (bx, y, -.032), ((0, r * .74), (1, r * .70)), 16)        # foot thrusters
# ------------------------------------------------------------------ build: one object per part and material
for name, pt in parts.items():
    for key, geo in pt.g.items():
        o = geo.make(name + '.' + key, MATS_[key].m, 32 if key in 'BKGO' else 0)
        if BEV[key]:
            md = o.modifiers.new('b', 'BEVEL'); md.width = BEV[key]; md.segments = 1; md.limit_method = 'ANGLE'; md.angle_limit = radians(28); md.use_clamp_overlap = True
            bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='b')
            for pg in o.data.polygons: pg.use_smooth = True
            o.data.set_sharp_from_angle(angle=radians(24))
def rescale(name, c, k):
    for n_2, o_ in P.items():
        if n_2.split('.')[0] == name:
            o_.data.transform(Matrix.Translation(c) @ Matrix.Diagonal((*k, 1)) @ Matrix.Translation(-Vector(c)))
for nm in ('FistL', 'PalmL'): rescale(nm, (1.30, 0, 2.78), (1.30, 1.34, 1.24))
rescale('BootL', (.55, .10, 0), (1.14, 1.12, 1.04)); rescale('WingL', (.38, .74, 4.24), (1.15, 1.15, 1.15))
for nm in ('Helmet', 'Visor', 'FinL'): rescale(nm, (0, 0, 4.50), (1.09, 1.07, 1.05))
tot = {}
for n, o in P.items(): a_ = n.split('.')[0]; tot[a_] = tot.get(a_, 0) + tris(o)
print(tot, sum(tot.values()))
if not os.environ.get('BAKE'):
    bpy.ops.wm.save_as_mainfile(filepath=OUT + 'Exo_raw.blend'); sys.exit()
for n_2, o_ in P.items():
    if n_2.startswith('PalmL'): o_.data.transform(Matrix.Translation((3, 0, 0)))      # out of the fist while the shadows are baked
every = dict(P); used = list(MATS)
for group, res in (('head', 1024), ('torso', 1024), ('arm', 1024), ('leg', 1024)):
    names = [n for n in every if parts[n.split('.')[0]].group == group]
    P.clear(); P.update({k_: every[k_] for k_ in names}); own = {m for k_ in names for m in every[k_].data.materials}; MATS[:] = [h_ for h_ in used if h_.m in own]
    for k_, o in every.items(): o.hide_render = k_ not in names or k_.split('.')[0] in ('PalmL',)
    for k_ in names: every[k_].hide_render = False
    bake_all('Exo_' + group, res, ao_floor=.5, ao_samples=28, margin=.0035); every.update(P)
    for o in every.values(): o.hide_render = False
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'Exo_baked.blend')
