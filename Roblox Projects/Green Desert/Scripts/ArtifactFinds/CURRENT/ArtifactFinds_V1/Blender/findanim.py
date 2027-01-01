"""The five "I found something!" celebrations (2027-01-01, owner's board "Digging Artifact - Find Animations"), made on a Roblox R15
body in Blender: no Roblox emotes. Controls are keyed with Blender's curves; arms and legs are solved onto them; CTL_Body carries the
whole body for hops, turns and flips. Baked as one Action a clip (FindAnims.blend) and written out for Roblox (Shared.Artifacts.FindClips).
Blender: Z up, the finder faces +Y, where the hole is (4.3 studs away)."""
import anim, bpy, math, os, sys
from anim import *
class Finder(anim.Rig):
    def __init__(self):
        super().__init__()
        for n in ('HandR', 'Body'):
            e = bpy.data.objects.new('CTL_' + n, None); e.rotation_mode = 'XYZ'; self.S.collection.objects.link(e); self.ctl[n] = e
    def solve(self, mode):
        C = {n: e.matrix_world.copy() for n, e in self.ctl.items()}; D = {}
        def about(p, M): return Matrix.Translation(p + M.translation) @ M.to_3x3().to_4x4() @ Matrix.Translation(-p)
        D['Root'] = about(J['Root'], C['Hips']); D['Waist'] = D['Root'] @ about(J['Waist'], C['Chest']); D['Neck'] = D['Waist'] @ about(J['Neck'], C['Head'])
        for n, s in (('Right', 1), ('Left', -1)):
            F = C['FootR' if s > 0 else 'FootL']; hip = D['Root'] @ J[n + 'Hip']; ank = F.translation + F.to_3x3() @ V((0, 0, .284))
            k, a = two(hip, ank, 1.151, 1.205, hip + D['Root'].to_3x3() @ V((.45 * s, 3, .2)))
            d1, d2 = k - hip, a - k; fr = -(d2 - d1.normalized() * d2.dot(d1.normalized())); fr = fr if fr.length > 1e-4 else D['Root'].to_3x3() @ V((0, 1, 0)); h = d1.cross(fr)
            self.part(D, n + 'Hip', limb(V((0, 0, -1)), d1, fr)); self.part(D, n + 'Knee', limb(V((0, 0, -1)), d2, h.cross(d2))); self.part(D, n + 'Ankle', F.to_3x3())
            H = C['HandR' if s > 0 else 'HandL']; sh = D['Waist'] @ J[n + 'Shoulder']; b1, b2 = J[n + 'Elbow'] - J[n + 'Shoulder'], J[n + 'Wrist'] - J[n + 'Elbow']
            e, w = two(sh, H.translation, b1.length, b2.length, sh + D['Waist'].to_3x3() @ C['PoleR' if s > 0 else 'PoleL'].translation)
            a1, a2 = e - sh, w - e; fr = a2 - a1.normalized() * a2.dot(a1.normalized()); fr = fr if fr.length > 1e-3 else D['Waist'].to_3x3() @ V((0, 1, .2)); h = a1.cross(fr)
            self.part(D, n + 'Shoulder', limb(b1, a1, fr)); R2 = limb(b2, a2, h.cross(a2)); self.part(D, n + 'Elbow', R2); self.part(D, n + 'Wrist', R2 @ H.to_3x3())
        M = about(V((0, 0, 2.75)), C['Body'])
        return {n: M @ d for n, d in D.items()}
    def pose(self, t, hips=(0,) * 6, chest=(0, 0, 0), head=(0, 0, 0), R=(1.0, .12, 2.85), L=None, fr=(.42, 0, 0, 0, -8), fl=(-.42, 0, 0, 0, 8), body=(0,) * 6, hr=(0, 0, 0), hl=None, pr=(1.6, -2.2, -.6), pl=None):
        m = lambda v: (-v[0],) + tuple(v[1:]); L = m(R) if L is None else L; pl = m(pr) if pl is None else pl; hl = (hr[0], -hr[1], -hr[2]) if hl is None else hl; O = (0, 0, 0)
        self.key(t, Hips=(hips[:3], hips[3:]), Chest=(O, chest), Head=(O, head), HandR=(R, hr), HandL=(L, hl), FootR=(fr[:3], (fr[3], 0, fr[4])), FootL=(fl[:3], (fl[3], 0, fl[4])), Body=(body[:3], body[3:]), PoleR=(pr, O), PoleL=(pl, O), Gun=(O, O), GunL=(O, O))
