import sys; sys.path.insert(0,"/home/claude/gear")
from common import *
import numpy as np, json
from mathutils import noise
OUT="/mnt/user-data/outputs/GD_World/"
reset()
M={n:bpy.data.materials.new(n) for n in("Roof","Wall","Kilim","Wood","Stone","Blocks","Gold","Iron","Rope")}
R=random.Random(5)
def setuv(o,fn):
    uv=o.data.uv_layers.active
    for p in o.data.polygons:
        for li in p.loop_indices: uv.data[li].uv=fn(o.data.vertices[o.data.loops[li].vertex_index].co,p.normal)
def boxuv(o,tile,off=(0,0)):
    def f(c,n):
        a=[abs(k) for k in n]; i=a.index(max(a))
        return ((c.y,c.z),(c.x,c.z),(c.x,c.y))[i][0]/tile+off[0],((c.y,c.z),(c.x,c.z),(c.x,c.y))[i][1]/tile+off[1]
    o.data.update(); setuv(o,f)
def fin(name,objs,smooth=None):
    o=join(name,objs) if isinstance(objs,list) else objs; o.name=o.data.name=name
    if smooth is not None:
        for p in o.data.polygons: p.use_smooth=smooth
    return o
# ================= TENT  (front = -Y here, becomes +Z in Roblox) =================
W,D=46.,31.; HX,HY=W/2,D/2; PEAK=27.; YC=0.
kings=[(-9.5,1.5),(9.5,1.5)]
def eave(u,v): # height of the edge: front is lifted, corners pulled down a little
    front=max(0,-v); return 11.2+3.6*front**1.5
def roofh(u,v):
    x,y=u*HX,v*HY
    e=max(abs(u),abs(v)); r=(abs(u)**3.2+abs(v)**3.2)**(1/3.2)
    ds=[math.hypot((x-a)/HX*1.55,(y-b)/HY*1.05) for a,b in kings]
    k=min(ds); s=-math.log(sum(math.exp(-9*d) for d in ds))/9; s=max(s,0)
    t=max(0,1-min(1,s/ (s+max(1e-4,(1-e))*1.35) )) if e<1 else 0   # 1 at the poles, 0 at the edge
    h=eave(u,v)+(PEAK-eave(u,v))*(t**1.55)*1.0
    # cloth sags between the guy points along the edge
    ph=(u if abs(v)>=abs(u) else v); n=3 if abs(v)>=abs(u) else 2
    h-=.75*(math.sin(math.pi*(ph+1)*n/2)**2)*max(0,1-(1-e)*5)
    h+=.10*noise.noise(Vector((x*.35,y*.35,3)))
    return h
def edgept(u,v):
    e=max(abs(u),abs(v)); pull=max(0,e-.8)/.2; ph=(u if abs(v)>=abs(u) else v); n=3 if abs(v)>=abs(u) else 2
    s=1-.022*pull*math.sin(math.pi*(ph+1)*n/2)**2; return Vector((u*HX*s,v*HY*s,roofh(u,v)))
roof=grid("Tent_Roof",lambda a,b:edgept(a*2-1,b*2-1),56,40,M["Roof"])
roof.data.update()
# valance all round, scalloped, with a gold ball on each point
val=[];balls=[]
def per(t):
    t=(t%1)*4; i=int(t); f=t-i; return [(f*2-1,-1),(1,f*2-1),(1-f*2,1),(-1,1-f*2)][i]
sc=64; seg=6; vs=[];fs=[];uvs=[]
for i in range(sc*seg+1):
    u,v=per(i/(sc*seg)); p=edgept(u,v); n=Vector((u if abs(u)>=abs(v) else 0,v if abs(v)>abs(u) else 0,0)).normalized()
    q=(i%seg)/seg; dep=1.05+.85*math.sin(math.pi*q)**.7; w=.10*math.sin(i*1.3)
    vs+= [p+n*.03+Vector((0,0,.05)),p+n*(.16+w)-Vector((0,0,dep*.5)),p+n*(.10-w*.5)-Vector((0,0,dep))]
    if i%seg==seg//2: balls.append(p+n*(.10-w*.5)-Vector((0,0,dep+.12)))
