import sys; sys.path.insert(0,"/home/claude/gear")
from common import *
import numpy as np, json
reset(); M={n:bpy.data.materials.new(n) for n in("Wall","Gold","Gem","Feather")}
P={2.4:"0 0 0 0 0 0 0 0 1.41 1.39 1.37 1.33 1.38 1.48 0.82 0.91 1.01 0.86 0.75 0.57 0.48 0.45 0.44 0.47",2.2:"0.79 0.78 0.82 0.86 1.06 1.18 1.12 0.99 1.55 1.52 1.49 1.49 1.56 1.65 1.09 1.22 1.32 1.18 0.98 0.92 0.84 0.71 0.73 0.74",2.0:"0.87 0.95 0.94 0.95 1.22 1.33 1.24 1.07 1.66 1.65 1.58 1.59 1.67 1.79 1.25 1.34 1.47 1.34 1.10 1.05 0.98 0.89 0.86 0.84",1.8:"0.95 1.03 0.98 0.98 1.34 1.47 1.35 1.13 1.54 1.28 1.39 1.40 1.47 1.62 1.34 1.43 1.61 1.47 1.18 1.14 1.09 0.93 0.91 0.91",1.6:"1.02 1.09 1.02 1.00 1.48 1.61 1.45 1.18 1.24 1.22 1.19 1.21 1.24 1.30 1.31 1.52 1.76 1.60 1.21 1.19 1.17 1.01 0.95 0.95",1.4:"1.11 1.13 1.09 1.12 1.62 1.75 1.56 1.12 1.15 1.15 1.14 1.15 1.20 1.24 1.27 1.63 1.91 1.74 1.18 1.19 1.23 1.15 1.06 1.07",1.2:"1.17 1.15 1.11 1.12 1.75 1.90 1.65 1.14 1.17 1.17 1.16 1.17 1.22 1.26 1.29 1.73 2.06 1.87 1.21 1.22 1.27 1.27 1.19 1.20",1.0:"1.22 1.18 1.10 1.08 1.90 2.05 1.75 1.18 1.20 1.20 1.19 1.21 1.26 1.30 1.32 1.83 2.21 2.01 1.23 1.26 1.31 1.32 1.34 1.30",.8:"1.26 1.26 1.24 1.24 2.05 2.20 1.85 1.33 1.35 1.36 1.36 1.38 1.41 1.45 1.45 1.92 2.33 2.16 1.39 1.38 1.35 1.35 1.44 1.36",.6:"1.26 1.27 1.26 1.26 1.67 1.63 1.96 1.34 1.37 1.37 1.37 1.39 1.43 1.46 1.47 2.03 1.75 1.61 1.41 1.39 1.36 1.37 1.45 1.37"}
Y=sorted(P); A=np.array([[float(q) for q in P[y].split()] for y in Y])
# the head cloth hanging down the back goes over the shawl: only follow the body there
for i,y in enumerate(Y):
    if y>=1.7: A[i,8:14]=np.minimum(A[i,8:14],[1.18]*6)
A=np.maximum(A,.62)
for _ in range(2): A=np.maximum(A,(np.roll(A,1,1)+np.roll(A,-1,1))/2*.97)
def rad(a,y):
    a=a%360/15; i=int(a); f=a-i; yy=np.clip(y,Y[0],Y[-1]); j=min(int(np.searchsorted(Y,yy,side='right'))-1,len(Y)-2); g=(yy-Y[j])/(Y[j+1]-Y[j])
    v=lambda J:A[J,i]*(1-f)+A[J,(i+1)%24]*f
    return v(j)*(1-g)+v(j+1)*g
def ang(d): d=abs((d+180)%360-180); return d
def shawl(u,t):
    a=u*360; fr=math.exp(-(ang(a)/26)**2); bk=math.exp(-(ang(a-180)/60)**2)
    top=2.26-.42*fr; bot=1.12-.50*fr-.42*bk+.05*sin(math.radians(a)*9); y=top+(bot-top)*t
    r=max(rad(a,y),rad(a,min(y+.25,2.3)))+.07+.07*t+ (.035+.05*t)*sin(math.radians(a)*17+t*1.5)*(.35+t)
    if t<.12: r-=.10*(1-t/.12)
    x=math.radians(a); return Vector((sin(x)*r,cos(x)*r,y))
s=grid("V_Shawl",shawl,120,12,M["Wall"],closed_u=True)
for p in s.data.polygons:
    for li in p.loop_indices:
        l=s.data.uv_layers[0].data[li]; l.uv=(l.uv.x*2.0,1-(.62+.345*l.uv.y))