# a few stances used more than once
UP = (1.50, .22, 6.25); OUT = (0, -1.5, -2)          # arms in a V, elbows out to the side
TUCKR, TUCKL = (.42, .62, 1.55, 30, 0), (-.42, .62, 1.55, 30, 0) # knees up in a flip
SHIN = (.62, 1.05, 2.35)                              # hands on the shins
def hop(rig, t, d, z, **air):
    """one small hop: push, peak, landing. d seconds; the peak at its middle"""
    rig.pose(t, hips=(0, 0, -.42, -6, 0, 0), chest=(-10, 0, 0), head=(4, 0, 0), R=(1.15, -.25, 3.0), pr=(1.2, -2, -1))
    a = dict(hips=(0, 0, .02, 2, 0, 0), chest=(4, 0, 0), head=(6, 0, 0), R=UP, fr=(.5, -.25, .05, -32, -10), fl=(-.5, -.25, .05, -32, 10), body=(0, 0, z, 0, 0, 0), pr=(1.6, -1, -1)); a.update(air); rig.pose(t + d * .5, **a)
def flip(R, t, d, z, turn=360, yaw=0, y=0):
    """a tucked somersault: turn > 0 backwards, < 0 forwards"""
    R.pose(t, hips=(0, 0, -.62, -10, 0, 0), chest=(-16, 0, 0), head=(12, 0, 0), R=(1.1, -.75, 2.9), pr=(1, -2, -1))
    R.pose(t + d * .16, hips=(0, 0, .04, 3, 0, 0), chest=(6, 0, 0), head=(4, 0, 0), R=(1.0, .5, 6.1), fr=(.42, 0, .04, -34, 0), fl=(-.42, 0, .04, -34, 0), body=(0, 0, z * .42, turn * .05, 0, 0), pr=(1.6, -1, -1))
    for k, h in ((.36, .88), (.50, 1), (.66, .90)):
        R.pose(t + d * k, hips=(0, 0, 0, -14, 0, 0), chest=(-34, 0, 0), head=(-20, 0, 0), R=SHIN, fr=TUCKR, fl=TUCKL, body=(0, y * k, z * h, turn * (.05 + .95 * ((k - .16) / .68)), 0, yaw * k), pr=(1.8, -1, -.5))
    R.pose(t + d * .84, hips=(0, 0, 0, 0, 0, 0), chest=(-6, 0, 0), head=(4, 0, 0), R=(1.7, .5, 4.6), fr=(.48, .1, .1, -10, -6), fl=(-.48, .1, .1, -10, 6), body=(0, y * .9, z * .45, turn, 0, yaw), pr=(1, -2, -1))
