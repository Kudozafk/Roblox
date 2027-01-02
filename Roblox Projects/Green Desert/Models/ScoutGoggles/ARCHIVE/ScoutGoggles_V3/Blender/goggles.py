"""Scout Goggles V2 (owner's board): the wrap, the goggles and what each upgrade adds. Head = a box of side 1 round 0. Front -Y, Z up."""
import sys; sys.argv=sys.argv[:1]
from kit import *
import kit
from math import *
FINAL = '--final' in os.environ.get('GG','')
random.seed(4)
# ---------- the head's own shape, a little outward ----------
def side_r(a, n=2.7, rx=.545, ry=.545):
    c, s = abs(cos(a)), abs(sin(a)); return 1 / ((c / rx) ** n + (s / ry) ** n) ** (1 / n)
def drop(z):   # how much narrower at this height
    if z > .12: t = (z - .12) / .50; return max(0., 1 - min(t, .9995) ** 2.6) ** (1 / 2.2)
    if z < -.36: return 1 - .30 * min(1, (-.36 - z) / .2) ** 1.5
    return 1.
def R(a, z): return side_r(a) * drop(z)
FR = -pi / 2   # the face looks to -Y
def sharp(x): return 1 - abs(((x / pi) % 2) - 1) * 2       # triangle wave -1..1
def pleat(x): t = sharp(x); return copysign(abs(t) ** .8, t)

