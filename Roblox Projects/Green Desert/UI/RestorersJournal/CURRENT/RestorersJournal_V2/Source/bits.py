# the loose pieces that lie on the pages: leather tabs, wax seal, claim strap (Blender) ; run: bits.py
import sys; sys.path.insert(0,'/home/claude/icons')
from kit import *
import numpy as np
from mathutils import noise as mn
def scene(w,h,ortho):
    co=setup(64,40); sc=bpy.context.scene; sc.render.resolution_x=w; sc.render.resolution_y=h
    for o in list(bpy.data.objects):
        if o.type=='LIGHT': bpy.data.objects.remove(o)
    for rot,e,c,a in(((40,-38,0),2.5,(1,.95,.85),.12),((-50,40,0),.4,(.8,.9,1),.4)):
        l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=a; o=bpy.data.objects.new('s',l); o.rotation_euler=[math.radians(x) for x in rot]; sc.collection.objects.link(o)
    sc.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.75; co.location=(0,0,20); co.rotation_euler=(0,0,0); co.data.ortho_scale=ortho; return sc
nz=lambda x,y,z=0,k=1: mn.noise(Vector((x*k,y*k,z)))
def leathermat(tint):
    m=bpy.data.materials.new('L'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; b.inputs['Roughness'].default_value=.6; b.inputs['Specular IOR Level'].default_value=.3; tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.16,.31,1); mp.inputs['Location'].default_value=(.5,.5,0); l.new(tc.outputs['Object'],mp.inputs[0])
    ims=[]
    for f in('leather.png','leather_h.png'): t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load('/home/claude/book/'+f); l.new(mp.outputs[0],t.inputs[0]); ims.append(t)
    ims[1].image.colorspace_settings.name='Non-Color'; hs=n.new('ShaderNodeHueSaturation'); hs.inputs['Value'].default_value=tint; hs.inputs['Saturation'].default_value=.9; l.new(ims[0].outputs[0],hs.inputs['Color']); l.new(hs.outputs[0],b.inputs['Base Color']); bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.8; bp.inputs['Distance'].default_value=.03; l.new(ims[1].outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal']); return m
def strap(name,L,H,tint,tails):
    sc=scene(int(1024),int(1024*H*1.08/(L*1.03)),L*1.03); th=mat('thread','#e6cb98',.9); m=leathermat(tint); nu,nv=160,36; V=[];F=[]
    for j in range(nv+1):
        for i in range(nu+1):
            x=(i/nu*2-1)*L/2; y=(j/nv*2-1)*H/2; r=.16; dx=max(0,abs(x)-(L/2-r)); dy=max(0,abs(y)-(H/2-r)); d=math.hypot(dx,dy)
            if d>r: x=math.copysign(L/2-r+dx*r/d,x); y=math.copysign(H/2-r+dy*r/d,y)
            e=min(L/2-abs(x),H/2-abs(y)); 
            if e<.03: x+=.03*nz(x,y,1,4); y+=.03*nz(x,y,2,4)
            V.append((x,y,.10-.09*max(0,1-e/.10)**2+.02*nz(x,y,3,2)))
    for j in range(nv):
        for i in range(nu): a=j*(nu+1)+i; F.append((a,a+1,a+nu+2,a+nu+1))
    me=bpy.data.meshes.new('s'); me.from_pydata(V,[],F); [setattr(p,'use_smooth',True) for p in me.polygons]; me.materials.append(m); o=bpy.data.objects.new('s',me); sc.collection.objects.link(o)
    n=int(L/.155)
    for i in range(n):
        for s in(-1,1): ball(th,.021,(-L/2+.2+i*(L-.4)/(n-1),s*(H/2-.115),.115),(2.5,.9,.7),2)
    k=int(H/.155)
    for i in range(k-1):
        for s in(-1,1): ball(th,.021,(s*(L/2-.115),-H/2+.24+i*(H-.48)/(k-2),.115),(.9,2.5,.7),2)
    sc.render.filepath=f'/home/claude/book/{name}.png'; bpy.ops.render.render(write_still=True)
def seal():
    sc=scene(512,512,2.6); wax=mat('wax','#c4271f',.28,coat=.6,noise=.18,scale=2,col2='#9c1812'); waxL=mat('waxL','#d8382c',.3,coat=.6)
    V=[(0,0,.16)];F=[];n=120;K=16
    for j in range(1,K+1):
        t=j/K
        for i in range(n):
            a=2*pi*i/n; R=1.08+.10*math.sin(a*3+.6)+.06*math.sin(a*7+2)+.035*math.sin(a*13); r=R*t; z=.16 if r<.74 else (.16+.16*math.sin(min(1,(r-.74)/.12)*pi/2) if r<.86 else .32*math.sqrt(max(0,1-((r-.86)/(R-.86+.001))**2))); V.append((r*math.cos(a),r*math.sin(a),z+.012*nz(r*math.cos(a),r*math.sin(a),1,3)))
    for i in range(n): F.append((0,1+i,1+(i+1)%n))
    for j in range(K-1):
        for i in range(n): a=1+j*n+i; b=1+j*n+(i+1)%n; F.append((a,a+n,b+n,b))
    me=bpy.data.meshes.new('w'); me.from_pydata(V,[],F); [setattr(p,'use_smooth',True) for p in me.polygons]; me.materials.append(wax); o=bpy.data.objects.new('w',me); sc.collection.objects.link(o)
    for s in(-1,1): box(mat('waxX','#ffe3c2',.45),(1.06,.24,.16),(0,0,.24),(0,0,45*s),.05)
    sc.render.filepath='/home/claude/book/Seal.png'; bpy.ops.render.render(write_still=True)
strap('Tab',3.4,1.15,1.5,0); seal()
