
# Green Desert - Colosseum Phase 5: secondary details (statues, inscriptions, reliefs, banners, vegetation, roots).
import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector, Matrix, noise
ROOT = r"C:\Users\darkh\OneDrive\Documentos\Roblox Projects\Green Desert\Colosseum"
G = {"__name__": "g"}
_src = open(os.path.join(ROOT, "scripts", "colosseum_v2.py"), encoding="utf-8").read()
exec(_src.split("# ---------------- clean ----------------")[0] + _src.split("# ---------------- ellipse ----------------")[1].split("# ---------------- bmesh builders ----------------")[0], G)
ept, tang, t_at, TC, TB, BW, NB, ZS, ucol, ENTR, PER = (G[k] for k in ("ept", "tang", "t_at", "TC", "TB", "BW", "NB", "ZS", "ucol", "ENTR", "PER"))
def k1_of(i):
    u = ucol(TC[i]); return 4 if u >= 1.0 else int(max(0, min(4, math.ceil((u - 0.45) / 0.55 * 4))))
sc = bpy.context.scene
root = bpy.data.collections["Colosseum"]
old = bpy.data.collections.get("CO_Details")
if old:
    for o in list(old.all_objects): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(old.children_recursive): bpy.data.collections.remove(c)
    bpy.data.collections.remove(old)
for me in [m for m in bpy.data.meshes if m.name.startswith("DET_") and m.users == 0]: bpy.data.meshes.remove(me)
CD = bpy.data.collections.new("CO_Details"); root.children.link(CD)
def sub(n):
    c = bpy.data.collections.new(n); CD.children.link(c); return c
C_ST, C_IN, C_BAN, C_VEG, C_ROOT, C_TREE, C_DK = (sub(n) for n in ("DET_Statues", "DET_Inscriptions_Reliefs", "DET_Banners", "DET_Vegetation", "DET_Roots", "DET_DeadTrees", "DET_Kit"))

# ---------- small extra texture sets (512, seamless) ----------
N = 512; TEX = os.path.join(ROOT, "Textures"); F = np.fft.fftfreq(N)
def fn(beta, seed, su=1.0, sv=1.0):
    r = np.random.default_rng(seed); kv = F[:, None] * sv; ku = F[None, :] * su
    k = np.sqrt(ku * ku + kv * kv); k[0, 0] = 1; a = k ** (-beta / 2); a[0, 0] = 0
    x = np.fft.ifft2(a * (r.standard_normal((N, N)) + 1j * r.standard_normal((N, N)))).real
    return (x - x.mean()) / x.std()
