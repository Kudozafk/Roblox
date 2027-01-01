import sys; sys.argv = sys.argv or ['x']
from kit import *
import kit, emblem
from shapely import affinity
RES = int(sys.argv[1]) if len(sys.argv) > 1 else 512
random.seed(3)
H, SH = 9.0, 7.75          # studs: tip, shoulder
def half(z):               # half width, half depth of the slab at height z
    t = z / SH
    if z <= SH: return 1.72 - .42 * t - .10 * t * t, 1.12 - .30 * t
    u = (z - SH) / (H - SH); k = 1 - u
    return .06 + 1.14 * k ** .95, .05 + .77 * k ** .95
FRONT = [half(0)[1], half(SH)[1]]
LEAN = math.atan2(FRONT[0] - FRONT[1], SH)

def stone():
    m = M('MAT_Sandstone')
    big, mid, fine = m.noise(.9, 6, .62), m.noise(4.2, 7, .66), m.noise(22, 5, .7)
    lay = m.noise(1.6, 5, .6, m.scale((.5, .5, 3.2)), .7)
    c = m.ramp(lay, (.28, '8A5A33'), (.45, 'B07A48'), (.58, 'C9945C'), (.75, 'DDB079'))
    c = m.mix(m.ramp(big, (.45, 0), (.7, .55)), c, 'A06A3C')
    c = m.mix(m.ramp(fine, (.52, 0), (.72, .40)), c, 'E7C493')
    cr = m.n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); m.l(m.scale((1.0, 1.0, .72)), cr.inputs['Vector']); cr.inputs['Scale'].default_value = .85
    # wobble the crack lines
    w = m.n('ShaderNodeVectorMath', operation='ADD'); nn = m.n('ShaderNodeTexNoise'); nn.inputs['Scale'].default_value = 2.6; nn.inputs['Detail'].default_value = 6; m.l(m.obj, nn.inputs['Vector'])
    sc = m.n('ShaderNodeVectorMath', operation='SCALE'); m.l(nn.outputs['Color'], sc.inputs[0]); sc.inputs['Scale'].default_value = .55
    m.l(m.scale((1, 1, .72)), w.inputs[0]); m.l(sc.outputs[0], w.inputs[1]); m.l(w.outputs[0], cr.inputs['Vector'])
    gate = m.ramp(m.noise(.7, 3), (.42, 0), (.56, 1))
    crack = m.math('MULTIPLY', m.ramp(cr.outputs['Distance'], (.0, 1), (.022, 0)), gate)
    c = m.mix(m.math('MULTIPLY', m.edge(.10, .02, .35), .7), c, 'F0D3A2')
    c = m.mix(crack, c, '3A2212')
    h = m.math('SUBTRACT', m.math('ADD', m.math('MULTIPLY', mid, .9), m.math('MULTIPLY', fine, .28)), m.math('MULTIPLY', crack, .9))
    return m.done(c, .93, 0.0, (h, .8, .10))
def grass():
    m = M('MAT_DryGrass'); f = m.noise(3, 3); return m.done(m.ramp(f, (.3, '94702F'), (.6, 'C79F4E'), (.8, 'E3C375')), .95, 0.0, (f, .1, .01))
STONE, GRASS = stone(), grass()

def chip(x, y, z, s=1.0, seed=0.0):
    """broken-stone relief: flat facets with sharp steps, a little roughness"""
    q = Vector((x, y, z)) * s + Vector((seed, seed * 2, seed * 3))
    d, pts = noise.voronoi(q, distance_metric='DISTANCE', exponent=2.5)
    f = noise.cell(pts[0] * 3.1) if False else noise.noise(pts[0] * 2.3)
    return f * .75 + .25 * noise.noise(q * 3)

def obelisk():
    g = Geo(); rows, per = 66, 56; v = []
    for j in range(rows):
        z = -.35 + (H + .35) * (j / (rows - 1)); zz = max(z, 0); w, d = half(zz)
        for i in range(per):
            a = TAU * i / per + .001; cx, cy = math.cos(a), math.sin(a)
            n = 7.0; k = (abs(cx) ** n + abs(cy) ** n) ** (-1 / n)          # a rounded square, then its corners cut
            px, py = cx * k, cy * k; cut = abs(px) + abs(py)
            lim = 1.62 + .10 * nz(cx, cy, z * .5, seed=4)
            if cut > lim: px, py = px * lim / cut, py * lim / cut
            x, y = px * w, py * d
            # the carved front stays flat where the emblems sit
            flat = max(0, min(1, (abs(px) - .66) / .22)) if py < -.7 else 1
            out = Vector((px / w, py / d, 0)).normalized()
            top = 1 if z < SH else max(.25, 1 - (z - SH))
            r = chip(x, y, z, .95, 7) * .20 * flat * top + nz(x, y, z, s=2.2, seed=2) * (.018 + .05 * flat) * top
            # bites out of the edges
            e = max(0, cut / lim - .93) * 12; r -= max(0, nz(x * .6, y * .6, z * 1.4, seed=11) - .12) * .75 * min(1, e) * top
            v.append((x + out.x * r, y + out.y * r, z + .05 * nz(x, y, z, s=1.5, seed=9) * flat * (0 if j in (0, rows - 1) else 1)))
    g.add(v, grid_faces(rows, per)); g.make('Obelisk', STONE, 38)

