"""Shared modelling and baking kit for the scarabs and their shrine. Z up, front = -Y."""
import bpy, bmesh, math, random, sys, os
import numpy as np
from mathutils import Vector, Matrix, noise
OUT = os.path.dirname(os.path.abspath(__file__)).replace('\\','/') + '/out/'
os.makedirs(OUT, exist_ok=True)
TAU = math.tau
P = {}
PREVIEW_GLOW = True
bpy.ops.wm.read_homefile(use_empty=True)
S = bpy.context.scene
# ------------------------------------------------------------------ helpers
def nz(*p, s=1.0, seed=0.0):
    p = (tuple(p) + (0.0, 0.0))[:3]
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
    glow = 0.0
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


def gpu():
    try:
        cp = bpy.context.preferences.addons['cycles'].preferences
        cp.compute_device_type = 'OPTIX'; cp.get_devices()
        for d in cp.devices: d.use = d.type == 'OPTIX'
        return 'GPU'
    except Exception as e:
        print('no gpu', e); return 'CPU'
def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)
def reset():
    P.clear(); MATS.clear()
    bpy.ops.wm.read_homefile(use_empty=True)
    globals()['S'] = bpy.context.scene

def curve_mesh(polys, extrude, bevel, res=1):
    """shapely polygons (with holes) -> verts, faces: extruded along Z with a rounded edge"""
    cu = bpy.data.curves.new('c', 'CURVE'); cu.dimensions = '2D'; cu.fill_mode = 'BOTH'
    cu.extrude = extrude; cu.bevel_depth = bevel; cu.bevel_resolution = res; cu.offset = -bevel
    for p in polys:
        for ring in [p.exterior] + list(p.interiors):
            pts = list(ring.coords)[:-1]; sp = cu.splines.new('POLY'); sp.points.add(len(pts) - 1); sp.use_cyclic_u = True
            for q, c in zip(sp.points, pts): q.co = (c[0], c[1], 0, 1)
    o = bpy.data.objects.new('c', cu); S.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.to_mesh(me); bm.free()
    v = [x.co.copy() for x in me.vertices]; f = [tuple(p.vertices) for p in me.polygons]
    bpy.data.objects.remove(o); return v, f

def bake_all(tag, RES, ao_floor=.42, ao_samples=40, hot=(), margin=.0022):
    """join everything in P, unwrap into one atlas, bake, split back into the named parts"""
    names = list(P)
    for i, k in enumerate(names):
        at = P[k].data.attributes.new('part', 'INT', 'FACE'); at.data.foreach_set('value', [i] * len(P[k].data.polygons))
        P[k].data.uv_layers.new(name='atlas')
    bpy.ops.object.select_all(action='DESELECT')
    for o in P.values(): o.select_set(True)
    J = P[names[0]]; bpy.context.view_layer.objects.active = J
    if len(names) > 1: bpy.ops.object.join()
    J.data.uv_layers.active = J.data.uv_layers['atlas']; J.data.uv_layers['atlas'].active_render = True
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=margin, area_weight=.2, scale_to_bounds=False)
    bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin=margin, rotate=True, shape_method='AABB')
    bpy.ops.object.mode_set(mode='OBJECT')
    S.render.engine = 'CYCLES'; S.cycles.device = gpu(); S.render.bake.margin = 6; S.render.bake.use_clear = True
    imgs = {}
    def bake(t, setup, typ, smp, cs='sRGB'):
        im = bpy.data.images.new(tag + '_' + t, RES, RES, alpha=False); im.colorspace_settings.name = cs; imgs[t] = im
        for h in MATS:
            n = h.nt.nodes.get('BAKE') or h.n('ShaderNodeTexImage', name='BAKE'); n.image = im; h.nt.nodes.active = n; setup(h)
        S.cycles.samples = smp; bpy.ops.object.select_all(action='DESELECT'); J.select_set(True); bpy.context.view_layer.objects.active = J
        bpy.ops.object.bake(type=typ); im.filepath_raw = OUT + tag + '_' + t + '.png'; im.file_format = 'PNG'; im.save(); print('baked', tag, t, flush=True)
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
    bake('Color', emit('col'), 'EMIT', 28); bake('Roughness', emit('rough'), 'EMIT', 3, 'Non-Color'); bake('Metalness', emit('metal'), 'EMIT', 3, 'Non-Color')
    if any(not isinstance(h.glow, float) or h.glow > 0 for h in MATS): bake('Glow', emit('glow'), 'EMIT', 8, 'Non-Color')
    bake('Normal', surf, 'NORMAL', 6, 'Non-Color')
    if not S.world: S.world = bpy.data.worlds.new('w')
    bake('AO', surf, 'AO', ao_samples, 'Non-Color')
    def px(im): a = np.empty(RES * RES * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(-1, 4)
    c, ao = px(imgs['Color']), px(imgs['AO'])[:, :1]
    c[:, :3] *= ao_floor + (1 - ao_floor) * np.clip(ao * 1.12, 0, 1) ** .9
    imgs['Color'].pixels.foreach_set(c.ravel()); imgs['Color'].update(); imgs['Color'].save()
    G = bpy.data.materials.new('MAT_' + tag); G.use_nodes = True; nt = G.node_tree; b = nt.nodes['Principled BSDF']
    def tex(t): n = nt.nodes.new('ShaderNodeTexImage'); n.image = imgs[t]; return n.outputs[0]
    nt.links.new(tex('Color'), b.inputs['Base Color']); nt.links.new(tex('Roughness'), b.inputs['Roughness']); nt.links.new(tex('Metalness'), b.inputs['Metallic'])
    nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tex('Normal'), nm.inputs['Color']); nt.links.new(nm.outputs[0], b.inputs['Normal'])
    if 'Glow' in imgs and PREVIEW_GLOW: nt.links.new(tex('Glow'), b.inputs['Emission Strength']); nt.links.new(nt.nodes['Image Texture'].outputs[0], b.inputs['Emission Color'])
    ids = np.empty(len(J.data.polygons), np.int32); J.data.attributes['part'].data.foreach_get('value', ids)
    for i, k in enumerate(names):
        me = J.data.copy(); o = bpy.data.objects.new(k + '_', me); S.collection.objects.link(o)
        bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if ids[f.index] != i], context='FACES')
        for f in bm.faces: f.material_index = 0
        bm.to_mesh(me); bm.free(); me.materials.clear(); me.materials.append(G)
        me.uv_layers.remove(me.uv_layers['pat']); me.attributes.remove(me.attributes['part']); P[k] = o
    bpy.data.objects.remove(J)
    for k in names: P[k].name = k; P[k].data.name = k
    for h in MATS: h.m.use_fake_user = True
    for im in imgs.values(): im.pack()
    return G