def nrm(h, s):
    du = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * s; dv = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * s
    n = np.stack([-du, -dv, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n * 0.5 + 0.5
def save(name, arr):
    if arr.ndim == 2: arr = np.repeat(arr[:, :, None], 3, -1)
    rgba = np.concatenate([np.clip(arr, 0, 1), np.ones((N, N, 1))], -1).astype(np.float32)
    im = bpy.data.images.get(name + "_gen") or bpy.data.images.new(name + "_gen", N, N)
    im.pixels.foreach_set(rgba.ravel()); im.filepath_raw = os.path.join(TEX, name + ".png"); im.file_format = 'PNG'; im.save()
def texset(prefix, base, h, var, rough, ns):
    h = (h - h.min()) / (h.max() - h.min())
    col = np.array(base) * (0.85 + 0.15 * h[..., None]) * (1 + 0.06 * var[..., None])
    save(prefix + "_Color", col); save(prefix + "_Normal", nrm(h, ns)); save(prefix + "_Roughness", np.full((N, N), rough) + 0.03 * var)
g1 = fn(1.6, 3, su=8.0, sv=0.5); texset("DeadWood", (0.46, 0.41, 0.35), g1 + 0.3 * fn(2.4, 4), fn(2.0, 5), 0.85, 14.0)
g2 = fn(1.4, 6, su=0.6, sv=6.0); texset("DryPlant", (0.66, 0.56, 0.38), g2, fn(2.2, 7), 0.9, 6.0)
yy, xx = np.mgrid[0:N, 0:N]; weave = 0.5 + 0.25 * np.sin(xx * 2 * np.pi / 4) + 0.25 * np.sin(yy * 2 * np.pi / 4)
texset("Cloth", (0.44, 0.17, 0.13), weave + 0.8 * fn(2.6, 8), fn(2.8, 9), 0.95, 4.0)
def mat(name, prefix, tint=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    o = nt.nodes.new("ShaderNodeOutputMaterial"); b = nt.nodes.new("ShaderNodeBsdfPrincipled")
    def tex(suf, nc):
        t = nt.nodes.new("ShaderNodeTexImage"); p = os.path.join(TEX, prefix + suf + ".png")
        im = bpy.data.images.load(p, check_existing=True); im.reload(); im.colorspace_settings.name = 'Non-Color' if nc else 'sRGB'; t.image = im; return t
    c, r, n = tex("_Color", False), tex("_Roughness", True), tex("_Normal", True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(c.outputs[0], b.inputs["Base Color"]); nt.links.new(r.outputs[0], b.inputs["Roughness"])
    nt.links.new(n.outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"]); nt.links.new(b.outputs[0], o.inputs[0])
    if prefix == "Cloth": b.inputs["Alpha"].default_value = 1.0
    m["roblox_texture_set"] = prefix
    return m
M_TRIM = bpy.data.materials["CO_StoneTrim"]; M_STONE = bpy.data.materials["CO_Stone"]
M_WOOD = mat("CO_DeadWood", "DeadWood"); M_PLANT = mat("CO_DryPlant", "DryPlant"); M_CLOTH = mat("CO_Cloth", "Cloth")
TILE = {"CO_StoneTrim": 12.0, "CO_Stone": 16.0, "CO_DeadWood": 4.0, "CO_DryPlant": 3.0, "CO_Cloth": 4.0}

# ---------- helpers ----------
def tube(bm, pts, radii, n=6):
    rings = []
    for k, p in enumerate(pts):
        d = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized()
        a = d.orthogonal().normalized(); b = d.cross(a)
        rings.append([bm.verts.new(p + (a * math.cos(2 * math.pi * j / n) + b * math.sin(2 * math.pi * j / n)) * radii[k]) for j in range(n)])
    for k in range(len(rings) - 1):
        for j in range(n): bm.faces.new([rings[k][j], rings[k][(j + 1) % n], rings[k + 1][(j + 1) % n], rings[k + 1][j]])
    bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
def lathe(bm, z0, z1, r0, r1, sx=1.0, n=20, rings=7, folds=0.0, fs=0.0, cx=0.0, cy=0.0):
    rs = []
    for k in range(rings + 1):
        f = k / rings; z = z0 + (z1 - z0) * f; rad = r0 + (r1 - r0) * f
        ring = []
        for j in range(n):
            a = 2 * math.pi * j / n; rr = rad * (1 + folds * math.sin(a * 7 + fs + f * 1.3) * (0.4 + 0.6 * (1 - f)))
            ring.append(bm.verts.new((cx + rr * math.cos(a) * sx, cy + rr * math.sin(a), z)))
        rs.append(ring)
    for k in range(rings):
        for j in range(n): bm.faces.new([rs[k][j], rs[k][(j + 1) % n], rs[k + 1][(j + 1) % n], rs[k + 1][j]])
    bm.faces.new(list(reversed(rs[0]))); bm.faces.new(rs[-1])
def boxv(bm, c, hx, hy, hz, rot=None):
    mtx = Matrix.Translation(c) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((hx * 2, hy * 2, hz * 2, 1))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mtx)
def weather(bm, amt, freq, seed):
    off = Vector((seed * 3.1, seed * 1.7, seed * 2.3))
    for v in bm.verts: v.co += Vector((noise.noise(v.co * freq + off), noise.noise(v.co * freq + off + Vector((7, 0, 0))), noise.noise(v.co * freq + off + Vector((0, 7, 0))))) * amt
def uvbox(me, S):
    bm = bmesh.new(); bm.from_mesh(me); uv = bm.loops.layers.uv.get("UVMap") or bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal; ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for l in f.loops:
            p = l.vert.co
            l[uv].uv = (p.x / S, p.y / S) if (az >= ax and az >= ay) else ((p.y / S, p.z / S) if ax >= ay else (p.x / S, p.z / S))
    bm.to_mesh(me); bm.free()
def mesh(bm, name, m, smooth=False, uv=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if smooth:
        for f in bm.faces: f.smooth = True
    me = bpy.data.meshes.new("DET_" + name); bm.to_mesh(me); bm.free(); me.materials.append(m)
    if uv: uvbox(me, TILE.get(m.name, 4.0))
    return me
def place(me, name, coll, loc, yaw=0.0, s=1.0, rot=None):
    o = bpy.data.objects.new("DET_" + name, me); coll.objects.link(o); o.location = loc
    o.rotation_euler = rot if rot else (0, 0, yaw); o.scale = (s, s, s); return o

# ---------- statues ----------
def statue(seed, head=True, arm="raised"):
    r = random.Random(seed); bm = bmesh.new()
    lathe(bm, 0.0, 3.9, 1.05, 0.8, 1.0, 28, 12, 0.07, r.uniform(0, 6))
    lathe(bm, 3.9, 4.8, 0.8, 0.86, 1.18, 28, 5, 0.03, r.uniform(0, 6))
    lathe(bm, 4.8, 5.55, 0.86, 0.6, 1.3, 28, 5, 0.0)
    lathe(bm, 5.6, 6.0, 0.3, 0.28, 1.0, 10, 2)
    if head:
        res = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.44, matrix=Matrix.Translation((0, -0.05, 6.4)) @ Matrix.Diagonal((0.95, 1.0, 1.15, 1)))
    sh_r = Vector((1.05, 0, 5.3)); sh_l = Vector((-1.05, 0, 5.3))
    if arm == "raised": tube(bm, [sh_r, Vector((1.3, -0.15, 5.9)), Vector((1.45, -0.4, 6.6)), Vector((1.55, -0.5, 7.0))], [0.27, 0.23, 0.2, 0.17], 12)
    elif arm == "stump": tube(bm, [sh_r, Vector((1.2, -0.1, 4.9)), Vector((1.25, -0.15, 4.6))], [0.27, 0.24, 0.22], 12)
    tube(bm, [sh_l, Vector((-1.15, -0.2, 4.6)), Vector((-1.05, -0.5, 3.9)), Vector((-0.85, -0.65, 3.6))], [0.27, 0.24, 0.21, 0.19], 12)
    drape = [Vector((0.95 * math.cos(a), -0.86 * math.sin(a) - 0.05, 3.2 + 1.9 * (a / math.pi))) for a in [k * math.pi / 10 for k in range(11)]]
    tube(bm, drape, [0.2] * len(drape), 10)
    boxv(bm, Vector((0, 0, -0.35)), 1.25, 1.25, 0.35)
    weather(bm, 0.035, 1.8, seed)
    return mesh(bm, f"Statue_{seed}", M_TRIM, smooth=True)
def plinth_only():
    bm = bmesh.new(); boxv(bm, Vector((0, 0, -0.35)), 1.25, 1.25, 0.35); boxv(bm, Vector((0.2, 0.1, 0.35)), 0.6, 0.5, 0.35, Matrix.Rotation(0.3, 4, 'Z'))
    weather(bm, 0.05, 1.5, 3); return mesh(bm, "Statue_PlinthBroken", M_TRIM)
ST = [statue(1, True, "raised"), statue(2, False, "stump"), statue(3, True, "stump"), plinth_only()]
for i, m in enumerate(ST): o = place(m, f"KIT_Statue_{i}", C_DK, (0, 0, -500)); o.hide_render = True
def pedestal():
    bm = bmesh.new(); boxv(bm, Vector((0, 0, 1.6)), 1.7, 1.7, 1.6); boxv(bm, Vector((0, 0, 3.35)), 1.95, 1.95, 0.18); boxv(bm, Vector((0, 0, 0.15)), 1.95, 1.95, 0.15)
    weather(bm, 0.04, 1.2, 9); return mesh(bm, "Gate_Pedestal", M_STONE)
PED = pedestal()
rs = random.Random(17); count = 0
for s in (1, 2):
    for i in range(NB):
        if k1_of(i) < 4 or i % 4 != 1 or i in ENTR: continue
        p0 = ept(TB[i])[0]; p1 = ept(TB[i + 1])[0]; mid = (p0 + p1) / 2; v = p1 - p0; ang = math.atan2(v.y, v.x)
        inward = Vector((-v.y, v.x, 0)).normalized()
        c = mid + inward * 2.65
        kind = rs.choices([0, 1, 2, 3], [5, 3, 3, 2])[0]
        place(ST[kind], f"ArchStatue_S{s+1}_Bay{i:03d}", C_ST, (c.x, c.y, ZS[s] + 0.7), ang)
        count += 1
for side in (-1, 1):
    t = t_at(side * 1.5 * BW); p, n = ept(t, -5.2); T = tang(t); ang = math.atan2(T.y, T.x)
    place(PED, f"Gate_Pedestal_{side}", C_ST, (p.x, p.y, 0.0), ang)
    place(ST[0 if side < 0 else 2], f"Gate_Statue_{side}", C_ST, (p.x, p.y, 3.55 + 0.7 * 1.7), ang, 1.7)
t = TC[52] + 0.05; p, n = ept(t, -16.0); T = tang(t)
place(PED, "Gate_Pedestal_W", C_ST, (p.x, p.y, -2.0), math.atan2(T.y, T.x))
q, _ = ept(t + 0.03, -24.0)
place(ST[1], "Gate_Statue_Toppled", C_ST, (q.x, q.y, -0.6), rot=(math.pi / 2 - 0.08, 0.0, math.atan2(T.y, T.x) + 0.7))
bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.75, matrix=Matrix.Diagonal((0.95, 1.0, 1.15, 1))); weather(bm, 0.07, 1.4, 4)
q2, _ = ept(t + 0.06, -29.0)
place(mesh(bm, "Statue_FallenHead", M_TRIM, smooth=True), "Statue_FallenHead", C_ST, (q2.x, q2.y, -1.55), rot=(0.4, 1.1, 0.3))

# ---------- inscriptions + wreath reliefs on the gate portals ----------
FONT = None
for fp in (r"C:\Windows\Fonts\times.ttf", r"C:\Windows\Fonts\georgia.ttf"):
    if os.path.exists(fp): FONT = bpy.data.fonts.load(fp, check_existing=True); break
def text_mesh(body, size):
    cu = bpy.data.curves.new("tmp_txt", 'FONT'); cu.body = body; cu.size = size; cu.extrude = 0.05; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
    cu.space_line = 1.1
    if FONT: cu.font = FONT
    o = bpy.data.objects.new("tmp_txt", cu); sc.collection.objects.link(o)
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o); bpy.data.curves.remove(cu)
    me.name = "DET_Text_" + "".join(ch for ch in body.title() if ch.isalnum())
    me.transform(Matrix.Rotation(math.pi / 2, 4, 'X'))
    me.materials.clear(); me.materials.append(M_TRIM); uvbox(me, 12.0); return me
def wreath(seed):
    bm = bmesh.new(); R, rr, n, m = 0.85, 0.2, 24, 6; rgs = []
    for i in range(n):
        a = 2 * math.pi * i / n; c = Vector((R * math.cos(a), 0, R * math.sin(a))); rad = Vector((math.cos(a), 0, math.sin(a)))
        rgs.append([bm.verts.new(c + (rad * math.cos(2 * math.pi * j / m) + Vector((0, 1, 0)) * math.sin(2 * math.pi * j / m)) * rr * (1 + 0.35 * abs(math.sin(a * 6 + j)))) for j in range(m)])
    for i in range(n):
        for j in range(m): bm.faces.new([rgs[i][j], rgs[(i + 1) % n][j], rgs[(i + 1) % n][(j + 1) % m], rgs[i][(j + 1) % m]])
    boxv(bm, Vector((0.25, 0, -1.25)), 0.12, 0.06, 0.45, Matrix.Rotation(0.3, 4, 'Y')); boxv(bm, Vector((-0.25, 0, -1.25)), 0.12, 0.06, 0.45, Matrix.Rotation(-0.3, 4, 'Y'))
    weather(bm, 0.03, 2.0, seed); return mesh(bm, "Wreath", M_TRIM, smooth=True)
WR = wreath(2)
LINES = {0: "AMPHITHEATRVM\nSOLARAE", 26: "PORTA  II", 78: "PORTA  IV"}
for gi, body in LINES.items():
    portal = bpy.data.objects.get(f"Entrance_Portal_Bay{gi:03d}")
    if portal is None: continue
    mw = portal.matrix_world.copy(); H = 28.0
    tm = text_mesh(body, 1.05 if "\n" in body else 1.4)
    o = bpy.data.objects.new(f"DET_Inscription_Gate{gi:03d}", tm); C_IN.objects.link(o)
    o.matrix_world = mw @ Matrix.Translation((0, -5.9, H + 2.5))
    for sx in (-1, 1):
        w = bpy.data.objects.new(f"DET_Wreath_Gate{gi:03d}_{sx}", WR); C_IN.objects.link(w)
        w.matrix_world = mw @ Matrix.Translation((sx * 5.85, -5.75, H + 2.5))
bm = bmesh.new(); boxv(bm, Vector((0, 0, 0)), 2.4, 0.35, 1.3); weather(bm, 0.04, 1.0, 6)
slab = mesh(bm, "FallenPlaque", M_TRIM)
q3, _ = ept(TC[52] - 0.05, -12.0)
po = place(slab, "Fallen_Plaque", C_IN, (q3.x, q3.y, -1.75), rot=(math.pi / 2 - 0.05, 0.1, 1.1))
tm = text_mesh("SOL   E", 0.95); o = bpy.data.objects.new("DET_Inscription_FallenPlaque", tm); C_IN.objects.link(o)
o.matrix_world = po.matrix_world @ Matrix.Translation((0, -0.38, 0))

# ---------- tattered banners on the attic above the main gate ----------
def banner(seed, w=3.2, h=10.0, cols=10, rows=26):
    r = random.Random(seed); bm = bmesh.new(); V = {}
    cut = [h * r.uniform(0.62, 1.0) for _ in range(cols + 1)]
    for i in range(cols + 1):
        for j in range(rows + 1):
            x = -w / 2 + w * i / cols; z = -h * j / rows
            if -z > cut[i] + 0.01: continue
            y = 0.18 * math.sin(z * 0.7 + x * 1.3 + seed) + 0.06 * math.sin(z * 2.3 + x * 3.0)
            V[(i, j)] = bm.verts.new((x + 0.05 * math.sin(z * 1.7), y, z))
    holes = {(r.randrange(cols), r.randrange(4, rows)) for _ in range(10)}
    for i in range(cols):
        for j in range(rows):
            if (i, j) in holes: continue
            q = [V.get((i, j)), V.get((i + 1, j)), V.get((i + 1, j + 1)), V.get((i, j + 1))]
            if all(q): bm.faces.new(q)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    me = bpy.data.meshes.new(f"DET_Banner_{seed}"); bm.to_mesh(me); bm.free(); me.materials.append(M_CLOTH)
    bm = bmesh.new(); bm.from_mesh(me); uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for l in f.loops: l[uv].uv = ((l.vert.co.x + w / 2) / w, (l.vert.co.z + h) / h * 2.5)
    bm.to_mesh(me); bm.free(); return me
bm = bmesh.new(); tube(bm, [Vector((-1.95, 0, 0)), Vector((1.95, 0, 0))], [0.12, 0.12], 8); ROD = mesh(bm, "BannerRod", M_WOOD)
for k, i in enumerate((NB - 2, 0, 2)):
    loc_ = (ept(TB[i])[0] + ept(TB[i + 1])[0]) / 2; v = ept(TB[i + 1])[0] - ept(TB[i])[0]; ang = math.atan2(v.y, v.x)
    out = Vector((v.y, -v.x, 0)).normalized()
    base = loc_ + out * 1.55
    if k1_of(i) < 4: continue
    place(banner(30 + k), f"Banner_Bay{i:03d}", C_BAN, (base.x, base.y, 75.6), ang)
    place(ROD, f"BannerRod_Bay{i:03d}", C_BAN, (base.x, base.y, 75.75), ang)

# ---------- dead trees ----------
def dead_tree(seed, height):
    r = random.Random(seed); bm = bmesh.new()
    def branch(p, d, length, rad, depth):
        pts = [p]; radii = [rad]; segs = 5
        for k in range(segs):
            d = (d + Vector((r.uniform(-0.35, 0.35), r.uniform(-0.35, 0.35), r.uniform(-0.1, 0.25)))).normalized()
            pts.append(pts[-1] + d * length / segs); radii.append(rad * (1 - 0.75 * (k + 1) / segs))
        tube(bm, pts, radii, 7 if depth == 0 else 5)
        if depth < 3:
            for c in range(r.choice((2, 2, 3))):
                k = r.randrange(2, segs + 1); a = r.uniform(0, 2 * math.pi)
                nd = (d * 0.5 + Vector((math.cos(a), math.sin(a), r.uniform(0.1, 0.6)))).normalized()
                branch(pts[k], nd, length * r.uniform(0.5, 0.7), radii[k] * 0.85, depth + 1)
    branch(Vector((0, 0, -1.0)), Vector((0, 0, 1)), height * 0.5, 0.9, 0)
    rt = Vector((0, 0, -0.6))
    for k in range(5):
        a = 2 * math.pi * k / 5 + r.uniform(-0.3, 0.3)
        tube(bm, [rt, rt + Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, -0.3)), rt + Vector((math.cos(a) * 3.0, math.sin(a) * 3.0, -1.2))], [0.45, 0.28, 0.1], 5)
    weather(bm, 0.05, 1.0, seed)
    return mesh(bm, f"DeadTree_{seed}", M_WOOD, smooth=True)