def rock(g, x, y, s, sq=(1.15, 1, .72)):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1); sd = random.uniform(0, 50); a = random.uniform(0, 6)
    vs = []
    for p in bm.verts:
        q = p.co * (1 + .30 * chip(*p.co, 1.25, sd) + .06 * noise.noise(p.co * 4 + Vector((sd, 0, 0))))
        vs.append((x + (q.x * math.cos(a) - q.y * math.sin(a)) * s * sq[0], y + (q.x * math.sin(a) + q.y * math.cos(a)) * s * sq[1], q.z * s * sq[2] + s * .22))
    g.add(vs, [tuple(w.index for w in f.verts) for f in bm.faces]); bm.free()
def dressing():
    g = Geo()
    for x, y, s in ((-1.55, -1.15, .62), (1.62, -1.02, .55), (1.05, -1.62, .34), (-.95, -1.60, .26), (2.10, -.30, .30), (-2.12, -.25, .36), (-1.50, 1.05, .50), (1.45, 1.10, .58), (.2, 1.45, .32), (-.42, -1.72, .15), (.52, -1.86, .13), (2.35, -1.25, .17), (-2.30, -1.10, .16)): rock(g, x, y, s)
    g.make('Rocks', STONE, 30)
    b = Geo()
    for cx, cy, cnt, h in ((-2.05, -.85, 34, 1.5), (2.05, -.72, 30, 1.35), (-1.9, .9, 22, 1.2), (1.35, -1.95, 14, .7), (2.0, .75, 22, 1.25)):
        for _ in range(cnt):
            a = random.uniform(0, TAU); q = abs(random.gauss(0, .13)); x, y = cx + math.cos(a) * q, cy + math.sin(a) * q
            L = h * random.uniform(.45, 1.05); bd = random.uniform(.15, .62); w = .028; d = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-d.y, d.x, 0)); vs = []
            for j in range(4):
                u = j / 3; p = Vector((x, y, -.05)) + d * L * bd * u * u + Vector((0, 0, L * (u - .25 * bd * u * u))); vs += [p - t * w * (1 - u * .95), p + t * w * (1 - u * .95)]
            f = [(j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2) for j in range(3)]; b.add(vs, f + [q[::-1] for q in f])
    b.make('Grass', GRASS, 0)

obelisk(); dressing()
G = bake_all('Shrine', RES)
# ---- emblems: plain meshes, coloured and lit in Roblox
def flatmat(n, col, em=0, metal=0, rough=.4):
    m = bpy.data.materials.new(n); m.use_nodes = True; p = m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value = hexl(col); p.inputs['Metallic'].default_value = metal; p.inputs['Roughness'].default_value = rough
    p.inputs['Emission Color'].default_value = hexl(col); p.inputs['Emission Strength'].default_value = em; return m
from shapely import affinity
def solid(polys, ex, bv):
    """Blender's flat fill sometimes loses a hole; the front's area is checked, and it is tried again a hair turned."""
    best = None
    for tol, turn in ((.0022, 0), (.0022, .4), (.002, .9), (.0024, 1.7), (.0018, 3.1), (.0022, 7), (.002, 13), (.0016, 23), (.0014, 31), (.0022, 45)):
        v, f = [], []; bad = 0
        for p in polys:
            q = affinity.rotate(p.simplify(tol), turn, origin=(0, 0)); vv, ff = curve_mesh([q], ex, bv, 1)
            if q.interiors:
                import shapely.geometry as sg
                holes = [sg.Polygon(r).representative_point() for r in q.interiors]
                for t in ff:
                    tri = sg.Polygon([(vv[i].x, vv[i].y) for i in t])
                    if tri.is_valid and tri.area > 1e-9: bad += sum(tri.contains(h) for h in holes)
            k = len(v); R = Matrix.Rotation(-math.radians(turn), 4, 'Z'); v += [R @ x for x in vv]; f += [tuple(i + k for i in t) for t in ff]
        if best is None or bad < best[0]: best = (bad, v, f, tol, turn)
        if bad == 0: break
    print('SOLID', round(best[0], 4), best[3:]); return best[1], best[2]
