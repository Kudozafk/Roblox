"""Terraformer and Dual Water Pistols after the owner's pictures (2027-01-01). 1 unit = 1 stud. Z up, front = +Y.
The origin is where the hand holds the grip. build('Terraformer' | 'Pistol', RES) makes, bakes and exports."""
import importlib, sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
importlib.reload(kit)
from kit import *
V = Vector
# ------------------------------------------------------------------ solids
def solid(g, poly, axis, lo, hi, bevel=.02, seg=1, M=None):
    """poly: 2D outline; axis: 'X' (poly = y,z) 'Y' (poly = x,z) 'Z' (poly = x,y); extruded lo..hi, every edge rounded"""
    bm = bmesh.new()
    def at(p, h): return {'X': (h, p[0], p[1]), 'Y': (p[0], h, p[1]), 'Z': (p[0], p[1], h)}[axis]
    a = [bm.verts.new(at(p, lo)) for p in poly]; b = [bm.verts.new(at(p, hi)) for p in poly]; n = len(poly)
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        es = [e for e in bm.edges if e.calc_face_angle(0) > math.radians(20)]
        bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=seg, profile=.6, affect='EDGES', clamp_overlap=True)
    bm.verts.ensure_lookup_table(); bm.verts.index_update()
    v = [x.co.copy() for x in bm.verts]
    if M: v = [M @ x for x in v]
    g.add(v, [tuple(x.index for x in f.verts) for f in bm.faces]); bm.free()
def box(g, c, s, bevel=.02, M=None, seg=1):
    x, y, z = c; a, b, h = s[0] / 2, s[1] / 2, s[2] / 2
    R = Matrix.Translation(V(c)) @ (M or Matrix())
    solid(g, [(-a, -b), (a, -b), (a, b), (-a, b)], 'Z', -h, h, bevel, seg, R)
def rotx(d): return Matrix.Rotation(math.radians(d), 4, 'X')
def roty(d): return Matrix.Rotation(math.radians(d), 4, 'Y')
def rotz(d): return Matrix.Rotation(math.radians(d), 4, 'Z')
def barrel(g, prof, n, zc, turn=0):
    """a lathe along Y: prof = [(radius, y)]"""
    v = []
    for r, y in prof:
        for i in range(n):
            a = TAU * (i + turn) / n; v.append((math.cos(a) * r, y, zc + math.sin(a) * r))
    g.add(v, grid_faces(len(prof), n, True, True))
def tube(g, r0, r1, y0, y1, n, zc, b=.015, turn=0):
    """a ring with a hole, its edges rounded"""
    p = [(r0, y0 + b), (r0 + b, y0), (r1 - b, y0), (r1, y0 + b), (r1, y1 - b), (r1 - b, y1), (r0 + b, y1), (r0, y1 - b)]
    v = []
    for r, y in p:
        for i in range(n):
            a = TAU * (i + turn) / n; v.append((math.cos(a) * r, y, zc + math.sin(a) * r))
    m = len(p); f = [(j * n + i, j * n + (i + 1) % n, ((j + 1) % m) * n + (i + 1) % n, ((j + 1) % m) * n + i) for j in range(m) for i in range(n)]
    g.add(v, f)
def arcs(g, count, fill, r0, r1, y0, y1, zc, bevel=.018, turn=0, sub=3, skip=()):
    """blocks standing round a barrel"""
    for k in range(count):
        if k in skip: continue
        mid = TAU * (k + turn) / count; w = TAU / count * fill / 2
        A = [mid - w + 2 * w * i / sub for i in range(sub + 1)]
        poly = [(math.cos(a) * r1, zc + math.sin(a) * r1) for a in A] + [(math.cos(a) * r0, zc + math.sin(a) * r0) for a in A[::-1]]
        solid(g, poly, 'Y', y0, y1, bevel)