R=[1.42,1.41,1.40,1.42,1.45,1.47,1.48,1.50,1.50,1.50,1.52,1.53,1.56,1.60,1.61,1.63,1.62,1.59,1.56,1.52,1.53,1.41,1.36,1.36]
def hem(u,t):
    a=u*24; i=int(a)%24; f=a-int(a); r=R[i]*(1-f)+R[(i+1)%24]*f; y=-1.16-.50*t; x=u*2*pi; k=.045+.05*t+.02*sin(x*22); 
    if t<.05: k=-.03
    return Vector((sin(x)*(r+k),cos(x)*(r+k),y))
h=grid("V_Hem",hem,96,5,M["Wall"],closed_u=True)
for p in h.data.polygons:
    for li in p.loop_indices: l=h.data.uv_layers[0].data[li]; l.uv=(l.uv.x*1.6,1-(.865+.10*l.uv.y))
g=[]; gem=[]
def tor(at,R_,r,n,ax): 
    f=frame_of(Vector(at),Vector(ax)); return recalc(grid("t",lambda u,v:f@Vector((cos(u*2*pi)*(R_+r*cos(v*2*pi)),sin(u*2*pi)*(R_+r*cos(v*2*pi)),r*sin(v*2*pi))),n,6,M["Gold"],closed_u=True,closed_v=True))
def stone(at,ax,r,d): 
    f=frame_of(Vector(at),Vector(ax)); return lathe("s",[(r,0),(r*.92,d*.5),(r*.55,d*.9),(0,d)],10,M["Gem"],f)
# clasp of the shawl, with a chain to each side
c=shawl(0,.62); g+=[lathe("c",[(0,-.05),(.27,-.05),(.29,.03),(.22,.10),(.0,.11)],16,M["Gold"],frame_of(c+Vector((0,.04,0)),Vector((0,1,.15)))),tor(c+Vector((0,.12,.01)),.215,.035,18,(0,1,.15))]; gem.append(stone(c+Vector((0,.13,.01)),(0,1,.15),.16,.11))
for sx in(-1,1):
    for k in range(9): 
        q=k/8; a=sx*(6+q*34); p=shawl((a%360)/360,.50-.12*q+.16*sin(q*pi)); g.append(ball("b",.045,p*1.0+Vector((sin(math.radians(a)),cos(math.radians(a)),0))*.05,M["Gold"],6))
torso_g=join("V_Clasp",g); tg=join("V_ClaspGem",gem)
# brooch and feather on the turban (head frame is the same space)
at=Vector((.04,1.17,4.32)); ax=Vector((0,1,.28)).normalized(); up=Vector((0,-.28,1)).normalized()
hg=[lathe("j",[(0,-.12),(.30,-.12),(.33,-.02),(.24,.08),(0,.09)],16,M["Gold"],frame_of(at,ax)),tor(at+ax*.07,.24,.04,18,ax)]
for k in range(8): b=k*pi/4; f=frame_of(at,ax); hg.append(ball("b",.055,f@Vector((cos(b)*.34,sin(b)*.34,.0)),M["Gold"],6))
hgem=[stone(at+ax*.08,ax,.18,.13)]
def feather(u,t,lean,L,w0):
    bend=t*t; c=at-ax*.03+up*(.12+t*L)-ax*(bend*.55)+Vector((lean*bend,0,0)); w=w0*(sin(pi*min(1,t*.93+.07)))**.75*(1+.10*sin(t*38)); return c+Vector((1,0,0))*(u*2-1)*w+ax*(-.05*(u*2-1)**2)
fe=[grid("f",lambda u,t:feather(u,t,.35,1.35,.20),4,14,M["Feather"]),grid("f",lambda u,t:feather(u,t,-.30,1.05,.16),4,14,M["Feather"])]
join("V_TurbanGold",hg); join("V_TurbanGem",hgem); join("V_Feather",fe)
info={}
for o in bpy.context.scene.objects:
    vs=np.array([v.co for v in o.data.vertices]); lo,hi=vs.min(0),vs.max(0); cc=(lo+hi)/2; info[o.name]=dict(c=[round(float(cc[0]),4),round(float(cc[2]),4),round(float(-cc[1]),4)],s=[round(float(x),3) for x in(hi-lo)],t=tris(o))
print(json.dumps(info))
bpy.ops.wm.save_as_mainfile(filepath="out/Villager_Gear.blend"); bpy.ops.export_scene.gltf(filepath="/mnt/user-data/outputs/GD_World/Villager_Gear.glb",export_format='GLB',export_yup=True)
