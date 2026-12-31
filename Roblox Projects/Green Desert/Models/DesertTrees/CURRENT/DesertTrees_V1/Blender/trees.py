# Green Desert trees: date palms, olive, acacia, cypress, palo verde and two shrubs. Blender (bpy). 1 unit = 1 stud, Z up.
import bpy,math,random,sys
import numpy as np
from mathutils import Vector,Matrix,noise
pi=math.pi; sin=math.sin; cos=math.cos
bpy.ops.wm.read_factory_settings(use_empty=True)
def lin(h): c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)+(1,)
COL=dict(PalmBark='a87a4c',PalmBoot='6e4a2a',Frond='4f9a36',FrondLight='86c23f',FrondDry='b98f4e',Dates='d9762a',Stalk='d8a63c',
 OliveBark='8d7455',OliveLeaf='6f9450',OliveLight='9dbb6c',OliveFruit='4b3558',AcaciaBark='a5714a',AcaciaLeaf='5f9c3c',AcaciaLight='93c24a',CypressBark='7a5636',CypressLeaf='2f7447',CypressLight='4d9654',
 VerdeBark='93a24a',VerdeLeaf='8fbf3f',VerdeBloom='ffc928',BushLeaf='4f8f45',BushLight='86b957',BushBloom='c78be0',BerryLeaf='4a8a3a',BerryLight='79b548',Berry='d8372f')
class B:  # one mesh part being built: verts, faces, normals (or None), shade 0..1
    def __init__(s): s.V=[];s.F=[];s.N=[];s.S=[]
    def add(s,v,f,n=None,sh=None):
        b=len(s.V); s.V+=[Vector(p) for p in v]; s.F+=[tuple(b+i for i in q) for q in f]; s.N+=(n if n else [None]*len(v)); s.S+=(sh if sh else [1.0]*len(v))
def loft(b,rings,shade=None,cap=True):
    n=len(rings[0]); V=[p for r in rings for p in r]; F=[]
    for j in range(len(rings)-1):
        for i in range(n): a=j*n+i; c=j*n+(i+1)%n; F.append((a,c,c+n,a+n))
    if cap: F.append(tuple(range(n))[::-1]); F.append(tuple((len(rings)-1)*n+i for i in range(n)))
    b.add(V,F,None,[shade(j/(len(rings)-1)) for j in range(len(rings)) for _ in range(n)] if shade else None)
def frames(pts):
    out=[];prev=None
    for i in range(len(pts)):
        t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); x=(prev-t*prev.dot(t)).normalized() if prev else (t.cross(Vector((0,1,.01)))).normalized(); prev=x; out.append((t,x,t.cross(x)))
    return out
def limb(b,pts,rad,n=7,bark=0,seed=0,shade=None):
    fr=frames(pts); m=len(pts)-1; R=[]
    for i,(p,(t,x,y)) in enumerate(zip(pts,fr)):
        r=rad(i/m); R.append([p+(x*cos(k/n*2*pi)+y*sin(k/n*2*pi))*r*(1+bark*noise.noise(Vector((k*1.7+seed,i*.55,seed)))) for k in range(n)])
    loft(b,R,shade)
