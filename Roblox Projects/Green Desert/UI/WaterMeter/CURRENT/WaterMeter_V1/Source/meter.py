import sys; sys.path.insert(0,'/home/claude/icons')
from kit import *
import bpy
res,spp=int(sys.argv[1]),int(sys.argv[2]); co=setup(res,spp); M=mats()
R=1.0
# the brass ring that holds the glass, a collar and a cork, a cord, and palm leaves at its foot
tor(M['gold'],R,.115,(0,0,0),(90,0,0),n=96); tor(M['brass'],R,.05,(0,-.115,0),(90,0,0),n=96)
for a in (0,90,180,270):
    if a==90: continue
    t=math.radians(a-0); ball(M['dkbrass'],.07,(R*math.cos(t),-.12,R*math.sin(t)))
lathe(M['gold'],[(0,-.12),(.42,-.12),(.46,-.04),(.40,.03),(.33,.05),(.33,.2),(.40,.24),(.42,.31),(.36,.36),(0,.36)],(0,0,R+.06)); lathe(M['wood'],[(0,0),(.25,0),(.29,.22),(.24,.28),(0,.3)],(0,0,R+.38))
gem(M['teal'],.13,.16,(0,-.43,R+.1),(84,0,0),6)
for x,z,L,W,r,m in ((-.1,-1.16,.92,.2,-74,'leaf'),(.1,-1.16,.92,.2,74,'leaf'),(-.1,-1.2,.72,.17,-98,'leafD'),(.1,-1.2,.72,.17,98,'leafD')): leafshape(M[m],L,W,(x,-.2 if m=='leaf' else -.1,z),(0,r,0),.1,.07)
ball(M['gold'],.15,(0,-.3,-1.16)); ball(M['teal'],.085,(0,-.42,-1.16),(1,.6,1))
bpy.context.view_layer.update()
import mathutils
d=mathutils.Vector((0,-1,0)); co.rotation_euler=(math.radians(90),0,0); co.location=(0,-12,.12); co.data.ortho_scale=3.3 # flat on: the glass stays a true circle
bpy.context.scene.render.resolution_x=int(res*.84); bpy.context.scene.render.resolution_y=res
bpy.context.scene.render.filepath='/home/claude/icons/meter_front.png'; bpy.ops.render.render(write_still=True)
