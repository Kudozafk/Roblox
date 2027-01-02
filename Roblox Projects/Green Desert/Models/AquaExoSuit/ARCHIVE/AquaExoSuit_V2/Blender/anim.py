"""joins the baked pieces, mirrors the right side, builds the skeleton, keys every action, and writes
   out/AquaExoSuit.blend (collections, actions)   out/Exo.glb (one mesh per part, at rest)   out/ExoAnims.luau (sampled at 30 a second)
Angles below are in degrees, seen from the wearer:
  trunk (Hips, Chest, Head): lean forward +, turn left +, tilt left +
  arm / thigh: forward +, twist inward +, out to the side +      forearm: bend +     hand: palm up (back) +, twist, side
  shin: bend +     boot: toes up +"""
import bpy, os, sys, math, base64, struct
from mathutils import Vector, Matrix, Euler, Quaternion
from math import radians, sin, cos, pi
O = os.path.dirname(os.path.abspath(__file__)) + '/out/'; QUICK = os.environ.get('QUICK')
bpy.ops.wm.open_mainfile(filepath=O + ('Exo_raw.blend' if QUICK else 'Exo_baked.blend')); S = bpy.context.scene; S.render.fps = 30
SIDE = ['Fin', 'Wing', 'Shoulder', 'Hatch', 'UpperArm', 'Forearm', 'Vent', 'Fist', 'Palm', 'Thigh', 'Knee', 'Shin', 'Boot']
fz = lambda z: 4.5 + (z - 4.5) * 1.05
JOINT = {  # name: (parent, pivot of the left one / middle one)
    'Hips': (None, (0, 0, 2.72)), 'Chest': ('Hips', (0, .02, 3.02)), 'Head': ('Chest', (0, .02, 4.56)), 'Fin': ('Head', (.84, .04, fz(5.20))), 'Wing': ('Chest', (.38, .74, 4.24)),
    'Shoulder': ('Chest', (1.06, 0, 4.22)), 'Hatch': ('Shoulder', (1.16, 0, 4.60)), 'UpperArm': ('Chest', (1.27, 0, 4.18)), 'Forearm': ('UpperArm', (1.29, 0, 3.44)), 'Vent': ('Forearm', (1.60, 0, 2.80)), 'Hand': ('Forearm', (1.30, -.01, 2.76)),
    'Thigh': ('Hips', (.52, 0, 2.48)), 'Shin': ('Thigh', (.56, .02, 1.42)), 'Knee': ('Thigh', (.56, .02, 1.42)), 'Boot': ('Shin', (.57, .05, .52))}
OWNER = {'Helmet': 'Head', 'Visor': 'Head', 'Core': 'Chest', 'BackUnit': 'Chest', 'Fist': 'Hand', 'Palm': 'Hand'}; MID = ('Hips', 'Chest', 'Head')
# ------------------------------------------------------------------ parts
groups = {}
for o in list(S.objects):
    if o.type == 'MESH': groups.setdefault(o.name.split('.')[0], []).append(o)
parts = {}
for name, L in groups.items():
    for o in S.objects: o.select_set(False)
    for o in L: o.select_set(True)
    o = L[0]; bpy.context.view_layer.objects.active = o
    if len(L) > 1: bpy.ops.object.join()
    o.name = name; o.data.name = name
    if name == 'PalmL' and not QUICK: o.data.transform(Matrix.Translation((-3, 0, 0)))
    parts[name] = o
for name in [n for n in parts if n[:-1] in SIDE and n.endswith('L')]:
    o = parts[name]; q = o.copy(); q.data = o.data.copy(); q.name = q.data.name = name[:-1] + 'R'; S.collection.objects.link(q)
    q.data.transform(Matrix.Diagonal((-1, 1, 1, 1))); q.data.flip_normals(); parts[q.name] = q
def joint_of(n): b = n[:-1] if n[:-1] in SIDE else n; k = OWNER.get(b, b); return k + (n[-1] if b in SIDE else '')
def pivot(j):
    if j in MID: return Vector(JOINT[j][1])
    p = Vector(JOINT[j[:-1]][1]); return Vector((-p.x, p.y, p.z)) if j[-1] == 'R' else p
def parent(j):
    if j in MID: return JOINT[j][0]
    p = JOINT[j[:-1]][0]; return p if p in MID else p + j[-1]
ALL = []
for k in JOINT: ALL += [k] if k in MID else [k + 'L', k + 'R']
# ------------------------------------------------------------------ skeleton: every bone points up, so all rest frames are alike
arm = bpy.data.armatures.new('ExoRig'); A = bpy.data.objects.new('ExoRig', arm); S.collection.objects.link(A); bpy.context.view_layer.objects.active = A
for o in S.objects: o.select_set(False)
A.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
for j in ALL: e = arm.edit_bones.new(j); e.head = pivot(j); e.tail = e.head + Vector((0, 0, .22)); e.roll = 0
for j in ALL:
    if parent(j): arm.edit_bones[j].parent = arm.edit_bones[parent(j)]