class Cloth(Geo): pass
def ribbon(g, a0, a1, zc, wid, off, k=3, amp=.014, seed=0, n=60, m=13, closed=False, thick=.02, uvu=0., radius=None, puff=.5):
    """a band of cloth laid round the head: zc(t), wid(t), off(t) along it; k pleats across"""
    rad = radius or R; v, uv = [], []
    cols = n if closed else n + 1
    for i in range(cols):
        t = i / n; a = a0 + (a1 - a0) * t; w = wid(t); z0 = zc(t)
        for j in range(m):
            q = j / (m - 1) * 2 - 1
            z = z0 + q * w / 2
            body = (1 - abs(q) ** 3.2) ** puff
            wob = .9 * nz(cos(a) * 2, sin(a) * 2, z0 * 3, seed=seed)
            p = pleat(q * pi * k / 2 + wob * 2.6 + seed) * amp * 1.55 * (1 - abs(q) ** 6) * (.75 + .5 * nz(a * 2.1, q, seed=seed + 9))
            fine = .006 * nz(a * 9, q * 3, seed=seed + 3)
            r = rad(a, z) + off(t) * (.25 + .75 * body) + p + fine
            v.append(Vector((cos(a) * r, sin(a) * r, z + .004 * nz(a * 6, q * 2, seed=seed + 5)))); uv.append((uvu + t * abs(a1 - a0) * .62, q * w / 2))
        for j in range(m - 1, -1, -1):  # the inside
            q = j / (m - 1) * 2 - 1; z = z0 + q * w / 2
            if j in (0, m - 1, m // 2):
                r = rad(a, z) + off(t) * .25 - thick; v.append(Vector((cos(a) * r, sin(a) * r, z))); uv.append((uvu + t * abs(a1 - a0) * .62, q * w / 2))
    M_ = m + 3; f = []
    for i in range(n if closed else n):
        for j in range(M_):
            A, B = i * M_ + j, i * M_ + (j + 1) % M_; C = ((i + 1) % cols) * M_
            f.append((A, B, C + (j + 1) % M_, C + j))
    if not closed: f += [tuple(range(M_))[::-1], tuple((cols - 1) * M_ + j for j in range(M_))]
    g.add(v, f, uv)

def wrap():
    g = Geo()
    # crown: a dome whose pleats run over the head from front to back
    rows, n = 11, 64; v, uv, f = [], [], []
    zs = [.17, .26, .34, .41, .47, .52, .555, .583, .602, .613, .618]
    for z in zs:
        for i in range(n):
            a = TAU * i / n; r = R(a, z) + .022
            x, y = cos(a) * r, sin(a) * r
            fold = pleat(x * 26 + 1.6 * nz(x * 2, y * 2, seed=3) + y * 3) * .013 * min(1, (z - .17) * 6)
            k = 1 + fold / max(r, .25)
            v.append((x * k, y * k, z + fold * .9 * (z / .62) ** 2)); uv.append((x * .62 + 3, y * .62))
    f = grid_faces(rows, n, True, False); v.append((0, 0, v[-1][2] + .004)); uv.append((3, 0)); f += [((rows - 1) * n + i, (rows - 1) * n + (i + 1) % n, rows * n) for i in range(n)]
    g.add(v, f, uv)
    # the back and the sides, down to the neck
    ribbon(g, FR - pi, FR + pi, lambda t: -.44, lambda t: .46, lambda t: .03, k=0, amp=0, seed=40, closed=True, n=40, m=5, uvu=23)   # nothing shows through between the folds
    ribbon(g, FR + radians(39), FR + radians(321), lambda t: -.10, lambda t: .84, lambda t: .03, k=5, amp=.012, seed=1, n=46, m=17, uvu=1)
    # forehead: two bands that cross, one more over the top
    def cross(t, c, tilt, ph=0): return c + tilt * cos(TAU * t + ph)
    ribbon(g, FR - pi, FR + pi, lambda t: cross(t, .345, -.055, .5), lambda t: .20 + .035 * sin(TAU * t + 1), lambda t: .058, k=3, amp=.016, seed=2, closed=True, uvu=2)
    ribbon(g, FR - pi, FR + pi, lambda t: cross(t, .425, .115, 1.3), lambda t: .185 + .03 * cos(TAU * t), lambda t: .088, k=3, amp=.015, seed=5, closed=True, uvu=5)
    ribbon(g, FR - pi, FR + pi, lambda t: cross(t, .49, -.085, -1.0), lambda t: .15 + .03 * sin(TAU * t), lambda t: .080, k=2, amp=.014, seed=8, closed=True, uvu=7)
    # over the nose and the mouth
    ribbon(g, FR - pi, FR + pi, lambda t: cross(t, -.265, -.045, .7), lambda t: .235 + .04 * cos(TAU * t), lambda t: .050, k=3, amp=.014, seed=11, closed=True, uvu=9)
    ribbon(g, FR - pi, FR + pi, lambda t: cross(t, -.405, .065, -.6), lambda t: .22 + .03 * sin(TAU * t), lambda t: .086, k=3, amp=.018, seed=14, closed=True, uvu=11)
    # the loose cowl round the neck, lower in front
    def neck(a, z): return side_r(a, 2.2, .53, .50) * (1 + .16 * max(0, (-.44 - z)) / .3)
    ribbon(g, FR - pi, FR + pi, lambda t: -.545 + .05 * cos(TAU * t + .5), lambda t: .25, lambda t: .07 + .04 * (.5 - .5 * cos(TAU * t)) ** 2, k=4, amp=.022, seed=17, closed=True, uvu=13, radius=neck)
    ribbon(g, FR - pi, FR + pi, lambda t: -.655 + .085 * cos(TAU * t - .35), lambda t: .20, lambda t: .055 + .075 * (.5 - .5 * cos(TAU * t)) ** 2, k=3, amp=.022, seed=21, closed=True, uvu=15, radius=neck)
    # the knot at the left temple's back and its two ends with a fringe
    for s, (ax, ay, L, w0, tilt, sd) in enumerate(((.50, .40, .50, .23, .10, 1), (.30, .565, .58, .25, -.05, 7))):
        vv, uu = [], []; rowsn, mm = 12, 11
        o = Vector((ax, ay, 0)).normalized(); tang = Vector((-o.y, o.x, 0))
        for side in (0, 1):
            for i in range(rowsn):
                t = i / (rowsn - 1)
                for j in range(mm):
                    q = j / (mm - 1) * 2 - 1; w = w0 * (.55 + .5 * t ** .7)
                    fold = (pleat(q * pi * 2.4 + sd + t * .8) * .020 + .02 * nz(q * 2, t * 3, seed=sd)) * (.5 + .7 * t)
                    base = Vector((ax, ay, 0)) * (1 + .03 + .10 * sin(t * pi * .9) * .6)
                    vv.append(base + tang * (q * w / 2 + tilt * t * .5) + o * (fold + (.0 if side == 0 else -.016)) + UP * (-.30 - L * t)); uu.append((17 + s * 2 + q * w / 2, t * L))
        nn = rowsn * mm; ff = []
        for i in range(rowsn - 1):
            for j in range(mm - 1):
                A = i * mm + j; ff.append((A, A + 1, A + mm + 1, A + mm)); ff.append((nn + A, nn + A + mm, nn + A + mm + 1, nn + A + 1))
        edge = [i * mm for i in range(rowsn)] + [(rowsn - 1) * mm + j for j in range(1, mm)] + [i * mm + mm - 1 for i in range(rowsn - 2, -1, -1)]
        for p, q in zip(edge, edge[1:]): ff.append((p, q, q + nn, p + nn))
        g.add(vv, ff, uu)
        for j in range(11):    # the fringe
            q = (j / 10 * 2 - 1) * .96; w = w0 * 1.05; c = Vector((ax, ay, 0)) * 1.045 + tang * (q * w / 2 + tilt * .5) + UP * (-.30 - L + .006)
            rr = .0085; ln = .055 + .012 * nz(j, sd); tv = []
            for zz, k in ((0, .7), (-.25, 1.15), (-1, .55)):
                for h in range(4): tv.append(c + tang * cos(h * pi / 2) * rr * k + o * sin(h * pi / 2) * rr * k + UP * zz * ln)
            g.add(tv, grid_faces(3, 4), [(21, .2)] * 12)
    kn, ku = [], []
    for j in range(8):
        for i in range(12):
            a, b = TAU * i / 12, pi * j / 7; p = Vector((sin(b) * cos(a) * .085, sin(b) * sin(a) * .10, cos(b) * .105)); p *= 1 + .12 * pleat(a * 3 + b)
            kn.append(p + Vector((.415, .47, -.29))); ku.append((20 + a * .05, b * .05))
    g.add(kn, grid_faces(8, 12, True, False), ku)
    return g

# ---------- the goggles ----------
CX, CZ, CY, YAW = .232, .092, -.600, radians(13)
def eye(s):
    """frame of one eye: (point, right, up, forward)"""
    fw = Vector((s * sin(YAW), -cos(YAW), -.03)).normalized(); rt = Vector((cos(YAW), s * sin(YAW), 0)).normalized(); up = rt.cross(fw) * -1
    if up.z < 0: up = -up
    return Vector((s * CX, CY, CZ)), rt, up, fw
def turned(g, s, prof, n=40, uvfn=None, a0=0, a1=TAU, mod=None):
    """a turned piece round one eye: prof = [(radius, forward)]"""
    c, rt, up, fw = eye(s); v, uv = [], []; full = abs(a1 - a0 - TAU) < 1e-6; cols = n if full else n + 1
    for r, h in prof:
        for i in range(cols):
            a = a0 + (a1 - a0) * i / n; k = r if not mod else mod(r, h, a, i)
            v.append(c + rt * cos(a) * k + up * sin(a) * k + fw * h); uv.append(uvfn(a, r, h) if uvfn else (a / TAU, h))
    g.add(v, grid_faces(len(prof), cols, full, False), uv)
def closed_turn(g, s, prof, n=40, **k): turned(g, s, prof + [prof[0]], n, **k)
def onrim(s, a, r, h): c, rt, up, fw = eye(s); return c + rt * cos(a) * r + up * sin(a) * r + fw * h, rt * cos(a) + up * sin(a), fw
def box(g, c, x, y, z, sx, sy, sz, b=.006, uv=(0, 0)):
    """a bevelled box; x, y, z: its axes"""
    sec = bevrect(sx, sy, min(b, sx * .45, sy * .45)); v = []
    for h, k in ((-sz / 2, .86), (-sz / 2 + b, 1), (sz / 2 - b, 1), (sz / 2, .86)):
        v += [c + x * p * k + y * q * k + z * h for p, q in sec]
    g.add(v, grid_faces(4, 8), [uv] * len(v))
def tube(g, pts, r, n=8, uv=(0, 0), rf=None):
    fr = []; pts = [Vector(p) for p in pts]; prev = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); s = (prev or (UP if abs(d.z) < .9 else Vector((1, 0, 0)))); s = (s - d * s.dot(d)).normalized(); prev = s; fr.append((p, s, d.cross(s)))
    v = []
    for i, (p, s, o) in enumerate(fr):
        rr = rf(i / (len(pts) - 1)) * r if rf else r; v += [p + s * cos(TAU * k / n) * rr + o * sin(TAU * k / n) * rr for k in range(n)]
    g.add(v, grid_faces(len(pts), n), [uv] * len(v))