for i in range(sc*seg):
    for k in range(2):
        a=i*3+k; fs.append((a,a+1,a+4,a+3)); 
        U0,U1=i/(seg*8),(i+1)/(seg*8); va,vb=[(1,.965),(.965,.90)][k]; f=lambda V:(1-V)
        uvs.append(((U0,1-(.905+.0275*k)),(U0,1-(.905+.0275*(k+1))),(U1,1-(.905+.0275*(k+1))),(U1,1-(.905+.0275*k))))
valo=obj_from("Tent_Valance",vs,fs,uvs,M["Wall"])
gold=[ball("b",.13,p,M["Gold"],6) for p in balls]
# walls: back and sides, folded cloth from eave to sand; open at the front corners
def wall(name,a,b,n=60,lo=0.0,folds=11,cut=None):
    A,B=Vector(a),Vector(b); L=(B-A).length; nn=Vector(((B-A).y,-(B-A).x,0)).normalized()
    def f(t,s):
        p=A.lerp(B,t); u,v=p.x/HX,p.y/HY; top=roofh(max(-1,min(1,u)),max(-1,min(1,v)))-.12
        bot=lo+.08*math.sin(t*40); z=top*(1-s)+bot*s; am=(.18+.42*s)*(1-.5*(s>.98))
        q=math.sin(t*folds*2*pi)+.4*math.sin(t*folds*4.6*pi+1); return Vector((p.x,p.y,0))-nn*(am*q-.25*s)+Vector((0,0,z))
    o=grid(name,f,n,10,M["Wall"],scale=(L/22,1)); 
    uv=o.data.uv_layers[0]
    for l in uv.data: l.uv.y=1-l.uv.y
    return o
k=.965
walls=[wall("w",(HX*k,HY*k,0),(-HX*k,HY*k,0),n=110,folds=17),wall("w",(-HX*k,HY*k,0),(-HX*k,-HY*.30,0),n=60,folds=9),wall("w",(HX*k,-HY*.30,0),(HX*k,HY*k,0),n=60,folds=9)]
# gathered curtains at the open front corners
def curtain(sx):
    def f(a,t):
        ang=a*2*pi; z=(roofh(sx*.95,-.93)-.2)*(1-t); tie=1-math.exp(-((t-.55)/.13)**2)*.62; r=(1.15-.25*t+.35*t*t)*tie*(1+.16*math.sin(ang*7)); return Vector((sx*HX*.95+cos(ang)*r*.8-sx*.3*(1-tie),-HY*.93+sin(ang)*r*.8,z))
    return grid("cur",f,42,16,M["Wall"],closed_u=True,scale=(.35,1))
cur=[curtain(-1),curtain(1)]
for c in cur:
    for l in c.data.uv_layers[0].data: l.uv.y=1-l.uv.y
wallo=fin("Tent_Walls",walls+cur)
for sx in(-1,1): gold.append(recalc(grid("tie",lambda u,v,sx=sx:Vector((sx*HX*.95+cos(u*2*pi)*(.50+.12*cos(v*2*pi)),-HY*.93+sin(u*2*pi)*(.50+.12*cos(v*2*pi)),(roofh(sx*.95,-.93)-.2)*.45+.16*sin(v*2*pi))),14,6,M["Gold"],closed_u=True,closed_v=True)))
# poles
def pole(x,y,h,r,lean=(0,0)):
    pr=[(0,0),(r*1.9,0),(r*2.0,.25),(r*1.75,.55),(r*1.15,.75),(r*1.35,1.05),(r*1.0,1.35),(r*.95,h*.33),(r*1.12,h*.33+.15),(r*1.12,h*.33+.45),(r*.92,h*.33+.6),(r*.86,h*.66),(r*1.05,h*.66+.15),(r*.84,h*.66+.35),(r*.78,h-.8),(r*1.2,h-.5),(r*1.3,h-.15),(0,h)]
    o=lathe("p",pr,12,M["Wood"],Matrix.Translation((x,y,0))); setuv(o,lambda c,n:((c.z)/7,(math.atan2(c.y-y,c.x-x)*r*1.2)/7)); 
    for i,zz in((r*1.18,h*.33+.30),(r*1.1,h*.66+.18)): gold.append(lathe("g",[(i,-.11),(i+.07,0),(i,.11)],12,M["Gold"],Matrix.Translation((x,y,zz))))
    return o
