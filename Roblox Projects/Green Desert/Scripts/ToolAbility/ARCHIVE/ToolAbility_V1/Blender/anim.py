"""Animations for the Terraformer and the Dual Water Pistols (2027-01-01), made on a Roblox R15 body in Blender.
Controls (empties) are keyed with Blender's own curves: hips, chest, head, both feet, each gun. Arms and legs are solved onto them
(two bones each), baked onto the armature as one Action a clip, and written out as joint turns for Roblox (Shared.ToolAbility.Clips).
Blender: Z up, the body faces +Y. Roblox: Y up, faces -Z."""
import bpy, math, base64, struct, json, os, sys
from mathutils import Vector as V, Matrix, Euler, Quaternion
FPS = 30
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + '/out/'
# joints of the body (studs, feet at z = 0)
J = dict(Root=V((0, 0, 2.64)), Waist=V((0, 0, 3.0)), Neck=V((0, 0, 4.99)))
for s, n in ((1, 'Right'), (-1, 'Left')):
    J[n + 'Shoulder'] = V((.531 * s, 0, 4.657)); J[n + 'Elbow'] = V((.907 * s, 0, 3.777)); J[n + 'Wrist'] = V((.907 * s, 0, 2.86))
    J[n + 'Hip'] = V((.372 * s, 0, 2.64)); J[n + 'Knee'] = V((.372 * s, 0, 1.489)); J[n + 'Ankle'] = V((.372 * s, 0, .284))
PARENT = dict(Root=None, Waist='Root', Neck='Waist')
for n in ('Right', 'Left'):
    PARENT.update({n + 'Shoulder': 'Waist', n + 'Elbow': n + 'Shoulder', n + 'Wrist': n + 'Elbow', n + 'Hip': 'Root', n + 'Knee': n + 'Hip', n + 'Ankle': n + 'Knee'})
ORDER = ['Root', 'Waist', 'Neck', 'RightShoulder', 'RightElbow', 'RightWrist', 'LeftShoulder', 'LeftElbow', 'LeftWrist', 'RightHip', 'RightKnee', 'RightAnkle', 'LeftHip', 'LeftKnee', 'LeftAnkle']
HAND = .29 # wrist to the middle of the grip

def frame(along, front):
    z = -along.normalized(); y = (front - z * front.dot(z)); y = y.normalized() if y.length > 1e-5 else V((0, 1, 0)); x = y.cross(z)
    return Matrix((x, y, z)).transposed()
def two(P, T, l1, l2, pole):
    """elbow/knee point for a two-bone limb from P to T, bending toward pole"""
    d = T - P; L = max(min(d.length, (l1 + l2) * .995), abs(l1 - l2) + .02); n = d.normalized()
    b = pole - P; b = (b - n * b.dot(n)).normalized(); c = max(-1, min(1, (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L)))
    e = P + n * (l1 * c) + b * (l1 * math.sqrt(1 - c * c)); return e, P + n * L
def limb(bone, along, front): return frame(along, front) @ frame(bone, V((0, 1, 0))).transposed()