bpy.ops.object.mode_set(mode='OBJECT')
for n, o in parts.items():
    j = joint_of(n); c = pivot(j); o.data.transform(Matrix.Translation(-c)); o.location = c; bpy.context.view_layer.update()
    w = o.matrix_world.copy(); o.parent = A; o.parent_type = 'BONE'; o.parent_bone = j; o.matrix_world = w
for b in A.pose.bones: b.rotation_mode = 'QUATERNION'
REST = {j: arm.bones[j].matrix_local.to_3x3() for j in ALL}
RB = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))        # Blender axes -> Roblox axes
def rot(x, y, z): return Euler((radians(x), radians(y), radians(z)), 'ZXY').to_matrix()      # = Ry Rx Rz
def rbx(j, v):
    """author's angles -> rotation in Roblox axes"""
    b = j if j in MID else j[:-1]; v = tuple(v) + (0,) * (3 - len(v)); a, t, s = v
    if b in MID: return rot(-a, t, s)
    k = 1 if j[-1] == 'R' else -1
    if b == 'Shin': return rot(-a, t * k, s * k)
    if b == 'Hand': return rot(a, 0, 0) @ rot(0, t * k, 0) @ rot(0, 0, s * k)      # the palm is turned first, then bent: (80, 90) faces along the arm
    return rot(a, t * k, s * k)
# ------------------------------------------------------------------ the actions
# key: (time, {joint: angles}, (right, up, forward) of the hips). 'Arm', 'Leg' ... without L/R set both sides; what is not named keeps its last value
acts = {}
def act(name, loop, *keys): acts[name] = (loop, keys)
def P(**k): return k
STAND = P(Hips=(0, 0, 0), Chest=(0, 0, 0), Head=(0, 0, 0), UpperArm=(4, 8, 13), Forearm=(20,), Hand=(0, 0, 0), ThighL=(7, 0, 8), ThighR=(-5, 0, 9), ShinL=(8,), ShinR=(6,), BootL=(1, 0, -7), BootR=(11, 0, -8))
def up(base, **k): d = dict(base); d.update(k); return d
act('Idle', True,
    (0, up(STAND, Chest=(-3, 3, 0), Head=(2, -3, 0)), (0, -.03, 0)),
    (1.0, P(Chest=(1.5, 2, .8), Head=(0, 4, 0), UpperArm=(2, 9, 15), Forearm=(25,)), (.03, -.055, 0)),
    (2.1, P(Chest=(-3.4, 4, 1.2), Head=(1, -9, 0), UpperArm=(5, 8, 12), Forearm=(19,)), (.05, -.03, 0)),
    (3.2, P(Chest=(1, 3, .4), Head=(1, -4, 1), UpperArm=(3, 9, 14), Forearm=(24,)), (.02, -.05, 0)), (4.2, None, None))
def cycle(name, T, hip, knee, arm, elbow, lean, bob, twist, toe, side=5):
    """a walk or run from four contacts a side"""
    K = []; n = 8
    for i in range(n + 1):
        t = i / n; d = {}
        for s, ph in (('L', 0), ('R', .5)):
            a = 2 * pi * (t + ph); sw = cos(a); lift = max(0, -sin(a)); push = max(0, sin(a))        # forward at 0, back at .5, swinging through .5..1
            d['Thigh' + s] = (hip[0] + hip[1] * sw + hip[2] * lift, 0, side); d['Shin' + s] = (knee[0] + knee[1] * lift ** 1.2 + knee[2] * max(0, cos(a + .5)) * .4,)
            d['Boot' + s] = (toe * sw * .6 - toe * 1.1 * max(0, -cos(a - .55)) ** 2 + 4, 0, -side); d['UpperArm' + s] = (arm[0] - arm[1] * sw, 14, arm[2]); d['Forearm' + s] = (elbow[0] - elbow[1] * sw,)
        c = cos(2 * pi * t); d['Hips'] = (lean * .35, -twist * .6 * c, 2 * sin(2 * pi * t)); d['Chest'] = (lean * .65, twist * 1.5 * c, -1.6 * sin(2 * pi * t)); d['Head'] = (-lean * .8, -twist * .8 * c, 0)
        K.append((t * T, d, (.05 * sin(2 * pi * t), bob[0] - bob[1] * cos(4 * pi * t + .6), 0)))
    act(name, True, *K)
