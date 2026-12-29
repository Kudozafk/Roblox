import sys; sys.argv=['x','none','lib']; exec(open('/home/claude/art/go.py').read().split("cam=bpy.data.cameras.new")[0].replace('cage_extrusion=.035,max_ray_distance=.09','cage_extrusion=.6,max_ray_distance=1.6'))
OUT='/home/claude/art/intro/'
sm=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def common(x,z): r=np.sqrt(x*x+z*z); return r,34*sm(120,300,r)*(.72+.28*np.sin(np.arctan2(z,x)*5+.8))
def meadow(x,z):
    r,e=common(x,z); k=.45+.55*sm(45,110,r)
    return k*(2.2*np.sin(x*.035+.6)*np.cos(z*.031)+1.3*np.sin(x*.071+z*.052))+e-5.2*np.exp(-(x*x+z*z)/(2*11.5**2))
def ridge(u): f=u-np.floor(u); return np.where(f<.72,sm(0,.72,f),1-sm(.72,1,f))
def dunes(x,z):
    r,e=common(x,z); k=.16+.84*sm(48,105,r)
    return 5.0+k*(8.5*ridge((x+7*np.sin(z*.034))*.0135+.2)+4.5*ridge((x*.55+z+9*np.sin(x*.027))*.017+.45)+1.2*np.sin(z*.06+x*.03))+e*.85-6.4*np.exp(-(x*x+z*z)/(2*12.5**2))
n=96; u=np.linspace(-1,1,n+1); ax=320*np.sign(u)*(.40*abs(u)+.60*abs(u)**2.1)
def grid(fn,name):
    X,Z=np.meshgrid(ax,ax,indexing='ij'); Y=fn(X,Z); v=np.stack([-X.ravel(),Z.ravel(),Y.ravel()],1) # roblox (x,y,z) = (-bx,bz,by)
    f=[(i*(n+1)+j,(i+1)*(n+1)+j,(i+1)*(n+1)+j+1,i*(n+1)+j+1) for i in range(n) for j in range(n)]
    me=bpy.data.meshes.new(name); me.from_pydata(v.tolist(),[],f); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm,faces=bm.faces); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if sum(q.normal.z for q in bm.faces)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me); S.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    print(name,len(me.polygons),Y.min(),Y.max()); return o
A=grid(meadow,'Meadow'); B=grid(dunes,'Dunes')
# the storm: a wall of rolling dust, 60 wide units (x10 studs in the game), standing on z 0, its face towards -y
rs=np.random.default_rng(11); C=[]
for i in range(230):
    t=rs.uniform(-1,1); h=rs.beta(1.1,1.7); top=11.5+3*math.sin(t*4+1)+1.8*math.sin(t*11); z=h*top; r=rs.uniform(1.3,2.9)*(1.15-.35*h); C.append((t*31,7*t*t-2.6*math.sin(h*2.2)+rs.uniform(-.8,.8)+2.6*h*h,z,r))
C=np.array(C)
def fn(X):
    d=np.full(X[0].shape,9.0,np.float32)
    for cx,cy,cz,r in C:
        i0=max(0,int((cx-r-2+36)/RES)); i1=int((cx+r+2+36)/RES)+1
        s=(slice(i0,i1),); q=np.sqrt((X[0][s]-cx)**2+(X[1][s]-cy)**2+(X[2][s]-cz)**2)-r; d[s]=su(d[s],q.astype(np.float32),.55)
    d=np.minimum(d,np.abs(X[1]-7*(X[0]/31)**2-3)-1.6+np.maximum(0,X[2]-9)*.9)
    return np.maximum(d,-.4-X[2])
RES=.26; dust=mat('dust','b98352',.95,0,.16,.35,wear=.55,dirt=.75); 
o=soft(fn,(-36,-6,-.8),(36,14,17.5),dust,res=RES)
d=o.modifiers.new('n','DISPLACE'); tx=bpy.data.textures.new('c','CLOUDS'); tx.noise_scale=.9; tx.noise_depth=3; d.texture=tx; d.strength=.7
for m in M.values():
    for q in m.node_tree.nodes:
        if q.type=='AMBIENT_OCCLUSION': q.inputs['Distance'].default_value*=16
nt.links.clear(); nt.links.new(bg.outputs[0],[q for q in nt.nodes if q.type=='OUTPUT_WORLD'][0].inputs[0]); bg.inputs[0].default_value=(1,.9,.8,1); bg.inputs[1].default_value=.75
for l in list(S.objects):
    if l.type=='LIGHT': bpy.data.objects.remove(l)
sl=bpy.data.lights.new('sun','SUN'); sl.energy=1.9; sl.angle=.5; so=bpy.data.objects.new('sun',sl); S.collection.objects.link(so); so.rotation_euler=Vector((.5,.8,-1.1)).to_track_quat('-Z','Y').to_euler()
A.hide_render=B.hide_render=True; hi=joined(real([o]),'storm_hi'); 
bm=bmesh.new(); bm.from_mesh(hi.data); bmesh.ops.delete(bm,geom=[q for q in bm.faces if q.normal.y>.55 or q.calc_center_median().z<-.2],context='FACES'); bm.to_mesh(hi.data); bm.free()
lo=lowof(hi,'StormWall',15000); bake(hi,lo,'StormWall',1024); hi.hide_render=True; bpy.data.objects.remove(hi)
while lo.data.color_attributes: lo.data.color_attributes.remove(lo.data.color_attributes[0])
c=bpy.data.cameras.new('c'); K=bpy.data.objects.new('c',c); S.collection.objects.link(K); S.camera=K; c.lens=40; K.location=(0,-48,5); K.rotation_euler=(Vector((0,0,7))-K.location).to_track_quat('-Z','Y').to_euler(); S.render.resolution_x,S.render.resolution_y=1100,420; S.cycles.samples=14; S.render.filepath=OUT+'storm.png'; bpy.ops.render.render(write_still=True)
bpy.ops.object.select_all(action='DESELECT')
for q in(A,B,lo): q.hide_render=False; q.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+'IntroLand.glb',use_selection=True,export_yup=True,export_apply=True,export_image_format='AUTO'); print('EXPORTED land')
