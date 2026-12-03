
# Green Desert - Colosseum generator v2 (widened, fully walkable, Phase 2 architecture + Phase 3 ruins).
# 1 Blender unit = 1 Roblox stud.
import bpy, bmesh, math, os, random, bisect
from mathutils import Vector, Matrix, noise

ROOT = r"C:\Users\darkh\OneDrive\Documentos\Roblox Projects\Green Desert\Colosseum"
random.seed(21)

# ---------------- parameters ----------------
A, B = 195.0, 162.0                 # footprint 390 x 324
NB = 104                            # bays (~10.8 studs)
ZS = [0.0, 18.0, 37.0, 56.0]        # storey floors; attic 56 -> 78
ATTIC_H = 22.0
R1D = 4.0; R2 = 12.0; R2D = 3.0; R3 = 23.0; R3D = 3.0
CAV_D = 26.0; ARENA_D = 95.0        # arena ~200 x 134
CAV_BOT = 12.0                      # cavea solid sits on z 12; space below holds the gate tunnels
COLL_ANG = math.radians(205); COLL_HALF = math.radians(58)
ENTR = [0, 26, 52, 78]
AISLE_HALF = 1.6
TUN_HALF = 3.8
LANE = (7.6, 11.6)                  # stair lane inside the outer ambulatory (d 4..12)
RISE_MAX = 0.8

# ---------------- clean ----------------
for ob in list(bpy.data.objects): bpy.data.objects.remove(ob, do_unlink=True)
for me in list(bpy.data.meshes): bpy.data.meshes.remove(me)
for c in list(bpy.data.collections): bpy.data.collections.remove(c)
for c in list(bpy.data.cameras): bpy.data.cameras.remove(c)
for m in list(bpy.data.materials): bpy.data.materials.remove(m)
scene = bpy.context.scene

MATDEF = [("CO_Stone", (0.62, 0.53, 0.41)), ("CO_StoneTrim", (0.72, 0.64, 0.51)),
          ("CO_StoneDark", (0.24, 0.21, 0.17)), ("CO_Sand", (0.76, 0.64, 0.47)),
          ("CO_Wood", (0.33, 0.23, 0.15)), ("CO_StoneWarm", (0.58, 0.47, 0.35))]
MATS = []
for n, c in MATDEF:
    m = bpy.data.materials.new(n); m.diffuse_color = (c[0], c[1], c[2], 1.0); m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    if b: b.inputs["Base Color"].default_value = (c[0], c[1], c[2], 1.0); b.inputs["Roughness"].default_value = 0.9
    MATS.append(m)
STONE, LIGHT, DARK, SAND, WOOD, WARM = range(6)

root = bpy.data.collections.new("Colosseum"); scene.collection.children.link(root)
def coll(name, parent=root):
    c = bpy.data.collections.new(name); parent.children.link(c); return c
C_KIT = coll("CO_Kit_Modules"); C_FOUND = coll("CO_Foundation"); C_R1 = coll("CO_Ring1_Arcade")
C_ATT = coll("CO_Ring1_Attic"); C_R2 = coll("CO_Ring2_Arcade"); C_R3 = coll("CO_Ring3_Wall")
C_FLR = coll("CO_Galleries_Floors"); C_STAIR = coll("CO_Stairs"); C_CAV = coll("CO_Cavea_Seating")
C_AR = coll("CO_Arena"); C_HYP = coll("CO_Hypogeum"); C_ENT = coll("CO_Entrances_Tunnels")
C_RUIN = coll("CO_Ruins_Debris")
C_ENV = bpy.data.collections.new("Environment"); scene.collection.children.link(C_ENV)
C_CAM = bpy.data.collections.new("Preview_Cameras"); scene.collection.children.link(C_CAM)

# ---------------- ellipse ----------------
def ept(t, d=0.0):
    x, y = A * math.cos(t), B * math.sin(t)
    nx, ny = B * math.cos(t), A * math.sin(t); l = math.hypot(nx, ny); nx /= l; ny /= l
    return Vector((x - d * nx, y - d * ny, 0.0)), Vector((nx, ny, 0.0))
def tang(t):
    n = ept(t)[1]; return Vector((-n.y, n.x, 0.0))
M = 9000; TS = [2 * math.pi * i / M for i in range(M + 1)]; CUM = [0.0]
for i in range(M): CUM.append(CUM[-1] + (ept(TS[i + 1])[0] - ept(TS[i])[0]).length)
PER = CUM[-1]
def t_at(s):
    s %= PER; i = max(1, bisect.bisect_left(CUM, s)); f = (s - CUM[i - 1]) / (CUM[i] - CUM[i - 1])
    return TS[i - 1] + f * (TS[i] - TS[i - 1])
BW = PER / NB
TB = [t_at(-BW / 2 + i * BW) for i in range(NB + 1)]
TC = [t_at(i * BW) for i in range(NB)]
def polar(t):
    p = ept(t)[0]; return math.atan2(p.y, p.x)
def angdiff(a, b): return abs((a - b + math.pi) % (2 * math.pi) - math.pi)
def ucol(t): return min(1.0, angdiff(polar(t), COLL_ANG) / COLL_HALF)
def bay_frame(i, d):
    p0 = ept(TB[i % NB], d)[0]; p1 = ept(TB[i % NB + 1], d)[0]; v = p1 - p0
    return (p0 + p1) / 2, math.atan2(v.y, v.x), v.length

# ---------------- bmesh builders ----------------
FACES6 = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
def box(bm, x0, x1, y0, y1, z0, z1, mat=STONE):
    v = [bm.verts.new((x, y, z)) for z in (z0, z1) for y in (y0, y1) for x in (x0, x1)]
    for f in FACES6: bm.faces.new([v[k] for k in f]).material_index = mat
def obox(bm, c, xd, yd, hx, hy, z0, z1, mat=STONE):
    cs = [c + xd * hx * sx + yd * hy * sy for sy in (-1, 1) for sx in (-1, 1)]
    v = [bm.verts.new((p.x, p.y, z)) for z in (z0, z1) for p in cs]
    for f in FACES6: bm.faces.new([v[k] for k in f]).material_index = mat
def prism(bm, quad, z0, z1, mat=STONE):
    v = [bm.verts.new((p.x, p.y, z)) for z in (z0, z1) for p in quad]; n = len(quad)
    bm.faces.new(v[:n]).material_index = mat; bm.faces.new(v[n:]).material_index = mat
    for k in range(n): bm.faces.new([v[k], v[(k + 1) % n], v[n + (k + 1) % n], v[n + k]]).material_index = mat