def rod(g, a, b, r, n=10):
    a, b = V(a), V(b); d = b - a; q = d.to_track_quat('Z', 'Y'); L = d.length; e = min(r * .35, L / 4); v = []
    for rr, h in ((r - e, 0), (r, e), (r, L - e), (r - e, L)):
        for i in range(n):
            t = TAU * i / n; v.append(a + q @ V((math.cos(t) * rr, math.sin(t) * rr, h)))
    g.add(v, grid_faces(4, n))
def strip(g, pts, w, x0, x1):
    P2 = [V(p) for p in pts]; L, Rr = [], []
    for i, p in enumerate(P2):
        d = (P2[min(i + 1, len(P2) - 1)] - P2[max(i - 1, 0)]).normalized(); n = V((-d.y, d.x)) * w
        L.append(p + n); Rr.append(p - n)
    solid(g, [(p.x, p.y) for p in L + Rr[::-1]], 'X', x0, x1, .012)
def bolt(g, pos, out, r=.03, h=.022): rivet(g, V(pos), V(out), r, h)
def octagon(cy, cz, ry, rz, cut=.4):
    return [(cy - ry, cz - rz * cut), (cy - ry * cut, cz - rz), (cy + ry * cut, cz - rz), (cy + ry, cz - rz * cut), (cy + ry, cz + rz * cut), (cy + ry * cut, cz + rz), (cy - ry * cut, cz + rz), (cy - ry, cz + rz * cut)]
def leafshape(L, W, n=9):
    """a pointed leaf, stem at 0,0, tip at 0,L"""
    s = [(W / 2 * math.sin(math.pi * (i / n) ** .8) * (1 - .25 * i / n), L * i / n) for i in range(n + 1)]
    return s + [(-x, y) for x, y in s[-2:0:-1]]
# ------------------------------------------------------------------ materials
def paint(name, base, lo, hi, metal, rough, wear=.8, chip=None):
    m = M(name); big, mid, fine = m.noise(2.2, 5, .6), m.noise(9, 6, .65), m.noise(44, 4, .6)
    c = m.mix(m.ramp(mid, (.25, .34), (.55, 0)), base, lo); c = m.mix(m.ramp(mid, (.52, 0), (.85, .22)), c, hi)
    brush = m.noise(6, 4, .6, m.scale((14, 1.2, 14)))
    c = m.mix(m.ramp(brush, (.56, 0), (.74, .16)), c, hi)
    c = m.mix(m.ramp(m.cavity(.10), (.30, .9), (.85, 0)), c, lo)
    e = m.edge(.016, .02, .28)
    c = m.mix(m.math('MULTIPLY', e, wear), c, hi)
    if chip:
        k = m.math('MULTIPLY', m.ramp(m.noise(15, 6, .75), (.53, 0), (.57, 1)), m.edge(.05, .015, .12))
        c = m.mix(m.math('MULTIPLY', k, .9), c, chip)
    return m.done(c, m.ramp(mid, (.3, min(rough + .12, .95)), (.7, max(rough - .06, .05))), metal, (m.math('ADD', m.math('MULTIPLY', mid, .5), m.math('MULTIPLY', fine, .25)), .25, .004))
def rubber():
    m = M('Rubber'); f = m.noise(30, 5, .6); v = m.voro(60)
    c = m.ramp(f, (.3, '0C0D11'), (.7, '1E2027')); c = m.mix(m.math('MULTIPLY', m.edge(.014, .02, .28), .5), c, '4A4E5A')
    return m.done(c, .75, 0.0, (v, .4, .005))
def flat(name, hexa):
    m = M(name); return m.done(hexl(hexa), .4, 0.0)
def mats(goldtone):
    return dict(
        dark=paint('Graphite', '20232D', '0B0C11', '6C7488', .75, .42, .7),
        white=paint('Plate', 'D8D9E2', '5A5D6B', 'F6F5FA', .25, .42, .85, '3A3D48'),
        gold=paint('Bronze', *goldtone, .9, .3, .9),
        rubber=rubber())