def screw(g, p, out, r=.0135, h=.009):
    q = out.normalized().to_track_quat('Z', 'Y'); n = 6; v = []
    for rr, hh in ((1, -.5), (1, .45), (.8, 1)): v += [p + q @ Vector((cos(TAU * i / n) * r * rr, sin(TAU * i / n) * r * rr, hh * h)) for i in range(n)]
    g.add(v, grid_faces(3, n))

def build():
    wrap().make('Wrap', cloth(), 50)
    brass, lth, rub, gold, steel, cyan, amber, iris = metals()
    G = {k: Geo() for k in ('Brass', 'Leather', 'Rubber', 'Iris', 'Lens')}
    # strap round the head, over the cloth
    for s in (1, -1):
        ribbon(G['Leather'], FR + s * radians(38), FR + s * radians(183), lambda t: CZ + .0 - .02 * t, lambda t: .088, lambda t: .085 + .02 * sin(pi * min(1, t * 1.3)), k=0, amp=0, seed=30 + s, n=34, m=6, thick=.01, uvu=0, puff=.16)
        # buckle and keeper on the side
        for da, big in ((92, 1), (74, 0)):
            a = FR + s * radians(da); r = R(a, CZ) + .112; c = Vector((cos(a) * r, sin(a) * r, CZ - .005)); o = outward(a); tg = tangent(a)
            if big:
                for z in (-.058, .058): box(G['Brass'], c + UP * z, tg, o, UP, .088, .020, .018)
                for x in (-.040, .040): box(G['Brass'], c + tg * x, tg, o, UP, .016, .022, .125)
                box(G['Brass'], c + o * .006, UP, o, tg, .013, .014, .085)
            else: box(G['Brass'], c, UP, o, tg, .118, .016, .026)
        for da in (112, 126, 140): a = FR + s * radians(da); rr = R(a, CZ) + .107; screw(G['Brass'], Vector((cos(a) * rr, sin(a) * rr, CZ - .008)), outward(a), .011, .008)
    for s in (1, -1):
        # the soft cup against the face, the leather collar, the brass housing with its knurled front ring
        closed_turn(G['Rubber'], s, [(.178, -.13), (.216, -.125), (.212, -.05), (.196, -.02), (.170, -.02)], 32)
        closed_turn(G['Leather'], s, [(.206, -.072), (.226, -.066), (.226, -.028), (.206, -.020)], 32, uvfn=lambda a, r, h: (a * .22, h))
        closed_turn(G['Brass'], s, [(.158, -.03), (.206, -.03), (.209, -.018), (.209, .012), (.200, .020), (.200, .028), (.188, .047), (.168, .050), (.158, .042)], 36)
        def knurl(r, h, a, i): return r * (1.013 if i % 2 == 0 else .990) if r > .2 else r
        closed_turn(G['Brass'], s, [(.198, .018), (.217, .019), (.219, .024), (.219, .034), (.216, .039), (.198, .040)], 48, mod=knurl)
        for k in range(8): p, o, fw = onrim(s, TAU * (k + .5) / 8, .181, .050); screw(G['Brass'], p, fw, .0115, .008)
        # what one sees through the glass: a dark well with a glowing aperture
        turned(G['Iris'], s, [(.160, .030), (.158, .000), (.120, -.008), (.060, -.012), (.0001, -.013)], 40, uvfn=lambda a, r, h: (cos(a) * r / .16, sin(a) * r / .16))
        dome = [(.1605, .036), (.145, .047), (.115, .058), (.07, .066), (.0001, .069)]
        turned(G['Lens'], s, dome, 32, uvfn=lambda a, r, h: (cos(a) * r / .16, sin(a) * r / .16))
        # the hinge to the strap
        a = 0 if s > 0 else pi; p, o, fw = onrim(s, a, .222, -.035)
        box(G['Brass'], p + o * .012, UP, fw, o, .085, .055, .040); box(G['Brass'], p + o * .035 - fw * .035, UP, fw, o, .060, .050, .050)
        screw(G['Brass'], p + o * .018 + fw * .030 + UP * .022, fw, .010); screw(G['Brass'], p + o * .018 + fw * .030 - UP * .022, fw, .010)
    # the bridge over the nose
    tube(G['Brass'], [(-.055, CY - .020, CZ + .035), (-.028, CY - .040, CZ + .058), (0, CY - .046, CZ + .064), (.028, CY - .040, CZ + .058), (.055, CY - .020, CZ + .035)], .0165)
    tube(G['Brass'], [(-.050, CY - .012, CZ - .020), (0, CY - .030, CZ - .006), (.050, CY - .012, CZ - .020)], .013)
    box(G['Brass'], Vector((0, CY - .048, CZ + .030)), Vector((1, 0, 0)), Vector((0, -1, 0)), UP, .046, .020, .075)
    screw(G['Brass'], Vector((0, CY - .060, CZ + .030)), Vector((0, -1, 0)), .013)
    obs = {'F_Brass': (G['Brass'], brass), 'F_Leather': (G['Leather'], lth), 'F_Rubber': (G['Rubber'], rub)}
    join('Frame', obs); G['Iris'].make('Iris', iris, 60); G['Lens'].make('Lens', glassm(), 80)

    # ---------- ability 1: a little clock at the right temple ----------
    b, d, e = Geo(), Geo(), Geo(); s = 1
    a = FR + radians(57); r = R(a, CZ) + .15; c = Vector((cos(a) * r, sin(a) * r, CZ + .175)); o = (outward(a) + Vector((0, -.35, .12))).normalized(); q = o.to_track_quat('Z', 'Y')
    def disc(g, c, q, prof, n=28, uvs=None):
        v = []; uv = []
        for rr, h in prof:
            for i in range(n): a = TAU * i / n; v.append(c + q @ Vector((cos(a) * rr, sin(a) * rr, h))); uv.append((cos(a) * rr / uvs, sin(a) * rr / uvs) if uvs else (0, 0))
        g.add(v, grid_faces(len(prof), n, True, True), uv)
    disc(b, c, q, [(.052, -.05), (.062, -.03), (.066, -.01), (.066, .012), (.060, .020), (.048, .020), (.046, .012)]); disc(d, c, q, [(.047, .008), (.047, .0125)], uvs=.047)
    for k in range(12): ang = TAU * k / 12; screw(b, c + q @ Vector((cos(ang) * .0665, sin(ang) * .0665, .001)), q @ Vector((cos(ang), sin(ang), 0)), .0075, .006)
    box(b, c + q @ Vector((0, .076, 0)), q @ Vector((1, 0, 0)), q @ Vector((0, 0, 1)), q @ Vector((0, 1, 0)), .022, .022, .022)
    tube(b, [c - o * .03, c - o * .03 - UP * .07 + Vector((-.02, -.01, 0)), onrim(1, radians(35), .215, -.01)[0]], .014)
    join('Core1', {'c1b': (b, brass), 'c1d': (d, dial())})

    # ---------- ability 2: eight lit segments round each lens ----------
    b, e = Geo(), Geo()
    for s in (1, -1):
        closed_turn(b, s, [(.214, .010), (.236, .008), (.240, .014), (.240, .030), (.234, .036), (.214, .036)], 36)
        for k in range(8):
            m = TAU * (k + .5) / 8; h = radians(17)
            closed_turn(e, s, [(.218, .034), (.233, .034), (.232, .043), (.219, .043)], 7, a0=m - h, a1=m + h)
            p, o, fw = onrim(s, TAU * k / 8, .229, .034); box(b, p, o, fw, o.cross(fw), .034, .022, .020)
    join('Core2', {'c2b': (b, steel), 'c2e': (e, cyan)})

    # ---------- ability 3: a scanner on each temple, a rail over the brow, an antenna ----------
    b, d, e = Geo(), Geo(), Geo()
    for s in (1, -1):
        a = FR + s * radians(63); r = R(a, CZ) + .165; c = Vector((cos(a) * r, sin(a) * r, CZ + .005)); o = outward(a); tg = tangent(a) * s; fwd = -tg
        box(b, c, UP, o, tg, .150, .085, .200, .016); box(d, c + o * .034, UP, o, tg, .100, .040, .150, .010)
        for z in (-.030, 0, .030): box(e, c + o * .056 + UP * z + tg * .008, UP, o, tg, .013, .006, .100, .003)
        disc(b, c + fwd * .100, fwd.to_track_quat('Z', 'Y'), [(.050, -.02), (.052, .012), (.044, .026), (.034, .026)], 20); disc(e, c + fwd * .100, fwd.to_track_quat('Z', 'Y'), [(.034, .018), (.026, .024)], 20)
        for z in (-.055, .055): screw(b, c + UP * z + o * .040 + tg * .08, o, .011); screw(b, c + UP * z + o * .040 - tg * .08, o, .011)
        tube(d, [c - tg * .085 + UP * .07, c - tg * .10 + UP * .13 + o * .01, onrim(s, radians(90), .235, .0)[0] + UP * .012], .011)
    tube(b, [onrim(-1, radians(100), .232, .004)[0], (-.10, CY - .035, CZ + .232), (0, CY - .045, CZ + .225), (.10, CY - .035, CZ + .232), onrim(1, radians(80), .232, .004)[0]], .015)
    a = FR - radians(70); r = R(a, CZ) + .19; c = Vector((cos(a) * r, sin(a) * r, CZ + .08)); t = c + Vector((-.06, .10, .36))
    tube(d, [c, c + Vector((0, .01, .05))], .020); tube(b, [c + Vector((0, .01, .04)), (c + t) / 2 + Vector((-.012, 0, .01)), t], .0085); disc(e, t, UP.to_track_quat('Z', 'Y'), [(.006, -.018), (.017, -.008), (.017, .008), (.006, .018)], 10)
    join('Core3', {'c3b': (b, brass), 'c3d': (d, steel), 'c3e': (e, cyan)})

    # ---------- ability 4: gold crowns on the lenses and the artifact eye between them ----------
    b, e, d = Geo(), Geo(), Geo()
    for s in (1, -1):
        closed_turn(b, s, [(.160, .046), (.196, .046), (.204, .056), (.196, .078), (.178, .086), (.166, .080), (.158, .056)], 36)
        for k in range(6):
            p, o, fw = onrim(s, TAU * k / 6 + radians(30), .206, .050); t2 = o.cross(fw)
            v = []
            for h, w, dd in ((-.03, .022, .020), (.02, .022, .018), (.058, .010, .010)): v += [p + fw * h + t2 * x * w + o * y * dd - o * max(0, h) * .35 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            b.add(v, grid_faces(3, 4)); p2 = p + fw * .010 + o * .020; box(e, p2, t2, o, fw, .016, .008, .030, .002)
        closed_turn(e, s, [(.166, .0785), (.180, .0855), (.184, .0835), (.168, .0765)], 40)
    c = Vector((0, CY - .055, CZ + .195)); o = Vector((0, -1, .18)).normalized(); q = o.to_track_quat('Z', 'Y')
    disc(b, c, q, [(.070, -.045), (.082, -.02), (.084, .004), (.074, .016), (.058, .018), (.052, .010)], 32); disc(d, c, q, [(.054, .002), (.054, .008)], 24)
    gem = [Vector((0, 0, .062))]; n = 6
    for rr, h in ((.030, .044), (.046, .018), (.040, .004)): gem += [Vector((cos(TAU * i / n) * rr, sin(TAU * i / n) * rr, h)) for i in range(n)]
    e.add([c + q @ p for p in gem], [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + j * n + i, 1 + (j + 1) * n + i, 1 + (j + 1) * n + (i + 1) % n, 1 + j * n + (i + 1) % n) for j in range(2) for i in range(n)])
    for k in range(4):
        an = pi / 4 + k * pi / 2; dv = q @ Vector((cos(an), sin(an), 0)); box(b, c + dv * .062 + o * .020, q @ Vector((-sin(an), cos(an), 0)), o, dv, .018, .034, .036, .004)
    for s in (-1, 1):     # two wings of gold over the brow
        for k, (L, up) in enumerate(((.20, .060), (.155, .095), (.11, .125))):
            p0 = c + Vector((s * .065, .005, .012 + k * .018)); tip = c + Vector((s * (.065 + L), .085 + .25 * L, up + .035)); mid = (p0 + tip) / 2 + Vector((0, -.02, .022)); wd = .017
            tube(b, [p0, mid, tip], wd, 6, rf=lambda t: (1 - t) ** .6 * .95 + .08)
    join('Core4', {'c4b': (b, gold), 'c4d': (d, steel), 'c4e': (e, cyan)})

    # ---------- storm 1: a brow over each lens with an amber edge ----------
    def shade(r0, r1, h0, h1, lo, hi, g, gm=None):
        for s in (1, -1):
            closed_turn(g, s, [(r0, h0), (r0 + .010, h0), (r1 + .010, h1), (r1, h1)], 20, a0=radians(lo), a1=radians(hi))
            if gm: closed_turn(gm, s, [(r1 - .002, h1 - .003), (r1 + .012, h1 - .003), (r1 + .012, h1 + .007), (r1 - .002, h1 + .007)], 20, a0=radians(lo + 4), a1=radians(hi - 4))
    b, e = Geo(), Geo(); shade(.206, .222, .020, .105, 32, 148, b, e); join('Storm1', {'s1b': (b, brass), 's1e': (e, amber)})
    # ---------- storm 2: louvres at the cheeks, lamps along the frame ----------
    b, e = Geo(), Geo()
    for s in (1, -1):
        for k in range(3): closed_turn(b, s, [(.208 + k * .013, .012 - k * .018), (.246 + k * .012, .002 - k * .018), (.248 + k * .012, -.006 - k * .018), (.208 + k * .013, .002 - k * .018)], 16, a0=radians(222 if s > 0 else 226), a1=radians(314 if s > 0 else 318))
        for an in (203, 337): p, o, fw = onrim(s, radians(an), .228, .016); disc(b, p, fw.to_track_quat('Z', 'Y'), [(.026, -.02), (.026, .012), (.019, .018)], 14); disc(e, p, fw.to_track_quat('Z', 'Y'), [(.018, .014), (.010, .023)], 12)
    join('Storm2', {'s2b': (b, steel), 's2e': (e, amber)})
    # ---------- storm 3: a second glass in front on arms, and two sand filters on the scarf ----------
    b, e, d = Geo(), Geo(), Geo()
    for s in (1, -1):
        closed_turn(b, s, [(.172, .098), (.206, .098), (.212, .106), (.208, .124), (.190, .130), (.174, .122)], 36)
        closed_turn(e, s, [(.182, .1275), (.196, .1285), (.195, .1335), (.183, .1335)], 40)
        for an in (8, 172): p, o, fw = onrim(s, radians(an), .218, .050); box(b, p + fw * .025, o.cross(fw), o, fw, .030, .018, .105, .004); screw(b, p + o * .010 + fw * .050, o, .011)
        a = FR + s * radians(40); r = R(a, -.30) + .085; c = Vector((cos(a) * r, sin(a) * r, -.315)); o = (outward(a) + Vector((0, -.15, -.12))).normalized(); q = o.to_track_quat('Z', 'Y')
        disc(d, c, q, [(.095, -.05), (.100, -.02), (.100, .020), (.092, .030)], 28); disc(b, c, q, [(.094, .026), (.104, .030), (.104, .046), (.092, .054), (.070, .054), (.066, .046)], 32)
        for k in range(5): an = TAU * k / 5; box(b, c + o * .050 + q @ Vector((cos(an) * .034, sin(an) * .034, 0)), q @ Vector((-sin(an), cos(an), 0)), o, q @ Vector((cos(an), sin(an), 0)), .012, .010, .064, .003)
        disc(e, c, q, [(.066, .038), (.064, .043)], 24)
    join('Storm3', {'s3b': (b, brass), 's3d': (d, steel), 's3e': (e, amber)})
    g = Geo()
    for s in (1, -1): turned(g, s, [(.174, .112), (.15, .121), (.10, .129), (.0001, .133)], 32)
    g.make('Filter', glassm('amberglass', 'FFB648'), 80)