cycle('Walk', 1.02, (3, 25, 9), (8, 44, 14), (0, 24, 14), (30, 14), 7, (-.07, .055), 7, 24)
cycle('Run', .66, (14, 46, 20), (18, 92, 22), (4, 54, 16), (82, 26), 20, (-.13, .12), 11, 34, 4)
HOV = P(Hips=(4, 0, 0), Chest=(-6, 0, 0), Head=(3, 0, 0), UpperArm=(-8, 20, 32), Forearm=(24,), Hand=(66, 86, 0), ThighL=(26, 0, 7), ShinL=(52,), BootL=(-32, 0, 0), ThighR=(2, 0, 9), ShinR=(16,), BootR=(-36, 0, 0))
act('Hover', True, (0, HOV, (0, 0, 0)), (.8, P(Chest=(-3, 2, 1), UpperArmL=(-4, 20, 36), UpperArmR=(-10, 20, 30), ForearmL=(30,), ForearmR=(20,), ThighL=(30, 0, 8), ShinL=(58,), ThighR=(-2, 0, 10), ShinR=(20,)), (.04, .07, 0)),
    (1.7, P(Chest=(-8, -2, -1), UpperArmL=(-12, 20, 29), UpperArmR=(-5, 20, 35), ForearmL=(20,), ForearmR=(30,), ThighL=(23, 0, 6), ShinL=(46,), ThighR=(4, 0, 8), ShinR=(12,)), (-.04, -.06, 0)), (2.6, None, None))
FLY = P(Hips=(0, 0, 0), Chest=(-9, 0, 0), Head=(-52, 0, 0), UpperArm=(-20, 24, 17), Forearm=(15,), Hand=(64, 84, 0), ThighL=(-3, 0, 4), ThighR=(4, 0, 5), ShinL=(6,), ShinR=(18,), BootL=(-54, 0, 0), BootR=(-50, 0, 0))
act('Fly', True, (0, FLY, (0, 0, 0)), (.5, P(Chest=(-7, 2, 2), UpperArmL=(-23, 24, 20), UpperArmR=(-18, 24, 15), ThighL=(-6, 0, 4), ShinL=(12,), ThighR=(1, 0, 5), ShinR=(12,)), (.02, .03, 0)),
    (1.1, P(Chest=(-10, -2, -2), UpperArmL=(-18, 24, 15), UpperArmR=(-23, 24, 20), ThighL=(0, 0, 4), ShinL=(5,), ThighR=(6, 0, 5), ShinR=(22,)), (-.02, -.03, 0)), (1.6, None, None))
BST = P(Hips=(0, 0, 0), Chest=(-4, 0, 0), Head=(-62, 0, 0), UpperArm=(-31, 30, 9), Forearm=(5,), Hand=(70, 84, 0), ThighL=(-3, 0, 2), ThighR=(-2, 0, 2), ShinL=(3,), ShinR=(5,), BootL=(-66, 0, 0), BootR=(-66, 0, 0))
act('Boost', True, (0, BST, (0, 0, 0)), (.07, P(Chest=(-4.8, .5, .4), UpperArmL=(-32, 30, 10), UpperArmR=(-30, 30, 8.4)), (.008, .012, 0)), (.15, P(Chest=(-3.4, -.5, -.5), UpperArmL=(-30, 30, 8.5), UpperArmR=(-32, 30, 10)), (-.009, -.01, 0)),
    (.22, P(Chest=(-4.4, .3, -.3), ThighL=(-4, 0, 2), ThighR=(-1, 0, 2)), (.006, .01, 0)), (.30, None, None))
act('BoostStart', False, (0, FLY, (0, 0, 0)), (.14, P(Chest=(26, 0, 0), Head=(-40, 0, 0), UpperArm=(38, 20, 12), Forearm=(112,), Hand=(20, 40, 0), Thigh=(62, 0, 5), Shin=(96,), Boot=(-20, 0, 0)), (0, -.05, .1)),
    (.24, up(BST, Chest=(-16, 0, 0), UpperArm=(-44, 30, 22)), (0, .05, -.18)), (.5, BST, (0, 0, 0)))
act('Rise', True, (0, P(Hips=(-2, 0, 0), Chest=(-10, 0, 0), Head=(-16, 0, 0), UpperArm=(-10, 18, 20), Forearm=(8,), Hand=(76, 86, 0), ThighL=(4, 0, 4), ThighR=(-4, 0, 5), ShinL=(14,), ShinR=(6,), BootL=(-50, 0, 0), BootR=(-50, 0, 0)), (0, 0, 0)),
    (.35, P(Chest=(-8, 1, 1), UpperArmL=(-13, 18, 22), UpperArmR=(-8, 18, 19)), (.01, .02, 0)), (.75, P(Chest=(-12, -1, -1), UpperArmL=(-8, 18, 19), UpperArmR=(-13, 18, 22)), (-.01, -.02, 0)), (1.1, None, None))