def curve(a,b_,c,n=6): return [a.lerp(b_,t).lerp(b_.lerp(c,t),t) for t in [i/n for i in range(n+1)]]
PARTS={}
def part(tree,name): return PARTS.setdefault((tree,name),B())
# ---------------------------------------------------------------- palms
def palm(name,H,lean,seed,nf,L,dates=3,skirt=6):
    rr=random.Random(seed); az=rr.uniform(0,2*pi); D=Vector((cos(az),sin(az),0)); S=Vector((-sin(az),cos(az),0))
    c=lambda t: D*lean*(t**1.6)+S*(lean*.22*sin(t*pi*1.3))+Vector((0,0,H*t))
    tr=part(name,'PalmBark'); n=12; m=int(H*1.05); rings=[]
    for i in range(m):      # each ring is the scar of an old leaf: flares out at its top edge, notched like overlapping scales
        for q,(dz,g) in enumerate(((0,.0),(.78,.17),(.97,.15))):
            t=(i+dz)/m; r=(1.12-.36*t**.7)*(1+.75*math.exp(-t*H/1.5)); rings.append([c(min(t,1))+Vector((cos(k/n*2*pi)*r*(1+g*(1 if (k+i)%2 else .35)),sin(k/n*2*pi)*r*(1+g*(1 if (k+i)%2 else .35)),0)) for k in range(n)])
    tr.add([p for r in rings for p in r],[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(rings)-1) for i in range(n)]+[tuple((len(rings)-1)*n+i for i in range(n))],None,[(.62 if j%3==0 else 1.0)*(.72+.28*min(1,j/12)) for j in range(len(rings)) for _ in range(n)])
    top=c(1); bo=part(name,'PalmBoot')
    for i in range(16):     # cut leaf stems packed under the crown
        a=i*2.39996; z=-1.5+1.7*i/16; o=Vector((cos(a),sin(a),0)); p0=top+o*.62+Vector((0,0,z)); limb(bo,[p0,p0+o*.42+Vector((0,0,.75)),p0+o*(.95-.3*i/16)+Vector((0,0,1.45))],lambda t:.34*(1-.45*t),5,shade=lambda t:.7+.3*t)
    limb(bo,[top-Vector((0,0,.4)),top+Vector((0,0,.6)),top+Vector((0,0,1.4))],lambda t:.78*(1-.6*t),8)
    hub=top+Vector((0,0,.75))
    def frond(b,a,el,l,droop,nl,wid,dry=0):
        d=[];p=hub+Vector((cos(a)*.35,sin(a)*.35,-.2)); e=el; seg=9; pts=[]
        for i in range(seg+1): pts.append(p.copy()); e-=droop/seg*(.35+1.35*i/seg); p=p+Vector((cos(a)*cos(e),sin(a)*cos(e),sin(e)))*(l/seg)
        side=Vector((-sin(a),cos(a),0)); limb(b,pts,lambda t:.15*(1-t)+.025,4,shade=lambda t:.95)
        for i in range(nl):
            t=.13+.86*(i/(nl-1)); q=t*seg; k=min(int(q),seg-1); c0=pts[k].lerp(pts[k+1],q-k); td=(pts[k+1]-pts[k]).normalized(); up=td.cross(side); up=up if up.z>0 else -up
            ll=wid*(sin(pi*min(1,.16+t*.80))**.7)*rr.uniform(.9,1.08)*(1-.35*dry)
            for s in(-1,1):
                dr=(side*s*(.92-.25*t)+td*(.42+.55*t)+up*(.34-.62*t-.55*dry)).normalized(); w=td*(l/nl)*.56; mid=c0+dr*ll*.55+up*.06; tip=c0+dr*ll-Vector((0,0,.14*ll+.5*dry)); nn=(up+side*s*.18).normalized(); fold=up*.10
                sh=.80+.20*t; b.add([c0-w*.45,c0+w*.45,mid+w*.62,tip,mid-w*.62,mid+fold],[(0,1,5),(1,2,5),(2,3,5),(3,4,5),(4,0,5)],[(nn-td*.25).normalized(),(nn+td*.25).normalized(),(nn+td*.35).normalized(),nn,(nn-td*.35).normalized(),nn],[sh*.62,sh*.62,sh*.92,sh*1.0,sh*.92,sh*.86])
    for i in range(nf):
        q=i/nf; a=i*2.39996+rr.uniform(-.1,.1); el=math.radians(80-88*q**.85+rr.uniform(-5,5)); frond(part(name,'FrondLight' if i%3==1 else 'Frond'),a,el,L*rr.uniform(.92,1.08)*(1-.22*(q<.18)),math.radians(66+22*rr.random()),16,2.5)
    for i in range(skirt): a=i/skirt*2*pi+rr.uniform(-.3,.3); frond(part(name,'FrondDry'),a,math.radians(-28+rr.uniform(-8,8)),L*.62*rr.uniform(.85,1.1),math.radians(48),11,1.5,1)
    for i in range(dates):
        a=i/dates*2*pi+rr.uniform(-.4,.4)+.6; o=Vector((cos(a),sin(a),0)); s=hub+o*.6-Vector((0,0,.5)); e=s+o*2.0-Vector((0,0,1.0)); limb(part(name,'Stalk'),curve(s,s+o*1.6+Vector((0,0,.7)),e,5),lambda t:.13-.05*t,5)
        for k in range(17):
            v=rr.random(); aa=rr.uniform(0,2*pi); rad=.62*sin(pi*min(1,.18+v*.8)); p=e+Vector((cos(aa)*rad,sin(aa)*rad,-.1-2.3*v)); orb(part(name,'Dates'),p,.27,(1,1,1.35),1 if k%3 else .8)