def join(name, parts):
    obs = [g.make(k, m, 40) for k, (g, m) in parts.items() if g.v]
    for k in parts: P.pop(k, None)
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    obs[0].name = name; P[name] = obs[0]

# ---------- materials ----------
def pat(h): n = h.n('ShaderNodeUVMap', uv_map='pat'); s = h.n('ShaderNodeSeparateXYZ'); h.l(n.outputs[0], s.inputs[0]); return s.outputs[0], s.outputs[1]
def cloth():
    h = M('cloth'); u, v = pat(h); F = 46.0
    U, V = h.math('MULTIPLY', u, F), h.math('MULTIPLY', v, F)
    fu, fv = h.math('FRACT', h.math('ADD', U, 1000.)), h.math('FRACT', h.math('ADD', V, 1000.))
    # the checked weave: dark where warp or weft is dark, darkest where both are, with slanted ends like houndstooth
    w = h.math('GREATER_THAN', h.math('FRACT', h.math('ADD', fu, h.math('MULTIPLY', h.math('FRACT', h.math('MULTIPLY', h.math('ADD', fu, fv), 2.)), .25))), .52)
    t = h.math('GREATER_THAN', fv, .52)
    k = h.math('MULTIPLY', h.math('ADD', w, t), .5)
    big = h.math('GREATER_THAN', h.math('FRACT', h.math('ADD', h.math('MULTIPLY', u, 3.3), 100.)), .80)
    dye = h.noise(3.2, 4); dust = h.noise(11, 6)
    c = h.mix(k, 'D9BC8C', '7C5B39'); c = h.mix(h.math('MULTIPLY', big, .38), c, '6B4527')
    c = h.mix(h.math('MULTIPLY', h.ramp(dye, (.35, 0.), (.7, 1.)), .30), c, 'B98B55'); c = h.mix(h.math('MULTIPLY', h.ramp(dust, (.5, 0.), (.72, 1.)), .34), c, 'E9D3A6')
    e = h.edge(.012, .01, .12); c = h.mix(h.math('MULTIPLY', e, .42), c, 'F0DDB4')
    c = h.mix(h.math('SUBTRACT', 1.0, h.ramp(h.cavity(.09), (.15, .35), (.9, 1.))), c, '3B2614', 'MIX')
    wx = h.n('ShaderNodeTexWave', wave_type='BANDS', bands_direction='DIAGONAL'); h.l(h.scale((1, 1, 1)), wx.inputs[0]); wx.inputs['Scale'].default_value = 60; wx.inputs['Distortion'].default_value = .8
    return h.done(c, h.math('ADD', .86, h.math('MULTIPLY', dust, .1)), 0.0, (wx.outputs[1], .12, .004), (k, .25, .006), (h.noise(7, 5), .25, .02))
