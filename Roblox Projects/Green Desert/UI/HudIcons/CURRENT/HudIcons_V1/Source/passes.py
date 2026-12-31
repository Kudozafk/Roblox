# the shop pictures of the passes that had none: a brass camel, a winged boot, a lucky clover. Same kit as the other HUD icons.
import sys; sys.path.insert(0,'/home/claude/icons')
import bpy; from kit import *; import icons
from mathutils import Vector
C=[(-1.95,0),(-1.70,0),(-1.62,1.0),(-1.50,1.55),(-1.05,1.72),(-.55,1.62),(-.1,1.60),(.35,1.55),(.42,.95),(.40,0),(.66,0),(.74,.95),(.86,1.60),(1.12,1.85),(1.38,2.05),(1.62,2.45),(1.72,2.95),(1.95,2.98),(2.32,2.84),(2.46,2.92),(2.44,3.12),(2.18,3.30),(1.90,3.42),(1.80,3.58),(1.66,3.42),(1.45,3.30),(1.32,2.95),(1.18,2.62),(.92,2.52),(.62,2.62),(.30,2.98),(-.05,3.30),(-.42,3.30),(-.78,2.98),(-1.12,2.70),(-1.55,2.52),(-1.86,2.15),(-2.12,1.70),(-2.30,1.12),(-2.12,1.08),(-1.98,1.42),(-1.88,1.30)]
def Camel(M):
    poly(M['terra'],[(x*.5,z*.5-.95) for x,z in C],.52,bev=.1,seg=4)
    poly(M['teal'],[(-.62,.30),(-.42,.70),(-.16,.80),(.10,.70),(.30,.36),(.12,.02),(-.44,.02)],.62,bev=.07)
    poly(M['gold'],[(-.66,.26),(.34,.32),(.34,.22),(-.66,.16)],.68,bev=.03); ball(M['gold'],.13,(-.16,-.33,.42),(1,.5,1)); tor(M['gold'],.13,.035,(.80,-.02,.47),(20,90,0)); ball(M['dark'],.045,(.98,-.27,.62))
    for x in(-.9,.27): box(M['gold'],(.2,.58,.09),(x,0,-.62),bev=.03)
def Boot(M):
    poly(M['leather'],[(-.62,1.0),(-.66,-.35),(-.62,-.72),(.98,-.72),(1.04,-.42),(.80,-.12),(.32,.10),(.14,.38),(.16,1.0)],.74,bev=.16,seg=5)
    poly(M['dkbrass'],[(-.72,-.70),(-.72,-.95),(1.08,-.95),(1.10,-.70)],.86,bev=.06)
    for z in(.86,.55): poly(M['cloth'],[(-.72,z),(-.70,z+.22),(.24,z+.20),(.24,z-.02)],.86,(0,0,0),(0,3,0),.07)
    for i,(x,z) in enumerate(((.22,.18),(.44,.06),(.66,-.05))): box(M['gold'],(.09,.84,.30),(x,0,z-.05),(0,-28,0),.03)
    for k,(L,a) in enumerate(((1.05,62),(.9,82),(.7,103))):
        o=poly(M['gold'],[(-.02,0),(.17,.3*L),(.13,.72*L),(0,L),(-.15,.62*L),(-.14,.22*L)],.12,(-.38,-.44+.03*k,.02-.16*k),(0,-a,0),.04); 
        o=poly(M['white'],[(-.0,.08),(.10,.32*L),(.07,.68*L),(0,.86*L),(-.08,.58*L),(-.08,.26*L)],.12,(-.38,-.50+.03*k,.02-.16*k),(0,-a,0),.03)
def Clover(M):
    def heart(s): 
        P=[]
        for i in range(40):
            t=2*pi*i/40; P.append((s*.0585*16*math.sin(t)**3*1.0, s*.0585*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))+s*1.02))
        return P
    tube(M['leafD'],[(.05,.04,-.05),(.16,.05,-.5),(.42,.05,-1.05)],.085)
    for k in range(4):
        a=45+90*k; poly(M['dkbrass'],heart(.60),.16,(0,.05,.18),(0,a,0),.05); poly(M['leaf'],heart(.52),.24,(math.sin(math.radians(a))*.06,-.02,.18+math.cos(math.radians(a))*.06),(0,a,0),.07); poly(M['leafD'],[(-.03,.12),(.03,.12),(.012,.72),(-.012,.72)],.05,(0,-.15,.18),(0,a,0),.01)
    disc(M['gold'],.27,.16,(0,-.17,.18),.05); icons.sunface(M,.24,-.27,'bolt')
V=dict(Camel=(-18,10),Boot=(-20,14),Clover=(-14,12))
for k,f in dict(Camel=Camel,Boot=Boot,Clover=Clover).items():
    co=setup(560,48); f(mats()); frame(co,*V[k]); bpy.context.scene.render.filepath=f'/home/claude/icons/out/{k}.png'; bpy.ops.render.render(write_still=True); print('OK',k,flush=True)