def orb(b,p,r,s=(1,1,1),sh=1.0,n=6,m=4,seed=None,amp=0):
    V=[p+Vector((0,0,-r*s[2]))];N=[Vector((0,0,-1))];F=[]
    for j in range(1,m):
        f=pi*j/m
        for k in range(n): d=Vector((sin(f)*cos(k/n*2*pi+j*.5),sin(f)*sin(k/n*2*pi+j*.5),-cos(f))); q=r*(1+(amp*noise.noise(d*1.6+Vector((seed or 0,)*3)) if amp else 0)); V.append(p+Vector((d.x*q*s[0],d.y*q*s[1],d.z*q*s[2]))); N.append(d)
    V.append(p+Vector((0,0,r*s[2]))); N.append(Vector((0,0,1))); e=len(V)-1
    for k in range(n): F.append((0,1+(k+1)%n,1+k)); F.append((e,e-n+k,e-n+(k+1)%n))
    for j in range(m-2):
        for k in range(n): a=1+j*n+k; c=1+j*n+(k+1)%n; F.append((a,c,c+n,a+n))
    b.add(V,F,N,[sh*(.62+.38*(.5+.5*x.z)) for x in N])
# ---------------------------------------------------------------- leafy crowns: a dark core, covered in folded leaves that shade like one soft ball
def clump(tree,dark,light,p,r,s,rr,leaves,size,ratio=.42,mixr=.45,core=.80):
    orb(part(tree,dark),p,r*core,s,.62,10,6,rr.random()*50,.5)
    for i in range(leaves):
        z=1-2*(i+.5)/leaves; z=max(-.75,z); a=i*2.39996+rr.uniform(-.25,.25); q=math.sqrt(max(0,1-z*z)); d=Vector((q*cos(a),q*sin(a),z)); k=r*rr.uniform(.80,1.06); c=p+Vector((d.x*k*s[0],d.y*k*s[1],d.z*k*s[2]))
        ax=(d+Vector((rr.gauss(0,.45),rr.gauss(0,.45),rr.gauss(0,.35)-.12))).normalized(); t=(d.cross(ax) if d.cross(ax).length>.05 else d.orthogonal()).normalized(); t=(Matrix.Rotation(rr.uniform(0,2*pi),3,d)@d.orthogonal()).normalized(); fwd=(t*.8+d*.55).normalized(); w=fwd.cross(d).normalized(); l=size*rr.uniform(.8,1.25); lift=d*.16*l
        nd=(d+Vector((0,0,.25))).normalized(); sh=(.60+.40*(.5+.5*d.z))*rr.uniform(.9,1.06); b=part(tree,light if (rr.random()<mixr*(.55+.75*(.5+.5*d.z))) else dark)
        b.add([c-fwd*l*.5,c+w*l*ratio+lift*.6,c+fwd*l*.6+d*.05,c-w*l*ratio+lift*.6,c+lift*.0],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],[nd,(nd+w*.3).normalized(),nd,(nd-w*.3).normalized(),nd],[sh*.8,sh,sh*1.05,sh,sh*.9])