def metal(name, lo, mid, hi, worn, rough=.34, grime='2A1A0E', bump=.12):
    h = M(name); n1, n2 = h.noise(5, 6), h.noise(26, 5)
    c = h.ramp(n1, (.3, lo), (.5, mid), (.72, hi)); e = h.edge(.010, .02, .2)
    c = h.mix(h.math('MULTIPLY', e, .75), c, worn); g = h.ramp(h.cavity(.035), (.25, 1.), (.85, 0.)); c = h.mix(h.math('MULTIPLY', g, .75), c, grime)
    scr = h.ramp(h.noise(70, 3, .5, h.scale((1, 5, 1))), (.60, 0.), (.66, 1.)); c = h.mix(h.math('MULTIPLY', scr, .22), c, worn)
    r = h.math('ADD', rough, h.math('ADD', h.math('MULTIPLY', n2, .22), h.math('MULTIPLY', g, .3)))
    return h, h.done(c, r, h.math('SUBTRACT', 1.0, h.math('MULTIPLY', g, .6)), (n2, bump, .004))
def light(name, core, rim):
    h = M(name); n = h.noise(14, 3); c = h.mix(n, core, rim); h.glow = 1.0; return h.done(c, .25, 0.0)
def glassm(name='glass', col='4FD3FF'):
    h = M(name); return h.done(hexl(col), .05, 0.0)
