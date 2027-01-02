"""Five scarabs from one base. 1 unit is about one body length. Front = -Y. Ground = Z 0.
usage: scarab.py <Rarity> <RES> [render]"""
import sys
from kit import *
import kit, emblem, json
WHO = sys.argv[1]; RES = int(sys.argv[2]); ORDER = ['Common', 'Uncommon', 'Rare', 'Legendary', 'OneOfAKind']; LV = ORDER.index(WHO)
random.seed(20 + LV)
# ================================================================== looks
LOOK = {
 'Common':     dict(shell=('1E3A0E', '3E6B1C', '5F9430', '8DBB4E'), sm=.25, sr=.42, trim=('3A2A16', '6B4E2A', '94744A'), tm=.35, tr=.6, dark=('15130F', '2B2620', '473D30'), dm=.15, dr=.6, horn=('3B2F1C', '6A5632', '8F7C50'), hm=.15, hr=.5),
 'Uncommon':   dict(shell=('4A1606', '9A3A0C', 'CF5F18', 'F09A45'), sm=.55, sr=.36, trim=('4A2A12', 'A56A30', 'D9A05C'), tm=.8, tr=.40, dark=('170E0A', '34201A', '553728'), dm=.35, dr=.5, horn=('4A1C08', '8C3F12', 'C4702C'), hm=.45, hr=.42),
 'Rare':       dict(shell=('0A1D42', '164A8E', '2C78C4', '7FC0F0'), sm=.75, sr=.30, trim=('27384E', '6C8CAA', 'B4CFE2'), tm=.9, tr=.32, dark=('0C1118', '1F2B39', '3C4E62'), dm=.6, dr=.42, horn=('122849', '2A5C9A', '6EA9DC'), hm=.75, hr=.32),
 'Legendary':  dict(shell=('6E3E08', 'C5860F', 'EFB62C', 'FFE084'), sm=.92, sr=.26, trim=('8A5210', 'F0BC3C', 'FFEBA0'), tm=.97, tr=.2, dark=('2C1806', '6E4310', 'A8741E'), dm=.8, dr=.42, horn=('A06410', 'F0BA3A', 'FFE998'), hm=.95, hr=.22),
 'OneOfAKind': dict(shell=('241052', '5A2BB4', '2F78D8', '46D6E8'), sm=.72, sr=.24, trim=('8A5418', 'E8B248', 'FFE6A2'), tm=.96, tr=.22, dark=('150B22', '34204E', '5A3B78'), dm=.5, dr=.42, horn=('8F4E22', 'E8AE62', 'FFE9BC'), hm=.75, hr=.26),
}[WHO]

def shell_mat():
    m = M('MAT_' + WHO + '_Shell'); c0, c1, c2, c3 = LOOK['shell']
    big, mid, fine = m.noise(3.2, 5, .6), m.noise(11, 6, .65), m.noise(46, 4, .6)
    streak = m.noise(5, 5, .7, m.scale((9, 1.1, 9)))
    if WHO == 'OneOfAKind':
        # prismatic: violet, sapphire and cyan drift into each other over cut-crystal facets, with threads of gold
        cr = m.n('ShaderNodeTexVoronoi', feature='F1'); cr.inputs['Scale'].default_value = 13; m.l(m.obj, cr.inputs['Vector'])
        sep = m.n('ShaderNodeSeparateColor'); m.l(cr.outputs['Color'], sep.inputs[0]); facet = sep.outputs[0]
        drift = m.math('ADD', m.math('MULTIPLY', big, 1.1), m.math('MULTIPLY', m.math('SUBTRACT', facet, .5), .26))
        c = m.ramp(drift, (.32, '7A2FD6'), (.45, 'A04BE8'), (.55, '3E62E0'), (.66, '2FB4EA'), (.78, '7DF0F0'))
        c = m.mix(m.ramp(streak, (.62, 0), (.8, .5)), c, 'E9A6FF')
        ed = m.n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); ed.inputs['Scale'].default_value = 13; m.l(m.obj, ed.inputs['Vector'])
        vein = m.ramp(ed.outputs['Distance'], (.0, 1), (.045, 0))
        c = m.mix(m.math('MULTIPLY', vein, .75), c, '1C0C44')
        c = m.mix(m.ramp(m.noise(6, 4, .6, dist=1.4), (.49, 0), (.505, .9), (.52, 0)), c, 'F2C860')
        h = m.math('ADD', m.math('MULTIPLY', facet, .5), m.math('SUBTRACT', m.math('MULTIPLY', mid, .3), m.math('MULTIPLY', vein, .5)))
        rough = m.ramp(facet, (.2, .18), (.8, .34))
    else:
        c = m.ramp(m.math('ADD', m.math('MULTIPLY', big, .55), m.math('MULTIPLY', streak, .45)), (.32, c0), (.46, c1), (.58, c2), (.74, c3))
        dig = m.ramp(m.noise(7, 6, .72, m.scale((3.2, .8, 3.2)), 1.1), (.44, 0), (.485, 1), (.53, 0))   # grown grooves
        c = m.mix(m.math('MULTIPLY', dig, .55), c, c0)
        h = m.math('SUBTRACT', m.math('ADD', m.math('MULTIPLY', mid, .55), m.math('MULTIPLY', fine, .18)), m.math('MULTIPLY', dig, .7))
        rough = m.ramp(mid, (.3, LOOK['sr'] + .14), (.7, LOOK['sr'] - .04))
        if WHO == 'Rare': c = m.mix(m.ramp(m.noise(5, 5, .65, dist=1.8), (.485, 0), (.5, .9), (.515, 0)), c, '9BEBFF')
    cav = m.ramp(m.cavity(.07), (.35, .85), (.8, 0)); c = m.mix(cav, c, c0 if WHO != 'Legendary' else '4A2606')
    c = m.mix(m.math('MULTIPLY', m.edge(.012, .07, .34), .75), c, c3 if WHO != 'OneOfAKind' else 'C9B4FF')
    return m.done(c, rough, LOOK['sm'], (h, .55, .010))
def metal_mat(key, mk, rk, name, wear=True, hammer=30):
    m = M('MAT_' + WHO + '_' + name); a, b, c_ = LOOK[key]
    mid, fine = m.noise(16, 6, .65), m.noise(60, 4, .6); ham = m.voro(hammer)
    c = m.ramp(mid, (.3, a), (.5, b), (.75, c_ if wear else b))
    c = m.mix(m.ramp(m.cavity(.045), (.35, .9), (.8, 0)), c, a)
    c = m.mix(m.math('MULTIPLY', m.edge(.008, .02, .3), .85), c, c_)
    h = m.math('ADD', m.math('MULTIPLY', ham, .5), m.math('MULTIPLY', fine, .35))
    return m.done(c, m.ramp(mid, (.3, LOOK[rk] + .15), (.7, LOOK[rk])), LOOK[mk], (h, .45, .006))