def olive(name='Olive'):
    rr=random.Random(4); b=part(name,'OliveBark'); V=Vector
    for k in range(3):      # two or three stems wound round each other
        a0=k*2.1; pts=[V((cos(a0+t*2.6)*(.42*(1-t)+.18+1.2*max(0,t-.55)),sin(a0+t*2.6)*(.42*(1-t)+.18+1.2*max(0,t-.55)),4.9*t)) for t in [i/9 for i in range(10)]]; limb(b,pts,lambda t:.55*(1-.45*t)+.35*math.exp(-t*9),8,.5,k*7,lambda t:.7+.3*t)
    cl=[((0,0,7.6),2.5),((2.3,.6,6.4),2.0),((-2.1,1.0,6.6),2.05),((.5,-2.3,6.3),1.95),((-1.5,-1.7,7.2),1.6),((1.2,2.2,7.1),1.7),((3.2,-1.3,5.6),1.25),((-3.2,-.6,5.7),1.3)]
    for i,(p,r) in enumerate(cl):
        p=V(p); limb(b,curve(V((0,0,3.7)),V((p.x*.45,p.y*.45,4.4)),p-V((0,0,r*.3)),5),lambda t:.26*(1-.65*t),6,.3,i); clump(name,'OliveLeaf','OliveLight',p,r,(1.05,1.05,.80),rr,int(46*r*r/3),.92,.27)
        for k in range(3): a=rr.uniform(0,6.28); orb(part(name,'OliveFruit'),p+V((cos(a)*r,sin(a)*r,-.25*r)),.17,(1,1,1.3))
def acacia(name='Acacia'):
    rr=random.Random(9); b=part(name,'AcaciaBark'); V=Vector; f=V((.3,0,4.6))
    limb(b,curve(V((0,0,-.1)),V((-.7,.2,2.4)),f,9),lambda t:.62*(1-.35*t)+.4*math.exp(-t*8),9,.4,3,lambda t:.7+.3*t)
    pads=[((3.6,.5,9.0),2.6),((-3.3,1.3,8.6),2.5),((.2,-3.3,9.2),2.4),((.4,3.5,9.5),2.4),((0,0,10.4),2.9),((-3.0,-2.4,9.4),1.9),((3.0,-2.6,8.5),1.8),((3.3,3.0,9.3),1.8)]
    for i,(p,r) in enumerate(pads):
        p=V(p); limb(b,curve(f-V((0,0,.2)),V((p.x*.62,p.y*.62,6.0)),p-V((0,0,.35)),7),lambda t:.33*(1-.7*t),6,.3,i*3,lambda t:.8+.2*t); clump(name,'AcaciaLeaf','AcaciaLight',p,r,(1.12,1.12,.34),rr,int(15*r*r),.86,.36,.5,.86)
def cypress(name='Cypress'):
    rr=random.Random(2); limb(part(name,'CypressBark'),[Vector((0,0,z)) for z in(-.1,.6,1.4,2.2)],lambda t:.48-.12*t+.25*math.exp(-t*6),8,.3)
    prof=lambda t: 1.95*(sin(pi*min(1,(.10+.9*t)**.72))**.72)*(1-.12*t)+.02; H=13.6; z0=1.1
    core=[[Vector((cos(k/12*2*pi+j*.2)*prof(j/12)*.80,sin(k/12*2*pi+j*.2)*prof(j/12)*.80,z0+H*j/12)) for k in range(12)] for j in range(13)]; loft(part(name,'CypressLeaf'),core,lambda t:.55+.1*t)
    n=430
    for i in range(n):      # flame-shaped sprays, all pointing up
        t=((i+.5)/n)**1.08; a=i*2.39996; r=prof(t)*rr.uniform(.84,1.02); d=Vector((cos(a),sin(a),0)); c=d*r+Vector((0,0,z0+H*t)); up=Vector((0,0,1)); f=(up*.93+d*(.34 if t<.93 else .05)).normalized(); w=f.cross(d).normalized(); l=1.45*rr.uniform(.8,1.2)*(1-.3*t); nd=(d+up*.35).normalized(); g=(.5+.5*noise.noise(Vector((cos(a)*1.3,sin(a)*1.3,t*7)))); sh=(.72+.28*t)*(.78+.32*g)
        part(name,'CypressLight' if rr.random()<.18+.5*(g-.3) else 'CypressLeaf').add([c-f*l*.5,c+w*l*.24+d*.10,c+f*l*.62+d*.03,c-w*l*.24+d*.10,c+d*.17],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],[nd,(nd+w*.4).normalized(),nd,(nd-w*.4).normalized(),nd],[sh*.7,sh,sh*1.08,sh,sh*.95])