# ------------------------------------------------------------------ the Terraformer
def terraformer():
    Z = .66; D, W, G, R = Geo(), Geo(), Geo(), Geo(); glass, water, caust, glow, leaf = Geo(), Geo(), Geo(), Geo(), Geo()
    # muzzle: a thick ring of dark blocks round stepped, glowing rings
    tube(D, .47, .64, 2.60, 3.00, 30, Z, .02)
    arcs(D, 12, .80, .60, .735, 2.66, 3.06, Z, .022, .5)
    arcs(D, 12, .55, .50, .62, 2.98, 3.07, Z, .012, .5)
    tube(D, .465, .505, 2.80, 2.985, 30, Z, .008)
    tube(D, .395, .485, 2.74, 2.84, 30, Z, .012); tube(D, .315, .41, 2.58, 2.68, 30, Z, .012); tube(D, .235, .33, 2.42, 2.52, 28, Z, .012)
    tube(D, .46, .62, 2.34, 2.64, 30, Z, .012)
    tube(glow, .405, .468, 2.68, 2.745, 30, Z, .01); tube(glow, .325, .40, 2.52, 2.585, 30, Z, .01); tube(glow, .245, .32, 2.36, 2.43, 28, Z, .01)
    barrel(glow, [(.001, 2.44), (.10, 2.43), (.20, 2.39), (.25, 2.34)], 28, Z)
    # the big bronze ring behind it, with lugs
    tube(G, .50, .665, 2.24, 2.60, 30, Z, .03); tube(G, .55, .70, 2.50, 2.58, 30, Z, .015); tube(G, .55, .70, 2.26, 2.34, 30, Z, .015)
    arcs(G, 8, .34, .62, .755, 2.30, 2.54, Z, .025, .5, 2)
    arcs(D, 8, .18, .70, .775, 2.36, 2.48, Z, .01, .5, 1)
    arcs(glow, 8, .10, .665, .70, 2.37, 2.47, Z, .004, 0, 1)
    # front chamber: glass cone with water, ribs over it
    barrel(glass, [(.47, 1.46), (.475, 1.47), (.545, 2.20), (.55, 2.25)], 28, Z)
    barrel(water, [(.38, 1.47), (.41, 1.48), (.475, 2.22), (.45, 2.25)], 28, Z); barrel(caust, [(.435, 1.475), (.505, 2.235)], 28, Z)
    for y, r in ((1.66, .50), (1.92, .525)): tube(W, r - .035, r + .03, y, y + .055, 28, Z, .012)
    for a in (45, 135, 225, 315):
        box(D, (math.cos(math.radians(a)) * .55, 1.85, Z + math.sin(math.radians(a)) * .55), (.10, .86, .07), .02, roty(90 - a) @ rotx(5))
    # the core housing: eight-sided, white over dark
    barrel(D, [(.44, .74), (.56, .78), (.56, 1.40), (.46, 1.48)], 8, Z, .5)
    arcs(W, 8, .80, .50, .625, .84, 1.34, Z, .03, 0, 1, (0, 4))
    arcs(D, 8, .42, .58, .655, .96, 1.22, Z, .015, 0, 1, (0, 4, 2, 6))
    tube(G, .46, .60, 1.40, 1.50, 28, Z, .02); tube(D, .45, .575, 1.50, 1.56, 28, Z, .015)
    for s in (-1, 1):   # the Greenifier Core: a white octagon with the leaf set into it, both sides
        solid(D, octagon(1.09, Z, .42, .46), 'X', s * .50, s * .60, .02)
        ring = octagon(1.09, Z, .40, .44)
        for i in range(8):
            a, b = V((0, *ring[i])), V((0, *ring[(i + 1) % 8])); c = V((0, 1.09, Z))
            a2, b2 = c + (a - c) * .70, c + (b - c) * .70
            solid(W, [(a.y, a.z), (b.y, b.z), (b2.y, b2.z), (a2.y, a2.z)], 'X', min(s * .58, s * .70), max(s * .58, s * .70), .014)
            m_ = (a + b + a2 + b2) / 4; bolt(D, (s * .70, m_.y, m_.z), (s, 0, 0), .026, .018)
        solid(R, octagon(1.09, Z, .275, .30), 'X', min(s * .58, s * .625), max(s * .58, s * .625), .008)
        for ang, L, w, oy, oz in ((0, .40, .21, 0, -.19), (42, .32, .17, .02, -.19), (-42, .32, .17, -.02, -.19)):
            Rm = Matrix.Translation(V((s * .622, 1.09 + oy, Z + oz + .01))) @ Matrix.Rotation(math.radians(ang), 4, 'X')
            solid(leaf, [(x, y) for x, y in leafshape(L, w)], 'X', 0, .03 * s, .008, 1, Rm)
    # rear tank
    barrel(glass, [(.43, -.62), (.435, -.60), (.435, .62), (.43, .64)], 28, Z)
    barrel(water, [(.34, -.61), (.365, -.59), (.365, .61), (.34, .63)], 28, Z); barrel(caust, [(.395, -.60), (.395, .62)], 28, Z)
    tube(G, .36, .525, .60, .74, 30, Z, .025); tube(D, .36, .50, .52, .61, 28, Z, .015); tube(D, .36, .50, -.66, -.56, 28, Z, .015)
    arcs(W, 8, .5, .46, .56, .50, .64, Z, .018, .5, 2)
    arcs(W, 8, .5, .46, .555, -.70, -.54, Z, .018, .5, 2)
    for a in (90, 210, 330):   # bars that hold it
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        box(D, (ca * .475, 0, Z + sa * .475), (.13, 1.2, .07), .02, roty(90 - a))
        if a != 90: box(W, (ca * .505, 0, Z + sa * .505), (.085, .92, .05), .016, roty(90 - a))
    # rear cap
    barrel(D, [(.40, -.64), (.50, -.68), (.50, -.98), (.42, -1.08), (.25, -1.12)], 28, Z)
    arcs(W, 8, .62, .46, .565, -.95, -.72, Z, .022, .5, 2)
    arcs(D, 8, .26, .46, .58, -1.00, -.70, Z, .018, 0, 1); arcs(glow, 8, .12, .56, .592, -.90, -.79, Z, .004, 0, 1)
    tube(G, .22, .34, -1.16, -1.08, 28, Z, .015); tube(W, .30, .43, -1.10, -1.02, 28, Z, .018); barrel(glow, [(.001, -1.15), (.17, -1.14), (.23, -1.10)], 24, Z)
    # carry handle on top
    for y, t in ((.30, 1), (1.18, -1)):
        solid(W, [(y - .16, Z + .44), (y + .16, Z + .44), (y + .11 + .05 * t, Z + .80), (y + .03 * t + .08, Z + .90), (y + .03 * t - .08, Z + .90), (y - .11 + .05 * t, Z + .80)], 'X', -.13, .13, .03)
        solid(D, [(y - .07, Z + .52), (y + .07, Z + .52), (y + .07, Z + .74), (y - .07, Z + .74)], 'X', -.145, .145, .012)
        for s in (-1, 1): bolt(G, (s * .145, y, Z + .63), (s, 0, 0), .035, .02)
    rod(R, (0, .28, Z + .84), (0, 1.20, Z + .84), .085, 14)
    for y in (.50, .62, .74, .86, .98): tube(D, .07, .10, y, y + .05, 14, Z + .84, .01)
    # receiver, grip, trigger
    solid(D, [(-.72, .10), (-.60, -.02), (.18, .02), (.62, -.10), (1.52, -.10), (1.66, .04), (1.66, .20), (-.72, .26)], 'X', -.17, .17, .025)
    for s in (-1, 1):
        x0, x1 = sorted((s * .16, s * .235))
        solid(W, [(-.66, .12), (-.10, .08), (.06, .16), (.60, .16), (.70, .24), (-.66, .26)], 'X', x0, x1, .018)
        solid(W, [(.78, .02), (1.50, .02), (1.60, .12), (1.60, .20), (.90, .20)], 'X', x0, x1, .018)
        solid(glow, [(-.50, .165), (-.16, .145), (-.12, .175), (-.50, .20)], 'X', *sorted((s * .23, s * .243)), .004)
        solid(glow, [(1.02, .09), (1.40, .09), (1.43, .125), (1.02, .125)], 'X', *sorted((s * .23, s * .243)), .004)
        for y, z in ((-.60, .19), (.46, .20), (.88, .14), (1.52, .14)): bolt(D, (s * .235, y, z), (s, 0, 0), .024, .016)
    solid(R, [(-.20, .08), (.15, .06), (.10, -.16), (.03, -.52), (-.02, -.78), (-.34, -.72), (-.30, -.48), (-.24, -.18)], 'X', -.135, .135, .05, 2)
    for k in range(5):
        z = -.10 - k * .12; y = -.055 - k * .034; box(D, (0, y + .155, z), (.20, .045, .06), .015, rotx(-14)); box(D, (0, y - .125, z), (.20, .05, .06), .015, rotx(-14))
    solid(W, [(-.37, -.70), (-.01, -.77), (.00, -.87), (-.39, -.82)], 'X', -.165, .165, .025); solid(G, [(-.30, -.755), (-.09, -.79), (-.09, -.83), (-.30, -.80)], 'X', -.175, .175, .008)
    solid(G, [(.24, .03), (.31, .02), (.29, -.12), (.22, -.26), (.17, -.25), (.22, -.10)], 'X', -.045, .045, .014)   # trigger
    strip(G, [(.60, -.04), (.57, -.28), (.50, -.36), (.38, -.40), (.08, -.36)], .035, -.055, .055)
    # the block under the core, and the white strut back to the grip
    solid(D, [(.80, -.06), (1.42, -.06), (1.36, -.42), (1.26, -.50), (.92, -.50), (.82, -.42)], 'X', -.23, .23, .035)
    for s in (-1, 1):
        solid(W, [(.86, -.10), (1.34, -.10), (1.30, -.24), (.90, -.24)], 'X', *sorted((s * .22, s * .265)), .016)
        solid(glow, [(.98, -.30), (1.20, -.30), (1.18, -.40), (1.00, -.40)], 'X', *sorted((s * .225, s * .24)), .006)
        x0, x1 = sorted((s * .06, s * .15))
        solid(W, [(.90, -.44), (1.06, -.50), (.18, -.98), (.02, -.90)], 'X', x0, x1, .02)
        solid(W, [(-.30, -.84), (.02, -.88), (.18, -.98), (.10, -1.02), (-.30, -.95)], 'X', x0, x1, .02)
    rod(D, (-.16, .12, -.93), (.16, .12, -.93), .05, 10); rod(D, (-.17, .98, -.46), (.17, .98, -.46), .05, 10)
    # hoses from the block into the tank
    for s in (-1, 1):
        pts = [V((s * .24, .84, -.16)), V((s * .36, .66, -.10)), V((s * .42, .44, .06)), V((s * .40, .22, .22))]
        for a, b in zip(pts, pts[1:]): rod(D, a, b, .04, 8)
        bolt(G, pts[-1], (s, 0, .6), .06, .04)
    return dict(dark=D, white=W, gold=G, rubber=R), dict(Glass=glass, Water=water, Caustic=caust, Glow=glow, Leaf=leaf), dict(MuzzlePoint=(0, 3.05, Z), ForePoint=(0, 1.10, -.36))