act('Sink', True, (0, P(Hips=(8, 0, 0), Chest=(8, 0, 0), Head=(14, 0, 0), UpperArm=(6, 14, 50), Forearm=(38,), Hand=(58, 86, 0), ThighL=(44, 0, 12), ThighR=(22, 0, 13), ShinL=(70,), ShinR=(54,), BootL=(-8, 0, -8), BootR=(-10, 0, -8)), (0, 0, 0)),
    (.5, P(Chest=(5, 2, 1), UpperArmL=(10, 14, 55), UpperArmR=(3, 14, 47)), (.02, .03, 0)), (1.0, P(Chest=(10, -2, -1), UpperArmL=(3, 14, 47), UpperArmR=(10, 14, 54)), (-.02, -.02, 0)), (1.5, None, None))
CROUCH = P(Hips=(24, 0, 0), Chest=(22, 0, 0), Head=(-32, 0, 0), UpperArm=(-46, 20, 26), Forearm=(30,), Hand=(40, 70, 0), Thigh=(74, 0, 15), Shin=(104,), Boot=(26, 0, -12))
act('TakeOff', False, (0, STAND, (0, -.03, 0)), (.17, CROUCH, (0, -.98, -.10)), (.24, None, (0, -1.0, -.10)),
    (.36, P(Hips=(-4, 0, 0), Chest=(-18, 0, 0), Head=(-26, 0, 0), UpperArm=(-14, 20, 14), Forearm=(4,), Hand=(76, 86, 0), Thigh=(-8, 0, 3), Shin=(4,), Boot=(-62, 0, 0)), (0, .16, 0)), (.70, HOV, (0, 0, 0)))
act('Land', False, (0, P(Hips=(6, 0, 0), Chest=(4, 0, 0), Head=(4, 0, 0), UpperArm=(0, 14, 44), Forearm=(30,), Hand=(58, 86, 0), ThighL=(28, 0, 9), ThighR=(12, 0, 10), ShinL=(34,), ShinR=(24,), Boot=(-16, 0, -6)), (0, 0, 0)),
    (.10, P(Hips=(20, 0, 0), Chest=(20, 0, 0), Head=(-18, 0, 0), UpperArm=(-26, 16, 34), Forearm=(46,), Hand=(0, 0, 0), ThighL=(64, 0, 12), ThighR=(42, 0, 13), ShinL=(86,), ShinR=(76,), BootL=(20, 0, -10), BootR=(30, 0, -10)), (0, -.66, 0)), (.55, STAND, (0, -.03, 0)))
# one knee and a fist on the ground, the other arm swept back
SLAM = P(Hips=(38, -14, 0), Chest=(36, -22, 4), Head=(-24, 26, 0), UpperArmR=(58, 24, 10), ForearmR=(14,), HandR=(6, 0, 0), UpperArmL=(-62, 16, 44), ForearmL=(26,), HandL=(-34, 0, 0), ThighL=(88, 0, 16), ShinL=(98,), BootL=(-28, 0, -10), ThighR=(20, 0, 16), ShinR=(112,), BootR=(-52, 0, -4))
act('LandHard', False, (0, P(Hips=(10, 0, 0), Chest=(16, 0, 0), Head=(10, 0, 0), UpperArmR=(120, 10, 20), ForearmR=(70,), UpperArmL=(-20, 14, 50), ForearmL=(50,), Hand=(0, 0, 0), ThighL=(70, 0, 10), ShinL=(80,), ThighR=(10, 0, 10), ShinR=(60,), Boot=(-20, 0, 0)), (0, .1, 0)),
    (.07, SLAM, (0, -1.52, .05)), (.12, P(Chest=(44, -24, 4), UpperArmL=(-74, 16, 50)), (0, -1.58, .05)), (.24, SLAM, (0, -1.50, .05)), (.62, P(Head=(-46, 26, 0), Chest=(32, -20, 4)), (0, -1.49, .05)),
    (.90, P(Hips=(14, -6, 0), Chest=(10, -6, 0), Head=(-16, 8, 0), UpperArmR=(18, 10, 18), ForearmR=(38,), UpperArmL=(-20, 12, 26), ForearmL=(34,), Hand=(0, 0, 0), ThighL=(44, 0, 11), ShinL=(58,), BootL=(10, 0, -9), ThighR=(-2, 0, 13), ShinR=(44,), BootR=(-4, 0, -9)), (0, -.5, 0)), (1.25, STAND, (0, -.03, 0)))