TREES = [dead_tree(41, 18.0), dead_tree(42, 14.0), dead_tree(43, 20.0)]
dg = bpy.context.evaluated_depsgraph_get()
SKIP = ("Cavea_Aisles", "Stairs_AllLevels", "Gate_Tunnels", "Arena_TribunalBoxes")
def ground_at(x, y, top=120.0):
    hit, loc, n, i, ob, m = sc.ray_cast(dg, Vector((x, y, top)), Vector((0, 0, -1)), distance=200.0)
    return (loc, n, ob.name) if hit else (None, None, None)
for k, (phi, d, ti) in enumerate(((3.0, -34.0, 0), (3.95, -40.0, 1), (0.25, -46.0, 2), (1.75, -38.0, 1), (3.45, 101.0, 2))):
    t = math.atan2(195.0 * math.sin(phi), 162.0 * math.cos(phi)); p, n = ept(t, d)
    loc, nn, nm = ground_at(p.x, p.y)
    if loc is None: continue
    place(TREES[ti], f"DeadTree_{k}", C_TREE, (loc.x, loc.y, loc.z), random.uniform(0, 6.28), random.uniform(0.85, 1.1))

# ---------- dry shrubs + grass (kit variants, instanced) ----------
def shrub(seed):
    r = random.Random(seed); bm = bmesh.new()
    for k in range(r.randint(14, 22)):
        a = r.uniform(0, 2 * math.pi); el = r.uniform(0.35, 1.25); L = r.uniform(0.9, 2.3)
        d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        mid = d * L * 0.5 + Vector((r.uniform(-0.15, 0.15), r.uniform(-0.15, 0.15), 0.1))
        tube(bm, [Vector((0, 0, 0)), mid, d * L], [0.07, 0.045, 0.015], 3)
    return mesh(bm, f"Shrub_{seed}", M_PLANT, uv=True)