poles=[pole(a,b,PEAK-.1,.46) for a,b in kings]
for u,v in((-.95,-.93),(-.33,-.95),(.33,-.95),(.95,-.93),(-.95,.94),(0,.94),(.95,.94)): poles.append(pole(u*HX,v*HY,roofh(u,v)-.02,.34))
poleo=fin("Tent_Poles",poles)
for a,b in kings: gold.append(lathe("fin",[(0,0),(.55,0),(.6,.12),(.35,.3),(.3,.5),(.62,.85),(.70,1.15),(.5,1.5),(.2,1.75),(.14,2.0),(.26,2.15),(.12,2.35),(.05,2.9),(0,3.0)],12,M["Gold"],Matrix.Translation((a,b,PEAK-.25))))
# guy ropes and pegs
ropes=[];pegs=[]
def rope(a,b,r=.07):
    a,b=Vector(a),Vector(b); f=frame_of(a,b-a); L=(b-a).length
    o=grid("r",lambda u,v:f@Vector((cos(u*2*pi)*r,sin(u*2*pi)*r,v*L))-Vector((0,0,.5*sin(v*pi))),5,8,M["Rope"],closed_u=True); ropes.append(recalc(o))
for u,v,dx,dy in((-1,-1,-5,-4.5),(1,-1,5,-4.5),(-1,-.33,-6,0),(1,-.33,6,0),(-1,.33,-6,0),(1,.33,6,0),(-1,1,-5,4.5),(1,1,5,4.5),(-.33,1,0,6),(.33,1,0,6)):
    p=edgept(u,v); q=Vector((p.x+dx,p.y+dy,.35)); rope(p,q); pegs.append(box("peg",(.28,.28,1.6),q+Vector((0,0,-.1)),M["Wood"],rot=Matrix.Rotation(math.radians(18)*(1 if dx>=0 else -1),3,'Y'),bevel=.04))
for p in pegs: boxuv(p,7)
fin("Tent_Ropes",ropes); fin("Tent_Pegs",pegs); fin("Tent_Gold",gold)
rug=grid("Tent_Rug",lambda a,b:Vector(((a*2-1)*13.5+.12*sin(b*31),(b*2-1)*10+.10*sin(a*37),.06+.05*noise.noise(Vector((a*7,b*7,0)))+.02)),24,18,M["Kilim"]); 
rug2=grid("Tent_RugSmall",lambda a,b:Vector(((a*2-1)*4.2+.06*sin(b*21),(b*2-1)*3+.06*sin(a*27),.05+.03*noise.noise(Vector((a*5,b*5,3))))),12,10,M["Kilim"]); rug2.data.transform(Matrix.Translation((0,-60,0)))
# ================= worn planks and beams =================
def rough(name,size,mat,tile,seed,cuts=(2,2,2),amp=.05,bev=.04,chew=0,chips=0,smooth=False,swirl=1.):
    rr=random.Random(seed); bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=size,verts=bm.verts)
    for ax,c in enumerate(cuts):
        for i in range(1,c+1):
            co=Vector((0,0,0)); co[ax]=(i/(c+1)-.5)*size[ax]; no=Vector((0,0,0)); no[ax]=1
            bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=co,plane_no=no)
    for _ in range(chips):
        c=Vector([rr.choice((-1,1))*s/2 for s in size]); n=Vector([x/s for x,s in zip(c,size)]).normalized()+Vector([rr.uniform(-.35,.35) for _ in range(3)]); n.normalize(); d=min(size)*rr.uniform(.12,.42)
        g=bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=c-n*d,plane_no=n,clear_outer=True); ed=[e for e in g['geom_cut'] if isinstance(e,bmesh.types.BMEdge)]
        if ed: bmesh.ops.holes_fill(bm,edges=ed,sides=0)
    if bev: 
        sh=[e for e in bm.edges if len(e.link_faces)==2 and e.calc_face_angle(0)>.5]
        bmesh.ops.bevel(bm,geom=sh,offset=bev,segments=1,affect='EDGES',profile=.5)
    of=Vector((seed*7.3,seed*3.1,seed*1.7))
    for v in bm.verts:
        q=v.co*(.55*swirl)+of; v.co+=Vector((noise.noise(q),noise.noise(q+Vector((9,0,0))),noise.noise(q+Vector((0,9,0)))))*amp
        if chew and abs(v.co.x)>size[0]*.5-.35: v.co.x-=math.copysign(abs(noise.noise(Vector((v.co.y*2.6,v.co.z*3,seed*5.))))*chew,v.co.x)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if bm.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)  # recalc can turn a whole stone inside out
    bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4])
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.uv_layers.new(name="w"); me.materials.append(mat); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=smooth
    boxuv(o,tile,(rr.random(),rr.random())); return o
