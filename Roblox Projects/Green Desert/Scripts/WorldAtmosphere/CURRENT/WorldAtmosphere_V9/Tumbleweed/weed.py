import bpy,random,math
from mathutils import Vector,noise
bpy.ops.wm.read_factory_settings(use_empty=True)
R=random.Random(9); V=[];F=[]
def tube(pts,r0,r1):
    n=len(pts);b=len(V)
    for i,p in enumerate(pts):
        d=(pts[min(i+1,n-1)]-pts[max(i-1,0)]).normalized(); a=d.orthogonal().normalized(); c=d.cross(a); r=r0+(r1-r0)*i/(n-1)
        for k in range(3):
            t=k*2*math.pi/3; V.append(p+(a*math.cos(t)+c*math.sin(t))*r)
    for i in range(n-1):
        for k in range(3):
            q=b+i*3; F.append((q+k,q+(k+1)%3,q+3+(k+1)%3,q+3+k))
for i in range(34):   # curling twigs wound round a ball
    a=Vector([R.gauss(0,1) for _ in range(3)]).normalized(); b=a.orthogonal().normalized(); c=a.cross(b); s=R.uniform(0,6.28); L=R.uniform(2.2,5.4); rad=R.uniform(.72,1.0); off=R.uniform(-.45,.45); m=13
    pts=[]
    for j in range(m):
        t=j/(m-1); w=s+t*L; q=(b*math.cos(w)+c*math.sin(w))*math.sqrt(1-off*off)+a*off
        q=q*rad*(1+.10*noise.noise(q*2.2+Vector((i,0,0))))+Vector([noise.noise(q*3+Vector((i*3,k*7,1))) for k in range(3)])*.16
        pts.append(q)
    tube(pts,.034,.012)
for i in range(16):   # stalks from the middle, some poke out
    d=Vector([R.gauss(0,1) for _ in range(3)]).normalized(); e=R.uniform(.7,1.14); pts=[d*e*t+Vector([noise.noise(Vector((i*5,t*3,k*9))) for k in range(3)])*.18*t for t in (0,.3,.6,.85,1)]
    tube(pts,.04,.012)
me=bpy.data.meshes.new("Tumbleweed"); me.from_pydata(V,[],F); me.update(); o=bpy.data.objects.new("Tumbleweed",me); bpy.context.scene.collection.objects.link(o)
mt=bpy.data.materials.new("Dry"); mt.diffuse_color=(.42,.28,.14,1); me.materials.append(mt)
print("tris",sum(len(f)-2 for f in F))
bpy.ops.export_scene.gltf(filepath="/mnt/user-data/outputs/GD_World/GD_Tumbleweed.glb",export_format='GLB',export_yup=True,export_materials='EXPORT')