# ------------------------------------------------------------------ one Dual Water Pistol
def pistol():
    Z = .74; D, W, G, R = Geo(), Geo(), Geo(), Geo(); glass, water, caust, glow = Geo(), Geo(), Geo(), Geo()
    # muzzle: gold ring, white collar, stepped bore with a light in it
    tube(G, .255, .395, 1.74, 2.00, 40, Z, .03); tube(G, .30, .42, 1.90, 1.96, 40, Z, .014)
    arcs(G, 8, .36, .36, .435, 1.76, 1.92, Z, .018, .5, 2)
    tube(D, .215, .285, 1.84, 1.97, 40, Z, .012); tube(D, .15, .23, 1.70, 1.80, 32, Z, .012)
    tube(glow, .222, .282, 1.78, 1.845, 40, Z, .01); tube(glow, .155, .222, 1.64, 1.705, 32, Z, .01); barrel(glow, [(.001, 1.73), (.08, 1.71), (.155, 1.66)], 24, Z)
    tube(D, .285, .36, 1.42, 1.77, 32, Z, .012)
    arcs(W, 6, .72, .31, .415, 1.47, 1.73, Z, .022, .5, 3); arcs(D, 6, .20, .33, .43, 1.50, 1.70, Z, .012, 0, 1)
    arcs(glow, 6, .09, .42, .437, 1.55, 1.65, Z, .003, 0, 1)
    # tank
    barrel(glass, [(.30, .36), (.305, .37), (.305, 1.43), (.30, 1.44)], 32, Z)
    barrel(water, [(.23, .37), (.25, .38), (.25, 1.42), (.23, 1.43)], 32, Z); barrel(caust, [(.277, .375), (.277, 1.425)], 32, Z)
    tube(D, .24, .355, 1.38, 1.47, 32, Z, .014); tube(G, .25, .345, 1.335, 1.385, 32, Z, .012); tube(D, .24, .355, .32, .42, 32, Z, .014)
    for a in (90, 215, 325):
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        box(D, (ca * .325, .90, Z + sa * .325), (.10, 1.04, .05), .015, roty(90 - a))
    box(W, (0, 1.24, Z + .355), (.15, .26, .07), .02); box(W, (0, .55, Z + .355), (.15, .26, .07), .02); box(D, (0, .90, Z + .36), (.08, .40, .05), .012)
    # rear cap with gold lugs
    barrel(D, [(.27, .36), (.34, .32), (.34, .06), (.27, -.02), (.15, -.05)], 24, Z)
    arcs(G, 6, .42, .31, .395, .02, .22, Z, .022, .5, 2); arcs(W, 6, .36, .31, .385, .10, .30, Z, .018, 0, 2)
    tube(G, .13, .21, -.09, -.02, 24, Z, .012); barrel(glow, [(.001, -.07), (.09, -.065), (.14, -.03)], 20, Z)
    # body under the tank
    solid(D, [(-.14, .30), (-.02, .16), (.52, .16), (.68, .10), (1.42, .10), (1.58, .22), (1.58, .46), (-.10, .48)], 'X', -.15, .15, .022)
    for s in (-1, 1):
        x = lambda a, b: sorted((s * a, s * b))
        solid(W, [(-.08, .36), (.10, .26), (.62, .26), (.74, .34), (1.20, .34), (1.34, .44), (1.34, .50), (.02, .50)], 'X', *x(.14, .205), .016)
        solid(W, [(.86, .16), (1.36, .16), (1.48, .25), (1.48, .32), (1.02, .30)], 'X', *x(.14, .20), .016)
        solid(glow, [(.28, .375), (.96, .395), (1.02, .435), (.28, .425)], 'X', *x(.20, .214), .004)
        solid(glow, [(1.06, .20), (1.30, .20), (1.35, .24), (1.06, .24)], 'X', *x(.195, .209), .004)
        solid(G, [(.60, .17), (.80, .17), (.84, .22), (.64, .22)], 'X', *x(.145, .175), .008)
        for y, z in ((.10, .40), (1.20, .44), (.94, .20)): bolt(D, (s * .205, y, z), (s, 0, 0), .020, .014)
    # grip
    solid(R, [(-.20, .20), (.15, .18), (.10, -.10), (.03, -.48), (-.02, -.66), (-.30, -.60), (-.28, -.40), (-.22, -.06)], 'X', -.125, .125, .045, 2)
    for k in range(5):
        z = -.02 - k * .105; y = -.06 - k * .028; box(D, (0, y + .15, z), (.19, .045, .055), .014, rotx(-14)); box(D, (0, y - .118, z), (.19, .05, .055), .014, rotx(-14))
    for s in (-1, 1): solid(D, [(-.13, .06), (.06, .04), (-.01, -.40), (-.18, -.36)], 'X', *sorted((s * .115, s * .145)), .014)
    solid(W, [(-.34, -.56), (.00, -.63), (.02, -.76), (-.38, -.69)], 'X', -.16, .16, .025); solid(G, [(-.28, -.63), (-.06, -.67), (-.05, -.73), (-.29, -.69)], 'X', -.172, .172, .01)
    # trigger and guard
    solid(G, [(.25, .17), (.31, .17), (.29, .03), (.22, -.10), (.17, -.09), (.22, .04)], 'X', -.04, .04, .012)
    strip(G, [(.60, .15), (.57, -.10), (.50, -.18), (.38, -.22), (.08, -.18)], .03, -.05, .05)
    return dict(dark=D, white=W, gold=G, rubber=R), dict(Glass=glass, Water=water, Caustic=caust, Glow=glow), dict(MuzzlePoint=(0, 2.02, Z))