def ext_xz(bm, pts, y0, y1, mat=STONE):
    fr = [bm.verts.new((x, y0, z)) for x, z in pts]; bk = [bm.verts.new((x, y1, z)) for x, z in pts]; n = len(pts)
    bm.faces.new(fr).material_index = mat; bm.faces.new(bk).material_index = mat
    for k in range(n): bm.faces.new([fr[k], fr[(k + 1) % n], bk[(k + 1) % n], bk[k]]).material_index = mat
def cyl(bm, cx, cy, r0, z0, z1, n=12, mat=LIGHT, r1=None):
    r1 = r0 if r1 is None else r1
    bot = [bm.verts.new((cx + r0 * math.cos(2 * math.pi * k / n), cy + r0 * math.sin(2 * math.pi * k / n), z0)) for k in range(n)]
    top = [bm.verts.new((cx + r1 * math.cos(2 * math.pi * k / n), cy + r1 * math.sin(2 * math.pi * k / n), z1)) for k in range(n)]
    bm.faces.new(bot).material_index = mat; bm.faces.new(top).material_index = mat
    for k in range(n): bm.faces.new([bot[k], bot[(k + 1) % n], top[(k + 1) % n], top[k]]).material_index = mat
def cyl_y(bm, cx, cz, r, y0, y1, n=10, mat=LIGHT):
    a = [bm.verts.new((cx + r * math.cos(2 * math.pi * k / n), y0, cz + r * math.sin(2 * math.pi * k / n))) for k in range(n)]
    b = [bm.verts.new((v.co.x, y1, v.co.z)) for v in a]
    bm.faces.new(a).material_index = mat; bm.faces.new(b).material_index = mat
    for k in range(n): bm.faces.new([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]]).material_index = mat
def arch_outline(W, H, O, hs, seg=14, z0=0.0):
    r = O / 2; pts = [(-W / 2, z0), (-r, z0), (-r, hs)]
    for k in range(1, seg): a = math.pi - math.pi * k / seg; pts.append((r * math.cos(a), hs + r * math.sin(a)))
    return pts + [(r, hs), (r, z0), (W / 2, z0), (W / 2, H), (-W / 2, H)]
def arc_band(r0, r1, hs, seg=14, a0=0.0, a1=math.pi):
    o = [(r1 * math.cos(a0 + (a1 - a0) * k / seg), hs + r1 * math.sin(a0 + (a1 - a0) * k / seg)) for k in range(seg + 1)]
    i = [(r0 * math.cos(a0 + (a1 - a0) * k / seg), hs + r0 * math.sin(a0 + (a1 - a0) * k / seg)) for k in range(seg, -1, -1)]
    return o + i
def jag(x0, x1, zlo, zhi, n, rnd):
    return [(x1 - (x1 - x0) * k / n, rnd.uniform(zlo, zhi)) for k in range(n + 1)]
def blob(bm, c, sx, sy, sz, yaw, mat=SAND, sub=2, nz=0.0):
    mtx = Matrix.Translation(c) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Diagonal((sx, sy, sz, 1.0))
    res = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0, matrix=mtx)
    for v in res['verts']:
        if nz: v.co += Vector((noise.noise(v.co * 0.3), noise.noise(v.co * 0.3 + Vector((9, 0, 0))), noise.noise(v.co * 0.2 + Vector((0, 9, 0))))) * nz
    for f in {f for v in res['verts'] for f in v.link_faces}: f.material_index = mat; f.smooth = True
def finish(bm, name):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in MATS: me.materials.append(m)
    return me
def obj(me, name, c, loc=(0, 0, 0), ang=0.0, sx=1.0, sz=1.0):
    ob = bpy.data.objects.new(name, me); c.objects.link(ob)
    ob.location = loc; ob.rotation_euler = (0, 0, ang); ob.scale = (sx, 1.0, sz); return ob
def kit(bm, name):
    me = finish(bm, name); o = obj(me, name, C_KIT); return me

W1 = sum(bay_frame(i, 0)[2] for i in range(NB)) / NB
W2 = sum(bay_frame(i, R2)[2] for i in range(NB)) / NB
W3 = sum(bay_frame(i, R3)[2] for i in range(NB)) / NB

# ================= Phase 2: architectural kit =================
def column(bm, xc, zb, fh, order, y=-0.25):
    box(bm, xc - 1.2, xc + 1.2, y - 1.0, 0.1, zb, zb + 0.35, LIGHT)
    cyl(bm, xc, y, 1.05, zb + 0.35, zb + 0.75, 12, LIGHT, 0.95)
    zc = fh - {"doric": 0.9, "ionic": 1.4, "corinthian": 2.0}[order]
    cyl(bm, xc, y, 0.86, zb + 0.75, zc, 12, LIGHT, 0.78)
    if order == "doric":
        cyl(bm, xc, y, 0.8, zc, zc + 0.45, 12, LIGHT, 1.05); box(bm, xc - 1.2, xc + 1.2, y - 1.2, 0.1, zc + 0.45, fh, LIGHT)
    elif order == "ionic":
        box(bm, xc - 0.95, xc + 0.95, y - 0.95, 0.1, zc, zc + 0.6, LIGHT)
        for sx in (-1, 1): cyl_y(bm, xc + sx * 0.95, zc + 0.5, 0.45, y - 1.05, y + 0.2, 10, LIGHT)
        box(bm, xc - 1.25, xc + 1.25, y - 1.2, 0.1, zc + 0.95, fh, LIGHT)
    else:
        cyl(bm, xc, y, 0.8, zc, zc + 1.6, 12, LIGHT, 1.15)
        for k in range(8):
            a = 2 * math.pi * k / 8
            box(bm, xc + 0.95 * math.cos(a) - 0.18, xc + 0.95 * math.cos(a) + 0.18, y + 0.95 * math.sin(a) - 0.18, y + 0.95 * math.sin(a) + 0.18, zc + 0.2, zc + 0.95, LIGHT)
        box(bm, xc - 1.3, xc + 1.3, y - 1.3, 0.1, zc + 1.6, fh, LIGHT)
def entablature(bm, W, D, fh, H, xcols):
    box(bm, -W / 2, W / 2, -0.75, D, fh, fh + 0.8, LIGHT)
    box(bm, -W / 2, W / 2, -0.55, D, fh + 0.8, fh + 1.75, STONE)
    box(bm, -W / 2, W / 2, -1.05, D, fh + 1.75, fh + 2.15, LIGHT)
    box(bm, -W / 2, W / 2, -1.6, D, fh + 2.15, H, LIGHT)
    for xc in xcols: box(bm, xc - 1.3, xc + 1.3, -1.35, -0.5, fh, fh + 1.75, LIGHT)
