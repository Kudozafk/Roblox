# the regular villager's own shawl (same mesh and texture) with bones, and a cloth coat over his stiff robe
exec(open('/home/claude/art/v2/base.py').read())
import glob
f=[p for p in glob.glob('/mnt/user-data/uploads/**/*',recursive=True) if p.endswith('Villager_Gear.glb')][0]
before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f); new_=[o for o in bpy.data.objects if o not in before]; sh=[o for o in new_ if o.name.startswith('V_Shawl')][0]
bpy.context.view_layer.update(); mw_=sh.matrix_world.copy(); sh.parent=None; sh.data.transform(RZ(math.pi)@mw_); sh.matrix_world=Matrix.Identity(4)
for o in new_:
    if o is not sh: bpy.data.objects.remove(o)
zs=[v.co.z for v in sh.data.vertices]; xs=[v.co.x for v in sh.data.vertices]; ys=[v.co.y for v in sh.data.vertices]; print('shawl',min(xs),max(xs),min(ys),max(ys),min(zs),max(zs))
cx,cy_=(min(xs)+max(xs))/2,(min(ys)+max(ys))/2; ax,ay=(max(xs)-min(xs))/2,(max(ys)-min(ys))/2; z1=max(zs); z0=min(zs)
bone('Root',(0,0,0)); bone('Chest',(0,0,1.6),'Root'); bone('Hips',(0,0,.2),'Root'); N8=8
for i in range(N8):
    a=TAU*i/N8
    for j in range(2): r=(.55,.80)[j]; bone(f'Cape{i}_{j}',(cx+ax*r*math.cos(a),cy_+ay*r*math.sin(a),(z1-.45,z1-.95)[j]),f'Cape{i}_{j-1}' if j else 'Chest')
def shw(p):
    a=math.atan2((p.y-cy_)/ay,(p.x-cx)/ax)%TAU; q=a/TAU*N8; i=int(q)%N8; f_=q-int(q); r=math.hypot((p.x-cx)/ax,(p.y-cy_)/ay); x=max(0,(z1-.30-p.z)/.42); o={}
    for c,k in((i,1-f_),((i+1)%N8,f_)):
        for b,w in lerpw(['Chest',f'Cape{c}_0',f'Cape{c}_1'],x).items(): o[b]=o.get(b,0)+k*w
    return o
# coat: open in front, from under the belt to the hem, the robe's own colour and border
ZT,ZB=.30,-1.80; ROBE=np.array(lin('d9a052')[:3])
def coat(u,t): a=math.radians(-62)+math.radians(304)*u; f_=1+(.06*math.sin(u*34)+.03*math.sin(u*15+1))*t; e=t**.9; return Vector((.045+(1.56+.26*e)*f_*math.cos(a),.07+(1.54+.26*e)*f_*math.sin(a),ZT-(ZT-ZB)*t))
grid(lambda u,t:(coat(u,t),(u,t)),300,90,lambda u,t:C_['gold'] if min(u,1-u)*8.6<.08 else band((1-t)*2.1,u*8.6,ROBE,.86,.46),False,.08)
sweep([coat(i/60,1) for i in range(61)],.045,gl,n=6)
for i in range(7):
    for j in range(3): bone(f'Sk{i}_{j}',coat(i/6,(.08,.38,.68)[j]),f'Sk{i}_{j-1}' if j else 'Hips')
def cow(p):
    a=(math.degrees(math.atan2((p.y-.07),(p.x-.045)))+90)%360-90; u=max(0,min(1,(a+62)/304)); q=min(5.999,u*6); i=int(q); f_=q-i; t=(ZT-p.z)/(ZT-ZB); x=min(1,max(0,(t-.05)/.2)) if t<.38 else (1+min(1,(t-.38)/.22) if t<.68 else 2+min(1,(t-.68)/.2)); o={}
    for c,k in((i,1-f_),(i+1,f_)):
        for b,w in lerpw(['Hips']+[f'Sk{c}_{j}' for j in range(3)],x).items(): o[b]=o.get(b,0)+k*w
    return o
wt(0,cow); done('Coat'); LIST=[('Coat',1024,4200)]
ob=SETS['Coat']; hi=joined(real(ob),'hi'); lo=lowof(hi,'VC_Coat',4200); sh.hide_render=True; bake(hi,lo,'VC_Coat',1024); hi.hide_render=True; parts=[(lo,cow),(sh,shw)]; sh.name='VC_Shawl'; sh.data.name='VC_Shawl'; lo.data.name='VC_Coat'
ar=bpy.data.armatures.new('VCRig'); A=bpy.data.objects.new('VCRig',ar); S.collection.objects.link(A); bpy.context.view_layer.objects.active=A; bpy.ops.object.mode_set(mode='EDIT')
for n,(p,_) in BONES.items(): b=ar.edit_bones.new(n); b.head=p; b.tail=p+Vector((0,0,.2))
for n,(_,q) in BONES.items():
    if q: ar.edit_bones[n].parent=ar.edit_bones[q]
bpy.ops.object.mode_set(mode='OBJECT')
for o,fn in parts:
    gs={}
    while o.data.color_attributes: o.data.color_attributes.remove(o.data.color_attributes[0])
    for v in o.data.vertices:
        w=sorted(((x,b) for b,x in fn(v.co).items() if x>.004),reverse=True)[:4]; t=sum(x for x,_ in w)
        for x,b in w: gs.setdefault(b,None) or gs.__setitem__(b,o.vertex_groups.get(b) or o.vertex_groups.new(name=b)); gs[b].add([v.index],x/t,'REPLACE')
    o.parent=A; o.modifiers.new('a','ARMATURE').object=A
bpy.ops.object.select_all(action='DESELECT'); A.select_set(True); lo.select_set(True); sh.select_set(True); lo.hide_render=False
bpy.ops.export_scene.gltf(filepath=OUT+'VillagerCloth.glb',use_selection=True,export_yup=True,export_skins=True,export_animations=False,export_image_format='AUTO'); print('EXPORTED',len(BONES),len(sh.data.polygons))

A.hide_set(False); sh.hide_render=False
c=bpy.data.cameras.new('c'); C=bpy.data.objects.new('c',c); S.collection.objects.link(C); S.camera=C; c.lens=60; C.location=(-3,-12,2.5); C.rotation_euler=(Vector((0,0,.3))-C.location).to_track_quat('-Z','Y').to_euler(); S.render.resolution_x=S.render.resolution_y=420; S.cycles.samples=12; S.render.filepath=OUT+'vc.png'; bpy.ops.render.render(write_still=True)