def grass(seed):
    r = random.Random(seed); bm = bmesh.new()
    for k in range(r.randint(8, 13)):
        a = r.uniform(0, 2 * math.pi); h = r.uniform(0.7, 1.6); lean = r.uniform(0.1, 0.6)
        base = Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, 0)); tip = base + Vector((math.cos(a) * lean, math.sin(a) * lean, h))
        side = Vector((-math.sin(a), math.cos(a), 0)) * 0.06
        v = [bm.verts.new(base - side), bm.verts.new(base + side), bm.verts.new(tip)]
        bm.faces.new(v)   # single-sided blade; set DoubleSided on the Roblox MeshPart
    return mesh(bm, f"Grass_{seed}", M_PLANT)
SHR = [shrub(60 + k) for k in range(4)]; GRS = [grass(70 + k) for k in range(3)]
for i, m in enumerate(SHR + GRS): o = place(m, f"KIT_Veg_{i}", C_DK, (0, 0, -500)); o.hide_render = True
rv = random.Random(77); ns = ng = 0
def try_place(x, y, kit, label, allow_floor=False):
    loc, n, nm = ground_at(x, y)
    if loc is None or n.z < 0.65 or nm.startswith(SKIP) or nm.startswith("DET_"): return False
    if nm.startswith("Gallery_Floor") and not allow_floor: return False
    if nm == "Arena_Floor" and (Vector((x / 100.0, y / 67.0, 0)).length < 0.86): return False
    place(kit, label, C_VEG, (loc.x, loc.y, loc.z - 0.05), rv.uniform(0, 6.28), rv.uniform(0.7, 1.35)); return True