# upper body only (the legs of these are not used in the air)
AIMR = P(Chest=(2, 26, 0), Head=(0, -24, 0), UpperArmR=(88, 0, 4), ForearmR=(2,), HandR=(84, 90, 0), UpperArmL=(62, 46, -2), ForearmL=(74,), HandL=(0, 0, 0))
act('BeamCharge', False, (0, STAND, (0, -.03, 0)), (.16, P(Chest=(6, -34, 0), Head=(0, 32, 0), UpperArmR=(20, -14, 34), ForearmR=(118,), HandR=(62, 84, 0), UpperArmL=(40, 40, 8), ForearmL=(86,), HandL=(0, 0, 0), ThighL=(26, 0, 12), ShinL=(28,), BootL=(4, 0, -10), ThighR=(-22, 0, 13), ShinR=(18,), BootR=(18, 0, -10)), (0, -.24, -.05)),
    (.42, P(Chest=(9, -42, 0), Head=(-2, 40, 0), UpperArmR=(14, -16, 38), ForearmR=(126,), HandR=(74, 88, 0)), (0, -.30, -.10)), (.50, AIMR, (0, -.22, .10)))
act('BeamFire', True, (0, up(AIMR, Chest=(-3, 26, 0), ThighL=(30, 0, 12), ShinL=(34,), BootL=(6, 0, -10), ThighR=(-26, 0, 13), ShinR=(16,), BootR=(24, 0, -10)), (0, -.25, 0)), (.05, P(Chest=(-4.4, 27, .8), UpperArmR=(89.5, 0, 5)), (.012, -.245, -.025)), (.11, P(Chest=(-2.2, 25.2, -.8), UpperArmR=(87, 0, 3.4)), (-.012, -.262, -.01)),
    (.17, P(Chest=(-4, 26.4, .4), UpperArmR=(89, 0, 4.6)), (.006, -.25, -.03)), (.23, None, None))
act('BeamEnd', False, (0, AIMR, (0, -.25, 0)), (.08, P(Chest=(-14, 8, 0), Head=(4, -8, 0), UpperArmR=(112, 0, 16), ForearmR=(34,), HandR=(40, 80, 0), UpperArmL=(40, 30, 14), ForearmL=(60,)), (0, -.16, -.16)), (.45, STAND, (0, -.03, 0)))
def bomb(s, o):
    return ((0, STAND, (0, -.03, 0)), (.15, {'Chest': (4, -40 * s, 0), 'Head': (0, 36 * s, 0), 'UpperArm' + o: (-34, -10, 42), 'Forearm' + o: (104,), 'Hand' + o: (58, 84, 0), 'UpperArm' + ('L' if o == 'R' else 'R'): (64, 20, 8), 'Forearm' + ('L' if o == 'R' else 'R'): (30,),
             'Thigh' + o: (-24, 0, 12), 'Shin' + o: (26,)}, (0, -.2, -.1)), (.20, None, (0, -.2, -.1)),
            (.27, {'Chest': (16, 46 * s, 0), 'Head': (-8, -40 * s, 0), 'UpperArm' + o: (96, 0, 2), 'Forearm' + o: (4,), 'Hand' + o: (82, 90, 0), 'UpperArm' + ('L' if o == 'R' else 'R'): (-30, 14, 26), 'Forearm' + ('L' if o == 'R' else 'R'): (62,)}, (0, -.18, .22)),
            (.33, {'Chest': (6, 34 * s, 0), 'UpperArm' + o: (116, 0, 8), 'Forearm' + o: (22,)}, (0, -.16, .08)), (.66, STAND, (0, -.03, 0)))
act('BombR', False, *bomb(1, 'R')); act('BombL', False, *bomb(-1, 'L'))
# the charged bomb: the right hand thrown up, palm to the sky; holding what grows there; and the whole body behind the throw (it leaves the hand at .19)
LIFT = P(Hips=(-3, 0, 0), Chest=(-15, -16, 11), Head=(-4, 14, -8), UpperArmR=(148, 0, 6), ForearmR=(5,), HandR=(82, 90, 0), UpperArmL=(-26, -20, 42), ForearmL=(48,), HandL=(-8, 0, 0), ThighL=(28, 0, 13), ShinL=(34,), BootL=(6, 0, -11), ThighR=(-22, 0, 14), ShinR=(20,), BootR=(18, 0, -11))
act('BombCharge', False, (0, STAND, (0, -.03, 0)), (.14, P(Hips=(8, 0, 0), Chest=(22, -30, 0), Head=(-6, 26, 0), UpperArmR=(-22, -10, 26), ForearmR=(74,), HandR=(50, 80, 0), UpperArmL=(44, 26, 10), ForearmL=(64,), ThighL=(40, 0, 12), ShinL=(56,), BootL=(14, 0, -10), ThighR=(-6, 0, 13), ShinR=(40,), BootR=(20, 0, -11)), (0, -.42, 0)),
    (.34, up(LIFT, Chest=(-22, -20, 13), UpperArmR=(158, 0, 4), ForearmR=(0,)), (0, -.12, -.06)), (.50, LIFT, (0, -.22, -.04)))