class Rig:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True); self.S = bpy.context.scene; self.S.render.fps = FPS
        self.ctl = {}
        for n in ('Hips', 'Chest', 'Head', 'FootR', 'FootL', 'Gun', 'GunL', 'HandL', 'PoleR', 'PoleL'):
            e = bpy.data.objects.new('CTL_' + n, None); e.rotation_mode = 'XYZ'; e.empty_display_size = .25; self.S.collection.objects.link(e); self.ctl[n] = e
        arm = bpy.data.armatures.new('R15'); self.arm = bpy.data.objects.new('R15', arm); self.S.collection.objects.link(self.arm)
        bpy.context.view_layer.objects.active = self.arm; bpy.ops.object.mode_set(mode='EDIT')
        TIP = dict(Root='Waist', Waist='Neck', RightShoulder='RightElbow', RightElbow='RightWrist', LeftShoulder='LeftElbow', LeftElbow='LeftWrist', RightHip='RightKnee', RightKnee='RightAnkle', LeftHip='LeftKnee', LeftKnee='LeftAnkle')
        for n in ORDER:
            b = arm.edit_bones.new(n); b.head = J[n]; b.tail = J[TIP[n]] if n in TIP else J[n] + (V((0, 0, 1.0)) if n == 'Neck' else V((0, 0, -.35)) if 'Wrist' in n else V((0, .5, 0)))
            if PARENT[n]: b.parent = arm.edit_bones[PARENT[n]]
        bpy.ops.object.mode_set(mode='OBJECT')
        for p in self.arm.pose.bones: p.rotation_mode = 'QUATERNION'
        # a mannequin to look at
        m = bpy.data.materials.new('Body'); m.diffuse_color = (.55, .6, .68, 1)
        SIZE = dict(Root=((0, 0, 2.87), (1.34, 1.0, .31)), Waist=((0, 0, 4.04), (1.1, 1.0, 2.06)), Neck=((0, 0, 5.52), (1.02, 1.02, 1.07)))
        for s, n in ((1, 'Right'), (-1, 'Left')):
            SIZE[n + 'Shoulder'] = ((.907 * s, 0, 4.18), (.7, .8, 1.35)); SIZE[n + 'Elbow'] = ((.907 * s, 0, 3.46), (.7, .8, 1.2)); SIZE[n + 'Wrist'] = ((.907 * s, 0, 2.71), (.66, .86, .34))
            SIZE[n + 'Hip'] = ((.372 * s, 0, 2.05), (.7, .78, 1.6)); SIZE[n + 'Knee'] = ((.372 * s, 0, 1.0), (.7, .78, 1.45)); SIZE[n + 'Ankle'] = ((.372 * s, .05, .17), (.72, .9, .34))
        for n, (c, sz) in SIZE.items():
            bpy.ops.mesh.primitive_cube_add(size=1, location=c); o = bpy.context.object; o.scale = V(sz) * .97; o.name = 'Man_' + n; o.data.materials.append(m)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            md = o.modifiers.new('a', 'ARMATURE'); md.object = self.arm; g = o.vertex_groups.new(name=n); g.add(range(len(o.data.vertices)), 1, 'REPLACE')
        self.clips = {}
    def key(self, t, **k):
        """t seconds; Name=(loc, rot degrees)"""
        for n, (loc, rot) in k.items():
            e = self.ctl[n]; e.location = loc; e.rotation_euler = [math.radians(a) for a in rot]; f = t * FPS + 1
            e.keyframe_insert('location', frame=f); e.keyframe_insert('rotation_euler', frame=f)
    def begin(self):
        for e in self.ctl.values(): e.animation_data_clear()
    def solve(self, mode):
        C = {n: e.matrix_world.copy() for n, e in self.ctl.items()}; D = {}
        def about(p, M): return Matrix.Translation(p + M.translation) @ M.to_3x3().to_4x4() @ Matrix.Translation(-p)
        D['Root'] = about(J['Root'], C['Hips'])
        D['Waist'] = D['Root'] @ about(J['Waist'], C['Chest'])
        D['Neck'] = D['Waist'] @ about(J['Neck'], C['Head'])
        for n, s in (('Right', 1), ('Left', -1)):
            # leg onto the foot control (the ankle's place; its turn is the foot's)
            F = C['FootR' if s > 0 else 'FootL']; hip = D['Root'] @ J[n + 'Hip']; ank = F.translation + F.to_3x3() @ V((0, 0, .284))
            k, a = two(hip, ank, 1.151, 1.205, hip + D['Root'].to_3x3() @ V((.25 * s, 3, -.3)))
            d1, d2 = k - hip, a - k; fr = -(d2 - d1.normalized() * d2.dot(d1.normalized())); fr = fr if fr.length > 1e-4 else V((0, 1, 0)); h = d1.cross(fr)
            self.part(D, n + 'Hip', limb(V((0, 0, -1)), d1, fr)); self.part(D, n + 'Knee', limb(V((0, 0, -1)), d2, h.cross(d2))); self.part(D, n + 'Ankle', F.to_3x3())
            # arm onto the grip: the hand points along the gun
            G = C['Gun'] if s > 0 else C['GunL']; sh = D['Waist'] @ J[n + 'Shoulder']; free = s < 0 and mode == 'cannon'
            w = C['HandL'].translation if free else G.translation - G.to_3x3() @ V((0, HAND, 0))
            b1, b2 = J[n + 'Elbow'] - J[n + 'Shoulder'], J[n + 'Wrist'] - J[n + 'Elbow']
            e, w = two(sh, w, b1.length, b2.length, C['PoleR' if s > 0 else 'PoleL'].translation)
            a1, a2 = e - sh, w - e; fr = a2 - a1.normalized() * a2.dot(a1.normalized()); h = a1.cross(fr)
            self.part(D, n + 'Shoulder', limb(b1, a1, fr)); R2 = limb(b2, a2, h.cross(a2)); self.part(D, n + 'Elbow', R2)
            self.part(D, n + 'Wrist', R2 if free else G.to_3x3() @ Matrix.Rotation(math.radians(90), 3, 'X'))
        return D
    def part(self, D, n, R):
        p = PARENT[n]; at = D[p] @ J[n]; D[n] = Matrix.Translation(at) @ R.to_4x4() @ Matrix.Translation(-J[n])
    def bake(self, name, seconds, loop, mode):
        S = self.S; N = round(seconds * FPS); act = bpy.data.actions.new(name); act.use_fake_user = True
        self.arm.animation_data_create(); self.arm.animation_data.action = act; frames = []; guns = []
        for i in range(N + 1):
            S.frame_set(i + 1); D = self.solve(mode); row = []
            for n in ORDER:
                pb = self.arm.pose.bones[n]; pb.matrix = D[n] @ self.arm.data.bones[n].matrix_local; bpy.context.view_layer.update()
                pb.keyframe_insert('rotation_quaternion', frame=i + 1); pb.keyframe_insert('location', frame=i + 1)
                p = PARENT[n]; T = (D[p].to_3x3().transposed() if p else Matrix.Identity(3)) @ D[n].to_3x3(); q = T.to_quaternion()
                if q.w < 0: q = -q
                ax, an = q.to_axis_angle(); r = ax * an; row += [r.x, r.z, -r.y] # to Roblox's axes
            mv = D['Root'] @ J['Root'] - J['Root']; row += [mv.x, mv.z, -mv.y]; frames.append(row)
        self.clips[name] = dict(seconds=seconds, loop=loop, frames=frames)
        for n, e in self.ctl.items():
            if e.animation_data and e.animation_data.action: e.animation_data.action.name = name + '_' + n; e.animation_data.action.use_fake_user = True
    def export(self, path):
        """a ModuleScript: int16 turns (x 10000 rad, or studs for the last three), base64"""
        L = ['-- Clips: the Terraformer\'s and the Dual Water Pistols\' animations, baked from the Actions in GunAnims.blend (anim.py, 2027-01-01).', '-- Each frame: for every joint in `joints` its turn as a rotation vector, then how far the hips move (studs). Played by ToolAnim.',
             'return {', '\tfps = %d,' % FPS, '\tjoints = { ' + ', '.join('"%s"' % n for n in ORDER) + ' },', '\tclips = {']
        for n, c in self.clips.items():
            b = b''.join(struct.pack('<%dh' % len(r), *[max(-32767, min(32767, round(x * 10000))) for x in r]) for r in c['frames'])
            L.append('\t\t%s = { seconds = %.4f, loop = %s, frames = %d, data = "%s" },' % (n, c['seconds'], 'true' if c['loop'] else 'false', len(c['frames']), base64.b64encode(b).decode()))
        open(path, 'w').write('\n'.join(L + ['\t},', '}', '']))

