from art import *
mode=sys.argv[-1]; only=sys.argv[-2].split(',') if len(sys.argv)>2 else None
OUT='/home/claude/art/out/'; os.makedirs(OUT,exist_ok=True)
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; nt=w.node_tree; bg=nt.nodes['Background']
tc=nt.nodes.new('ShaderNodeTexCoord'); sp=nt.nodes.new('ShaderNodeSeparateXYZ'); rp=nt.nodes.new('ShaderNodeValToRGB'); mp=nt.nodes.new('ShaderNodeMapRange'); mp.inputs[1].default_value=-1
nt.links.new(tc.outputs['Generated'],sp.inputs[0]); nt.links.new(sp.outputs['Z'],mp.inputs[0]); nt.links.new(mp.outputs[0],rp.inputs[0]); e=rp.color_ramp.elements
e[0].position=0; e[0].color=(.20,.15,.13,1); e[1].position=1; e[1].color=(.85,.9,1,1)
for p,c in ((.42,(.30,.24,.22,1)),(.56,(1.25,1.12,.95,1)),(.70,(.55,.55,.6,1))): x=e.new(p); x.color=c
nt.links.new(rp.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.85
def area(loc,power,size,col,tgt=(0,0,1.2)):
    l=bpy.data.lights.new('l','AREA'); l.energy=power; l.size=size; l.color=col; o=bpy.data.objects.new('l',l); S.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
area((-3,-5,6),330,2.2,(1,.93,.82)); area((4,-3,2.5),70,3,(.75,.85,1)); area((0,5,5),160,3,(1,.95,.9))
S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.use_denoising=True; S.cycles.max_bounces=5; S.view_settings.view_transform='Standard'
def real(objs):
    dg=bpy.context.evaluated_depsgraph_get(); out=[]
    for o in objs:
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); 
        if 'Col' not in me.color_attributes: me.color_attributes.new('Col','FLOAT_COLOR','POINT')
        n=bpy.data.objects.new(o.name,me); S.collection.objects.link(n); out.append(n); bpy.data.objects.remove(o)
    return out
def joined(objs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; o.name=name; return o
def paintgem(o,cols):
    me=o.data; a=me.color_attributes.get('Col'); 
    if a: me.color_attributes.remove(a)
    at=me.color_attributes.new('Col','FLOAT_COLOR','CORNER'); base,deep,hi=[Vector(lin(h)[:3]) for h in cols]; L=Vector((-.55,-.6,.6)).normalized(); r=random.Random(2)
    zs=[v.co.z for v in me.vertices]; z0,z1=min(zs),max(zs)
    for p in me.polygons:
        k=p.normal.dot(L)+r.uniform(-.22,.22)
        for li in p.loop_indices:
            z=(me.vertices[me.loops[li].vertex_index].co.z-z0)/(z1-z0); c=deep.lerp(base,max(0,min(1,.55+k*.7))); c=c.lerp(hi,max(0,min(.95,(k-.35)*1.6))); c=c.lerp(hi,.55*max(0,.35-z)/.35); at.data[li].color=(*c,1)
def bake(high,low,name,size):
    img=bpy.data.images.new(name,size,size,alpha=False); m=bpy.data.materials.new('T_'+name); m.use_nodes=True; t=m.node_tree; n=t.nodes.new('ShaderNodeTexImage'); n.image=img; t.nodes.active=n
    low.data.materials.clear(); low.data.materials.append(m)
    for p in low.data.polygons: p.material_index=0
    bpy.ops.object.select_all(action='DESELECT'); high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active=low; S.cycles.samples=28
    bpy.ops.object.bake(type='COMBINED',use_selected_to_active=True,cage_extrusion=.035,max_ray_distance=.09,margin=10,use_clear=True)
    img.filepath_raw=OUT+name+'.png'; img.file_format='PNG'; img.save(); p=t.nodes['Principled BSDF']; t.links.new(n.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=1; return img
def lowof(high,name,tris):
    me=high.data.copy(); o=bpy.data.objects.new(name,me); S.collection.objects.link(o); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-4); bm.to_mesh(me); bm.free()
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    n=sum(len(p.vertices)-2 for p in me.polygons)
    if n>tris: d=o.modifiers.new('d','DECIMATE'); d.ratio=tris/n; bpy.ops.object.modifier_apply(modifier='d')
    for p in o.data.polygons: p.use_smooth=True
    if hasattr(o.data,'normals_split_custom_set'): 
        try: bpy.ops.mesh.customdata_custom_splitnormals_clear()
        except Exception: pass
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    for uv in list(o.data.uv_layers): o.data.uv_layers.remove(uv)
    o.data.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.004); bpy.ops.object.mode_set(mode='OBJECT'); return o
cam=bpy.data.cameras.new('c'); C=bpy.data.objects.new('c',cam); S.collection.objects.link(C); S.camera=C; cam.lens=70
import time; info={}
for name,fn,gem,tris in SET:
    if only and name not in only: continue
    t0=time.time(); P.clear(); fn(); body=joined(real(P),name+'_hi'); gemo=None
    if gem: P.clear(); gem[1](); gemo=joined(real(P),name+'_gem'); paintgem(gemo,gem[2])
    ph=None
    n=sum(len(p.vertices)-2 for p in body.data.polygons)
    if mode=='look':
        S.render.resolution_x=S.render.resolution_y=420; S.cycles.samples=24; C.location=(1.4,-8.2,2.6); C.rotation_euler=(Vector((0,0,1.25))-C.location).to_track_quat('-Z','Y').to_euler(); S.render.filepath=OUT+'look_'+name+'.png'; bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(body); 
        if gemo: bpy.data.objects.remove(gemo)
    else:
        if gemo: gemo.hide_render=True
        lo=lowof(body,name,tris); body.hide_render=False; bake(body,lo,name,1024 if name!='Pedestal' else 512); bpy.data.objects.remove(body); parts=[lo]
        if gemo: gemo.hide_render=False; g=lowof(gemo,name+'_Gem',9999); 
        if gemo:
            for p in g.data.polygons: p.use_smooth=False
            bake(gemo,g,name+'_Gem',256); bpy.data.objects.remove(gemo); parts.append(g)
        bpy.ops.object.select_all(action='DESELECT')
        for o in parts: o.select_set(True)
        info[name]=[sum(len(p.vertices)-2 for p in o.data.polygons) for o in parts]
        bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',use_selection=True,export_yup=True,export_apply=True,export_image_format='AUTO')
        for o in parts: o.hide_render=True; o.location.x=1000
    print('DONE',name,n,info.get(name),round(time.time()-t0,1),flush=True)
if info: json.dump(info,open(OUT+'info_%s.json'%('_'.join(only) if only else 'all'),'w'))