act('BombHold', True, (0, LIFT, (0, -.22, -.04)), (.10, P(Chest=(-16, -17, 12), UpperArmR=(146.6, 0, 7.4), ForearmR=(6.5,)), (.012, -.235, -.045)), (.22, P(Chest=(-14.4, -15, 10.4), UpperArmR=(149, 1, 5), ForearmR=(4,), UpperArmL=(-28, -20, 44)), (-.01, -.25, -.035)), (.34, P(Chest=(-16.4, -17, 11.6), UpperArmR=(146, -1, 8), ForearmR=(7,)), (.01, -.24, -.05)),
    (.46, P(Chest=(-14.6, -15.4, 10.4), UpperArmR=(148.8, 1, 5), ForearmR=(4,), UpperArmL=(-25, -20, 41)), (-.012, -.228, -.04)), (.60, None, None))
act('BombThrow', False, (0, LIFT, (0, -.22, -.04)), (.10, P(Hips=(-6, 0, 0), Chest=(-34, -30, 8), Head=(10, 24, 0), UpperArmR=(166, 0, 8), ForearmR=(26,), HandR=(74, 90, 0), UpperArmL=(62, 14, 16), ForearmL=(22,), ThighL=(40, 0, 12), ShinL=(30,), ThighR=(-30, 0, 14), ShinR=(38,)), (0, -.16, -.24)),
    (.19, P(Hips=(8, 0, 0), Chest=(26, 30, 4), Head=(-16, -26, 0), UpperArmR=(112, 4, 6), ForearmR=(4,), HandR=(80, 90, 0), UpperArmL=(-16, 10, 30), ForearmL=(56,), ThighL=(46, 0, 11), ShinL=(50,), BootL=(8, 0, -9), ThighR=(-34, 0, 13), ShinR=(18,), BootR=(30, 0, -10)), (0, -.30, .34)),
    (.30, P(Hips=(14, 0, 0), Chest=(48, 44, 8), Head=(-38, -38, 0), UpperArmR=(40, 30, -4), ForearmR=(22,), HandR=(20, 60, 0), UpperArmL=(-46, 0, 40), ForearmL=(48,)), (0, -.40, .40)), (.44, None, (0, -.42, .38)), (.90, STAND, (0, -.03, 0)))
act('Refill', True, (0, up(STAND, Chest=(-14, 0, 0), Head=(-12, 0, 0), UpperArm=(-10, -30, 44), Forearm=(24,), Hand=(-14, -50, 0), Thigh=(8, 0, 13), Shin=(16,), Boot=(4, 0, -12)), (0, -.10, 0)), (.7, P(Chest=(-19, 0, 0), Head=(-18, 0, 0), UpperArm=(-14, -30, 50)), (0, -.06, 0)), (1.5, None, None))
# the suit-up: lifted by the water, arms flung open while the plates fly on, curled, slammed to the ground, and up
act('SuitUp', False, (0, STAND, (0, -.03, 0)), (.16, P(Hips=(12, 0, 0), Chest=(20, 0, 0), Head=(16, 0, 0), UpperArm=(20, 30, 10), Forearm=(70,), Hand=(0, 0, 0), Thigh=(40, 0, 8), Shin=(58,), Boot=(16, 0, -7)), (0, -.34, 0)),
    (.50, P(Hips=(-6, 0, 0), Chest=(-22, 0, 0), Head=(-30, 0, 0), UpperArm=(-12, -10, 74), Forearm=(12,), Hand=(-20, 0, 0), ThighL=(4, 0, 9), ThighR=(-10, 0, 9), ShinL=(18,), ShinR=(26,), Boot=(-46, 0, 0)), (0, 1.5, 0)),
    (1.05, P(Chest=(-26, 5, 0), Head=(-36, 0, 0), UpperArmL=(-16, -14, 84), UpperArmR=(-10, -12, 76), Forearm=(18,), ThighL=(10, 0, 10), ThighR=(-14, 0, 10)), (0, 2.0, 0)),
    (1.50, P(Chest=(-20, -5, 0), Head=(-28, 0, 0), UpperArmL=(-8, -10, 74), UpperArmR=(-18, -14, 86), ThighL=(0, 0, 9), ThighR=(-6, 0, 9)), (0, 2.25, 0)),
    (1.74, P(Hips=(20, 0, 0), Chest=(46, 0, 0), Head=(36, 0, 0), UpperArm=(70, 46, 6), Forearm=(118,), Hand=(0, 0, 0), Thigh=(98, 0, 8), Shin=(118,), Boot=(-10, 0, 0)), (0, 2.3, 0)), (1.84, None, (0, 2.34, 0)),
    (1.96, SLAM, (0, -1.54, .05)), (2.01, P(Chest=(46, -24, 4), UpperArmL=(-78, 16, 52)), (0, -1.60, .05)), (2.14, SLAM, (0, -1.50, .05)), (2.50, P(Head=(-8, 22, 0)), (0, -1.50, .05)), (2.64, P(Head=(-50, 26, 0), Chest=(30, -20, 4)), (0, -1.48, .05)), (2.86, None, (0, -1.47, .05)),
    (3.20, up(STAND, Chest=(-14, 0, 0), Head=(2, 0, 0), UpperArm=(-12, 10, 30), Forearm=(46,), ThighL=(10, 0, 11), ThighR=(-8, 0, 12), ShinL=(12,), ShinR=(10,), BootL=(1, 0, -9), BootR=(10, 0, -10)), (0, -.02, 0)), (3.34, P(Chest=(-4, 0, 0), UpperArm=(0, 10, 20), Forearm=(34,)), (0, -.08, 0)), (3.7, STAND, (0, -.03, 0)))
