
# rock_formations.py (2026-12-05): desert rock formations for Green Desert, shaped after the owner's reference photos:
#   Outcrop  - stacked sandstone slabs, hard layers jut out as ledges (refs 1, 2)
#   Mesa     - long layered sandstone ridge with stepped sides (ref 2)
#   Hoodoo   - eroded clay pillar with a harder caprock (ref 3, Bayanzag)
#   Boulders - pile of rounded weathered granite boulders (ref 4, Joshua Tree)
#   WaveRock - wind-rounded slab with a hollow under its lip (ref 5)
# 1 Blender unit = 1 stud. Each piece is voxel-remeshed (layers fuse), eroded with noise, decimated, and given
# world-scale box UVs (TILE studs per texture repeat, v = height so strata stay level).
import bpy, bmesh, math, random
from mathutils import Vector, noise

TILE = 32.0

def _blob(bm, center, rx, ry, h, seed, wob=0.18, n=40, z0=0.0):
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(4)]
    bot, top = [], []
    for i in range(n):
        a = i / n * math.tau
        r = 1 + wob * (0.6 * math.sin(2 * a + ph[0]) + 0.3 * math.sin(3 * a + ph[1]) + 0.2 * math.sin(5 * a + ph[2]))
        x = center.x + math.cos(a) * rx * r; y = center.y + math.sin(a) * ry * r
        bot.append(bm.verts.new((x, y, z0))); top.append(bm.verts.new((x, y, z0 + h)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((bot[i], bot[j], top[j], top[i]))
    bm.faces.new(list(reversed(bot))); bm.faces.new(top)

def _obj(name, bm):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    col = bpy.data.collections.get('GD_Rocks') or bpy.data.collections.new('GD_Rocks')
    if col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    col.objects.link(ob)
    return ob

def _finish(ob, voxel, seed, erode=1.2, scale=0.08, target=6000, layer_cut=0.0):
    m = ob.modifiers.new('rm', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = voxel; m.use_smooth_shade = True
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.selected_objects: o.select_set(False)
    ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier='rm')
    me = ob.data
    off = Vector((seed * 13.1, seed * 7.7, seed * 3.3))
    for v in me.vertices:
        p = v.co
        d = noise.fractal(p * scale + off, 0.5, 2.0, 4) * erode
        d += noise.noise(p * scale * 4 + off) * erode * 0.25
        if layer_cut:
            d -= layer_cut * (0.5 + 0.5 * math.sin(p.z * 1.4 + noise.noise(p * 0.05 + off) * 2)) ** 6
        v.co = p + v.normal * d
    dec = ob.modifiers.new('dc', 'DECIMATE')
    dec.ratio = min(1.0, target / max(len(me.polygons), 1))
    bpy.ops.object.modifier_apply(modifier='dc')
    _uv(ob)
    bpy.ops.object.shade_smooth()
    # pivot at the base centre
    zs = [v.co.z for v in me.vertices]; xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]
    c = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs)))
    for v in me.vertices: v.co -= c
    return ob

def _uv(ob):
    me = ob.data
    uv = me.uv_layers.new(name='UVMap') if not me.uv_layers else me.uv_layers[0]
    for poly in me.polygons:
        n = poly.normal
        for li in poly.loop_indices:
            p = me.vertices[me.loops[li].vertex_index].co
            if abs(n.z) > max(abs(n.x), abs(n.y)) * 1.2:
                u, v = p.x, p.y
            elif abs(n.x) > abs(n.y):
                u, v = p.y, p.z
            else:
                u, v = p.x, p.z
            uv.data[li].uv = (u / TILE, v / TILE)

def outcrop(name, seed, w=40, d=30, layers=6):
    rnd = random.Random(seed); bm = bmesh.new(); z = 0
    for i in range(layers):
        h = rnd.uniform(4.5, 8.0); hard = rnd.random() > 0.45
        k = (1 - i / layers * 0.5) * (1.12 if hard else 0.84) * rnd.uniform(0.92, 1.05)
        cx = rnd.uniform(-2, 2) + (i * 0.6 if seed % 2 else -i * 0.6)
        _blob(bm, Vector((cx, rnd.uniform(-1.5, 1.5), 0)), w / 2 * k, d / 2 * k, h + 0.6, seed * 100 + i, wob=0.24, z0=z)
        z += h
    return _finish(_obj(name, bm), 1.1, seed, erode=1.4, scale=0.07, target=7000, layer_cut=0.9)