# ------------------------------------------------------------------ the clips
def make():
    R = Rig(); Z = (0, 0, 0)
    FR0, FL0 = ((.42, 0, 0), (0, 0, -6)), ((-.42, 0, 0), (0, 0, 6))
    def cannon(gx, gy, gz, rx, rz=0, ry=0, handl=None):
        """the cannon at the right hip; the left hand goes to its carry handle"""
        M = Matrix.Translation((gx, gy, gz)) @ Euler([math.radians(a) for a in (rx, ry, rz)], 'XYZ').to_matrix().to_4x4()
        h = M @ V(handl or (-.20, .52, 1.06)); return dict(Gun=((gx, gy, gz), (rx, ry, rz)), GunL=((0, 0, 0), Z), HandL=(tuple(h), Z))
    poles = dict(PoleR=((2.4, -2.4, 3.6), Z), PoleL=((-2.6, .2, 2.6), Z))
    # ---- Terraformer
    hold = lambda dz=0, dr=0: dict(Hips=((0, 0, 0), Z), Chest=(Z, (-3 + dr, 0, -20)), Head=(Z, (2 - dr, 0, 18)), FootR=FR0, FootL=FL0, **cannon(.88, .62, 3.12 + dz, -5 + dr), **poles)
    R.begin()
    for t, dz, dr in ((0, 0, 0), (.75, .03, .8), (1.5, 0, 0), (2.25, -.03, -.8), (3, 0, 0)): R.key(t, **hold(dz, dr))
    R.bake('CannonHold', 3, True, 'cannon')
    R.begin(); R.key(0, **hold())
    # the step back: weight onto the left foot, the right foot swings back wide, then down into it
    R.key(.14, Hips=((-.10, .04, -.10), (-4, 2, -6)), Chest=(Z, (-8, 0, -18)), Head=(Z, (6, 0, 20)), FootR=((.55, -.5, .32), (24, 0, -14)), FootL=FL0, **cannon(.86, .66, 3.05, -9), **poles)
    R.key(.34, Hips=((.10, -.62, -.42), (4, -2, -24)), Chest=(Z, (-4, 0, -14)), Head=(Z, (0, 0, 36)), FootR=((.78, -1.55, 0), (0, 0, -42)), FootL=((-.44, .05, 0), (0, 0, 4)), **cannon(.84, .18, 2.80, -2, 2), **poles)
    R.key(.60, Hips=((.12, -.78, -.60), (6, -2, -28)), Chest=(Z, (-10, 2, -12)), Head=(Z, (4, 0, 38)), FootR=((.80, -1.72, 0), (0, 0, -46)), FootL=((-.46, .05, 0), (0, 0, 2)), **cannon(.82, -.02, 2.68, 1, 1), **poles)
    R.key(1.25, Hips=((.12, -.92, -.74), (8, -2, -30)), Chest=(Z, (-16, 3, -12)), Head=(Z, (8, 0, 40)), FootR=((.80, -1.78, 0), (0, 0, -48)), FootL=((-.46, .05, 0), (0, 0, 0)), **cannon(.80, -.16, 2.58, 3, 0), **poles)
    brace = lambda a=0, b=0, c=0: dict(Hips=((.12 + a, -.96, -.78 + b), (8, -2, -30)), Chest=(Z, (-18 + c, 3, -12)), Head=(Z, (10 - c, 0, 40)), FootR=((.80, -1.80, 0), (0, 0, -48)), FootL=((-.46, .05, 0), (0, 0, 0)), **cannon(.80 + a, -.22 + b, 2.55 + b, 4 + c * 1.5, a * 30), **poles)
    R.key(1.6, **brace()); R.bake('BeamCharge', 1.6, False, 'cannon')
    R.begin()
    sh = (0, .9, -.7, .5, -1, .8, -.4, 0)
    for i, k in enumerate(sh): R.key(i * .4 / 7, **brace(.014 * k, .012 * sh[(i + 3) % 7], .8 * sh[(i + 5) % 7]))
    R.bake('BeamFull', .4, True, 'cannon')
    # the blast: thrown back, then leaning into it while it roars
    R.begin(); R.key(0, **brace())
    kick = dict(FootR=((.82, -2.05, 0), (0, 0, -48)), FootL=((-.46, -.20, 0), (0, 0, 0)))
    R.key(.07, Hips=((.10, -1.42, -.62), (16, -2, -32)), Chest=(Z, (12, -4, -10)), Head=(Z, (-10, 0, 40)), **cannon(.80, -.70, 2.95, 15, -2), **kick, **poles)
    R.key(.22, Hips=((.12, -1.26, -.82), (4, -2, -30)), Chest=(Z, (-16, 2, -12)), Head=(Z, (12, 0, 40)), **cannon(.80, -.46, 2.60, 3, 1), **kick, **poles)
    import random; random.seed(4)
    for i in range(1, 15):
        a, b, c = (random.uniform(-1, 1) for _ in range(3)); u = i / 14
        R.key(.22 + i * .075, Hips=((.12 + .02 * a, -1.26 - .10 * u + .02 * b, -.84 + .015 * c), (3 + a, -2, -30)), Chest=(Z, (-20 + 1.8 * b, 3 + a, -12)), Head=(Z, (14 - b, 0, 40)), **cannon(.80 + .03 * a, -.44 - .08 * u + .04 * b, 2.56 + .035 * c, 3 + 2 * b, 1.3 * c), **kick, **poles)
    R.key(1.3, Hips=((.12, -1.30, -.80), (3, -2, -29)), Chest=(Z, (-16, 2, -12)), Head=(Z, (12, 0, 39)), **cannon(.80, -.46, 2.62, 4), **kick, **poles)
    R.bake('BeamFire', 1.35, False, 'cannon')
    R.begin(); R.key(0, Hips=((.12, -1.30, -.80), (3, -2, -29)), Chest=(Z, (-16, 2, -12)), Head=(Z, (12, 0, 39)), **cannon(.80, -.46, 2.62, 4), **kick, **poles)
    R.key(.22, Hips=((.08, -1.0, -.62), (-4, 0, -22)), Chest=(Z, (-20, 2, -16)), Head=(Z, (-4, 0, 30)), FootR=((.80, -1.95, 0), (0, 0, -44)), FootL=((-.46, -.14, 0), (0, 0, 2)), **cannon(.86, .10, 2.62, -18), **poles)
    R.key(.48, Hips=((-.06, -.32, -.20), (-3, 2, -8)), Chest=(Z, (-10, 0, -18)), Head=(Z, (4, 0, 24)), FootR=((.58, -.70, .22), (16, 0, -18)), FootL=((-.43, -.04, 0), (0, 0, 5)), **cannon(.88, .45, 2.95, -12), **poles)
    R.key(.8, **hold()); R.bake('BeamRecover', .8, False, 'cannon')
    # refill: 1 lower it, 2 the water spirals in, 3 full, 4 ready
    R.begin(); R.key(0, **hold())
    R.key(.32, Hips=((0, -.02, -.10), (-2, 0, -4)), Chest=(Z, (-10, 0, -16)), Head=(Z, (-16, 0, 6)), FootR=FR0, FootL=FL0, **cannon(.80, .70, 2.72, -30, 6), **poles)
    R.key(.60, Hips=((0, -.02, -.12), (-2, 0, -4)), Chest=(Z, (-12, 0, -16)), Head=(Z, (-20, 0, 4)), FootR=FR0, FootL=FL0, **cannon(.78, .74, 2.68, -33, 7), **poles)
    R.key(.95, Hips=((.01, -.02, -.08), (-2, 0, -4)), Chest=(Z, (-9, 0, -15)), Head=(Z, (-18, 0, 5)), FootR=FR0, FootL=FL0, **cannon(.80, .74, 2.78, -28, 4, 4), **poles)
    R.key(1.20, Hips=((-.01, -.02, -.06), (-1, 0, -4)), Chest=(Z, (-7, 0, -16)), Head=(Z, (-14, 0, 6)), FootR=FR0, FootL=FL0, **cannon(.81, .74, 2.84, -25, 4, -4), **poles)
    R.key(1.42, Hips=((0, -.05, .01), (2, 0, -6)), Chest=(Z, (4, 0, -22)), Head=(Z, (4, 0, 20)), FootR=FR0, FootL=FL0, **cannon(.86, .55, 3.30, 24), **poles)
    R.key(1.60, Hips=((0, -.04, 0), (1, 0, -5)), Chest=(Z, (2, 0, -21)), Head=(Z, (4, 0, 20)), FootR=FR0, FootL=FL0, **cannon(.87, .57, 3.27, 20), **poles)
    R.key(1.9, **hold()); R.bake('CannonRefill', 1.9, False, 'cannon')
    # ---- Dual Water Pistols
    dp = dict(PoleR=((2.6, -1.6, 2.6), Z), PoleL=((-2.6, -1.6, 2.6), Z), HandL=(Z, Z))
    def pair(x, y, z, rx, rz=0, dl=0): return dict(Gun=((x, y, z), (rx, 0, -rz)), GunL=((-x, y + dl, z), (rx, 0, rz)))
    stand = dict(Hips=(Z, Z), Chest=(Z, Z), Head=(Z, Z), FootR=FR0, FootL=FL0, **pair(.90, 1.62, 4.25, 0), **dp)
    R.begin(); R.key(0, **stand)
    # thrown forward: low, long stride, both guns firing out behind and to the sides, then spread round the body
    R.key(.06, Hips=((0, .12, -.55), (-22, 0, 0)), Chest=(Z, (-16, 0, 0)), Head=(Z, (26, 0, 0)), FootR=((.45, -.50, .05), (-20, 0, 0)), FootL=((-.45, .45, .18), (8, 0, 0)), **pair(1.05, .80, 3.10, -30, 40), **dp)
    R.key(.16, Hips=((0, .45, -.62), (-38, 0, 0)), Chest=(Z, (-12, 0, 0)), Head=(Z, (38, 0, 0)), FootR=((.42, -2.05, .62), (-58, 0, 0)), FootL=((-.42, 1.30, .46), (14, 0, 0)), **pair(1.55, -.95, 3.15, -14, 150), **dp)
    R.key(.28, Hips=((0, .48, -.60), (-36, 0, 6)), Chest=(Z, (-10, 0, 8)), Head=(Z, (36, 0, -10)), FootR=((.42, -1.95, .70), (-56, 0, 0)), FootL=((-.42, 1.22, .50), (12, 0, 0)), **pair(1.85, -.10, 3.45, -10, 95), **dp)
    R.key(.38, Hips=((0, .25, -.66), (-20, 0, 0)), Chest=(Z, (-10, 0, 0)), Head=(Z, (24, 0, 0)), FootR=((.45, -1.25, .30), (-30, 0, 0)), FootL=((-.45, .95, .02), (4, 0, 0)), **pair(1.60, .75, 3.45, -8, 50), **dp)
    R.key(.45, Hips=((0, -.10, -.62), (2, 0, 0)), Chest=(Z, (-8, 0, 0)), Head=(Z, (6, 0, 0)), FootR=((.48, -.80, .04), (-10, 0, 0)), FootL=((-.45, .85, 0), (0, 0, 0)), **pair(1.15, 1.20, 3.60, -6, 20), **dp)
    R.bake('Dash', .45, False, 'pair')
    R.begin(); R.key(0, Hips=((0, -.10, -.62), (2, 0, 0)), Chest=(Z, (-8, 0, 0)), Head=(Z, (6, 0, 0)), FootR=((.48, -.80, .04), (-10, 0, 0)), FootL=((-.45, .85, 0), (0, 0, 0)), **pair(1.15, 1.20, 3.60, -6, 20), **dp)
    R.key(.12, Hips=((0, -.16, -.50), (6, 0, 0)), Chest=(Z, (-6, 0, 0)), Head=(Z, (0, 0, 0)), FootR=((.48, -.70, 0), (0, 0, -8)), FootL=((-.45, .70, 0), (0, 0, 0)), **pair(.98, 1.45, 4.05, 6, 6), **dp)
    R.key(.35, **stand); R.bake('DashEnd', .35, False, 'pair')
    low = lambda z=0, r=0, x=0: dict(Hips=((0, -.02, -.08), (-2, 0, 0)), Chest=(Z, (-8, 0, 0)), Head=(Z, (-16, 0, 0)), FootR=FR0, FootL=FL0, **pair(.82 + x, 1.02, 3.05 + z, -42 + r, -10), **dp)
    R.begin(); R.key(0, **stand); R.key(.28, **low()); R.key(.50, **low(-.04, -3)); R.key(.80, **low(.10, 6, .05)); R.key(1.02, **low(.16, 10, -.03))
    R.key(1.22, Hips=((0, -.05, .02), (3, 0, 0)), Chest=(Z, (5, 0, 0)), Head=(Z, (-2, 0, 0)), FootR=FR0, FootL=FL0, **pair(.95, 1.30, 4.55, 34, 4), **dp)
    R.key(1.38, Hips=((0, -.04, 0), (2, 0, 0)), Chest=(Z, (4, 0, 0)), Head=(Z, (-2, 0, 0)), FootR=FR0, FootL=FL0, **pair(.95, 1.35, 4.5, 28, 4), **dp)
    R.key(1.65, **stand); R.bake('PistolRefill', 1.65, False, 'pair')
    return R
if __name__ == '__main__':
    R = make(); os.makedirs(OUT, exist_ok=True); R.export(OUT + 'Clips.luau')
    print({k: (len(c['frames'])) for k, c in R.clips.items()}, os.path.getsize(OUT + 'Clips.luau'))
    # pictures: the gun goes with the right hand
    def gun(path, name):
        with bpy.data.libraries.load(path) as (a, b): b.objects = [n for n in a.objects if name in n and 'Point' not in n]
        root = bpy.data.objects.new(name + '_root', None); R.S.collection.objects.link(root)
        for o in b.objects: R.S.collection.objects.link(o); o.parent = root
        return root
    bpy.ops.wm.save_as_mainfile(filepath=OUT + 'GunAnims.blend', compress=True)