def verde(name='PaloVerde'):
    rr=random.Random(6); b=part(name,'VerdeBark'); V=Vector
    for k,(a,l) in enumerate(((.3,1.5),(2.3,1.7),(4.4,1.6))): limb(b,curve(V((0,0,-.1)),V((cos(a)*.35,sin(a)*.35,2.6)),V((cos(a)*l,sin(a)*l,5.2)),7),lambda t:.42*(1-.5*t)+.2*math.exp(-t*8),7,.2,k,lambda t:.75+.25*t)
    cl=[((0,0,8.0),2.3),((2.5,.7,7.0),1.95),((-1.9,2.0,6.9),1.95),((-.9,-2.6,6.8),1.9),((2.0,-2.0,6.4),1.5),((-3.1,-.4,6.2),1.5),((.9,2.8,6.3),1.45)]
    for i,(p,r) in enumerate(cl):
        p=V(p); a=min(((.3,1.5),(2.3,1.7),(4.4,1.6)),key=lambda q:(V((cos(q[0])*q[1],sin(q[0])*q[1],5.2))-p).length); s=V((cos(a[0])*a[1],sin(a[0])*a[1],5.0)); limb(b,curve(s,(s+p)/2+V((0,0,.4)),p,4),lambda t:.2*(1-.6*t),5,.2,i)
        clump(name,'VerdeLeaf','VerdeBloom',p,r,(1.08,1.08,.78),rr,int(22*r*r),.66,.34,.5,.80)
def bush(name,dark,light,seed,fruit=None,bloom=None):
    rr=random.Random(seed); V=Vector
    for i,(p,r) in enumerate((((0,0,1.25),1.45),((1.25,.35,.85),1.05),((-1.15,.5,.9),1.1),((.1,-1.2,.85),1.05),((-.6,1.25,.8),.9))): clump(name,dark,light,V(p),r,(1,1,.88),rr,int(26*r*r),.72,.33,.5,.78)
    if fruit:
        for i in range(15): a=i*2.39996; z=.9+1.3*rr.random(); r=1.72-.42*abs(z-1.0); orb(part(name,fruit),V((cos(a)*r,sin(a)*r,z)),.20,(1,1,.95),1.0,7,5)
    if bloom:
        for i in range(17):
            a=i*2.39996; r=.25+1.35*(i/17)**.6; b0=V((cos(a)*r,sin(a)*r,1.9-.42*r)); o=V((cos(a)*.35*r,sin(a)*.35*r,1)).normalized(); l=rr.uniform(.9,1.35)
            for k in range(4): orb(part(name,bloom),b0+o*l*(k/3)*.95,.17*(1-.17*k),(1,1,1.2),.85+.05*k,5,3)