def horn_mat():
    m = M('MAT_' + WHO + '_Horn'); a, b, c_ = LOOK['horn']
    ring = m.noise(4, 5, .65, m.scale((2, 2, 9)), .5); f = m.noise(40, 4)
    c = m.ramp(ring, (.3, a), (.5, b), (.72, c_)); c = m.mix(m.ramp(m.cavity(.05), (.35, .8), (.8, 0)), c, a)
    if WHO == 'OneOfAKind': c = m.mix(m.ramp(m.noise(3, 4, .6), (.50, 0), (.62, .75)), c, '8A4AE0')
    c = m.mix(m.math('MULTIPLY', m.edge(.010, .02, .3), .7), c, c_)
    return m.done(c, m.ramp(ring, (.3, LOOK['hr'] + .16), (.7, LOOK['hr'])), LOOK['hm'], (m.math('ADD', ring, m.math('MULTIPLY', f, .3)), .55, .010))
def leather():
    m = M('MAT_Saddle_Leather'); f, v = m.noise(12, 6, .65), m.voro(70)
    c = m.ramp(f, (.3, '2A120A'), (.55, '5A2A18'), (.8, '8A4A2C')); c = m.mix(m.math('MULTIPLY', m.edge(.010, .02, .25), .8), c, 'C08050')
    return m.done(c, m.ramp(f, (.3, .45), (.7, .65)), 0.0, (m.math('ADD', f, m.math('MULTIPLY', v, .6)), .6, .006))
def cloth():
    m = M('MAT_Saddle_Cloth'); uv = m.n('ShaderNodeUVMap', uv_map='pat').outputs[0]; sp = m.n('ShaderNodeSeparateXYZ'); m.l(uv, sp.inputs[0]); u, v = sp.outputs[0], sp.outputs[1]
    f = m.noise(9, 5, .6); c = m.ramp(f, (.3, '0C2A36'), (.55, '12475A'), (.8, '1F6E82'))
    # a woven lattice and a gold key line inside the hem
    lat = m.math('LESS_THAN', m.math('ABSOLUTE', m.math('SUBTRACT', m.math('FRACT', m.math('MULTIPLY', m.math('ADD', u, v), 7)), .5)), .05)
    lat2 = m.math('LESS_THAN', m.math('ABSOLUTE', m.math('SUBTRACT', m.math('FRACT', m.math('MULTIPLY', m.math('SUBTRACT', u, v), 7)), .5)), .05)
    c = m.mix(m.math('MULTIPLY', m.math('MAXIMUM', lat, lat2), .45), c, 'C9973A')
    w = m.math('MULTIPLY', m.math('SINE', m.math('MULTIPLY', u, 420)), m.math('SINE', m.math('MULTIPLY', v, 420)))
    return m.done(c, .88, 0.0, (m.math('ADD', w, f), .35, .004))
def gem():
    col = {'Rare': ('0E6FC8', '9BF0FF'), 'Legendary': ('E08A10', 'FFF0A8'), 'OneOfAKind': ('7A20E0', 'F0B8FF')}.get(WHO, ('401000', 'FFB050')); m = M('MAT_' + WHO + '_Gem')
    f = m.voro(26); return m.done(m.ramp(f, (.15, col[1]), (.6, col[0])), .15, 0.0, (f, .5, .01))
SHELL, TRIM, DARK, HORN, GEM = shell_mat(), metal_mat('trim', 'tm', 'tr', 'Trim'), metal_mat('dark', 'dm', 'dr', 'Under', hammer=22), horn_mat(), gem()
if LV == 4: LEATHER, CLOTH = leather(), cloth()

# ================================================================== geometry tools
Parts = {}      # part name -> list of (Geo, material, smooth)
def G(part, mat, smooth=42):
    for g, m, s in Parts.setdefault(part, []):
        if m is mat and s == smooth: return g
    g = Geo(); Parts[part].append((g, mat, smooth)); return g
def cr(P_, n):
    """a smooth path through points"""
    P_ = [Vector(p) for p in P_]; Q = [2 * P_[0] - P_[1]] + P_ + [2 * P_[-1] - P_[-2]]; out = []
    for i in range(n):
        x = i / (n - 1) * (len(P_) - 1); k = min(int(x), len(P_) - 2); t = x - k; a, b, c, d = Q[k:k + 4]
        out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out
def frames(path, up=None):
    n = len(path); T = [(path[min(n - 1, i + 1)] - path[max(0, i - 1)]).normalized() for i in range(n)]
    s = (up or (UP if abs(T[0].z) < .9 else Vector((0, 1, 0)))).cross(T[0]).normalized(); out = []
    for t in T:
        s = (s - t * s.dot(t)).normalized(); out.append((t, s, t.cross(s)))
    return out
def tube(g, path, sec, up=None):
    F = frames(path, up); v, f = sweep(path, sec, False, lambda i: (path[i], F[i][1], F[i][2])); g.add(v, f)
def hornpiece(g, pts, r0, n=22, sides=10, power=.8, flat=.82, keel=.22, rings=5, tip=.006, up=None, ringamp=.10):
    path = cr(pts, n)
    def sec(t, i):
        r = tip + (r0 - tip) * (1 - t) ** power * (1 + ringamp * max(0, math.sin(t * rings * TAU)) * max(0, 1 - t * 1.6))
        out = []
        for k in range(sides):
            a = TAU * k / sides; q = 1 + keel * max(0, math.cos(a)) ** 6 + keel * .6 * max(0, -math.cos(a)) ** 6
            out.append((math.sin(a) * r * flat, math.cos(a) * r * q))
        return out
    tube(g, path, sec, up)
def collar(g, pts, r, w=.022, at=0.0):
    path = cr(pts, 30); k = int(at * 29); d = (path[k + 1] - path[k]).normalized(); q = d.to_track_quat('Z', 'Y'); c = path[k]
    v, f = lathe([(r * .86, -w), (r * 1.10, -w), (r * 1.20, -w * .5), (r * 1.20, w * .5), (r * 1.08, w), (r * .84, w)], 16); g.add([c + q @ Vector(p) for p in v], f)

