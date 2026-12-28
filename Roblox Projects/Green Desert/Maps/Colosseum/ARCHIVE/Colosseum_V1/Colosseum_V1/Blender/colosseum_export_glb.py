
# Green Desert - Colosseum: GLB upload packs for Roblox (one pack per texture set; textures embedded).
import bpy, bmesh, math, os, json
from mathutils import Vector
ROOT = r"C:\Users\darkh\OneDrive\Documentos\Roblox Projects\Green Desert\Colosseum"
OUT = os.path.join(ROOT, "Export_Roblox", "GLB"); os.makedirs(OUT, exist_ok=True)
for f in os.listdir(OUT): os.remove(os.path.join(OUT, f))
TRI_LIMIT = 18000
PACK = {"CO_Stone": "Stone", "CO_StoneWarm": "Stone", "CO_StoneShade": "Shade", "CO_StoneTrim": "Trim", "CO_StoneDark": "Dark",
        "CO_Sand": "Sand", "CO_DeadWood": "Nature", "CO_DryPlant": "Nature", "CO_Cloth": "Nature"}
SUBST = {"CO_StoneWarm": "CO_Stone"}            # warm stone = same maps, tinted in Studio
sc = bpy.context.scene
users = {}
for ob in bpy.data.objects:
    if ob.type != 'MESH' or ob.hide_render or ob.name == "Env_Ground": continue
    if any(c.hide_render for c in ob.users_collection): continue
    users.setdefault(ob.data.name, []).append(ob)
col = bpy.data.collections.get("_glb_tmp") or bpy.data.collections.new("_glb_tmp")
if col.name not in sc.collection.children: sc.collection.children.link(col)
packs = {}
for mname in users:
    me_src = bpy.data.meshes[mname]
    for mi in sorted({p.material_index for p in me_src.polygons}):
        mat = me_src.materials[mi]
        bm = bmesh.new(); bm.from_mesh(me_src)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != mi], context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
        faces = list(bm.faces); n = max(1, math.ceil(len(faces) / TRI_LIMIT))
        lo = [min(v.co[i] for v in bm.verts) for i in range(3)]; hi = [max(v.co[i] for v in bm.verts) for i in range(3)]
        ax = max(range(3), key=lambda i: hi[i] - lo[i])
        faces.sort(key=lambda f: f.calc_center_median()[ax]); bm.faces.index_update()
        chunks = [[f.index for f in faces[k * len(faces) // n:(k + 1) * len(faces) // n]] for k in range(n)]
        tmp = bpy.data.meshes.new("tmp"); bm.to_mesh(tmp); bm.free()
        for ci, ch in enumerate(chunks):
            keep = set(ch); b2 = bmesh.new(); b2.from_mesh(tmp)
            bmesh.ops.delete(b2, geom=[f for f in b2.faces if f.index not in keep], context='FACES')
            bmesh.ops.delete(b2, geom=[v for v in b2.verts if not v.link_faces], context='VERTS')
            pname = f"{mname}__{mat.name}" + (f"_P{ci+1}" if n > 1 else "")
            me = bpy.data.meshes.new(pname); b2.to_mesh(me); b2.free()
            me.materials.append(bpy.data.materials[SUBST.get(mat.name, mat.name)])
            o = bpy.data.objects.new(pname, me); col.objects.link(o)
            packs.setdefault(PACK[mat.name], []).append(o)
        bpy.data.meshes.remove(tmp)
report = {}
for pk, obs in packs.items():
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    path = os.path.join(OUT, f"Colosseum_{pk}.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_yup=True, export_apply=False,
                              export_materials='EXPORT', export_image_format='AUTO', export_texcoords=True, export_normals=True,
                              export_animations=False, export_skins=False, export_morph=False, export_cameras=False, export_lights=False)
    report[pk] = {"objects": len(obs), "tris": sum(len(o.data.polygons) for o in obs), "MB": round(os.path.getsize(path) / 1e6, 2)}
for o in list(col.objects):
    me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
bpy.data.collections.remove(col)
# compact placements for the Studio builder (visible pieces only; no collision boxes)
J = json.load(open(os.path.join(ROOT, "Export_Roblox", "colosseum_placements.json")))
rows = []
for p in J["placements"]:
    if p.get("invisible"): continue
    rows.append([p["mesh"], [round(x, 3) for x in p["cframe"][:3]] + [round(x, 5) for x in p["cframe"][3:]], [round(x, 3) for x in p["size"]],
                 1 if p["collide"] else 0, 1 if p.get("double_sided") else 0, p["group"]])
compact = json.dumps(rows, separators=(",", ":"))
open(os.path.join(ROOT, "Export_Roblox", "colosseum_placements_compact.json"), "w").write(compact)
REPORT = {"packs": report, "rows": len(rows), "compact_KB": round(len(compact) / 1024, 1)}