palm('PalmTree',25.5,3.2,5,21,10.6); palm('PalmTreeB',20.5,-4.6,9,19,10.0,3,5); palm('PalmTreeC',14.5,1.6,14,18,9.0,4,3)
olive(); acacia(); cypress(); verde(); bush('Bush','BushLeaf','BushLight',3,None,'BushBloom'); bush('BerryBush','BerryLeaf','BerryLight',8,'Berry')
OBJ=[]
def build():
    x=0;last=None
    for (tree,name),b in PARTS.items():
        me=bpy.data.meshes.new(f'{tree}__{name}'); me.from_pydata([tuple(v) for v in b.V],[],b.F); me.update()
        for p in me.polygons: p.use_smooth=True
        if any(n is not None for n in b.N):
            auto=[Vector(v.normal) for v in me.vertices]; me.normals_split_custom_set_from_vertices([tuple(n if n is not None else a) for n,a in zip(b.N,auto)])
        else:
            import bmesh; bm=bmesh.new(); bm.from_mesh(me)
            for e in bm.edges: e.smooth=not(len(e.link_faces)==2 and e.calc_face_angle(0)>math.radians(40))
            bm.to_mesh(me); bm.free()
        ca=me.color_attributes.new('Col','BYTE_COLOR','CORNER'); 
        for lp in me.loops: s=min(1,b.S[lp.vertex_index]); ca.data[lp.index].color=(s,s*(.97+.03*s),s*(.93+.07*s),1)
        me.uv_layers.new(name='UV'); m=bpy.data.materials.get(name)
        if not m:
            m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; bs=nt.nodes['Principled BSDF']; bs.inputs['Roughness'].default_value=.8; at=nt.nodes.new('ShaderNodeVertexColor'); at.layer_name='Col'; mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=lin(COL[name]); nt.links.new(at.outputs[0],mx.inputs[6]); nt.links.new(mx.outputs[2],bs.inputs['Base Color'])
        me.materials.append(m); o=bpy.data.objects.new(me.name,me); bpy.context.collection.objects.link(o); OBJ.append(o)
    tri={}
    for o in OBJ: t=o.name.split('__')[0]; tri[t]=tri.get(t,0)+sum(len(p.vertices)-2 for p in o.data.polygons)
    print('TRIS',tri)
build()
def shot(fn,names,gap,res=(1500,820),spp=24):
    x=0
    for n in names:
        for o in OBJ:
            if o.name.startswith(n+'__'): o.location.x=x
        x+=gap[n]
    for o in OBJ: o.hide_render=o.name.split('__')[0] not in names
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.render.resolution_x,sc.render.resolution_y=res; sc.view_settings.view_transform='Standard'
    if not sc.camera:
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.75,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
        l=bpy.data.lights.new('s','SUN'); l.energy=3.2; l.angle=.03; l.color=(1,.93,.8); lo=bpy.data.objects.new('s',l); lo.rotation_euler=(math.radians(48),0,math.radians(-35)); sc.collection.objects.link(lo)
        c=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co; c.type='ORTHO'
        bpy.ops.mesh.primitive_plane_add(size=600); g=bpy.context.object; mm=bpy.data.materials.new('g'); mm.use_nodes=True; mm.node_tree.nodes['Principled BSDF'].inputs[0].default_value=lin('e2b776'); g.data.materials.append(mm)
    zs=max((o.matrix_world.translation.z+v.co.z) for o in OBJ if not o.hide_render for v in o.data.vertices); W=x-gap[names[-1]]
    e=math.radians(8); co=sc.camera; co.rotation_euler=(pi/2-e,0,0); co.location=(W/2,-120*cos(e),zs/2+120*sin(e)); co.data.ortho_scale=max(W+22 if zs>20 else W+13,zs*1.15*res[0]/res[1]); sc.render.filepath=fn; bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    if 'shot' in sys.argv:
        shot('/home/claude/trees/palms.png',['PalmTree','PalmTreeB','PalmTreeC'],{'PalmTree':25,'PalmTreeB':25,'PalmTreeC':20}); shot('/home/claude/trees/leafy.png',['Olive','Acacia','Cypress','PaloVerde','Bush','BerryBush'],dict(Olive=12,Acacia=10,Cypress=9,PaloVerde=9,Bush=6,BerryBush=5))
    if 'export' in sys.argv:
        for o in OBJ: o.location=(0,0,0)
        import os
        import mathutils
        for i,t in enumerate(dict.fromkeys(o.name.split('__')[0] for o in OBJ)):
            for o in OBJ:
                if o.name.startswith(t+'__'): o.location=(i*40,0,0)
        bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath='/home/claude/trees/DesertTrees.glb',use_selection=True,export_format='GLB',export_yup=True,export_vertex_color='ACTIVE')