act('SuitDown', False, (0, STAND, (0, -.03, 0)), (.20, P(Chest=(24, 0, 0), Head=(20, 0, 0), UpperArm=(48, 60, 0), Forearm=(104,), Thigh=(30, 0, 8), Shin=(44,), Boot=(12, 0, -7)), (0, -.28, 0)), (.30, None, (0, -.30, 0)),
    (.42, P(Chest=(-22, 0, 0), Head=(-22, 0, 0), UpperArm=(-20, -14, 78), Forearm=(8,), Hand=(-10, 0, 0), ThighL=(6, 0, 10), ThighR=(-8, 0, 10), Shin=(10,), Boot=(-14, 0, -6)), (0, .1, 0)), (1.0, STAND, (0, -.03, 0)))
DRIVEN = ['Hips', 'Chest', 'Head'] + [b + s for b in ('UpperArm', 'Forearm', 'Hand', 'Thigh', 'Shin', 'Boot') for s in 'LR']
def expand(d):
    o = {}
    for k, v in d.items():
        for j in ([k] if k in MID or k[-1] in 'LR' else [k + 'L', k + 'R']): o[j] = v
    return o
A.animation_data_create(); data = {}
for name, (loop, keys) in acts.items():
    ac = bpy.data.actions.new(name); ac.use_fake_user = True; A.animation_data.action = ac; cur, pos, last = {}, (0, 0, 0), {}; first = None
    for i, (t, d, p) in enumerate(keys):
        fr = 1 + t * 30
        if loop and i == len(keys) - 1 and d is None: cur, pos = dict(first[0]), first[1]
        else: cur.update(expand(d or {})); pos = p if p is not None else pos
        for j in DRIVEN: cur.setdefault(j, (0, 0, 0))
        if first is None: first = (dict(cur), pos)
        for j in DRIVEN:
            R = RB.transposed() @ rbx(j, cur[j]) @ RB; q = (REST[j].transposed() @ R @ REST[j]).to_quaternion()
            if j in last and last[j].dot(q) < 0: q.negate()
            last[j] = q.copy(); b = A.pose.bones[j]; b.rotation_quaternion = q; b.keyframe_insert('rotation_quaternion', frame=fr)
        b = A.pose.bones['Hips']; b.location = REST['Hips'].transposed() @ Vector((-pos[0], -pos[2], pos[1])); b.keyframe_insert('location', frame=fr)
        # knees and shoulder plates follow (in the game this is worked out live)
        for s in 'LR':
            k = A.pose.bones['Knee' + s]; k.rotation_quaternion = Quaternion().slerp(last['Shin' + s], .5); k.keyframe_insert('rotation_quaternion', frame=fr)
            k = A.pose.bones['Shoulder' + s]; k.rotation_quaternion = Quaternion().slerp(last['UpperArm' + s], .42); k.keyframe_insert('rotation_quaternion', frame=fr)
    cu = ac.fcurves if hasattr(ac, 'fcurves') else [f for l in ac.layers for st in l.strips for cb in st.channelbags for f in cb.fcurves]
    for f in cu:
        for k in f.keyframe_points: k.interpolation = 'BEZIER'; k.handle_left_type = k.handle_right_type = 'AUTO_CLAMPED'
        if loop: f.modifiers.new('CYCLES')
        f.update()
    T = keys[-1][0]; n = int(round(T * 30)); rows = []; tr = {}
    for i in range(n + (0 if loop else 1)):
        S.frame_set(1 + i); bpy.context.view_layer.update(); row = []
        h = REST['Hips'] @ A.pose.bones['Hips'].location; row.append((-h.x, h.z, h.y))      # right, up, back (Roblox axes)
        for j in DRIVEN:
            q = A.pose.bones[j].rotation_quaternion.normalized().to_matrix(); q = (RB @ REST[j] @ q @ REST[j].transposed() @ RB.transposed()).to_quaternion()
            if q.w < 0: q.negate()
            row.append((q.x, q.y, q.z))
        rows.append(row)
    data[name] = (loop, T, rows)