def r1_bay(bm, H, O, hs, order, parapet, W=None, D=R1D):
    W = W or W1; fh = H - 2.6; r = O / 2
    ext_xz(bm, arch_outline(W, fh, O, hs), 0.0, D, STONE)
    ext_xz(bm, arc_band(r, r + 0.65, hs), -0.28, 0.02, LIGHT)
    ext_xz(bm, arc_band(r, r + 0.4, hs), D - 0.02, D + 0.2, LIGHT)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * (r - 0.15), sx * (r + 1.0))); box(bm, x0, x1, -0.2, D + 0.15, hs - 0.55, hs, LIGHT)
    ext_xz(bm, [(-0.45, hs + r - 0.1), (0.45, hs + r - 0.1), (0.62, hs + r + 1.15), (-0.62, hs + r + 1.15)], -0.45, 0.05, LIGHT)
    zb = 0.0
    if parapet:
        box(bm, -W / 2 - 1.25, -W / 2 + 1.25, -1.25, 0.1, 0, 2.2, STONE); box(bm, -W / 2 - 1.4, -W / 2 + 1.4, -1.4, 0.1, 2.2, 2.6, LIGHT)
        box(bm, -r, r, 0.5, 1.7, 0, 2.3, STONE); box(bm, -r, r, 0.35, 1.85, 2.3, 2.7, LIGHT)
        for k in range(1, 6): box(bm, -r + O * k / 6 - 0.2, -r + O * k / 6 + 0.2, 0.3, 0.5, 0.0, 2.3, LIGHT)
        zb = 2.6
    column(bm, -W / 2, zb, fh, order)
    entablature(bm, W, D, fh, H, [-W / 2])
ORD = ["doric", "ionic", "corinthian"]
SH = [18.0, 19.0, 19.0]
def mod_r1(s):
    bm = bmesh.new(); r1_bay(bm, SH[s], 7.2, 9.6 if s == 0 else 10.0, ORD[s], s > 0); return kit(bm, f"KIT_R1_Storey{s+1}")
def mod_r1_broken(s, side, seed):
    # half-collapsed bay on the raking edge: the pier on the standing side, a stub of the arch, jagged top
    rnd = random.Random(seed); bm = bmesh.new(); H = SH[s]; W = W1; O = 7.2; r = O / 2; hs = 9.6 if s == 0 else 10.0; fh = H - 2.6
    pts = [(-W / 2, 0.0), (-r, 0.0), (-r, hs)]
    for k in range(1, 6): a = math.pi - math.pi * k / 14; pts.append((r * math.cos(a), hs + r * math.sin(a)))
    a = math.pi - math.pi * 5 / 14; xe = r * math.cos(a)
    top = jag(-W / 2, xe + 0.8, fh * 0.62, fh * 0.98, 5, rnd)
    pts += [(xe + 0.9, hs + r * math.sin(a) + 0.6)] + top[1:]
    if side > 0: pts = [(-x, z) for x, z in reversed(pts)]
    ext_xz(bm, pts, 0.0, R1D, STONE)
    xc = -W / 2 * side
    zb = 0.0
    if s > 0:
        box(bm, xc - 1.25, xc + 1.25, -1.25, 0.1, 0, 2.2, STONE); box(bm, xc - 1.4, xc + 1.4, -1.4, 0.1, 2.2, 2.6, LIGHT); zb = 2.6
    zt = fh * rnd.uniform(0.55, 0.85)
    box(bm, xc - 1.2, xc + 1.2, -1.25, 0.1, zb, zb + 0.35, LIGHT)
    cyl(bm, xc, -0.25, 0.86, zb + 0.35, zt, 12, LIGHT, 0.82)
    return kit(bm, f"KIT_R1_Storey{s+1}_Broken_{'R' if side > 0 else 'L'}")
def mod_attic(window, broken=0):
    rnd = random.Random(100 + broken); bm = bmesh.new(); W = W1; H = ATTIC_H; D = 3.0
    top = H - 2.6
    if broken:
        pts = [(-W / 2, 0.0), (W / 2, 0.0)] + jag(-W / 2, W / 2, H * 0.45, H * 0.8, 6, rnd)[:]
        pts = [(-W / 2, 0.0), (W / 2, 0.0)] + [(x, z) for x, z in jag(-W / 2, W / 2, H * 0.45, H * 0.8, 6, rnd)]
        ext_xz(bm, pts, 0.0, D, STONE)
    elif window:
        wx, wz0, wz1 = 1.1, 10.0, 13.2
        box(bm, -W / 2, -wx, 0, D, 0, top); box(bm, wx, W / 2, 0, D, 0, top)
        box(bm, -wx, wx, 0, D, 0, wz0); box(bm, -wx, wx, 0, D, wz1, top)
        box(bm, -1.6, 1.6, -0.3, 0.05, wz0 - 0.5, wz0, LIGHT)
        for sx in (-1, 1): box(bm, sx * 1.1 - (0.5 if sx > 0 else 0) + (0 if sx > 0 else -0.5) + (0.5 if sx > 0 else 0.5) - 0.5, sx * 1.1 + (0.5 if sx > 0 else 0.0) - (0 if sx > 0 else 0), -0.22, 0.05, wz0, wz1, LIGHT)
        box(bm, -1.7, 1.7, -0.3, 0.05, wz1, wz1 + 0.55, LIGHT)
    else:
        box(bm, -W / 2, W / 2, 0, D, 0, top)
    box(bm, -W / 2, W / 2, -0.7, D, 0, 1.6, LIGHT); box(bm, -W / 2, W / 2, -0.9, D, 1.6, 2.0, LIGHT)
    pt = H * 0.7 if broken else H - 4.2
    box(bm, -W / 2 - 0.9, -W / 2 + 0.9, -0.55, 0, 2.0, pt, LIGHT)
    box(bm, -W / 2 - 1.1, -W / 2 + 1.1, -0.75, 0, 2.0, 2.5, LIGHT)
    if not broken:
        box(bm, -W / 2 - 1.15, -W / 2 + 1.15, -0.85, 0, H - 4.2, H - 3.4, LIGHT)
        for cx in (-W / 4, 0.0, W / 4):
            if window and abs(cx) < 0.1: continue
            box(bm, cx - 0.35, cx + 0.35, -1.1, 0, 14.6, 15.8, LIGHT); box(bm, cx - 0.45, cx + 0.45, -1.25, 0, 15.8, 16.2, LIGHT)
        box(bm, -W / 2, W / 2, -0.3, D, H - 3.4, H - 2.6, STONE)
        box(bm, -W / 2, W / 2, -0.9, D, H - 2.6, H - 1.8, LIGHT); box(bm, -W / 2, W / 2, -1.5, D, H - 1.8, H, LIGHT)
    return kit(bm, "KIT_R1_Attic_" + ("Broken%d" % broken if broken else ("Window" if window else "Plain")))