class Dome:
    """half of a shell: t runs front to back, f from the middle line (0) to the rim (1). side = +1 / -1"""
    def __init__(s, y0, y1, W, top, rim, px=.92, pz=.80, push=None): s.y0, s.y1, s.W, s.top, s.rim, s.px, s.pz, s.push = y0, y1, W, top, rim, px, pz, push
    def raw(s, t, f):
        a = f * math.pi / 2; w, zt, zr = s.W(t), s.top(t), s.rim(t)
        p = Vector((w * math.sin(a) ** s.px, s.y0 + (s.y1 - s.y0) * t, zr + (zt - zr) * max(0, math.cos(a)) ** s.pz))
        return p + (s.push(t, f) if s.push else Vector())
    def nrm(s, t, f):
        e = .012; t = min(max(t, e), 1 - e); f = min(max(f, e), 1 - e)
        n = (s.raw(t, f + e) - s.raw(t, f - e)).cross(s.raw(t + e, f) - s.raw(t - e, f)); n = n.normalized() if n.length > 1e-9 else UP
        return n if n.dot(Vector((s.raw(t, f).x, 0, .25))) > 0 else -n
    def at(s, t, f, off=0.0, side=1):
        p = s.raw(t, f) + s.nrm(t, f) * off; return Vector((p.x * side, p.y, p.z))
    def n(s, t, f, side=1): q = s.nrm(t, f); return Vector((q.x * side, q.y, q.z))
    def plate(s, g, side, rows, cols, lift=lambda t, f: 0, th=.02, t0=0, t1=1, f0=0, f1=1, ease=True, uv=6):
        out, inn, U = [], [], []
        for j in range(rows):
            x = j / (rows - 1); x = (math.sin((x - .5) * math.pi) * .5 + .5) * .55 + x * .45 if ease else x
            t = t0 + (t1 - t0) * x
            for i in range(cols):
                f = f0 + (f1 - f0) * i / (cols - 1); l = lift(t, f)
                out.append(s.at(t, f, l, side)); inn.append(s.at(t, f, l * .3 - th, side)); U.append((f * uv, t * uv))
        n = len(out); q = grid_faces(rows, cols, False, False); fc = q + [tuple(a + n for a in y[::-1]) for y in q]
        rim = list(range(cols)) + [j * cols + cols - 1 for j in range(1, rows)] + [(rows - 1) * cols + i for i in range(cols - 2, -1, -1)] + [j * cols for j in range(rows - 2, 0, -1)]
        fc += [(rim[k], rim[(k + 1) % len(rim)], rim[(k + 1) % len(rim)] + n, rim[k] + n) for k in range(len(rim))]
        g.add(out + inn, fc, U + U)
    def line(s, g, tf, w, h, side=1, off=0.0, taper=False, n=None, round_=True):
        """a raised band lying on the shell along (t, f) points"""
        n = n or max(8, len(tf) * 5); Q = cr([(a, b, 0) for a, b in tf], n); path = [s.at(min(max(q.x, 0), 1), min(max(q.y, 0), 1), off, side) for q in Q]; N = [s.n(min(max(q.x, 0), 1), min(max(q.y, 0), 1), side) for q in Q]
        def fr(i):
            t = (path[min(n - 1, i + 1)] - path[max(0, i - 1)]); t = t.normalized() if t.length > 1e-9 else Vector((0, 1, 0)); return path[i], N[i].cross(t).normalized(), N[i]
        def sec(t, i):
            k = (max(.12, math.sin(math.pi * min(1, max(0, t))) ** .5) if taper else 1); ww, hh = w * k / 2, h * (k if taper else 1)
            return [(-ww, -h * .5), (-ww, hh * .45), (-ww * .55, hh), (ww * .55, hh), (ww, hh * .45), (ww, -h * .5)]
        v, f = sweep(path, sec, False, fr); g.add(v, f)
def ball(g, c, r, sc=(1, 1, 1), rot=None, sub=2):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); R = rot or Matrix.Identity(3)
    g.add([Vector(c) + R @ Vector((p.co.x * r * sc[0], p.co.y * r * sc[1], p.co.z * r * sc[2])) for p in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces]); bm.free()
def gemset(c, nrm, r, part='Body', long_=1.35):
    """a cut stone in a gold cup"""
    q = nrm.to_track_quat('Z', 'Y'); c = Vector(c)
    v, f = lathe([(r * 1.35, -r * .5), (r * 1.42, r * .12), (r * 1.18, r * .34), (r * .98, r * .16)], 12); g = G(part, TRIM); g.add([c + q @ Vector((p[0], p[1] * long_, p[2])) for p in v], f)
    v, f = lathe([(r * 1.0, r * .05), (r * .92, r * .42), (r * .5, r * .78), (.0005, r * .82)], 8); GG = G('GemsH' if part == 'Head' else {'ShellR': 'GemsR', 'ShellL': 'GemsL'}.get(part, 'Gems') if LV < 4 else 'Gems', GEM, 20); GG.add([c + q @ Vector((p[0], p[1] * long_, p[2])) for p in v], f)

# ================================================================== the base body
fat = 1.0 + (.05 if LV == 4 else 0)
def hump(t, peak, front, p, back=1.0):   # 1 at the peak, `front` at t=0, 0 at t=1
    if t < peak: x = (peak - t) / peak; return 1 - (1 - front) * x ** 1.9
    x = (t - peak) / (1 - peak); return max(0, 1 - x ** p) ** .5
ELY = Dome(-.05, .70, lambda t: .385 * fat * hump(t, .34, .90, 2.5), lambda t: .345 + .06 * t ** 2 + .385 * hump(t, .36, .82, 2.15), lambda t: .345 + .06 * t ** 2 + .02 * math.sin(t * math.pi))
def pro_push(t, f):   # the collar's rear corners sweep out and back into points
    k = max(0, f - .55) / .45; b = max(0, t - .35) / .65; a = (.055 + .030 * LV) * k ** 2.2 * b ** 1.6
    return Vector((a * .9, a * 1.25, a * .30))
PRO = Dome(-.42, .015, lambda t: .265 + .125 * t ** .7 - .02 * t ** 3, lambda t: .575 + .150 * math.sin(min(1, t * 1.12) * math.pi / 2) ** .9, lambda t: .335 + .02 * t, .95, .78, pro_push)
# grooves and overlapping plates grow with rarity
def ely_lift(t, f):
    e = min(1, t / .05) * min(1, (1 - t) / .06) * min(1, (1 - f) / .06) * min(1, f / .05)
    r = abs(math.sin(math.pi * (3.5 if LV < 2 else 2.5) * (f * .96 + .02))) ** .55 * (.010 if LV == 0 else .012 if LV == 1 else .006)
    if LV >= 1:
        n = (0, 2.0, 3.2, 3.2, 3.0)[LV]; u = t * n + .42 * f * (1 if LV != 3 else -1) + .15; r += ((u % 1) ** 1.6) * (0, .018, .032, .028, .028)[LV]
    return r * e