out = ['-- ExoAnims: every move of the Aqua Exo-Suit, made in Blender (AquaExoSuit.blend, actions of the same names) and sampled 30 times a second by anim.py.', '-- Each frame: the hips\' offset (studs x 4096) and one turn per joint (x, y, z of the quaternion x 32767), as 16 bit numbers in base64. Made by a', '-- program: change the Blender file, not this. Read by Shared.Exo.ExoPose.', 'return {', '\tJoints = { ' + ', '.join(f'"{j}"' for j in DRIVEN) + ' },', '\tRate = 30,', '\tMoves = {']
for name, (loop, T, rows) in data.items():
    b = b''.join(struct.pack('<3h', *[max(-32767, min(32767, round(v * (4096 if i == 0 else 32767)))) for v in tri]) for r in rows for i, tri in enumerate(r))
    out.append(f'\t\t{name} = {{ loop = {str(loop).lower()}, length = {T:g}, frames = {len(rows)}, data = "{base64.b64encode(b).decode()}" }},')
out += ['\t},', '}', '']; open(O + 'ExoAnims.luau', 'w').write('\n'.join(out)); print('anims', len('\n'.join(out)), 'bytes', {k: round(v[1], 2) for k, v in data.items()})
def rb(v): return (-v.x, v.z, v.y)
piv = {j: rb(pivot(j)) for j in ALL}
open(O + 'ExoRigData.luau', 'w').write('-- joints of the suit at rest (studs, feet at 0, facing -Z): { parent, x, y, z }; and the joint each part hangs on. Made by anim.py\nreturn {\n\tJoints = {\n' + ''.join(f'\t\t{j} = {{ {chr(34) + parent(j) + chr(34) if parent(j) else "false"}, {p[0]:.4f}, {p[1]:.4f}, {p[2]:.4f} }},\n' for j, p in piv.items()) + '\t},\n\tParts = {\n' + ''.join(f'\t\t{n} = "{joint_of(n)}",\n' for n in sorted(parts)) + '\t},\n}\n')
# ------------------------------------------------------------------ tidy file: collections, effect points
def coll(n): c = bpy.data.collections.get(n) or bpy.data.collections.new(n); (S.collection.children.link(c) if c.name not in S.collection.children else None); return c
def put(o, c):
    for q in list(o.users_collection): q.objects.unlink(o)
    coll(c).objects.link(o)
for n, o in parts.items():
    b = n[:-1] if n[:-1] in SIDE else n; put(o, {'Helmet': '1 Head', 'Visor': '1 Head', 'Fin': '1 Head', 'Chest': '2 Torso', 'Core': '2 Torso', 'BackUnit': '2 Torso', 'Wing': '2 Torso', 'Hips': '2 Torso'}.get(b, '3 Arms' if b in ('Shoulder', 'Hatch', 'UpperArm', 'Forearm', 'Vent', 'Fist', 'Palm') else '4 Legs'))
put(A, '0 Rig')
POINTS = {'Core': ('Chest', (0, -.70, 3.98)), 'BackJetL': ('Chest', (.36, .71, 3.47)), 'BackJetR': ('Chest', (-.36, .71, 3.47)), 'PalmJetL': ('HandL', (1.13, 0, 2.50)), 'PalmJetR': ('HandR', (-1.13, 0, 2.50)), 'FootJetL': ('BootL', (.58, -.02, -.03)), 'FootJetR': ('BootR', (-.58, -.02, -.03)),
          'BeamMuzzle': ('HandR', (-1.08, 0, 2.50)), 'BombL': ('HandL', (1.0, 0, 2.48)), 'BombR': ('HandR', (-1.0, 0, 2.48)), 'FinTipL': ('FinL', (1.10, .62, 6.42)), 'FinTipR': ('FinR', (-1.10, .62, 6.42))}
for n, (j, p) in POINTS.items():
    e = bpy.data.objects.new('VFX_' + n, None); e.empty_display_size = .1; e.empty_display_type = 'ARROWS'; S.collection.objects.link(e); e.location = p; bpy.context.view_layer.update(); w = e.matrix_world.copy(); e.parent = A; e.parent_type = 'BONE'; e.parent_bone = j; e.matrix_world = w; put(e, '5 VFX points')
A.animation_data.action = None
for b in A.pose.bones: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)
S.frame_set(1); bpy.context.view_layer.update(); print('points', {n: [round(c, 3) for c in (Vector(rb(Vector(p))) - Vector(piv[j]))] for n, (j, p) in POINTS.items()})
bpy.ops.wm.save_as_mainfile(filepath=O + ('Exo_quick.blend' if QUICK else 'AquaExoSuit.blend'))
if not QUICK:
    for o in S.objects: o.select_set(False)
    for o in parts.values(): w = o.matrix_world.copy(); o.parent = None; o.matrix_world = w; o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=O + 'Exo.glb', use_selection=True, export_yup=True, export_animations=False)