def metals():
    _, brass = metal('brass', '7E5522', 'B07F34', 'C99A48', 'F0CF86'); _, gold = metal('gold', 'B97A14', 'E0A526', 'F3C650', 'FFF0B8', .2, '4A2A08', .06)
    _, steel = metal('steel', '33373B', '474D52', '5A6166', '9FA8AE', .42, '120F0C')
    h = M('leather'); u, v = pat(h); n = h.noise(9, 6); cr = h.voro(55)
    c = h.ramp(n, (.3, '4A2713'), (.55, '6E3E1F'), (.75, '8A5630')); c = h.mix(h.math('MULTIPLY', h.edge(.01, .02, .2), .6), c, 'B98353')
    st = h.math('MULTIPLY', h.math('GREATER_THAN', h.math('FRACT', h.math('ADD', h.math('MULTIPLY', u, 34.), 100.)), .42), h.math('COMPARE', h.math('ABSOLUTE', v), .034, .0032)); c = h.mix(st, c, 'E2C48C')
    lth = h.done(c, .62, 0.0, (cr, .2, .004), (st, .6, .006))
    h = M('rubber'); n = h.noise(20, 5); rub = h.done(h.ramp(n, (.3, '1B1512'), (.7, '33271F')), .8, 0.0, (n, .3, .004))
    cyan = light('cyan', '35E0FF', '9DF4FF'); amber = light('amber', 'FFA21F', 'FFD27A')
    h = M('iris'); u, v = pat(h); r = h.math('SQRT', h.math('ADD', h.math('MULTIPLY', u, u), h.math('MULTIPLY', v, v))); an = h.math('ARCTAN2', v, u)
    ring = lambda c, w: h.math('COMPARE', r, c, w)
    blades = h.math('MULTIPLY', h.math('GREATER_THAN', h.math('FRACT', h.math('ADD', h.math('ADD', h.math('MULTIPLY', an, 6 / TAU), h.math('MULTIPLY', r, .9)), 10.)), .5), h.math('MULTIPLY', h.math('GREATER_THAN', r, .34), h.math('LESS_THAN', r, .80)))
    tick = h.math('MULTIPLY', h.math('GREATER_THAN', h.math('FRACT', h.math('ADD', h.math('MULTIPLY', an, 24 / TAU), 10.)), .80), h.math('MULTIPLY', h.math('GREATER_THAN', r, .83), h.math('LESS_THAN', r, .93)))
    cross = h.math('MULTIPLY', h.math('MAXIMUM', h.math('COMPARE', u, 0., .012), h.math('COMPARE', v, 0., .012)), h.math('LESS_THAN', r, .34))
    core = h.ramp(r, (.0, 1.), (.16, .9), (.36, .30), (.8, .06), (1., 0.))
    gl = h.math('MAXIMUM', h.math('MAXIMUM', core, h.math('MULTIPLY', ring(.345, .012), 1.)), h.math('MAXIMUM', h.math('MULTIPLY', ring(.81, .012), .9), h.math('MAXIMUM', h.math('MULTIPLY', tick, .8), h.math('MAXIMUM', cross, h.math('MULTIPLY', blades, .20)))), clamp=True)
    c = h.mix(gl, '06222E', '66E6FF'); h.glow = gl; iris = h.done(c, .3, 0.0)
    return brass, lth, rub, gold, steel, cyan, amber, iris