for side, nm in ((1, 'ShellR'), (-1, 'ShellL')):
    ELY.plate(G(nm, SHELL), side, 58, 22, ely_lift, .020, f0=.012)
    T = G(nm, TRIM); w = (.026, .032, .036, .042, .046)[LV]; h = (.014, .018, .022, .026, .028)[LV]
    ELY.line(T, [(.004, .06), (.006, .5), (.02, .97)], w, h, side, .004)                                             # front edge
    ELY.line(T, [(.02, .975), (.2, .975), (.42, .975), (.64, .975), (.82, .97), (.93, .95), (.985, .72), (.997, .3)], w * 1.15, h, side, .002, n=46)   # rim
    ELY.line(T, [(.02, .035), (.3, .035), (.6, .035), (.86, .04), (.975, .06)], w * .72, h * .9, side, .006, n=34)      # seam
    if LV == 1:
        for f0 in (.36, .66): ELY.line(T, [(.05, f0), (.3, f0 + .02), (.55, f0 + .03), (.78, f0 - .02)], .015, .013, side, .014, True)
    if LV == 2:
        for t0 in (.18, .47, .74): ELY.line(T, [(t0 + .07, .10), (t0, .42), (t0 - .06, .72), (t0 - .10, .93)], .017, .014, side, .016, True)
    if LV >= 3:   # engraved scrollwork: a stem with leaves, like the wings of a winged sun
        ELY.line(T, [(.10, .16), (.24, .40), (.42, .52), (.62, .46), (.80, .22)], .020, .016, side, .018, True, n=34)
        for t0, f0, dt, df in ((.20, .34, .10, .34), (.33, .47, .12, .32), (.47, .52, .12, .28), (.60, .47, .10, .30), (.26, .40, .16, -.24), (.44, .52, .15, -.30), (.60, .47, .13, -.26)):
            ELY.line(T, [(t0, f0), (t0 + dt * .35, f0 + df * .55), (t0 + dt, f0 + df)], .017, .015, side, .018, True)
        for t0, f0, r in ((.115, .17, .022), (.40, .52, .020), (.72, .74, .016)) if LV == 3 else ((.14, .74, .026), (.62, .46, .028), (.76, .72, .022), (.88, .40, .020)): gemset(ELY.at(t0, f0, .024, side), ELY.n(t0, f0, side), r, nm)
for side in (1, -1):
    PRO.plate(G('Body', SHELL), side, 26, 18, lambda t, f: .010 * math.sin(math.pi * t) * abs(math.sin(f * math.pi * 2.2)) + (.014 * ((t * 2.2 + .3 * f) % 1) if LV >= 2 else 0) * min(1, t / .1) * min(1, (1 - t) / .1), .024, ease=False)
    T = G('Body', TRIM); w = (.026, .034, .040, .046, .050)[LV]; h = (.015, .020, .024, .028, .030)[LV]
    PRO.line(T, [(.99, .0), (.99, .35), (.99, .7), (.98, .99)], w, h, side, .006, n=26); PRO.line(T, [(.012, .0), (.012, .4), (.012, .98)], w * .9, h, side, .004, n=20)
    PRO.line(T, [(.02, .985), (.35, .985), (.7, .985), (.98, .985)], w * .9, h, side, .0, n=22)
    c, d = PRO.at(.97, .97, .0, side), Vector((side * .55, .80, .12)).normalized()      # the collar's rear corner runs out to a point
    if LV: hornpiece(T, [c - d * .05, c + d * (.035 + .012 * LV), c + d * (.085 + .022 * LV) + Vector((0, 0, .02 * LV))], .034 + .003 * LV, 9, 8, .75, .8, .2, 0)
    if LV >= 2: PRO.line(T, [(.92, .20), (.55, .42), (.30, .75), (.12, .92)], .020, .016, side, .014, True)
    if LV >= 3:
        PRO.line(T, [(.90, .10), (.5, .16), (.2, .34)], .018, .016, side, .016, True); gemset(PRO.at(.60, .62, .018, side), PRO.n(.60, .62, side), .024 + .004 * (LV == 4), 'Body')
if LV >= 3: gemset(PRO.at(.52, .0, .020), Vector((0, -.25, 1)).normalized(), .034, 'Body', 1.5)
# underside: a segmented belly and the leg collars
g = G('Body', DARK, 50); rows = 34; per = 22; v = []
for j in range(rows):
    x = j / (rows - 1); y = -.40 + 1.04 * x; k = max(.03, 1 - abs(2 * x - 1.0) ** 3.2) ** .5; seg = 1 - .055 * (abs(math.sin(x * math.pi * 7.5)) ** 8)
    for i in range(per):
        a = TAU * i / per; v.append((math.cos(a) * .325 * fat * k * seg, y, .345 + .03 * x + math.sin(a) * (.165 if math.sin(a) < 0 else .12) * k * seg))
g.add(v, grid_faces(rows, per))
HIPS = [(.235 * fat, -.265, .315), (.285 * fat, .005, .305), (.260 * fat, .275, .315)]
for hx, hy, hz in HIPS:
    for s in (1, -1): ball(G('Body', DARK, 50), (hx * s, hy, hz), .078, (1.05, 1.0, .95))

# ================================================================== head
hd = G('Head', SHELL if LV != 4 else DARK, 46)
KEYS = [(-.33, .150, .520, .290), (-.42, .190, .565, .255), (-.52, .205, .565, .230), (-.60, .175, .520, .222), (-.68, .118, .445, .232), (-.745, .070, .375, .255), (-.785, .026, .325, .275)]
def hkey(y):
    for a, b in zip(KEYS, KEYS[1:]):
        if y <= a[0] and y >= b[0]: t = (a[0] - y) / (a[0] - b[0]); t = t * t * (3 - 2 * t) * .4 + t * .6; return [a[k] + (b[k] - a[k]) * t for k in (1, 2, 3)]
    return list(KEYS[-1][1:])
v = []; rows, per = 26, 28
for j in range(rows):
    y = -.33 - .455 * j / (rows - 1); w, zt, zb = hkey(y); zc, hz = (zt + zb) / 2, (zt - zb) / 2
    for i in range(per):
        a = TAU * i / per + .11; cx, cz = math.cos(a), math.sin(a); k = (abs(cx) ** 2.7 + abs(cz) ** 2.7) ** (-1 / 2.7); p = Vector((cx * k * w * (1 - .16 * max(0, cz)), y, zc + cz * k * hz))
        for s in (1, -1):    # eye sockets, sunk under the brow
            d = (p - Vector((s * .178, -.575, .440))).length; p.x -= s * .036 * math.exp(-(d / .055) ** 2)
        v.append(p)
hd.add(v, grid_faces(rows, per))
def slab(g, pts, w, th, up=None, taper=1.0, n=16, tipw=.12):
    path = cr(pts, n)
    def sec(t, i): k = (tipw + (1 - tipw) * math.sin(math.pi * min(1, .28 + t * .72)) ** .8) if taper else 1; return bevrect(w * k, th * (.45 + .55 * k), min(w, th) * .22 * k)
    tube(g, path, sec, up)