lay=[0]
def park(o,gap=30): lay[0]+=gap; o.data.transform(Matrix.Translation((lay[0],-120,0))); return o
for i in range(5): park(rough(f"Plank_{i+1}",(16.3,1.04,.46),M["Wood"],7,20+i,cuts=(7,2,0),amp=.075,bev=.05,chew=.9))
for i in range(2): park(rough(f"PlankHalf_{i+1}",(7.5,1.04,.46),M["Wood"],7,40+i,cuts=(5,3,0),amp=.08,bev=.05,chew=2.6))
for i in range(2): park(rough(f"RailPost_{i+1}",(4.2,.95,.95),M["Wood"],7,50+i,cuts=(5,1,1),amp=.09,bev=.10,chew=.3))
# ================= stone rubble and broken bits =================
for i,(s,c) in enumerate((((4.4,2.6,2.4),4),((3.0,2.8,2.0),5),((2.2,1.7,1.5),4),((5.6,2.4,2.8),6))): park(rough(f"Rubble_{i+1}",s,M["Stone"],12,60+i,cuts=(3,2,2),amp=.20,bev=.13,chips=c,swirl=1.3))
def drum(name,r,h,seed,flutes=16,brk=.35):
    rr=random.Random(seed); bm=bmesh.new(); prof=[]
    n=flutes*4; rows=6; V=[]
    for j in range(rows+1):
        z=h*j/rows; ring=[]
        for i in range(n):
            a=i/n*2*pi; q=r*(1-.055*(.5-.5*cos(a*flutes))**.6)*(1+.02*sin(j)); top=(brk*h*(.5+.5*noise.noise(Vector((cos(a)*1.3,sin(a)*1.3,seed)))+.35*cos(a+seed))) if j==rows else 0
            ring.append(bm.verts.new((cos(a)*q,sin(a)*q,z-top*(j/rows))))
        V.append(ring)
    for j in range(rows):
        for i in range(n): bm.faces.new((V[j][i],V[j][(i+1)%n],V[j+1][(i+1)%n],V[j+1][i]))
    ct=bm.verts.new((0,0,h*(1-brk*.75))); cb=bm.verts.new((0,0,0))
    for i in range(n): bm.faces.new((V[-1][i],V[-1][(i+1)%n],ct)); bm.faces.new((V[0][(i+1)%n],V[0][i],cb))
    for v in bm.verts: v.co+=Vector([noise.noise(v.co*.9+Vector((seed,k*5,0))) for k in range(3)])*.09*r/2
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.uv_layers.new(name="w"); me.materials.append(M["Stone"]); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    def f(c,nm):
        if abs(nm.z)>.6: return (c.x/12,c.y/12)
        return ((math.atan2(c.y,c.x)*r)/12,c.z/12)
    setuv(o,f)
    for p in me.polygons: 
        us=[me.uv_layers[0].data[l].uv.x for l in p.loop_indices]
        if abs(p.normal.z)<=.6 and max(us)-min(us)>r*pi/12:
            for l in p.loop_indices:
                if me.uv_layers[0].data[l].uv.x<0: me.uv_layers[0].data[l].uv.x+=2*pi*r/12
    return o
park(drum("ColumnStump",2.0,7,3)); park(drum("ColumnDrum",2.0,5.2,8,brk=.10)); park(drum("ColumnLong",2.0,13,14,brk=.16))
# a piece of wall that has crumbled: stepped blocks, for the tops of walls
def crest(name,cols,seed):
    rr=random.Random(seed); parts=[]; x=-sum(cols)/2*0; X=-len(cols)*1.9
    for i,k in enumerate(cols):
        for j in range(k): 
            o=rough("c",(3.7+rr.uniform(-.2,.2),2.8+rr.uniform(-.25,.15),2.15),M["Blocks"],16,seed*10+i*4+j,cuts=(2,1,1),amp=.16,bev=.14,chips=(2 if j==k-1 else 0)); o.data.transform(Matrix.Rotation(rr.uniform(-.05,.05)*(2 if j==k-1 else 1),4,'Z')); o.data.transform(Matrix.Translation((X+i*3.8+(1.9 if j%2 else 0)*.5+rr.uniform(-.1,.1),rr.uniform(-.12,.12),1.05+j*2.12))); parts.append(o)
    return fin(name,parts)