def dial():
    h = M('dial'); u, v = pat(h); r = h.math('SQRT', h.math('ADD', h.math('MULTIPLY', u, u), h.math('MULTIPLY', v, v))); an = h.math('ARCTAN2', v, u)
    tick = h.math('MULTIPLY', h.math('GREATER_THAN', h.math('FRACT', h.math('ADD', h.math('MULTIPLY', an, 12 / TAU), 10.06)), .84), h.math('MULTIPLY', h.math('GREATER_THAN', r, .62), h.math('LESS_THAN', r, .92)))
    hand = h.math('MAXIMUM', h.math('MULTIPLY', h.math('COMPARE', u, 0., .05), h.math('MULTIPLY', h.math('GREATER_THAN', v, -.05), h.math('LESS_THAN', v, .62))), h.math('MULTIPLY', h.math('COMPARE', v, 0., .05), h.math('MULTIPLY', h.math('GREATER_THAN', u, -.05), h.math('LESS_THAN', u, .42))))
    gl = h.math('MAXIMUM', h.math('MAXIMUM', tick, hand), h.math('MULTIPLY', h.math('LESS_THAN', r, 1.), .12)); h.glow = gl
    return h.done(h.mix(gl, '05202B', '7BEBFF'), .3, 0.0)


def thin(o, share):
    m = o.modifiers.new('d', 'DECIMATE'); m.ratio = share; bpy.context.view_layer.objects.active = o
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    for p in o.data.polygons: p.use_smooth = True
    o.data.set_sharp_from_angle(angle=radians(50))