for s in (1, -1):
    X = lambda *p: [(q[0] * s, q[1], q[2]) for q in p]
    slab(G('Head', TRIM if LV else SHELL, 42), X((.018, -.735, .430), (.085, -.665, .492), (.165, -.575, .520), (.225, -.465, .540), (.262, -.345 + .02, .580 + .012 * LV)), .070 + .006 * LV, .034 + .003 * LV, Vector((0, .3, 1)))                # angry brow
    slab(G('Head', TRIM if LV >= 2 else SHELL, 42), X((.055, -.770, .320), (.130, -.690, .325), (.200, -.580, .335), (.232, -.460, .350), (.225, -.350, .390)), .072, .030, Vector((0, 0, 1)))   # cheek guard
    hornpiece(G('Head', HORN, 40), X((.085, -.700, .268), (.120, -.800, .235), (.095, -.895, .205), (.022, -.945, .195)), .036 + .003 * LV, 14, 8, .7, .7, .3, 0, up=Vector((0, 0, 1)))                                                             # mandibles
    if LV >= 2: hornpiece(G('Head', TRIM, 40), X((.215, -.500, .345), (.300, -.470, .330), (.345, -.410, .330)), .026, 9, 7, .8, .7, .2, 0)
    # the eye: a slanted almond
    R = Matrix.Rotation(s * math.radians(-24), 3, 'Y') @ Matrix.Rotation(s * math.radians(28), 3, 'Z')
    ball(G('Eyes', GEM, 60), (s * .152, -.585, .447), .046, (.62, 1.05, .56), Matrix.Rotation(math.radians(-22), 3, 'X') @ Matrix.Rotation(s * math.radians(-30), 3, 'Z'), 3)
slab(G('Head', TRIM if LV else SHELL, 42), [(0, -.795, .345), (0, -.735, .425), (0, -.64, .520), (0, -.52, .585), (0, -.38, .600)], .055 + .006 * LV, .036, Vector((1, 0, 0)))
if LV >= 3: gemset((0, -.575, .585), Vector((0, -.75, .66)).normalized(), .030, 'Head', 1.4)
# ================================================================== horns: the biggest difference between them
H_, HT = G('Head', HORN, 38), G('Head', TRIM, 42)
def pair(pts, r, **k):
    for s in (1, -1): hornpiece(H_, [(p[0] * s, p[1], p[2]) for p in pts], r, **k)
def pcollar(pts, r, at=.0, w=.02):
    for s in (1, -1): collar(HT, [(p[0] * s, p[1], p[2]) for p in pts], r, w, at)
if LV == 0:
    N = [(0, -.630, .500), (0, -.745, .640), (0, -.800, .800), (0, -.755, .960), (0, -.655, 1.060)]; hornpiece(H_, N, .064, 26, 12, .85, .8, .2, 6); collar(HT, N, .066, .016, .03)
    for s in (1, -1): hornpiece(G('Body', HORN, 40), [(s * .16, -.26, .660), (s * .205, -.285, .745), (s * .195, -.345, .815)], .036, 12, 8, .8)
elif LV == 1:
    N = [(0, -.625, .500), (0, -.775, .660), (0, -.850, .860), (0, -.800, 1.060), (0, -.660, 1.200)]; hornpiece(H_, N, .074, 30, 12, .85, .8, .24, 7); collar(HT, N, .076, .020, .03)
    hornpiece(H_, [(0, -.835, .860), (0, -.925, .930), (0, -.955, 1.030)], .032, 12, 8, .8)
    for s in (1, -1): hornpiece(G('Body', HORN, 40), [(s * .165, -.25, .665), (s * .235, -.27, .790), (s * .225, -.35, .905), (s * .165, -.43, .965)], .046, 16, 9, .8)
elif LV == 2:
    N = [(0, -.620, .500), (0, -.800, .650), (0, -.905, .870), (0, -.860, 1.110), (0, -.700, 1.300)]; hornpiece(H_, N, .080, 32, 12, .85, .72, .34, 8); collar(HT, N, .082, .022, .03); collar(HT, N, .062, .013, .34)
    hornpiece(H_, [(0, -.885, .880), (0, -.990, .960), (0, -1.030, 1.090)], .034, 12, 8, .8, .7, .4)
    for s in (1, -1):
        hornpiece(H_, [(s * .170, -.470, .555), (s * .300, -.500, .660), (s * .345, -.575, .800), (s * .290, -.655, .920)], .044, 18, 9, .8, .75, .3)
        hornpiece(G('Body', HORN, 40), [(s * .175, -.23, .670), (s * .260, -.22, .800), (s * .255, -.29, .940), (s * .185, -.38, 1.020)], .050, 16, 9, .8, .75, .3)
elif LV == 3:
    A = [(.125, -.520, .555), (.300, -.640, .660), (.410, -.760, .860), (.390, -.800, 1.100), (.255, -.745, 1.310)]; pair(A, .082, n=34, sides=12, power=.82, flat=.82, keel=.26, rings=8); pcollar(A, .084, .03, .024); pcollar(A, .070, .30, .013); pcollar(A, .058, .46, .010)
    C = [(0, -.640, .500), (0, -.740, .600), (0, -.775, .720), (0, -.735, .840)]; hornpiece(H_, C, .050, 18, 10, .85, .75, .3); collar(HT, C, .052, .014, .04)
    for s in (1, -1):
        hornpiece(H_, [(s * .385, -.750, .830), (s * .485, -.800, .900), (s * .515, -.830, 1.010)], .030, 11, 8, .8, .75, .3)
        for y, h in ((-.20, .19), (-.10, .14)): hornpiece(G('Body', TRIM, 40), [(s * .175, y, .690), (s * .225, y - .01, .690 + h * .6), (s * .215, y - .06, .690 + h)], .036, 12, 8, .8, .7, .3)
else:
    A = [(.130, -.515, .550), (.330, -.625, .640), (.480, -.760, .860), (.490, -.830, 1.150), (.330, -.800, 1.430), (.200, -.730, 1.530)]; pair(A, .098, n=42, sides=14, power=.80, flat=.84, keel=.26, rings=9); pcollar(A, .100, .03, .028); pcollar(A, .088, .22, .016); pcollar(A, .078, .34, .012); pcollar(A, .066, .47, .010)
    C = [(0, -.620, .520), (0, -.720, .640), (0, -.760, .790), (0, -.715, .950)]; hornpiece(H_, C, .054, 20, 10, .85, .75, .3); collar(HT, C, .056, .016, .04)
    for s in (1, -1):
        hornpiece(H_, [(s * .470, -.745, .830), (s * .585, -.790, .890), (s * .640, -.830, 1.010)], .036, 12, 8, .8, .75, .3); hornpiece(H_, [(s * .498, -.810, 1.060), (s * .590, -.870, 1.130), (s * .610, -.900, 1.240)], .028, 11, 8, .8, .75, .3)
        hornpiece(H_, [(s * .075, -.560, .580), (s * .115, -.600, .720), (s * .105, -.600, .850)], .034, 13, 8, .8, .75, .3)
        for y, h, x in ((-.30, .17, .165), (-.19, .21, .185), (-.07, .16, .195)): hornpiece(G('Body', TRIM, 40), [(s * x, y, .685), (s * (x + .06), y - .005, .685 + h * .6), (s * (x + .055), y - .06, .685 + h)], .038, 12, 8, .8, .7, .3)
        gemset((s * .292, -.605, .690), Vector((s * .5, -.6, .6)).normalized(), .022, 'Head')