E1, E2 = emblem.build(), emblem.build(line=.030, big=True)
RAR = [('Common', '7CFF3A', '1F8A12'), ('Uncommon', 'FF8A2A', 'B23A06'), ('Rare', '58C8FF', '0E4FC0'), ('Legendary', 'FFD24A', 'C07A06'), ('OneOfAKind', 'D98CFF', '6A1FD0')]
EM = {}
ZS = [1.45, 3.05, 4.65, 6.25]
for i, (n, lc, cc) in enumerate(RAR):
    e = E2 if n == 'OneOfAKind' else E1; big = e is E2; size = 2.7 if big else 1.20
    for part, polys, ex, bv, col, emi, lift in (('Lines', e['frame'] + e['rays'], .030, .016, lc, 3.0, .03), ('Cells', e['cells'], .012, .030, cc, .55, .0), ('Gold', e['crest'], .030, .018, 'E0A93C', 0, .0)):
        if not polys: continue
        v, f = solid(polys, ex, bv)
        o = newobj(f'Scarab_{n}_{part}', v, f, flatmat(f'MAT_{n}_{part}', col, emi, .9 if part == 'Gold' else 0), 40)
        o.data.uv_layers.remove(o.data.uv_layers['pat'])
        if big:
            o.data.transform(Matrix.Translation((0, 0, H + 1.5 + .60 * size)) @ Matrix.Rotation(math.pi / 2, 4, 'X') @ Matrix.Scale(size, 4) @ Matrix.Translation((0, 0, lift)))
        else:
            z = ZS[i]; y = -(half(z)[1]) - .005
            o.data.transform(Matrix.Translation((0, y, z)) @ Matrix.Rotation(-LEAN, 4, 'X') @ Matrix.Rotation(math.pi / 2, 4, 'X') @ Matrix.Scale(size, 4) @ Matrix.Translation((0, 0, lift)))
        EM[o.name] = o
print('LEAN', math.degrees(LEAN), {k: tris(o) for k, o in {**P, **EM}.items()})
bpy.ops.object.select_all(action='DESELECT')
for o in list(P.values()) + list(EM.values()): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT + 'ScarabShrine.glb', use_selection=True, export_format='GLB', export_materials='PLACEHOLDER')
import json
json.dump({o.name: dict(lo=[min(v.co[k] for v in o.data.vertices) for k in range(3)], hi=[max(v.co[k] for v in o.data.vertices) for k in range(3)]) for o in list(P.values()) + list(EM.values())}, open(OUT + 'shrine_boxes.json', 'w'))
# ---- look
def light(kind, loc, en, col, size, tgt):
    l = bpy.data.lights.new(kind, kind); l.energy = en; l.color = hexl(col)[:3]; l.size = size; o = bpy.data.objects.new('L', l); S.collection.objects.link(o); o.location = loc; o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
light('AREA', (-9, -13, 13), 2600, 'FFE3BC', 6, (0, 0, 4)); light('AREA', (10, 6, 11), 1700, 'A9C4FF', 5, (0, 0, 5)); light('AREA', (9, -11, 4), 500, 'FFC78C', 8, (0, 0, 4))
gm = flatmat('ground', 'C99A62', 0, 0, .95); me = bpy.data.meshes.new('g'); me.from_pydata([(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [], [(0, 1, 2, 3)]); me.materials.append(gm); go = bpy.data.objects.new('Preview_Ground', me); S.collection.objects.link(go)
bg = S.world; bg.use_nodes = True; bg.node_tree.nodes['Background'].inputs[0].default_value = hexl('3A3026'); bg.node_tree.nodes['Background'].inputs[1].default_value = .6
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('Camera', cam); S.collection.objects.link(co); S.camera = co; cam.lens = 55
S.cycles.use_denoising = True; S.cycles.samples = 48; S.view_settings.view_transform = 'Standard'; S.render.film_transparent = False
bpy.ops.wm.save_as_mainfile(filepath=OUT + 'ScarabShrine.blend')
for n, pos, tgt, w, h in (('shrine', (5, -25, 7), (0, 0, 6.3), 760, 1100), ('shrine_close', (2.2, -8.0, 5.6), (0, 0, 4.4), 800, 800)):
    co.location = pos; co.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler(); S.render.resolution_x, S.render.resolution_y = w, h; S.render.filepath = OUT + n + '.png'; bpy.ops.render.render(write_still=True)
print('DONE')
