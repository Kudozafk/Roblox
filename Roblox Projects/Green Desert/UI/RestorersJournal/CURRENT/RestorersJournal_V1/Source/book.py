import sys; sys.path.insert(0,'/home/claude/icons')
from kit import *
import numpy as np
from mathutils import noise as mn
co=setup(64,int(sys.argv[2]) if len(sys.argv)>2 else 24); sc=bpy.context.scene; W=int(sys.argv[1]) if len(sys.argv)>1 else 1100; sc.render.resolution_x=W; sc.render.resolution_y=round(W*560/1100)
for o in list(bpy.data.objects):
    if o.type=='LIGHT': bpy.data.objects.remove(o)
def sun(rot,e,col,ang): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=col; l.angle=ang; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(a) for a in rot]; sc.collection.objects.link(o)
sun((40,-38,0),2.3,(1,.94,.82),.12); sun((-50,40,0),.35,(.8,.9,1),.4); sc.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.72
co.location=(0,0,20); co.rotation_euler=(0,0,0); co.data.ortho_scale=11.0
def tex(name,img,h,rough,bump,dist=.02):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Specular IOR Level'].default_value=.25
    t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'/home/claude/book/{img}'); l.new(t.outputs[0],b.inputs['Base Color'])
    k=n.new('ShaderNodeTexImage'); k.image=bpy.data.images.load(f'/home/claude/book/{h}'); k.image.colorspace_settings.name='Non-Color'; bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=dist; l.new(k.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal']); return m
M=mats(); old=mat('oldbrass','#a8762c',.42,.75,noise=.45,scale=3,col2='#5f4a22'); oldL=mat('oldbrassL','#c99a45',.38,.7,noise=.3,scale=5,col2='#8a6426'); edgeM=mat('pageedge','#cda566',.9,noise=.3,scale=8,col2='#9a7038'); thread=mat('thread','#d9b98a',.9); rib=mat('ribbon','#b23a2b',.8,noise=.25,scale=4,col2='#86271c'); sandm=mat('sandm','#e3b974',.95,noise=.12,scale=30,col2='#c99a55')
def surf(name,f,nu,nv,m,uv=None,solid=0):
    V=[];F=[]
    for j in range(nv+1):
        for i in range(nu+1): V.append(f(i/nu,j/nv))
    for j in range(nv):
        for i in range(nu): a=j*(nu+1)+i; F.append((a,a+1,a+nu+2,a+nu+1))
    me=bpy.data.meshes.new(name); me.from_pydata(V,[],F); u=me.uv_layers.new(name='u')
    for p in me.polygons:
        p.use_smooth=True
        for li in p.loop_indices: vi=me.loops[li].vertex_index; u.data[li].uv=((vi%(nu+1))/nu,(vi//(nu+1))/nv)
    me.materials.append(m); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    if solid: s=o.modifiers.new('s','SOLIDIFY'); s.thickness=solid; s.offset=-1
    return o
nz=lambda x,y,z=0,k=1: mn.noise(Vector((x*k,y*k,z)))
# ---------- the cover: one sheet of leather, warped with age, its corners rounded off
CX,CY=5.46,2.76
def cov(u,v):
    x=(u*2-1)*CX; y=(v*2-1)*CY; r=.30; dx=max(0,abs(x)-(CX-r)); dy=max(0,abs(y)-(CY-r)); d=math.hypot(dx,dy)
    if d>r: s=r/d; x=math.copysign(CX-r+dx*s,x); y=math.copysign(CY-r+dy*s,y)
    e=min(CX-abs(x),CY-abs(y)); w=.030*nz(x,y,1,3)+.016*nz(x,y,2,9)
    if e<.05: x+=math.copysign(w,-x) if CX-abs(x)<.05 else 0; y+=math.copysign(w,-y) if CY-abs(y)<.05 else 0
    return (x,y,-.02-.10*max(0,1-e/.10)**2+.03*nz(x,y,3,1.3)-.16*math.exp(-(x/.22)**2))
surf('cover',cov,220,130,tex('leather','leather.png','leather_h.png',.62,.9,.03),solid=.12)
for sy in(-1,1):      # stitching all round, some of it gone
    for i in range(94):
        x=-5.2+i*10.4/93
        if abs(x)<.45 or random.Random(i*7+sy).random()<.16: continue
        ob=ball(thread,.022,(x,sy*(CY-.105)+.006*math.sin(i*3),.035),(2.5,.8,.7),2); ob.rotation_euler[2]=random.Random(i).uniform(-.12,.12)
for sx in(-1,1):
    for i in range(46):
        y=-2.5+i*5/45
        if random.Random(i*5+sx*3).random()<.16: continue
        ball(thread,.022,(sx*(CX-.105),y,.035),(.8,2.5,.7),2)
# ---------- pages
def torn(t,seed,a=1): return a*(.030*nz(t*5,seed)+.022*nz(t*17,seed+3)+.014*nz(t*46,seed+6))
def pg(s,k,seed,top=False):   # s -1 left, 1 right; k: how many sheets down
    x0,x1=.012,5.20-.012*k+.045*math.sin(seed*2.3)*(not top); y0,y1=-2.52+.03*math.sin(seed*1.7)*(not top),2.52+.03*math.cos(seed*1.1)*(not top)
    def f(u,v):
        uu=u if s>0 else 1-u; a=y0+torn(uu*5,seed)+(y1+torn(uu*5,seed+20)-y0-torn(uu*5,seed))*v; ex=x1+torn(v*5,seed+40,1.25)
        for cy,cs in((0,1),(1,1)):      # dog-eared, worn round corners
            cd=max(0,.20-(v if cy==0 else 1-v)*5.0); ex-=cd*cd*2.6
        x=x0+(ex-x0)*uu; z=.42-.030*k+.20*math.exp(-((x-.95)/.75)**2)-.62*math.exp(-(x/.26)**1.4)-.055*max(0,(x-4.0)/1.2)**2
        if top: z+=.030*nz(x,a,seed,1.1)+.012*nz(x,a,seed+5,3.2)+.05*max(0,(x-4.6))*max(0,abs(a)-1.9)*(1.5 if s>0 else .8)
        return (s*x,a,z)
    return f
for s in(-1,1):
    for k in range(9,0,-1): surf('under',pg(s,k,k*3.1+(s>0)*50),60,60,edgeM if k%2 else mat('pageedge2','#dcb878',.9,noise=.25,scale=9,col2='#ab7f42'),solid=.02)
    surf('page',pg(s,0,70+s*4,True),240,200,tex('page'+('R' if s>0 else 'L'),f'page{"R" if s>0 else "L"}.png',f'page{"R" if s>0 else "L"}_h.png',.92,.55,.03),solid=.012)
for y in(-2.05,-1.2,-.35,.5,1.35,2.15): tube(thread,[(-.10,y,.10),(-.05,y+.01,.16),(.05,y-.01,.16),(.10,y,.10)],.022)      # the binding's thread in the fold
# ---------- brass corners, tarnished and dented
for sx in(-1,1):
    for sy in(-1,1):
        pts=[(0,0),(.92,0),(.80,.10),(.62,.17),(.42,.24),(.30,.30),(.24,.42),(.17,.62),(.10,.80),(0,.92)]; P2=[(-sx*p[0],-sy*p[1]) for p in pts]
        n=len(P2); v=[(x,y,0) for x,y in P2]+[(x,y,.05) for x,y in P2]; a=sum(P2[i][0]*P2[(i+1)%n][1]-P2[(i+1)%n][0]*P2[i][1] for i in range(n)); f=[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]; f=[q[::-1] for q in f] if a<0 else f
        me=bpy.data.meshes.new('b'); me.from_pydata(v,[],f); o=bpy.data.objects.new('b',me); sc.collection.objects.link(o); o.location=(sx*5.45,sy*2.75,.50); fin(o,old,.02,3)
        for q in((.13,.13),(.66,.075),(.075,.66)): ball(oldL,.048,(sx*(5.45-q[0]),sy*(2.75-q[1]),.555),(1,1,.6),3)
        ball(M['tealD'],.075,(sx*(5.45-.30*.9),sy*(2.75-.30*.75-.02),.555),(1,1,.5),3) if (sx,sy)!=(1,1) else tor(old,.06,.015,(sx*5.19,sy*2.52,.56),(0,0,0))   # one stone is missing
# ---------- a faded ribbon, frayed
surf('ribbon',lambda u,v:(.03+.36*min(1,v*1.7)**1.3*(1-.25*max(0,v-.6))+(u-.5)*(.08+.15*min(1,v*2.2)),-.75-1.99*v-(.09*abs(u-.5)*2-.05*(int(u*16)%2)*.6)*(v>.96),.16+.47*min(1,v*2.6)**.6+.012*math.sin(v*9)-.35*max(0,v-.84)),16,60,rib,solid=.012)
# ---------- sand blown into the fold and corners
rr=random.Random(4)
def grains(cx,cy,sx_,sy_,n,z):
    for i in range(n):
        x,y=rr.gauss(cx,sx_),rr.gauss(cy,sy_)
        if abs(x)<5.38 and abs(y)<2.7: ball(sandm,rr.uniform(.008,.02),(x,y,z+rr.uniform(0,.02)),None,1)
grains(0,-2.2,.07,.30,150,.10); grains(0,2.3,.06,.2,80,.10); grains(-4.9,-2.36,.26,.10,90,.43); grains(4.85,-2.30,.30,.12,110,.42); grains(4.9,2.35,.2,.09,40,.42); grains(-2,-2.42,1.4,.05,60,.43)
surf('sp',lambda u,v:((u-.5)*.36,-2.62+.75*v,.02+.10*math.sin(pi*u)*(1-v)**1.2+.01*nz(u*9,v*20,1)),14,40,sandm); surf('sp2',lambda u,v:((u-.5)*.30,2.60-.42*v,.0+.10*math.sin(pi*u)*(1-v)**1.2+.01*nz(u*9,v*20,4)),14,40,sandm)
sc.render.filepath='/home/claude/book/book.png'; bpy.ops.render.render(write_still=True)