def mod_inner(H, O, hs, W, D, name):
    bm = bmesh.new(); fh = H - 1.2; r = O / 2
    ext_xz(bm, arch_outline(W, fh, O, hs), 0.0, D, STONE)
    ext_xz(bm, arc_band(r, r + 0.5, hs), -0.2, 0.02, LIGHT); ext_xz(bm, arc_band(r, r + 0.5, hs), D - 0.02, D + 0.2, LIGHT)
    for sx in (-1, 1):
        x0, x1 = sorted((sx * (r - 0.12), sx * (r + 0.8))); box(bm, x0, x1, -0.15, D + 0.15, hs - 0.45, hs, LIGHT)
    box(bm, -W / 2, W / 2, -0.45, D + 0.45, fh, H, LIGHT)
    return kit(bm, name)
def mod_stub(W, D, seed, name, hmin=1.5, hmax=6.0):
    rnd = random.Random(seed); bm = bmesh.new()
    ext_xz(bm, [(-W / 2, 0.0), (W / 2, 0.0)] + jag(-W / 2, W / 2, hmin, hmax, 5, rnd), 0.0, D, STONE)
    return kit(bm, name)
def mod_portal():
    bm = bmesh.new(); W, H, O, hs = 18.0, 28.0, 10.0, 13.5
    ext_xz(bm, arch_outline(W, H - 2.4, O, hs), -5.0, 0.2, WARM)
    ext_xz(bm, arc_band(O / 2, O / 2 + 0.8, hs), -5.35, -4.98, LIGHT)
    for sx in (-1, 1):
        xc = sx * (W / 2 - 1.5)
        box(bm, xc - 1.4, xc + 1.4, -7.3, -4.5, 0, 1.6, STONE); box(bm, xc - 1.55, xc + 1.55, -7.45, -4.35, 1.6, 2.0, LIGHT)
        cyl(bm, xc, -5.9, 1.05, 2.0, 2.4, 12, LIGHT, 1.15); cyl(bm, xc, -5.9, 0.95, 2.4, H - 4.4, 12, LIGHT, 0.85)
        cyl(bm, xc, -5.9, 0.85, H - 4.4, H - 2.8, 12, LIGHT, 1.25); box(bm, xc - 1.4, xc + 1.4, -7.3, -4.5, H - 2.8, H - 2.4, LIGHT)
    box(bm, -W / 2 - 0.8, W / 2 + 0.8, -7.4, 0.2, H - 2.4, H - 1.2, LIGHT); box(bm, -W / 2 - 1.2, W / 2 + 1.2, -7.9, 0.2, H - 1.2, H, LIGHT)
    box(bm, -7.0, 7.0, -5.6, 0.2, H, H + 5.0, WARM); box(bm, -4.6, 4.6, -5.85, -5.55, H + 1.0, H + 4.0, LIGHT)
    ext_xz(bm, [(-8.0, H + 5.0), (8.0, H + 5.0), (0.0, H + 8.6)], -6.0, 0.2, LIGHT)
    return kit(bm, "KIT_Portal")
def mod_portal_ruined():
    rnd = random.Random(5); bm = bmesh.new(); W, H = 18.0, 28.0
    ext_xz(bm, [(-W / 2, 0.0), (-5.0, 0.0)] + [(-5.0, 15.5), (-6.2, 17.5)] + [(-W / 2, 16.2)], -5.0, 0.2, WARM)
    ext_xz(bm, [(5.0, 0.0), (W / 2, 0.0), (W / 2, 8.0), (7.0, 9.4), (5.0, 7.1)], -5.0, 0.2, WARM)
    for sx, h in ((-1, 19.0), (1, 4.2)):
        xc = sx * (W / 2 - 1.5)
        box(bm, xc - 1.4, xc + 1.4, -7.3, -4.5, 0, 1.6, STONE); box(bm, xc - 1.55, xc + 1.55, -7.45, -4.35, 1.6, 2.0, LIGHT)
        cyl(bm, xc, -5.9, 1.05, 2.0, 2.4, 12, LIGHT, 1.15); cyl(bm, xc, -5.9, 0.95, 2.4, h, 12, LIGHT, 0.9)
    return kit(bm, "KIT_Portal_Ruined")

K_R1 = [mod_r1(0), mod_r1(1), mod_r1(2)]
K_R1B = {(s, sd): mod_r1_broken(s, sd, 40 + s * 3 + (sd > 0)) for s in range(3) for sd in (-1, 1)}
K_ATT = {"W": mod_attic(True), "P": mod_attic(False), "B1": mod_attic(False, 1), "B2": mod_attic(True, 2), "B3": mod_attic(False, 3)}
K_R2 = [mod_inner(SH[0], 6.2, 8.8, W2, R2D, "KIT_R2_Storey1"), mod_inner(SH[1], 6.2, 9.4, W2, R2D, "KIT_R2_Storey2")]
K_R3 = [mod_inner(SH[0], 4.8, 6.4, W3, R3D, "KIT_R3_Storey1"), mod_inner(SH[1], 4.8, 6.6, W3, R3D, "KIT_R3_Storey2")]
K_R2S = [mod_stub(W2, R2D, 70 + k, f"KIT_R2_Stub{k}", 1.5, 7.0) for k in range(3)]
K_R3S = [mod_stub(W3, R3D, 80 + k, f"KIT_R3_Stub{k}", 1.0, 5.0) for k in range(3)]
K_POR = mod_portal(); K_PORR = mod_portal_ruined()
C_KIT.hide_render = True
for o in C_KIT.objects: o.hide_set(True)

# ---------------- ruin state ----------------
STATE = []
for i in range(NB):
    u = ucol(TC[i])
    k1 = 4 if u >= 1.0 else int(max(0, min(4, math.ceil((u - 0.45) / 0.55 * 4))))
    STATE.append((u, k1, 3 if u >= 0.22 else 2, 3 if u >= 0.12 else 2))

# ---------------- rings ----------------
rnd = random.Random(3)
for i in range(NB):
    u, k1, r2, r3 = STATE[i]
    kp = STATE[(i - 1) % NB][1]; kn = STATE[(i + 1) % NB][1]
    for s in range(3):
        if s < k1:
            loc, ang, ch = bay_frame(i, 0.0)
            me = K_R1[s]
            if s == k1 - 1 and k1 < 4:
                side = 1 if kn < k1 else -1
                me = K_R1B[(s, side)]
            obj(me, f"R1_S{s+1}_Bay{i:03d}", C_R1, (loc.x, loc.y, ZS[s]), ang, ch / W1)
        elif s == k1 and k1 < 4 and (kp > k1 or kn > k1):
            pass
        if s < r2:
            loc, ang, ch = bay_frame(i, R2)
            obj(K_R2[min(s, 1)], f"R2_S{s+1}_Bay{i:03d}", C_R2, (loc.x, loc.y, ZS[s]), ang, ch / W2)
        elif s == r2:
            loc, ang, ch = bay_frame(i, R2)
            obj(K_R2S[i % 3], f"R2_Stub_Bay{i:03d}", C_R2, (loc.x, loc.y, ZS[s]), ang, ch / W2)
        if s < r3 and not (s == 0 and i in ENTR):
            loc, ang, ch = bay_frame(i, R3)
            obj(K_R3[min(s, 1)], f"R3_S{s+1}_Bay{i:03d}", C_R3, (loc.x, loc.y, ZS[s]), ang, ch / W3)
        elif s == r3:
            loc, ang, ch = bay_frame(i, R3)
            obj(K_R3S[i % 3], f"R3_Stub_Bay{i:03d}", C_R3, (loc.x, loc.y, ZS[s]), ang, ch / W3)
    if k1 >= 4:
        loc, ang, ch = bay_frame(i, 0.0)
        near = STATE[(i - 1) % NB][1] < 4 or STATE[(i + 1) % NB][1] < 4
        if near or rnd.random() < 0.09: key = rnd.choice(["B1", "B2", "B3"])
        else: key = "W" if i % 2 == 0 else "P"
        obj(K_ATT[key], f"R1_Attic_Bay{i:03d}", C_ATT, (loc.x, loc.y, ZS[3]), ang, ch / W1)