COL = dict(Glass='BFE8FF', Water='1E8CF0', Caustic='8FE0FF', Glow='5CD8FF', Leaf='4BE03A')
def caustic_uv(o, scale):
    """wrap a tank skin: u round the barrel, v along it"""
    me = o.data; uv = me.uv_layers.new(name='atlas') if 'atlas' not in me.uv_layers else me.uv_layers['atlas']
    for p in me.polygons:
        cs = [me.vertices[me.loops[l].vertex_index].co for l in p.loop_indices]; zc = CENTRE
        us = [math.atan2(c.z - zc, c.x) / TAU for c in cs]
        if max(us) - min(us) > .5: us = [u + 1 if u < 0 else u for u in us]
        for l, u, c in zip(p.loop_indices, us, cs): uv.data[l].uv = (u * 2, c.y * scale)
CENTRE = .66
def build(what, RES=1024, bake=True):
    global CENTRE
    reset(); CENTRE = .66 if what == 'Terraformer' else .74
    solids, soft, marks = terraformer() if what == 'Terraformer' else pistol()
    ms = mats(('B4702A', '5A2E0E', 'F0B468') if what == 'Terraformer' else ('D98E1C', '7A4408', 'FFD478'))
    for k, g in solids.items(): g.make(what + '_' + k, ms[k], 40)
    n = sum(tris(o) for o in P.values())
    if bake:
        bake_all(what, RES, ao_floor=.5, ao_samples=48)
    parts = list(P.values()); bpy.ops.object.select_all(action='DESELECT')
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); body = bpy.context.view_layer.objects.active
    body.name = body.data.name = what + '_Body'; P.clear(); P['Body'] = body
    for k, g in soft.items():
        mt = bpy.data.materials.new(what + '_' + k); mt.use_nodes = True; b = mt.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = hexl(COL[k]); b.inputs['Roughness'].default_value = .15
        if k in ('Water', 'Glow', 'Leaf', 'Caustic'): b.inputs['Emission Color'].default_value = hexl(COL[k]); b.inputs['Emission Strength'].default_value = 1.2 if k != 'Glow' else 3
        if k in ('Glass', 'Caustic'): b.inputs['Alpha'].default_value = .18 if k == 'Glass' else .3
        o = g.make(k, mt, 50); o.name = o.data.name = what + '_' + k
        for x in list(o.data.uv_layers):
            if x.name == 'pat': o.data.uv_layers.remove(x)
        if k in ('Caustic', 'Water'): caustic_uv(o, 1.0)
    for k, p in marks.items():
        e = bpy.data.objects.new(what + '_' + k, None); e.location = p; e.empty_display_size = .1; kit.S.collection.objects.link(e)
    return {k: tris(o) for k, o in P.items()}, n

def export(what):
    """glb for Roblox (textures inside) and the .blend"""
    for o in kit.S.objects: o.select_set(o.type in ('MESH', 'EMPTY') and o.name.startswith(what))
    bpy.ops.export_scene.gltf(filepath=OUT + what + '.glb', export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_materials='EXPORT', export_image_format='AUTO')
    bpy.ops.wm.save_as_mainfile(filepath=OUT + what + '.blend', compress=True)