def mesa(name, seed, w=100, d=40, layers=8):
    rnd = random.Random(seed); bm = bmesh.new(); z = 0
    for i in range(layers):
        h = rnd.uniform(4, 7.5); hard = rnd.random() > 0.5
        k = (1 - (i / layers) * 0.35) * (1.06 if hard else 0.92)
        _blob(bm, Vector((rnd.uniform(-2, 2), 0, 0)), w / 2 * k, d / 2 * k, h + 0.6, seed * 100 + i, wob=0.12, n=64, z0=z)
        z += h
    return _finish(_obj(name, bm), 1.4, seed, erode=1.8, scale=0.05, target=9000, layer_cut=1.1)

def hoodoo(name, seed, hgt=42):
    rnd = random.Random(seed); bm = bmesh.new(); z = 0; steps = 9
    base = rnd.uniform(9, 11)
    for i in range(steps):
        t = i / steps; r = base * (1 - 0.42 * math.sin(t * 2.6) ** 0.8) * rnd.uniform(0.9, 1.08); h = hgt / steps
        _blob(bm, Vector((rnd.uniform(-0.8, 0.8), rnd.uniform(-0.8, 0.8), 0)), r, r * rnd.uniform(0.8, 1), h + 0.4, seed * 50 + i, z0=z)
        z += h
    cap = base * rnd.uniform(1.15, 1.4)
    _blob(bm, Vector((rnd.uniform(-1, 1), 0, 0)), cap, cap * 0.8, rnd.uniform(4, 6), seed * 77, wob=0.25, z0=z - 0.5)
    return _finish(_obj(name, bm), 0.8, seed, erode=1.0, scale=0.09, target=5000, layer_cut=0.5)

def boulders(name, seed, spread=15):
    # tiers: big boulders on the ground, smaller ones resting in the hollows above (Joshua Tree style)
    rnd = random.Random(seed); bm = bmesh.new(); placed = []
    tiers = [(rnd.randint(6, 8), (6.5, 10.0), 1.0), (rnd.randint(4, 6), (4.5, 7.5), 0.65), (rnd.randint(1, 3), (3.5, 6.0), 0.35)]
    for count, (rmin, rmax), sp in tiers:
        for _ in range(count):
            r = rnd.uniform(rmin, rmax)
            best = None
            for _ in range(40):
                a = rnd.uniform(0, 6.28); dist = rnd.uniform(0, spread * sp)
                x, y = math.cos(a) * dist, math.sin(a) * dist
                z = r * 0.55
                for (px, py, pz, pr) in placed:
                    dd = math.hypot(x - px, y - py)
                    reach = (pr + r) * 0.82
                    if dd < reach:
                        z = max(z, pz + math.sqrt(reach * reach - dd * dd))
                if best is None or z < best[2]:
                    best = (x, y, z)
            x, y, z = best
            placed.append((x, y, z, r))
            m = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r)
            sx, sy, sz = rnd.uniform(0.9, 1.3), rnd.uniform(0.8, 1.1), rnd.uniform(0.7, 0.9)
            rot = rnd.uniform(0, 6.28)
            for v in m['verts']:
                c = v.co.copy(); c.x *= sx; c.y *= sy; c.z *= sz
                c.x, c.y = c.x * math.cos(rot) - c.y * math.sin(rot), c.x * math.sin(rot) + c.y * math.cos(rot)
                v.co = c + Vector((x, y, z))
    return _finish(_obj(name, bm), 0.9, seed, erode=0.9, scale=0.12, target=7000)

def waverock(name, seed, w=44, d=26, h=20):
    rnd = random.Random(seed); bm = bmesh.new()
    m = bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=24, radius=1)
    for v in m['verts']:
        c = v.co
        lip = 1 + 0.25 * max(c.z, 0)          # wider at the top: a lip
        under = 1 - 0.35 * max(-c.z, 0)        # hollowed underneath
        v.co = Vector((c.x * w / 2 * lip * under, c.y * d / 2 * lip * under, (c.z + 0.55) * h / 1.55))
    ob = _obj(name, bm)
    # cut below ground
    return _finish(ob, 0.8, seed, erode=1.1, scale=0.08, target=6000, layer_cut=0.7)

def build_all():
    col = bpy.data.collections.get('GD_Rocks')
    if col:
        for o in list(col.objects): bpy.data.objects.remove(o, do_unlink=True)
    specs = [('GD_Outcrop1', outcrop, 3), ('GD_Outcrop2', outcrop, 8), ('GD_Mesa1', mesa, 5), ('GD_Hoodoo1', hoodoo, 4),
             ('GD_Hoodoo2', hoodoo, 9), ('GD_Boulders1', boulders, 6), ('GD_Boulders2', boulders, 12), ('GD_WaveRock1', waverock, 7)]
    out = {}
    for i, (n, fn, s) in enumerate(specs):
        ob = fn(n, s)
        ob.location = ((i % 4) * 110 - 165, (i // 4) * 110 - 55, 0)
        out[n] = len(ob.data.polygons)
    return out