# ---------------- foundation ----------------
NS = NB * 4
TL = [t_at(k * PER / NS) for k in range(NS)]
def sweep_closed(bm, prof, tl, mat):
    rings = [[bm.verts.new((ept(t, d)[0].x, ept(t, d)[0].y, z)) for d, z in prof] for t in tl]
    n = len(prof); m = len(rings)
    for k in range(m):
        r0 = rings[k]; r1 = rings[(k + 1) % m]
        for j in range(n): bm.faces.new([r0[j], r0[(j + 1) % n], r1[(j + 1) % n], r1[j]]).material_index = mat
bm = bmesh.new()
sweep_closed(bm, [(-7.5, -2.6), (-7.5, -1.35), (-3.8, -1.35), (-3.8, 0.0), (CAV_D, 0.0), (CAV_D, -2.6)], TL, LIGHT)
obj(finish(bm, "Foundation_Plinth"), "Foundation_Plinth", C_FOUND)

# ---------------- stairs between every level ----------------
def stair_ok(b, L):
    for j in range(b - 1, b + 5):
        u, k1, r2, r3 = STATE[j % NB]
        if u < 1.0 or (j % NB) in ENTR: return False
    return True
STAIRS = []
for L in range(3):
    for j in range(4):
        b = (4 + 26 * j + 9 * L) % NB
        for tries in range(8):
            if stair_ok(b, L) and all(abs(((b - b2 + NB // 2) % NB) - NB // 2) > 6 for (b2, L2) in STAIRS if L2 == L) and all(abs(((b - b2 + NB // 2) % NB) - NB // 2) > 5 for (b2, L2) in STAIRS if L2 == L - 1): break
            b = (b + 3) % NB
        else: continue
        STAIRS.append((b, L))
HOLES = {}
bm = bmesh.new()
for b, L in STAIRS:
    z0 = ZS[L]; z1 = ZS[L + 1]; n = math.ceil((z1 - z0) / RISE_MAX); rise = (z1 - z0) / n
    s0 = -BW / 2 + b * BW; run = 3 * BW
    for k in range(n):
        sa = s0 + run * k / n; sb = s0 + run * (k + 1) / n
        ta, tb = t_at(sa), t_at(sb)
        q = [ept(ta, LANE[0])[0], ept(tb, LANE[0])[0], ept(tb, LANE[1])[0], ept(ta, LANE[1])[0]]
        prism(bm, q, z0, z0 + rise * (k + 1), STONE)
        qr = [ept(ta, LANE[0] - 0.35)[0], ept(tb, LANE[0] - 0.35)[0], ept(tb, LANE[0])[0], ept(ta, LANE[0])[0]]
        prism(bm, qr, z0 + rise * (k + 1), z0 + rise * (k + 1) + 1.1, LIGHT)
    for j in range(b, b + 3): HOLES[(j % NB, L + 1)] = True
obj(finish(bm, "Stairs_AllLevels"), "Stairs_AllLevels", C_STAIR)

# ---------------- gallery floors (with stairwells + guard rails) ----------------
for L in range(1, 4):
    z = ZS[L]; bm = bmesh.new()
    for i in range(NB):
        u, k1, r2, r3 = STATE[i]
        if k1 > L: d0 = 0.0          # the slab over a broken top storey is gone with it
        elif r2 >= L: d0 = R2
        elif r3 >= L: d0 = R3
        else: continue
        segs = [(d0, CAV_D)]
        if HOLES.get((i, L)) and d0 < LANE[0]: segs = [(d0, LANE[0]), (LANE[1], CAV_D)]
        for da, db in segs:
            q = [ept(TB[i], da)[0], ept(TB[i + 1], da)[0], ept(TB[i + 1], db)[0], ept(TB[i], db)[0]]
            prism(bm, q, z - 1.2, z, STONE)
        if HOLES.get((i, L)):
            q = [ept(TB[i], LANE[0] - 0.35)[0], ept(TB[i + 1], LANE[0] - 0.35)[0], ept(TB[i + 1], LANE[0])[0], ept(TB[i], LANE[0])[0]]
            prism(bm, q, z, z + 1.1, LIGHT)
            if not HOLES.get(((i - 1) % NB, L)):
                tb = TB[i]; p0 = ept(tb, LANE[0])[0]; p1 = ept(tb, LANE[1])[0]; dv = (p1 - p0).normalized()
                tv = tang(tb)
                q = [p0, p1, p1 + tv * 0.35, p0 + tv * 0.35]
                prism(bm, q, z, z + 1.1, LIGHT)
    obj(finish(bm, f"Gallery_Floor_L{L+1}"), f"Gallery_Floor_L{L+1}", C_FLR)

# ---------------- cavea: seat sectors + walkable aisles ----------------
def steps(d0, d1, z0, z1, n):
    pts = []; tr = (d0 - d1) / n; rs = (z1 - z0) / n; d, z = d0, z0
    for k in range(n): z += rs; pts.append((d, z)); d -= tr; pts.append((d, z))
    return pts
def walk(d0, d1, z0, z1): return steps(d0, d1, z0, z1, max(1, math.ceil((z1 - z0) / RISE_MAX)))
FRONT = [(ARENA_D, CAV_BOT), (ARENA_D, 14.5), (ARENA_D - 0.8, 14.5), (ARENA_D - 0.8, 13.0), (91.0, 13.0)]
SEATS = FRONT + steps(91.0, 74.0, 13.0, 24.0, 9) + [(74.0, 27.0), (71.0, 27.0)] + steps(71.0, 50.0, 27.0, 41.0, 11) \
        + [(50.0, 44.0), (47.0, 44.0)] + steps(47.0, CAV_D, 44.0, ZS[3], 10) + [(CAV_D, CAV_BOT)]
AISLE = FRONT + walk(91.0, 74.0, 13.0, 24.0) + walk(74.0, 71.0, 24.0, 27.0) + walk(71.0, 50.0, 27.0, 41.0) \
        + walk(50.0, 47.0, 41.0, 44.0) + walk(47.0, CAV_D, 44.0, ZS[3]) + [(CAV_D, CAV_BOT)]
def erode(t, d, z):
    u = ucol(t)
    if u >= 1.0 or z < 13.5 or d > 52.0: return z
    s = 1.0 - u; w = s * s * (3 - 2 * s)
    return max(13.5, z - w * (13.0 + 2.5 * math.sin(t * 29.0)) * min(1.0, (52.0 - d) / 22.0))
KEYS = [(95.0, 13.0), (91.0, 13.0), (74.0, 24.0), (71.0, 27.0), (50.0, 41.0), (47.0, 44.0), (CAV_D, ZS[3])]
def zlin(d, z):
    for (da, za), (db, zb) in zip(KEYS, KEYS[1:]):
        if db <= d <= da: return za + (zb - za) * (da - d) / (da - db)
    return z
def sstep(a, b, x):
    x = min(1.0, max(0.0, (x - a) / (b - a))); return x * x * (3 - 2 * x)
def ruin(p, d, z):
    # owner: "make the seats inside the area more ruined" - slumped / dug-out patches, chipped rows
    if z <= CAV_BOT + 0.01 or d > 91.2: return z
    n1 = noise.noise(Vector((p.x * 0.022, p.y * 0.022, 1.7)))
    n2 = noise.noise(Vector((p.x * 0.07, p.y * 0.07, 4.2)))
    top = min(1.0, max(0.0, (91.0 - d) / 65.0))
    w = sstep(-0.08, 0.28, n1 + 0.25 * top - 0.08)
    zz = z * (1 - 0.85 * w) + (zlin(d, z) - 1.0) * 0.85 * w
    zz -= w * (2.0 + 6.0 * max(0.0, n2 + 0.3))
    zz -= (0.12 + 0.5 * w) * (0.5 + 0.5 * noise.noise(Vector((p.x * 0.9, p.y * 0.9, d * 0.9))))
    return max(CAV_BOT + 0.6, zz)
def edge_ring(bm, tc, h, prof, seat=False):
    T = tang(tc); out = []
    for d, z in prof:
        q = ept(tc, d)[0] + T * h; zz = erode(tc, d, z)
        if seat: zz = ruin(q, d, zz)
        out.append(bm.verts.new((q.x, q.y, zz)))
    return out
def ring_t(bm, t, prof, seat=False):
    out = []
    for d, z in prof:
        q = ept(t, d)[0]; zz = erode(t, d, z)
        if seat: zz = ruin(q, d, zz)
        out.append(bm.verts.new((q.x, q.y, zz)))
    return out
def loft(bm, rings, prof_len, mat, caps=True):
    n = prof_len
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for j in range(n): bm.faces.new([r0[j], r0[(j + 1) % n], r1[(j + 1) % n], r1[j]]).material_index = mat
    if caps:
        bm.faces.new(rings[0]).material_index = mat; bm.faces.new(list(reversed(rings[-1]))).material_index = mat
AISLES = [i for i in range(NB) if i % 4 == 2]
QB = [bmesh.new() for _ in range(4)]; QA = bmesh.new()
def quad_of(t): return int(((polar(t) + math.pi / 4) % (2 * math.pi)) // (math.pi / 2))
MARG = 6.5
# owner: "make the interior more jagged ruins instead of smooth waves" - the seats are cut into short blocks along each
# row; every block of every row drops by whole rows (or breaks out completely), so breaks are sharp vertical steps.
ROW = 1.25
GROUP = []; _g = -1; _pz = None
for d_, z_ in SEATS:
    if _pz is None or abs(z_ - _pz) > 1e-6: _g += 1
    GROUP.append(_g); _pz = z_
GD = {}
for j, (d_, z_) in enumerate(SEATS): GD.setdefault(GROUP[j], []).append(d_)
GD = {k_: sum(v) / len(v) for k_, v in GD.items()}
def s_of_t(t):
    t %= 2 * math.pi; i = max(1, bisect.bisect_left(TS, t)); f = (t - TS[i - 1]) / (TS[i] - TS[i - 1])
    return CUM[i - 1] + f * (CUM[i] - CUM[i - 1])
def erode_amt(t, d):
    u = ucol(t)
    if u >= 1.0 or d > 52.0: return 0.0
    s = 1.0 - u; w = s * s * (3 - 2 * s)
    return round(w * (13.0 + 2.5 * math.sin(t * 29.0)) * min(1.0, (52.0 - d) / 22.0) / ROW) * ROW
class Cell:
    def __init__(self, s0, s1, seed):
        self.s0, self.s1 = s0, s1; tc = t_at((s0 + s1) / 2); r = random.Random(seed)
        q = ept(tc, 60.0)[0]; n1 = noise.noise(Vector((q.x * 0.022, q.y * 0.022, 1.7)))
        self.drop = {}
        for g_ in range(GROUP[-1] + 1):
            dg = GD[g_]; top = min(1.0, max(0.0, (91.0 - dg) / 65.0))
            w = sstep(-0.12, 0.22, n1 + 0.25 * top - 0.08 + r.uniform(-0.12, 0.12))
            m = int(w * 6.0 * (0.3 + 0.7 * r.random()))
            if w > 0.6 and r.random() < 0.3: m = 99
            chip = 0.0 if m else (r.uniform(0.15, 0.45) if r.random() < 0.3 else 0.0)
            self.drop[g_] = m * ROW + chip + erode_amt(tc, dg)
    def z(self, j, d, z):
        if z <= CAV_BOT + 0.01 or d > 91.2: return z
        return max(CAV_BOT + 0.6, z - self.drop[GROUP[j]])
def mk_ring(bm, spec, cell):
    out = []
    for j, (d, z) in enumerate(SEATS):
        q = ept(spec[1], d)[0] + (tang(spec[1]) * spec[2] if spec[0] == "e" else Vector((0, 0, 0)))
        out.append(bm.verts.new((q.x, q.y, cell.z(j, d, z))))
    return out
CELLS = []
for k, ia in enumerate(AISLES):
    ib = AISLES[(k + 1) % len(AISLES)]
    sa = ia * BW; sb = ib * BW if ib > ia else ib * BW + PER
    ta, tb = t_at(sa), t_at(sb)
    bm = QB[quad_of(t_at((sa + sb) / 2))]
    rc = random.Random(1000 + k); bounds = []; s = sa + MARG
    while s < sb - MARG - 2.0: bounds.append(s); s += rc.uniform(2.4, 5.0)
    bounds.append(sb - MARG)
    specs = [("e", ta, AISLE_HALF)] + [("t", t_at(x), 0.0) for x in bounds] + [("e", tb, -AISLE_HALF)]
    svals = [sa] + bounds + [sb]
    rings = []
    for c in range(len(specs) - 1):
        cell = Cell(svals[c], svals[c + 1], k * 1000 + c); CELLS.append(cell)
        rings.append(mk_ring(bm, specs[c], cell)); rings.append(mk_ring(bm, specs[c + 1], cell))
    loft(bm, rings, len(SEATS), STONE)
    rings = [edge_ring(QA, ta, -AISLE_HALF, AISLE), edge_ring(QA, ta, AISLE_HALF, AISLE)]
    loft(QA, rings, len(AISLE), LIGHT)
def cell_at(t):
    s = s_of_t(t)
    for c in CELLS:
        x = s if s >= c.s0 else s + PER
        if c.s0 <= x < c.s1: return c
    return None
for q_ in range(4):
    bmesh.ops.remove_doubles(QB[q_], verts=QB[q_].verts, dist=0.002)
    bmesh.ops.dissolve_degenerate(QB[q_], dist=0.002, edges=QB[q_].edges)
for q in range(4): obj(finish(QB[q], f"Cavea_Seats_Q{q+1}"), f"Cavea_Seats_Q{q+1}", C_CAV)
obj(finish(QA, "Cavea_Aisles"), "Cavea_Aisles", C_CAV)
def seat_z0(d):
    for j, ((da, za), (db, zb)) in enumerate(zip(SEATS, SEATS[1:])):
        if abs(za - zb) < 1e-6 and db <= d <= da: return za, j
    return None
ALINES = [(ept(TC[i], CAV_D)[0], (ept(TC[i], ARENA_D)[0] - ept(TC[i], CAV_D)[0]).normalized()) for i in AISLES]
def aisle_dist(q):
    best = 1e9
    for a, v in ALINES:
        w = q - a; along = w.dot(v)
        if -5 < along < ARENA_D - CAV_D + 5: best = min(best, (w - v * along).length)
    return best
rr = random.Random(55); bmR = bmesh.new(); bmS = bmesh.new()
for i in range(NB):
    if i % 4 not in (0, 1): continue
    t = TB[i]; xd = tang(t)
    d = CAV_D + 2.5
    while d < 90.0:
        zj = seat_z0(d); c_ = cell_at(t)
        if zj is not None and c_ is not None:
            z0, j0 = zj; zo = z0; zd = c_.z(j0, d, z0)
            if zo - zd > 1.8:
                dv = -ept(t)[1]
                obox(bmR, ept(t, d + 0.75)[0], dv, xd, 0.8, 0.45, CAV_BOT, zo - rr.uniform(0.2, 1.6), WARM)
        d += 1.5
for k in range(900):
    t = rr.uniform(0, 2 * math.pi); d = rr.uniform(30.0, 89.0); zj = seat_z0(d); c_ = cell_at(t)
    if zj is None or c_ is None: continue
    z0, j0 = zj; q = ept(t, d)[0]; zo = z0; zd = c_.z(j0, d, z0)
    if zo - zd < 1.0 or aisle_dist(q) < 3.2: continue
    yaw = rr.uniform(0, math.pi); ax = Vector((math.cos(yaw), math.sin(yaw), 0)); ay = Vector((-ax.y, ax.x, 0))
    if rr.random() < 0.88:
        obox(bmR, q, ax, ay, rr.uniform(0.9, 1.6), rr.uniform(0.5, 0.8), zd - 0.3, zd + rr.uniform(0.5, 0.9), STONE)
    else:
        blob(bmS, Vector((q.x, q.y, zd - 0.2)), rr.uniform(2.5, 5.0), rr.uniform(1.5, 2.5), rr.uniform(0.5, 0.9), yaw, SAND, 2, 0.3)
obj(finish(bmR, "Cavea_Ruins_RibsAndStones"), "Cavea_Ruins_RibsAndStones", C_CAV)
obj(finish(bmS, "Cavea_Ruins_Sand"), "Cavea_Ruins_Sand", C_CAV)

# podium wall (z 0..12) with gates, and gate tunnels under the cavea
POD = [(ARENA_D, -0.2), (ARENA_D, CAV_BOT + 0.2), (ARENA_D - 1.6, CAV_BOT + 0.2), (ARENA_D - 1.6, -0.2)]
bm = bmesh.new()
for k, ie in enumerate(ENTR):
    jn = ENTR[(k + 1) % len(ENTR)]
    sa = ie * BW; sb = jn * BW if jn > ie else jn * BW + PER
    ta, tb = t_at(sa), t_at(sb)
    rings = [[bm.verts.new((ept(ta, d)[0] + tang(ta) * TUN_HALF).to_tuple()[:2] + (z,)) for d, z in POD]]
    mg = 16.0; nm = int((sb - sa - 2 * mg) / 2.7)
    for m in range(nm + 1):
        t = t_at(sa + mg + (sb - sa - 2 * mg) * m / nm)
        rings.append([bm.verts.new((ept(t, d)[0].x, ept(t, d)[0].y, z)) for d, z in POD])
    rings.append([bm.verts.new((ept(tb, d)[0] - tang(tb) * TUN_HALF).to_tuple()[:2] + (z,)) for d, z in POD])
    loft(bm, rings, len(POD), STONE)
obj(finish(bm, "Arena_PodiumWall"), "Arena_PodiumWall", C_AR)
bm = bmesh.new()
for ie in ENTR:
    t = TC[ie]; T = tang(t)
    for d0, d1 in ((CAV_D - 0.1, ARENA_D + 0.1),):
        pa = ept(t, d0)[0]; pb = ept(t, d1)[0]; c = (pa + pb) / 2; ln = (pb - pa).length / 2; dv = (pb - pa).normalized()
        obox(bm, c, dv, T, ln, TUN_HALF, -1.0, 0.0, STONE)
        for sx in (-1, 1): obox(bm, c + T * sx * (TUN_HALF + 0.6), dv, T, ln, 0.6, 0.0, CAV_BOT, STONE)
        obox(bm, c, dv, T, ln, TUN_HALF + 1.2, 10.5, CAV_BOT, STONE)
        for m in range(1, 8):
            pc = pa + dv * (2 * ln * m / 8)
            obox(bm, pc, dv, T, 0.6, TUN_HALF + 0.05, 9.2, 10.5, LIGHT)
obj(finish(bm, "Gate_Tunnels"), "Gate_Tunnels", C_ENT)
# tribunal boxes on the minor axis
bm = bmesh.new()
for i in (26, 78):
    p, n = ept(TC[i], ARENA_D - 3.5); xd = tang(TC[i])
    obox(bm, p, xd, n, 9.0, 5.0, 13.0, 16.0, WARM)
    for sx in (-1, 1):
        for sy in (-1, 1): 
            c = p + xd * 7.8 * sx + n * 4.0 * sy
            cyl(bm, c.x, c.y, 0.55, 16.0, 25.0, 10, LIGHT)
    obox(bm, p, xd, n, 9.6, 5.6, 25.0, 26.2, LIGHT); obox(bm, p, xd, n, 6.0, 4.0, 26.2, 27.6, WARM)
obj(finish(bm, "Arena_TribunalBoxes"), "Arena_TribunalBoxes", C_AR)

# ---------------- arena floor (covered; owner: "cover the middle hole up") ----------------
N = 520; outer = [ept(2 * math.pi * k / N, ARENA_D)[0] for k in range(N)]
bm = bmesh.new(); prism(bm, outer, -1.0, 0.0, SAND)
obj(finish(bm, "Arena_Floor"), "Arena_Floor", C_AR)
rp = random.Random(12); bm = bmesh.new()
for k in range(0, N, 2):
    if rp.random() < 0.14: continue
    t0 = 2 * math.pi * k / N; t1 = 2 * math.pi * (k + 2) / N
    q = [ept(t0, ARENA_D)[0], ept(t1, ARENA_D)[0], ept(t1, ARENA_D + 4.5)[0], ept(t0, ARENA_D + 4.5)[0]]
    prism(bm, q, -0.2, rp.uniform(0.08, 0.22), LIGHT)
obj(finish(bm, "Arena_PavingBorder"), "Arena_PavingBorder", C_AR)

# ---------------- entrances ----------------
for i in ENTR:
    loc, ang, ch = bay_frame(i, 0.0)
    obj(K_POR if STATE[i][1] >= 4 else K_PORR, f"Entrance_Portal_Bay{i:03d}", C_ENT, (loc.x, loc.y, 0.0), ang)

# ================= Phase 3: fallen architecture, rubble, sand =================
rnd = random.Random(33)
bmF = bmesh.new(); bmM = bmesh.new()
def drum(bm, c, r, h, yaw, tilt):
    tmp = bmesh.new(); cyl(tmp, 0, 0, r, -h / 2, h / 2, 12, LIGHT)
    mtx = Matrix.Translation(c) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'X')
    bmesh.ops.transform(tmp, matrix=mtx, verts=tmp.verts)
    me = bpy.data.meshes.new("tmp"); tmp.to_mesh(me); tmp.free(); bm.from_mesh(me); bpy.data.meshes.remove(me)
def chunk(bm, c, sx, sy, sz, yaw, tilt, mat=STONE):
    tmp = bmesh.new(); box(tmp, -sx, sx, -sy, sy, -sz, sz, mat)
    for v in tmp.verts: v.co += Vector((rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), rnd.uniform(-0.15, 0.15)))
    mtx = Matrix.Translation(c) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'Y')
    bmesh.ops.transform(tmp, matrix=mtx, verts=tmp.verts)
    me = bpy.data.meshes.new("tmp"); tmp.to_mesh(me); tmp.free(); bm.from_mesh(me); bpy.data.meshes.remove(me)
for i in range(NB):
    u, k1, r2, r3 = STATE[i]
    lost = (4 - k1) + (3 - r2) + (3 - r3)
    if lost <= 0: continue
    if min(abs(((i - e + NB // 2) % NB) - NB // 2) for e in ENTR) <= 1: continue   # keep the gate paths clear
    t = TC[i]
    if i % 2 == 0:
        q, n = ept(t, rnd.uniform(-14, -4)); blob(bmM, Vector((q.x, q.y, -2.4)), rnd.uniform(14, 20), rnd.uniform(9, 13), 2.5 + 0.8 * lost, math.atan2(n.y, n.x) + math.pi / 2, SAND, 3, 1.3)
    for k in range(lost * 2):
        q, n = ept(t + rnd.uniform(-0.02, 0.02), rnd.uniform(-30.0, 2.0)); yaw = rnd.uniform(0, math.pi)
        kind = rnd.random()
        if kind < 0.35: drum(bmF, Vector((q.x, q.y, -1.6)), rnd.uniform(0.8, 1.0), rnd.uniform(1.4, 3.0), yaw, math.pi / 2 if rnd.random() < 0.7 else 0.0)
        elif kind < 0.6: chunk(bmF, Vector((q.x, q.y, -1.4)), rnd.uniform(2.5, 4.5), rnd.uniform(0.8, 1.4), rnd.uniform(0.5, 0.8), yaw, rnd.uniform(-0.25, 0.25), LIGHT)
        else: chunk(bmF, Vector((q.x, q.y, -1.2)), rnd.uniform(0.8, 1.8), rnd.uniform(0.7, 1.3), rnd.uniform(0.5, 1.1), yaw, rnd.uniform(-0.4, 0.4))
for i in range(NB):
    if STATE[i][2] < 3 or STATE[i][1] < 3:
        for k in range(2):
            q, n = ept(TC[i] + rnd.uniform(-0.01, 0.01), rnd.uniform(4.5, 7.0) if k == 0 else rnd.uniform(16, 21))
            chunk(bmF, Vector((q.x, q.y, 0.5)), rnd.uniform(0.6, 1.2), rnd.uniform(0.5, 0.9), rnd.uniform(0.4, 0.6), rnd.uniform(0, 3), 0.15)
obj(finish(bmF, "Ruins_FallenPieces"), "Ruins_FallenPieces", C_RUIN)
obj(finish(bmM, "Ruins_RubbleMounds"), "Ruins_RubbleMounds", C_RUIN)

# ---------------- environment ----------------
bm = bmesh.new(); box(bm, -900, 900, -900, 900, -4.5, -2.0, SAND)
obj(finish(bm, "Env_Ground"), "Env_Ground", C_ENV)
bm = bmesh.new()
for k in range(56):
    t = rnd.uniform(0, 2 * math.pi); q, n = ept(t, rnd.uniform(-11.0, -6.0))
    blob(bm, Vector((q.x, q.y, -2.2)), rnd.uniform(12, 22), rnd.uniform(5, 8), rnd.uniform(1.6, 2.6), math.atan2(n.y, n.x) + math.pi / 2, SAND, 3, 0.8)
for k in range(14):
    t = rnd.uniform(0, 2 * math.pi); q, n = ept(t, ARENA_D + 5.0)
    blob(bm, Vector((q.x, q.y, -0.7)), rnd.uniform(9, 16), rnd.uniform(3, 5), rnd.uniform(0.9, 1.5), math.atan2(n.y, n.x) + math.pi / 2, SAND, 2, 0.5)
obj(finish(bm, "Env_SandDrifts"), "Env_SandDrifts", C_ENV)
RESULT = {"stairs": STAIRS, "bays": NB, "W1": W1}