def make():
    R = Finder()
    # ------------------------------------------------ Common, 1.5 s: looks down at it, a small pleased nod
    R.begin()
    R.pose(0, hips=(0, 0, -.22, -6, 0, 0), chest=(-20, 0, 0), head=(-6, 0, 0), R=(.72, 1.05, 3.1))
    R.pose(.30, hips=(0, -.12, -.52, -12, 0, 0), chest=(-27, 0, 3), head=(-8, 0, 2), R=(.60, .78, 2.05), hr=(25, 0, 0))
    R.pose(.52, hips=(0, -.12, -.56, -12, 0, 0), chest=(-28, 0, 4), head=(-24, 0, 4), R=(.60, .80, 2.02), hr=(25, 0, 0))
    R.pose(.70, hips=(0, -.12, -.50, -11, 0, 0), chest=(-25, 0, 3), head=(4, 0, 6), R=(.60, .78, 2.06), hr=(25, 0, 0))
    R.pose(.86, hips=(0, -.10, -.44, -10, 0, 0), chest=(-22, 0, 2), head=(-16, 0, 6), R=(.62, .76, 2.15), hr=(20, 0, 0))
    R.pose(1.12, hips=(.05, -.04, -.10, -2, 0, -3), chest=(-3, 0, -5), head=(5, 6, 6), R=(.66, .98, 4.35), L=(-.98, .15, 2.9), hr=(-10, 0, 0), pr=(2.0, -1, -1.6))
    R.pose(1.28, hips=(.05, -.03, -.06, -1, 0, -3), chest=(0, 0, -5), head=(-4, 6, 6), R=(.64, .96, 4.50), L=(-.98, .15, 2.9), hr=(-10, 0, 0), pr=(2.0, -1, -1.6))
    R.pose(1.5, hips=(.04, -.02, -.03, 0, 0, -2), chest=(1, 0, -3), head=(1, 4, 5), R=(.86, .55, 3.5), L=(-1.0, .12, 2.86)); R.bake('FindCommon', 1.5, False, 'free')
    # ------------------------------------------------ Uncommon, 2.5 s: surprise, one big fist pump, a cheerful bounce
    R.begin()
    R.pose(0, hips=(0, 0, -.22, -6, 0, 0), chest=(-20, 0, 0), head=(-6, 0, 0), R=(.72, 1.05, 3.1))
    R.pose(.28, hips=(0, -.1, -.48, -12, 0, 0), chest=(-24, 0, 0), head=(-10, 0, 0), R=(.62, .85, 2.3), hr=(20, 0, 0))
    R.pose(.52, hips=(0, -.2, -.02, 4, 0, 0), chest=(7, 0, 0), head=(-10, 0, 0), R=(.95, .85, 4.75), fr=(.46, -.1, 0, 0, -10), fl=(-.46, -.1, 0, 0, 10), body=(0, 0, .12, 0, 0, 0), hr=(-35, 0, 0), pr=(2, -.6, -1.8))
    R.pose(.70, hips=(0, -.16, -.10, 0, 0, 0), chest=(2, 0, 0), head=(-6, 0, 0), R=(.92, .88, 4.6), fr=(.46, -.1, 0, 0, -10), fl=(-.46, -.1, 0, 0, 10), hr=(-35, 0, 0), pr=(2, -.6, -1.8))
    R.pose(.92, hips=(.06, -.08, -.62, -6, 3, -16), chest=(-14, 5, -20), head=(8, 0, 30), R=(.98, -.45, 2.75), L=(-.45, 1.20, 3.9), fr=(.50, -.35, 0, 0, -22), fl=(-.46, .2, 0, 0, 6), hr=(40, 0, 0), pr=(.8, -2, -.2))
    R.pose(1.12, hips=(0, .02, .05, 4, 0, 10), chest=(10, -6, 14), head=(6, 0, -14), R=(.62, .42, 6.45), L=(-1.05, .30, 3.5), fr=(.46, -.35, .10, -34, -8), fl=(-.44, .30, .25, 10, 6), body=(0, 0, .72, 0, 0, 0), pr=(1.8, 1.0, -1))
    R.pose(1.30, hips=(0, 0, -.44, -4, 0, 6), chest=(-6, -3, 8), head=(6, 0, -8), R=(.72, .50, 5.9), L=(-1.0, .55, 3.3), pr=(1.8, .6, -1))
    R.pose(1.44, hips=(0, 0, .02, 3, 0, 4), chest=(5, -4, 8), head=(4, 0, -6), R=(.80, .75, 4.9), L=(-1.0, .5, 3.4), fr=(.44, -.1, .05, -28, -8), fl=(-.44, -.1, .05, -28, 8), body=(0, 0, .42, 0, 0, 0), pr=(2, 0, -1.6))
    R.pose(1.60, hips=(0, 0, -.34, -4, 0, 4), chest=(-6, -2, 6), head=(5, 0, -6), R=(.85, .85, 4.5), L=(-1.0, .5, 3.3), pr=(2, 0, -1.6))
    R.pose(1.76, hips=(0, 0, .03, 4, 0, 4), chest=(8, -6, 10), head=(5, 0, -10), R=(.62, .40, 6.45), L=(-.92, -.12, 3.1), fr=(.44, -.1, .05, -28, -8), fl=(-.44, -.1, .05, -28, 8), body=(0, 0, .36, 0, 0, 0), pr=(1.8, 1.0, -1), pl=(-2.4, -.6, .4))
    R.pose(1.95, hips=(-.04, 0, -.14, 1, -2, 3), chest=(5, -4, 9), head=(3, -5, -9), R=(.64, .42, 6.32), L=(-.78, -.02, 3.1), fr=(.52, -.05, 0, 0, -14), fl=(-.50, .05, 0, 0, 14), pr=(1.8, 1.0, -1), pl=(-2.6, -.3, .6))
    R.pose(2.5, hips=(-.05, 0, -.10, 1, -2, 2), chest=(7, -4, 8), head=(2, -7, -8), R=(.66, .44, 6.24), L=(-.78, -.02, 3.1), fr=(.52, -.05, 0, 0, -14), fl=(-.50, .05, 0, 0, 14), pr=(1.8, 1.0, -1), pl=(-2.6, -.3, .6)); R.bake('FindUncommon', 2.5, False, 'free')
    # ------------------------------------------------ Rare, 3.5 s: watches it spring up, two steps and a whole turn with raised arms
    R.begin()
    R.pose(0, hips=(0, 0, -.22, -6, 0, 0), chest=(-20, 0, 0), head=(-6, 0, 0), R=(.72, 1.05, 3.1))
    R.pose(.30, hips=(0, -.1, -.52, -12, 0, 0), chest=(-24, 0, 0), head=(-8, 0, 0), R=(.64, .82, 2.3), hr=(20, 0, 0))
    R.pose(.58, hips=(0, -.32, -.20, 6, 0, 0), chest=(12, 0, 0), head=(12, 0, 0), R=(1.35, .55, 4.2), fr=(.5, -.55, 0, 0, -14), fl=(-.46, .1, 0, 0, 8), hr=(-40, 0, 0), pr=(1.4, -1.4, -1.8))
    R.pose(.95, hips=(0, -.24, -.10, 3, 0, 0), chest=(8, 0, 0), head=(16, 0, 0), R=(.40, .78, 4.62), fr=(.5, -.5, 0, 0, -14), fl=(-.46, .1, 0, 0, 8), hr=(-50, 0, 0), pr=(2.2, -.4, -2))
    R.pose(1.18, hips=(.05, -.1, -.34, -4, 2, -10), chest=(-8, 3, -14), head=(10, 0, 20), R=(1.15, -.35, 3.1), L=(-.55, .95, 3.7), fr=(.50, -.2, 0, 0, -14), fl=(-.42, 0, 0, 0, 6), pr=(1, -2, -1))
    # step one, to the left
    R.pose(1.36, hips=(-.45, 0, -.05, 2, -6, 8), chest=(2, 6, 12), head=(6, 0, -12), R=(.55, .95, 4.3), L=(-1.9, .2, 4.9), fr=(.30, -.05, .12, -20, -8), fl=(-1.15, .05, .16, 6, 12), body=(0, 0, .10, 0, 0, 0), pl=(-1, -1, -2))
    R.pose(1.52, hips=(-.85, 0, -.34, -2, -4, 14), chest=(-4, 3, 16), head=(8, 0, -22), R=(.15, 1.1, 4.1), L=(-2.35, .1, 4.4), fr=(-.35, -.15, .05, -22, -4), fl=(-1.25, .05, 0, 0, 14), pl=(-1, -1, -2))
    # step two carries the turn
    R.pose(1.70, hips=(-.42, 0, -.02, 2, 3, 0), chest=(4, 0, -8), head=(6, 0, 6), R=(1.25, .55, 5.6), L=(-1.25, .55, 5.6), fr=(.05, .05, .25, 8, -30), fl=(-.95, -.05, .05, -24, 0), body=(.1, 0, .16, 0, 0, -50), pr=(1.6, -1, -1))
    for k, z in ((.25, .34), (.5, .42), (.75, .34)):
        R.pose(1.70 + .46 * k, hips=(-.42 * (1 - k), 0, .03, 2, 0, 0), chest=(7, 0, 0), head=(8, 0, 0), R=(.95, .25, 6.35), fr=(.20, -.10, .10, -34, -6), fl=(-.20, .05, .32, -24, 6), body=(.1, 0, z, 0, 0, -50 - 310 * k), pr=(1.6, -.8, -1))
    R.pose(2.20, hips=(.05, 0, -.46, -5, 0, 0), chest=(-8, 0, 0), head=(8, 0, 0), R=(1.45, .5, 5.2), fr=(.55, 0, 0, 0, -16), fl=(-.55, 0, 0, 0, 16), body=(.1, 0, 0, 0, 0, -360), pr=(1.6, -1, -1))
    R.pose(2.38, hips=(0, 0, .03, 4, 0, 0), chest=(9, 0, 0), head=(8, 0, 0), R=UP, fr=(.55, -.12, .06, -30, -14), fl=(-.55, -.12, .06, -30, 14), body=(.1, 0, .46, 0, 0, -360), pr=(1.6, -1, -1))
    R.pose(2.56, hips=(0, 0, -.34, -3, 0, 0), chest=(-4, 0, 0), head=(6, 0, 0), R=(1.50, .45, 5.75), fr=(.55, 0, 0, 0, -16), fl=(-.55, 0, 0, 0, 16), body=(.1, 0, 0, 0, 0, -360), pr=(1.6, -1, -1))
    R.pose(2.72, hips=(0, 0, .02, 4, 0, 0), chest=(8, 0, 0), head=(8, 0, 0), R=UP, fr=(.55, -.08, .03, -24, -14), fl=(-.55, -.08, .03, -24, 14), body=(.1, 0, .22, 0, 0, -360), pr=(1.6, -1, -1))
    R.pose(2.90, hips=(0, 0, -.16, 0, 0, 0), chest=(5, 0, 0), head=(6, 0, 0), R=(1.52, .28, 6.1), fr=(.56, 0, 0, 0, -16), fl=(-.56, 0, 0, 0, 16), body=(.1, 0, 0, 0, 0, -360), pr=(1.6, -1, -1))
    R.pose(3.5, hips=(0, 0, -.10, 1, 0, 0), chest=(8, 0, 0), head=(3, 0, 0), R=(1.56, .24, 6.04), fr=(.56, 0, 0, 0, -16), fl=(-.56, 0, 0, 0, 16), body=(.1, 0, 0, 0, 0, -360), pr=(1.6, -1, -1)); R.bake('FindRare', 3.5, False, 'free')
    # ------------------------------------------------ Legendary, 5 s: blinded, follows it round, then a fast dance, two hops, a flip, a power pose
    R.begin()
    R.pose(0, hips=(0, 0, -.22, -6, 0, 0), chest=(-20, 0, 0), head=(-6, 0, 0), R=(.72, 1.05, 3.1))
    R.pose(.20, hips=(0, -.28, -.44, 6, 0, 0), chest=(6, 0, 4), head=(-14, 0, 0), R=(1.5, .6, 3.6), fr=(.55, -.62, 0, 0, -20), fl=(-.46, .1, 0, 0, 8), hr=(-30, 0, 0))
    R.pose(.50, hips=(0, -.55, -.38, 12, 0, -8), chest=(8, 0, -12), head=(6, 0, 20), R=(.12, .92, 5.35), L=(-1.3, .6, 3.5), fr=(.62, -1.15, 0, 0, -28), fl=(-.46, .1, 0, 0, 4), hr=(-20, 0, 0), pr=(2.2, .2, -1.2))
    R.pose(.85, hips=(0, -.58, -.44, 12, 0, -8), chest=(6, 0, -12), head=(4, 0, 20), R=(.14, .95, 5.30), L=(-1.3, .65, 3.45), fr=(.62, -1.15, 0, 0, -28), fl=(-.46, .1, 0, 0, 4), hr=(-20, 0, 0), pr=(2.2, .2, -1.2))
    R.pose(1.20, hips=(0, -.22, -.16, 3, 0, 0), chest=(4, 0, 0), head=(8, 0, 0), R=(1.35, .45, 3.7), fr=(.56, -.45, 0, 0, -18), fl=(-.50, .1, 0, 0, 10), hr=(-35, 0, 0), pr=(1.2, -1.6, -1))
    R.pose(1.80, hips=(0, -.20, -.12, 2, 0, 0), chest=(5, 0, 0), head=(10, 0, 0), R=(1.42, .40, 3.85), fr=(.56, -.45, 0, 0, -18), fl=(-.50, .1, 0, 0, 10), hr=(-35, 0, 0), pr=(1.2, -1.6, -1))
    R.pose(2.20, hips=(0, -.18, -.06, 4, 0, 0), chest=(9, 0, 0), head=(6, 0, 0), R=(.78, .30, 5.55), fr=(.54, -.3, 0, 0, -16), fl=(-.50, .05, 0, 0, 12), hr=(-30, 0, 0), pr=(2.4, -.2, -.3)) # both hands to the head
    R.pose(2.40, hips=(0, -.1, -.46, -4, 0, 0), chest=(-10, 0, 0), head=(8, 0, 0), R=(1.0, .55, 3.5), pr=(1, -2, -1))
    for i in range(4): # the footwork: kick, cross, kick, cross; the arms saw the other way
        s = 1 if i % 2 == 0 else -1; t = 2.40 + .22 * i; m = lambda v: (v[0] * s,) + tuple(v[1:])
        on, off = ((.95, .95, 4.25), (1.15, -.55, 3.3)) # fist forward, fist back
        A = dict(hips=(-.16 * s, -.05, -.12, 3, -5 * s, 12 * s), chest=(-4, 4 * s, -20 * s), head=(6, 3 * s, 10 * s), body=(0, 0, .14, 0, 0, 0))
        kickf, standf = (.62 * s, .95, .42, 26, -6 * s), (-.36 * s, -.05, .02, -14, 6 * s)
        A.update(R=off if s > 0 else on, L=tuple(-v if k == 0 else v for k, v in enumerate(on if s > 0 else off)), fr=kickf if s > 0 else standf, fl=standf if s > 0 else kickf); R.pose(t + .11, **A)
        B = dict(hips=(0, 0, -.38, -4, 0, 0), chest=(-10, 0, 0), head=(6, 0, 0), R=(1.0, .35, 3.5)); 
        if i < 3: R.pose(t + .22, **B)
    hop(R, 3.28, .30, .85, R=(1.5, .1, 6.2), L=(-1.15, .5, 4.4), chest=(4, -6, 10)); hop(R, 3.60, .30, .85, R=(1.15, .5, 4.4), L=(-1.5, .1, 6.2), chest=(4, 6, -10))
    flip(R, 3.92, .62, 3.0)
    R.pose(4.56, hips=(0, 0, -.72, -8, 0, 0), chest=(-16, 0, 0), head=(14, 0, 0), R=(1.35, .75, 2.9), fr=(.72, 0, 0, 0, -20), fl=(-.72, 0, 0, 0, 20), body=(0, 0, 0, 360, 0, 0), pr=(1, -2, -1))
    R.pose(4.74, hips=(0, 0, -.10, 4, 0, 4), chest=(12, -4, 8), head=(4, 0, -8), R=(.72, .30, 6.42), L=(-.80, -.05, 3.15), fr=(.74, -.1, 0, 0, -22), fl=(-.72, .1, 0, 0, 20), body=(0, 0, .04, 360, 0, 0), pr=(1.8, .8, -1), pl=(-2.6, -.3, .6))
    R.pose(5.0, hips=(0, 0, -.20, 3, 0, 4), chest=(9, -4, 8), head=(3, 0, -8), R=(.74, .32, 6.30), L=(-.80, -.05, 3.15), fr=(.74, -.1, 0, 0, -22), fl=(-.72, .1, 0, 0, 20), body=(0, 0, 0, 360, 0, 0), pr=(1.8, .8, -1), pl=(-2.6, -.3, .6)); R.bake('FindLegendary', 5.0, False, 'free')
    # ------------------------------------------------ One of a Kind, 11.4 s
    R.begin(); import random; random.seed(9)
    R.pose(0, hips=(0, 0, -.22, -6, 0, 0), chest=(-20, 0, 0), head=(-6, 0, 0), R=(.72, 1.05, 3.1))
    for i in range(1, 7): # the ground trembles: arms out, feet apart
        a, b = random.uniform(-1, 1), random.uniform(-1, 1); u = i / 6
        R.pose(i * .15, hips=(.06 * a, -.05 - .22 * u, -.34 - .05 * b, -2 + 2 * a, 2 * b, 2 * a), chest=(-14 + 10 * u + 2 * b, 3 * a, 3 * b), head=(-18 + 2 * a, 0, 3 * b), R=(1.55 + .1 * a, .55 + .1 * b, 3.5 + .16 * b), L=(-1.55 + .1 * b, .55 - .1 * a, 3.5 - .16 * a), fr=(.66, -.25 * u, 0, 0, -18), fl=(-.62, .05, 0, 0, 14), hr=(-35, 0, 0))
    W = dict(fr=(.74, -1.10, 0, 0, -30), fl=(-.52, .10, 0, 0, 6))
    R.pose(1.10, hips=(0, -.75, -.52, 18, 0, -6), chest=(12, 0, -6), head=(-6, 0, 10), R=(.20, .95, 5.2), L=(-.35, 1.05, 4.9), pr=(2.2, .2, -1), **W) # thrown back, arms before the face
    R.pose(1.50, hips=(0, -.72, -.56, 14, 0, -6), chest=(2, 0, -6), head=(-4, 0, 10), R=(.22, 1.0, 5.1), L=(-.36, 1.08, 4.8), pr=(2.2, .2, -1), **W)
    R.pose(1.95, hips=(0, -.45, -.34, 6, 0, -2), chest=(4, 0, -2), head=(10, 0, 4), R=(1.2, .75, 4.1), hr=(-45, 0, 0), pr=(1.3, -1.2, -1.6), fr=(.66, -.7, 0, 0, -24), fl=(-.52, .1, 0, 0, 8))
    S = dict(fr=(.60, -.28, 0, 0, -18), fl=(-.54, .06, 0, 0, 12))
    for t, a in ((2.4, 1), (2.9, -1), (3.4, 1), (3.9, -1)): # it flies round: the body sways after it (the gaze itself is the game's)
        R.pose(t, hips=(.10 * a, -.22, -.20, 2, 2 * a, 5 * a), chest=(5, -4 * a, 6 * a), head=(6, 0, 0), R=(1.45, .45 + .15 * a, 3.75 + .2 * a), L=(-1.45, .45 - .15 * a, 3.75 - .2 * a), hr=(-40, 0, 0), pr=(1.2, -1.6, -1), **S)
    R.pose(4.5, hips=(0, -.16, -.10, 3, 0, 0), chest=(8, 0, 0), head=(20, 0, 0), R=(1.65, .40, 4.25), hr=(-50, 0, 0), pr=(1.0, -1.4, -2), **S)
    R.pose(5.2, hips=(0, -.12, -.02, 5, 0, 0), chest=(13, 0, 0), head=(27, 0, 0), R=(1.78, .35, 5.15), hr=(-40, 0, 0), pr=(1.0, -1.2, -2), fr=(.56, -.22, .03, -12, -16), fl=(-.52, .06, .03, -12, 12))
    R.pose(5.55, hips=(0, -.12, .02, 5, 0, 0), chest=(14, 0, 0), head=(28, 0, 0), R=(1.72, .32, 5.5), hr=(-36, 0, 0), pr=(1.0, -1.2, -2), fr=(.56, -.22, .07, -20, -16), fl=(-.52, .06, .07, -20, 12))
    R.pose(6.05, hips=(0, -.12, -.20, 2, 0, 0), chest=(6, 0, 0), head=(28, 0, 0), R=(.26, .78, 4.45), hr=(-70, 0, 0), pr=(2.2, -.4, -2), **S) # hands clasped, holding his breath
    for i in range(1, 6):
        a = random.uniform(-1, 1); R.pose(6.05 + i * .17, hips=(.012 * a, -.12, -.22 - .012 * i, 1, 0, 0), chest=(5 - i * .6, 0, a * .8), head=(28, 0, a), R=(.26 + .015 * a, .78, 4.45 - .02 * i), hr=(-70, 0, 0), pr=(2.2, -.4, -2), **S)
    R.pose(7.04, hips=(0, -.10, -.50, -6, 0, 0), chest=(-10, 0, 0), head=(26, 0, 0), R=(.55, .75, 3.6), pr=(1.6, -1.4, -2), **S)
    R.pose(7.18, hips=(0, 0, .04, 6, 0, 0), chest=(16, 0, 0), head=(14, 0, 0), R=(1.62, .05, 6.15), fr=(.52, -.3, .05, -34, -10), fl=(-.52, -.3, .05, -34, 10), body=(0, 0, .5, 0, 0, 0), pr=(1.6, -1, -1)) # YES
    hop(R, 7.34, .30, .80, R=(1.55, .1, 6.2), L=(-1.1, .55, 4.3), chest=(4, -7, 12), hips=(0, 0, .02, 2, -4, 6))
    hop(R, 7.66, .30, .80, R=(1.1, .55, 4.3), L=(-1.55, .1, 6.2), chest=(4, 7, -12), hips=(0, 0, .02, 2, 4, -6))
    flip(R, 7.98, .60, 2.9)
    def after(t, d, z, base, yaw=0, **air): # a hop counted from a whole turn
        R.pose(t, hips=(0, 0, -.46, -6, 0, 0), chest=(-10, 0, 0), head=(4, 0, 0), R=(1.2, -.2, 3.0), body=(0, 0, 0, base, 0, yaw), pr=(1.2, -2, -1))
        a = dict(hips=(0, 0, .02, 2, 0, 0), chest=(5, 0, 0), head=(6, 0, 0), R=UP, fr=(.62, -.25, .15, -28, -16), fl=(-.62, -.25, .15, -28, 16), pr=(1.6, -1, -1)); a.update(air); R.pose(t + d * .5, body=(0, 0, z, base, 0, yaw), **a)
    after(8.60, .30, .85, 360, fr=(.95, -.05, .35, -20, -24), fl=(-.95, -.05, .35, -20, 24)) # a star jump
    after(8.92, .30, .85, 360, R=(.45, .35, 6.45), fr=(.40, -.95, .75, -70, 0), fl=(-.40, -.95, .75, -70, 0)) # heels up behind
    # forwards: back to 0, towards the hole
    t, d, z = 9.24, .60, 2.9
    R.pose(t, hips=(0, 0, -.62, -10, 0, 0), chest=(-16, 0, 0), head=(12, 0, 0), R=(1.0, .2, 5.8), body=(0, 0, 0, 360, 0, 0), pr=(1.6, -1, -1))
    R.pose(t + d * .16, hips=(0, 0, .02, -6, 0, 0), chest=(-10, 0, 0), head=(-6, 0, 0), R=(.8, .9, 5.2), fr=(.42, 0, .04, -34, 0), fl=(-.42, 0, .04, -34, 0), body=(0, 0, z * .42, 340, 0, 0), pr=(1.6, -1, -1))
    for k, h in ((.36, .88), (.50, 1), (.66, .90)):
        R.pose(t + d * k, hips=(0, 0, 0, -14, 0, 0), chest=(-34, 0, 0), head=(-20, 0, 0), R=SHIN, fr=TUCKR, fl=TUCKL, body=(0, 0, z * h, 340 * (1 - (k - .16) / .68), 0, 0), pr=(1.8, -1, -.5))
    R.pose(t + d * .84, hips=(0, 0, 0, 0, 0, 0), chest=(-6, 0, 0), head=(4, 0, 0), R=(1.7, .5, 4.6), fr=(.48, .1, .1, -10, -6), fl=(-.48, .1, .1, -10, 6), body=(0, 0, z * .45, 0, 0, 0), pr=(1, -2, -1))
    hop(R, 9.86, .30, .9, R=(1.3, .1, 6.35), fr=(.50, .35, .55, 20, -10), fl=(-.50, .35, .55, 20, 10), chest=(-4, 0, 0))
    # the last one: higher, backwards, with a whole twist
    t, d, z = 10.18, .76, 4.1
    R.pose(t, hips=(0, 0, -.78, -12, 0, 0), chest=(-20, 0, 0), head=(14, 0, 0), R=(1.1, -.9, 2.8), pr=(1, -2, -1))
    R.pose(t + d * .14, hips=(0, 0, .05, 4, 0, 0), chest=(8, 0, 0), head=(6, 0, 0), R=(.8, .3, 6.4), fr=(.36, 0, .04, -36, 0), fl=(-.36, 0, .04, -36, 0), body=(0, 0, z * .40, 14, 0, 0), pr=(1.6, -1, -1))
    for k, h in ((.32, .84), (.48, 1), (.64, .92)):
        u = (k - .14) / .68; R.pose(t + d * k, hips=(0, 0, 0, 0, 0, 0), chest=(-4, 0, 0), head=(0, 0, -8), R=(.30, .62, 4.3), fr=(.22, 0, .25, -38, 0), fl=(-.22, 0, .25, -38, 0), body=(0, 0, z * h, 14 + 346 * u, 0, 360 * u), pr=(1.8, -.6, -1))
    R.pose(t + d * .82, hips=(0, 0, 0, 0, 0, 0), chest=(-6, 0, 0), head=(4, 0, 0), R=(1.7, .5, 4.8), fr=(.52, .1, .1, -10, -8), fl=(-.52, .1, .1, -10, 8), body=(0, 0, z * .48, 360, 0, 360), pr=(1, -2, -1))
    F = dict(fr=(.80, 0, 0, 0, -22), fl=(-.80, 0, 0, 0, 22)); B = (0, 0, 0, 360, 0, 360)
    R.pose(10.94, hips=(0, 0, -.92, -10, 0, 0), chest=(-20, 0, 0), head=(18, 0, 0), R=(1.45, .9, 2.4), body=B, pr=(1, -2, -1), **F)
    R.pose(11.14, hips=(0, 0, -.06, 5, 0, 0), chest=(14, 0, 0), head=(10, 0, 0), R=(1.60, .08, 6.2), body=(0, 0, .05, 360, 0, 360), pr=(1.6, -1, -1), **F)
    R.pose(11.4, hips=(0, 0, -.20, 4, 0, 0), chest=(12, 0, 0), head=(8, 0, 0), R=(1.60, .14, 6.1), body=B, pr=(1.6, -1, -1), **F); R.bake('FindOneOfAKind', 11.4, False, 'free')
    # ------------------------------------------------ what the last pose breathes like while the card is read (3 s, loops)
    R.begin()
    for t, z, r in ((0, 0, 0), (.75, .035, 1.2), (1.5, 0, 0), (2.25, -.03, -1), (3, 0, 0)):
        R.pose(t, hips=(0, 0, -.14 + z, 2, 0, 2), chest=(6 + r, -2, 4), head=(3 - r, 0, -4), R=(.90, -.06, 3.12 + z), pr=(2.6, -.3, .6), fr=(.56, -.03, 0, 0, -16), fl=(-.54, .05, 0, 0, 14))
    R.bake('FindProud', 3, True, 'free')
    return R
if __name__ == '__main__':
    R = make(); anim.OUT = HERE + '/out/'; p = HERE + '/out/FindClips.luau'; R.export(p); s = open(p).read().split('\n')
    s[0] = '-- FindClips: the five celebrations of somebody who digs up an artifact, baked from the Actions in FindAnims.blend (findanim.py, 2027-01-01). No Roblox emotes.'
    s[1] = '-- Each frame: for every joint in `joints` its turn as a rotation vector (x 10000), then how far the hips move (studs). Read by Shared.ClipReader.'
    open(p, 'w').write('\n'.join(s)); print({k: len(c['frames']) for k, c in R.clips.items()}, os.path.getsize(p))
    bpy.ops.wm.save_as_mainfile(filepath=HERE + '/out/FindAnims.blend', compress=True)