for k in range(900):
    t = rv.uniform(0, 2 * math.pi); u = ucol(t)
    zone = rv.random()
    if zone < 0.45: d = rv.uniform(-34.0, -6.0)
    elif zone < 0.85: d = rv.uniform(30.0, 90.0)
    else: d = rv.uniform(93.0, 99.0)
    p, _ = ept(t, d)
    if ns < 170 and rv.random() < 0.45:
        if try_place(p.x, p.y, rv.choice(SHR), f"Shrub_{ns:03d}", allow_floor=u < 1.0): ns += 1
    elif ng < 320:
        if try_place(p.x, p.y, rv.choice(GRS), f"Grass_{ng:03d}", allow_floor=u < 1.0): ng += 1

# ---------- dead roots / vines hanging down the facade from the broken top ----------
bm = bmesh.new(); rr_ = random.Random(91); nroots = 0
def wall_hit(t, z):
    p_out, n = ept(t, -6.0); p_in, _ = ept(t, 3.0); dv = (p_in - p_out)
    hit, loc, nn, i, ob, m = sc.ray_cast(dg, Vector((p_out.x, p_out.y, z)), dv.normalized(), distance=dv.length)
    return (loc, nn) if hit else (None, None)
for k in range(60):
    if nroots >= 34: break
    i = rr_.randrange(NB)
    if k1_of(i) < 2: continue
    t0 = TB[i] + rr_.uniform(0.1, 0.9) * (TB[i + 1] - TB[i])
    ztop = (ZS[3] + 21.5) if k1_of(i) >= 4 else ZS[k1_of(i)] - 0.5
    L = rr_.uniform(8.0, 22.0); pts = []; radii = []
    t = t0; segs = int(L / 0.8)
    for s in range(segs + 1):
        z = ztop - L * s / segs; t += rr_.uniform(-0.0025, 0.0025)
        loc, nn = wall_hit(t, z)
        if loc is None: break
        pts.append(loc + nn * 0.14); radii.append(0.2 * (1 - 0.8 * s / segs) + 0.03)
    if len(pts) > 4:
        tube(bm, pts, radii, 5); nroots += 1
        for b in range(2):
            j = rr_.randrange(1, len(pts) - 2); side = tang(t) * rr_.choice((-1, 1))
            tube(bm, [pts[j], pts[j] + side * 0.9 + Vector((0, 0, -1.2)), pts[j] + side * 1.4 + Vector((0, 0, -3.0))], [radii[j] * 0.7, radii[j] * 0.4, 0.02], 4)
if nroots: place(mesh(bm, "Roots_Facade", M_WOOD, smooth=True), "Roots_Facade", C_ROOT, (0, 0, 0))
RES = {"arch_statues": count, "shrubs": ns, "grass": ng, "roots": nroots}