if __name__ == '__main__':
    build(); thin(P['Wrap'], .46)
    for k, o in P.items(): print(k, tris(o), [round(x, 3) for x in o.dimensions])
    bpy.ops.wm.save_as_mainfile(filepath=OUT + 'Goggles_raw.blend')
    if os.environ.get('BAKE'):
        every = dict(P); used = list(MATS); glass = ('Lens', 'Filter')
        def part(names, tag, res, seen):
            P.clear(); P.update({k: every[k] for k in names})
            own = {m for k in names for m in every[k].data.materials}; MATS[:] = [h for h in used if h.m in own]
            for k, o in every.items(): o.hide_render = not (k in names or k in seen)   # a piece is only shaded by what is always there with it
            bake_all(tag, res, ao_floor=.38); every.update(P)
            for o in every.values(): o.hide_render = False
        part(['Wrap'], 'GogglesWrap', 1024, ['Frame']); part(['Frame', 'Iris'], 'GogglesFrame', 1024, ['Wrap'])
        part([k for k in every if k not in ('Wrap', 'Frame', 'Iris') + glass], 'GogglesGear', 1024, ['Wrap', 'Frame'])
        for o in every.values(): o.select_set(True)
        for k in glass: every[k].data.uv_layers.remove(every[k].data.uv_layers['pat'])
        bpy.ops.wm.save_as_mainfile(filepath=OUT + 'Goggles.blend')
        bpy.ops.object.select_all(action='DESELECT')
        for o in every.values(): o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=OUT + 'Goggles.glb', use_selection=True, export_yup=True, export_apply=True, export_image_format='AUTO')