# ================================================================== legs: made once, pointing along +X from the joint
thick = (1.0, 1.06, 1.08, 1.16, 1.34)[LV]; L1, L2, L3 = .335, .465, .125
def loft(g, keys, n=10, e=2.4):
    v = []
    for x, wy, zt, zb in keys:
        zc, hz = (zt + zb) / 2, (zt - zb) / 2
        for i in range(n):
            a = TAU * i / n; cy, cz = math.cos(a), math.sin(a); k = (abs(cy) ** e + abs(cz) ** e) ** (-1 / e); v.append((x, cy * k * wy * thick, zc * thick + cz * k * hz * thick))
    g.add(v, grid_faces(len(keys), n))
def armour(part, keys, spike=None):
    """a plate lying over the top of a leg segment, with a trimmed edge"""
    g = G(part, SHELL if LV else DARK, 42); T = G(part, TRIM, 42); n = 9; out, inn = [], []
    for x, w, z, drop in keys:
        for i in range(n):
            a = (i / (n - 1) * 2 - 1); y = a * w * thick; zz = (z - drop * abs(a) ** 2.2) * thick; out.append(Vector((x, y, zz + .012))); inn.append(Vector((x, y * .93, zz - .010)))
    m = len(out); q = grid_faces(len(keys), n, False, False); f = q + [tuple(a + m for a in y[::-1]) for y in q]; R = list(range(n)) + [j * n + n - 1 for j in range(1, len(keys))] + [(len(keys) - 1) * n + i for i in range(n - 2, -1, -1)] + [j * n for j in range(len(keys) - 2, 0, -1)]
    f += [(R[k], R[(k + 1) % len(R)], R[(k + 1) % len(R)] + m, R[k] + m) for k in range(len(R))]; g.add(out + inn, f)
    if LV:
        for e in (0, len(keys) - 1):
            path = [out[e * n + i] for i in range(n)]; tube(T, path, lambda t, i: bevrect(.018 * thick, .016 * thick, .004), Vector((1, 0, 0)))
loft(G('Femur', DARK, 46), [(-.030, .030, .030, -.030), (-.010, .050, .052, -.052), (.05, .058, .064, -.062), (.13, .060, .072, -.058), (.22, .050, .058, -.046), (.318, .043, .046, -.040), (.352, .030, .030, -.030)])
armour('Femur', [(.035, .052, .064, .030), (.09, .064, .086, .044), (.17, .066, .094, .048), (.25, .056, .082, .040), (.332, .040, .070, .024)])
hornpiece(G('Femur', HORN, 40), [(.300, 0, .070 * thick), (.350, 0, .112 * thick), (.378, 0, .160 * thick)], .026 * thick, 9, 7, .8, .8, .2, 0, up=Vector((0, 1, 0)))
loft(G('Tibia', DARK, 46), [(-.026, .026, .026, -.026), (.0, .042, .042, -.042), (.05, .044, .046, -.044), (.16, .038, .042, -.034), (.30, .030, .034, -.026), (.43, .034, .036, -.030), (.466, .027, .026, -.026), (.480, .018, .016, -.016)])
armour('Tibia', [(.030, .040, .052, .026), (.10, .050, .072, .036), (.20, .044, .066, .032), (.315, .034, .050, .024)])
if LV >= 3: armour('Tibia', [(.335, .036, .046, .022), (.380, .046, .062, .034), (.435, .040, .054, .028)])
for x, l in ((.13, .055), (.24, .062), (.35, .055)) if LV else ((.18, .045), (.31, .045)):
    hornpiece(G('Tibia', HORN, 40), [(x, 0, -.030 * thick), (x + .022, 0, -.030 * thick - l * .6), (x + .055, 0, -.030 * thick - l)], .016 * thick, 7, 6, .8, .8, .1, 0, up=Vector((0, 1, 0)))
loft(G('Foot', DARK, 46), [(-.020, .018, .018, -.018), (.0, .030, .030, -.030), (.035, .032, .032, -.028), (.075, .026, .024, -.022), (.095, .018, .014, -.016)])
for s in (1, -1): hornpiece(G('Foot', HORN, 40), [(.070, s * .010, -.004), (.108, s * .036, .002), (.140, s * .040, -.018), (.152, s * .030, -.040)], .020 * thick, 10, 7, .7, .8, .2, 0)