park(crest("WallCrest_1",[3,2,1,1],4),40); park(crest("WallCrest_2",[1,3,2,0+1,2],9),40)
# rim of a desert spring: big worn stones half sunk in the sand, one low side to drink from
ring=[]
for i in range(15):
    a=i/15*2*pi; low=max(0,cos(a-1.2)); s=(2.9+R.uniform(-.5,.7),1.9+R.uniform(-.3,.5),(2.6-1.5*low)+R.uniform(-.3,.6)); o=rough("s",s,M["Stone"],12,200+i,cuts=(2,2,2),amp=.30,bev=.22,chips=3,smooth=False,swirl=1.4)
    rad=7.0+R.uniform(-.15,.35); o.data.transform(Matrix.Translation((cos(a)*rad,sin(a)*rad,s[2]*.28))@Matrix.Rotation(a+pi/2+R.uniform(-.16,.16),4,'Z')@Matrix.Rotation(R.uniform(-.14,.14),4,'X')); ring.append(o)
park(fin("SpringRim",ring),45)
# iron bars: a 7 x 10 panel, and a door
def bars(name,w,h,door=False):
    P=[]
    def bar(a,b,r=.14): 
        a,b=Vector(a),Vector(b); f=frame_of(a,b-a); L=(b-a).length; P.append(recalc(grid("b",lambda u,v:f@Vector((cos(u*2*pi)*r*(1+.12*sin(v*23+L)),sin(u*2*pi)*r,v*L)),6,5,M["Iron"],closed_u=True)))
    n=int(w/1.05)
    for i in range(n+1): x=-w/2+i*w/n; bar((x,0,0),(x,0,h),.13)
    for z in(.5,h*.52,h-.5): P.append(box("f",(w+.3,.42,.30),Vector((0,0,z)),M["Iron"],bevel=.05))
    if door:
        for x in(-w/2,w/2): P.append(box("f",(.42,.46,h),Vector((x,0,h/2)),M["Iron"],bevel=.06))
        P.append(box("lock",(1.1,.7,1.3),Vector((w/2-.7,0,h*.48)),M["Iron"],bevel=.1))
    o=fin(name,P); boxuv(o,4); return o
park(bars("Bars",7.,10.)); park(bars("BarsDoor",4.4,8.6,True))
# palm-frond mat / straw heap for the cells
st=[]
for i in range(150):
    a,r=R.uniform(0,6.28),R.uniform(0,1)**.6; L=R.uniform(1,2.4); p=Vector((cos(a)*r*3,sin(a)*r*1.9,.12+.35*(1-r)*R.random())); d=Vector((cos(a*3+i),sin(a*3+i),R.uniform(-.12,.12))); s=Vector((-d.y,d.x,0))*.07
    v=[p-d*L/2-s,p-d*L/2+s,p+d*L/2+s*.4,p+d*L/2-s*.4]; st.append(obj_from("st",v,[(0,1,2,3)],[((.1,.1),(.1,.2),(.6,.2),(.6,.1))],M["Rope"]))
park(fin("Straw",st))
info={}
for o in bpy.context.scene.objects:
    vs=np.array([v.co for v in o.data.vertices]); lo,hi=vs.min(0),vs.max(0); c=(lo+hi)/2
    info[o.name]=dict(c=[float(c[0]),float(c[2]),float(-c[1])],s=[float(hi[0]-lo[0]),float(hi[2]-lo[2]),float(hi[1]-lo[1])],t=tris(o),m=o.data.materials[0].name)
    while len(o.data.uv_layers)>1: o.data.uv_layers.remove(o.data.uv_layers[-1])
json.dump(info,open("out/kit.json","w"))
for k_,v in info.items(): print(k_,[round(x,1) for x in v['s']],v['t'],v['m'])
bpy.ops.wm.save_as_mainfile(filepath="/home/claude/world/out/GD_World_Kit.blend")
bpy.ops.export_scene.gltf(filepath=OUT+"GD_World_Kit.glb",export_format='GLB',export_yup=True,export_apply=True,export_materials='EXPORT')