# ================================================================== the saddle (One of a Kind only)
if LV == 4:
    LG, CG, TG = G('Saddle', LEATHER, 44), G('Saddle', CLOTH, 50), G('Saddle', TRIM, 40)
    tq = lambda y: (y - ELY.y0) / (ELY.y1 - ELY.y0)
    # ---- the hanging cloth: over the shell, then straight down past the rim, ending in a point
    def drape(side, y, v):      # v 0 at the seat .. 1 at the hem; y across
        t = tq(y); cut = .62
        if v < cut: f = .30 + .70 * v / cut; p = ELY.at(t, min(f, 1), .050 + .012 * v / cut, side); return p
        k = (v - cut) / (1 - cut); p = ELY.at(t, 1, .062, side); mid = 1 - abs((y - .235) / .125); drop = .13 + .150 * max(0, mid)
        return p + Vector((side * .028 * math.sin(k * 1.8), 0, -drop * k))
    for side in (1, -1):
        rows, cols = 26, 13; out, U = [], []
        for j in range(rows):
            for i in range(cols): out.append(drape(side, .110 + .250 * i / (cols - 1), j / (rows - 1))); U.append((i / (cols - 1) * .62, j / (rows - 1) * 1.5))
        def nn(j, i):
            a = out[j * cols + min(cols - 1, i + 1)] - out[j * cols + max(0, i - 1)]; b = out[min(rows - 1, j + 1) * cols + i] - out[max(0, j - 1) * cols + i]; n = a.cross(b).normalized(); return n if n.x * side > -.2 and (n.x * side + n.z) > 0 else -n
        N = [nn(j, i) for j in range(rows) for i in range(cols)]; inn = [p - n * .012 for p, n in zip(out, N)]; m = len(out); q = grid_faces(rows, cols, False, False); f = q + [tuple(a + m for a in y[::-1]) for y in q]
        rim = list(range(cols)) + [j * cols + cols - 1 for j in range(1, rows)] + [(rows - 1) * cols + i for i in range(cols - 2, -1, -1)] + [j * cols for j in range(rows - 2, 0, -1)]
        f += [(rim[k], rim[(k + 1) % len(rim)], rim[(k + 1) % len(rim)] + m, rim[k] + m) for k in range(len(rim))]; CG.add(out + inn, f, U + U)
        border = [(j, 0) for j in range(rows)] + [(rows - 1, i) for i in range(1, cols)] + [(j, cols - 1) for j in range(rows - 2, -1, -1)]
        path = [out[j * cols + i] for j, i in border]; Nn = [N[j * cols + i] for j, i in border]
        def fr(i): t = (path[min(len(path) - 1, i + 1)] - path[max(0, i - 1)]).normalized(); return path[i], Nn[i].cross(t).normalized(), Nn[i]
        v, f = sweep(path, lambda t, i: bevrect(.026, .022, .006), False, fr); TG.add(v, f)
        # the scarab on the cloth
        E = emblem.build(line=.036); c = drape(side, .235, .80); fwd = Vector((0, side, 0)); n = N[int(.80 * (rows - 1)) * cols + cols // 2]; up = (UP - n * n.dot(UP)).normalized(); rt = up.cross(n).normalized()
        for polys, ex, bv, mat in ((E['frame'], .012, .008, TRIM), (E['cells'], .004, .014, GEM)):
            v, f = curve_mesh([p.simplify(.003) for p in polys], ex, bv, 1); gg = G('Saddle' if mat is TRIM else 'Gems', mat, 40 if mat is TRIM else 20); gg.add([c + (rt * p.x + up * (p.y - .06)) * .175 + n * (.010 + p.z * .35) for p in v], f)
        # tassels on the hem
        for i in (2, 6, 10):
            p = out[(rows - 1) * cols + i]; v, f = lathe([(.004, .010), (.012, .004), (.014, -.010), (.009, -.018), (.016, -.050), (.013, -.075), (.002, -.078)], 9); TG.add([p + Vector(q) for q in v], f)
        # straps over the shell, with buckles
        for y in (.055, .420):
            t = tq(y); ELY.line(LG, [(t, .05), (t, .35), (t, .7), (t, .99)], .046, .020, side, .022, n=24)
            p, n = ELY.at(t, .78, .046, side), ELY.n(t, .78, side); a = Vector((0, 1, 0)); b = n.cross(a).normalized(); ring = [p + a * x * .036 + b * z * .030 for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            loop = [ring[k // 4 % 4].lerp(ring[(k // 4 + 1) % 4], (k % 4) / 4) for k in range(16)]
            v, f = sweep(loop, lambda t, i: bevrect(.012, .014, .003), True, lambda i: ((loop[i]), (loop[i] - p).normalized(), n)); TG.add(v, f)
            low = ELY.at(t, 1, .030, side); slab(LG, [low, (side * .30, y, .235), (side * .12, y, .185), (0, y, .175)], .046, .018, Vector((0, 1, 0)), 0, 14)       # under the belly
    # ---- seat: a padded dip between pommel and cantle
    base = lambda y: ELY.raw(tq(y), 0).z
    def stop(t): y = .030 + .420 * t; d = 1 - math.sin(math.pi * min(1, max(0, (t - .06) / .84))) ** .8; return base(y) + .078 + .070 * d * (1.0 if t < .5 else 1.35)
    SEAT = Dome(.030, .450, lambda t: .150 + .050 * math.sin(math.pi * min(1, t * .9 + .12)), stop, lambda t: base(.030 + .420 * t) - .055, .80, .72)
    for s in (1, -1):
        SEAT.plate(LG, s, 30, 14, lambda t, f: .010 * abs(math.sin(math.pi * 4 * t)) ** .5 * (1 if .22 < t < .75 else 0) * (1 - f), .03, ease=False)
        SEAT.line(TG, [(.01, .99), (.3, .99), (.6, .99), (.99, .99)], .022, .020, s, .0, n=26); SEAT.line(TG, [(.99, 0), (.99, .5), (.99, .98)], .026, .024, s, .004, n=16); SEAT.line(TG, [(.01, 0), (.01, .5), (.01, .98)], .024, .022, s, .004, n=16)
        for t0 in (.25, .5, .72): SEAT.line(LG, [(t0, .02), (t0 + .015, .4), (t0 + .02, .80)], .012, .008, s, .006, True)
        hornpiece(TG, [(s * .085, .435, base(.44) + .150), (s * .150, .475, base(.44) + .215), (s * .165, .465, base(.44) + .285), (s * .125, .435, base(.44) + .310)], .026, 16, 9, .75, .8, .2)
    for t in (.012, .988):      # close the hollow under the seat, front and back
        arch = [SEAT.at(t, f / 10, -.004, 1) for f in range(10, 0, -1)] + [SEAT.at(t, 0, -.004, 1)] + [SEAT.at(t, f / 10, -.004, -1) for f in range(1, 11)]
        mid = Vector((0, arch[10].y, arch[0].z - .01)); k = len(arch); fan = [(i, i + 1, k) for i in range(k - 1)]; LG.add(arch + [mid], fan); LG.add([p + Vector((0, .004 if t < .5 else -.004, 0)) for p in arch + [mid]], [q[::-1] for q in fan])
    pm = [(0, .060, base(.06) + .120), (0, .028, base(.06) + .190), (0, .000, base(.06) + .245)]; hornpiece(TG, pm, .034, 12, 10, .3, 1, .0, 0, .024); ball(TG, (0, -.004, base(.06) + .262), .034); gemset((0, -.030, base(.06) + .268), Vector((0, -1, .25)).normalized(), .018, 'Saddle', 1)
    gemset((0, .458, base(.44) + .165), Vector((0, 1, .15)).normalized(), .030, 'Saddle', 1.3)
    SEATPOINT = (0, .235, stop(.49))
    print('SEATPOINT', SEATPOINT)

# ================================================================== flight wings, folded under the shell (shown when it flutters)
wg = Geo(); n = 15; pts = []
for i in range(n):
    t = i / (n - 1); pts += [(.04 + .62 * t, -.02 + .10 * t - .06 * math.sin(math.pi * t), 0), (.04 + .62 * t, -.02 + .10 * t + .25 * math.sin(math.pi * min(1, t * .92 + .06)) ** .7, 0)]
f = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(n - 1)]; wg.add(pts, f); wg.add([(p[0], p[1], .003) for p in pts], [q[::-1] for q in f])

for part, lst in Parts.items():
    for k, (g, m, s) in enumerate(lst): P[f'{part}__{k}'] = newobj(f'{part}__{k}', g.v, g.f, m, s, g.uv)
# one object for each part, keeping its materials, before the bake
def joined(keys, name):
    bpy.ops.object.select_all(action='DESELECT')
    for k in keys: P[k].select_set(True)
    bpy.context.view_layer.objects.active = P[keys[0]]
    if len(keys) > 1: bpy.ops.object.join()
    o = P[keys[0]]
    for k in keys: P.pop(k)
    o.name = name; P[name] = o
for part in Parts: joined([k for k in P if k.startswith(part + '__')], part)
# legs are baked away from the body so nothing shades them
SHIFT = {'Femur': (2.0, 0, 0), 'Tibia': (2.0, 1.0, 0), 'Foot': (2.0, 2.0, 0), 'ShellR': (0, 0, 0)}
if LV != 4: SHIFT.update({'Head': (0, -1.5, 0)})
for k, d in SHIFT.items():
    if k in P: P[k].data.transform(Matrix.Translation(d))
G_ = bake_all('Scarab_' + WHO, RES, .40, 32)
for k, d in SHIFT.items():
    if k in P: P[k].data.transform(Matrix.Translation(-Vector(d)))
W = newobj('Wing', wg.v, wg.f, G_, 0); W.data.uv_layers.remove(W.data.uv_layers['pat']); P['Wing'] = W
for o in P.values(): o.name = o.data.name = f'Scarab_{WHO}_{[k for k in P if P[k] is o][0]}'
print('TRIS', {k: tris(o) for k, o in P.items()}, 'TOTAL', sum(tris(o) * (6 if k in ('Femur', 'Tibia', 'Foot') else 2 if k == 'Wing' else 1) for k, o in P.items()))
json.dump(dict(boxes={k: dict(lo=[min(v.co[i] for v in o.data.vertices) for i in range(3)], hi=[max(v.co[i] for v in o.data.vertices) for i in range(3)]) for k, o in P.items()}, hips=HIPS, legs=[L1, L2, L3], thick=thick), open(OUT + f'{WHO}.json', 'w'))
bpy.ops.object.select_all(action='DESELECT')
for o in P.values(): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT + f'Scarab_{WHO}.glb', use_selection=True, export_format='GLB', export_materials='PLACEHOLDER')

# ================================================================== a posed copy for looking at (the same leg solver as in the game)
gl = G_.copy(); gl.name = 'MAT_' + WHO + '_Glow'; b = gl.node_tree.nodes['Principled BSDF']; gl.node_tree.links.new(b.inputs['Base Color'].links[0].from_socket, b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 2.2
RISE = .115; FEET = [(.62, -.64), (.78, .02), (.62, .64)]
def leg_pose(hip, foot, k):
    a = foot + Vector((0, 0, .062 * thick - RISE)); d = a - hip; flat = Vector((d.x, d.y, 0)); az = flat.normalized(); D = min(d.length, L1 + L2 - .004)
    c = max(-1, min(1, (L1 * L1 + D * D - L2 * L2) / (2 * L1 * D))); e0 = math.atan2(d.z, flat.length) + math.acos(c); knee = hip + (az * math.cos(e0) + UP * math.sin(e0)) * L1
    def mat(o, x): x = x.normalized(); y = UP.cross(az).normalized(); z = x.cross(y); return Matrix.Translation(o) @ Matrix((x, y, z)).transposed().to_4x4()
    return mat(hip, knee - hip), mat(knee, a - knee), mat(a, az * .86 - UP * .50)
view = bpy.data.collections.new('Posed'); S.collection.children.link(view)
for k in ('Femur', 'Tibia', 'Foot', 'Wing'): P[k].hide_render = True
for (hx, hy, hz), (fx, fy) in zip(HIPS, FEET):
    for s in (1, -1):
        for k, m in zip(('Femur', 'Tibia', 'Foot'), leg_pose(Vector((hx * s, hy, hz)), Vector((fx * s, fy, 0)), 1)):
            o = bpy.data.objects.new(f'{k}_pose', P[k].data); view.objects.link(o); o.matrix_world = m
for k in ('Eyes', 'Gems', 'GemsR', 'GemsL', 'GemsH'):
    if k in P: P[k].data.materials[0] = gl
bpy.ops.wm.save_as_mainfile(filepath=OUT + f'Scarab_{WHO}.blend')
if len(sys.argv) > 3:
    def light(loc, en, col, size, tgt=(0, 0, .5)):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = en; l.color = hexl(col)[:3]; l.size = size; o = bpy.data.objects.new('L', l); S.collection.objects.link(o); o.location = loc; o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    light((-2.6, -3.0, 3.4), 190, 'FFE6C4', 1.6); light((2.8, 1.8, 2.8), 190, 'BFD4FF', 1.4); light((3.0, -2.6, 1.0), 60, 'FFCB94', 2.4); light((0, 0, 4), 60, 'FFFFFF', 3)
    me = bpy.data.meshes.new('g'); me.from_pydata([(-9, -9, -RISE), (9, -9, -RISE), (9, 9, -RISE), (-9, 9, -RISE)], [], [(0, 1, 2, 3)]); gm = bpy.data.materials.new('gm'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = hexl('B98E5A'); gm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .95; me.materials.append(gm); S.collection.objects.link(bpy.data.objects.new('ground', me))
    S.world.use_nodes = True; bg = S.world.node_tree.nodes['Background']; bg.inputs[0].default_value = hexl('6E5A48'); bg.inputs[1].default_value = .9
    cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('Camera', cam); S.collection.objects.link(co); S.camera = co; cam.lens = 60
    S.cycles.use_denoising = True; S.cycles.samples = 40; S.view_settings.view_transform = 'Standard'
    S.render.film_transparent = True; bpy.data.objects['ground'].hide_render = True
    co.location = (-2.75, -3.3, 1.9); q = (0, -.10, .60 + .03 * LV); co.rotation_euler = (Vector(q) - co.location).to_track_quat('-Z', 'Y').to_euler(); cam.lens = 72 - 3 * LV; S.render.resolution_x = S.render.resolution_y = 512; S.render.filepath = OUT + f'Icon_{WHO}.png'; bpy.ops.render.render(write_still=True)
    S.render.film_transparent = False; bpy.data.objects['ground'].hide_render = False; cam.lens = 60
    for nm, pos, tgt in (('a', (-2.6, -3.3, 1.65), (0, -.08, .56)), ('b', (3.6, .6, 1.5), (0, -.08, .55)), ('c', (-1.6, 3.2, 2.3), (0, -.05, .5)), ('d', (0, -3.8, 1.0), (0, 0, .62))):
        co.location = pos; co.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler(); S.render.resolution_x, S.render.resolution_y = 760, 620; S.render.filepath = OUT + f'{WHO}_{nm}.png'; bpy.ops.render.render(write_still=True)
print('DONE', WHO)
