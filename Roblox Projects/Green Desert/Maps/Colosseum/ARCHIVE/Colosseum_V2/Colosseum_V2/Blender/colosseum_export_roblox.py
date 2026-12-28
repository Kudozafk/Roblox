
# Green Desert - Colosseum: Roblox export package.
# Every unique mesh is exported once (local space, Y-up), split by material and kept under the MeshPart triangle limit;
# every object becomes a placement (Roblox CFrame + Size). Simplified collision meshes for the arch modules.
import bpy, bmesh, math, os, json, shutil
from mathutils import Vector, Matrix
ROOT = r"C:\Users\darkh\OneDrive\Documentos\Roblox Projects\Green Desert\Colosseum"
OUT = os.path.join(ROOT, "Export_Roblox")
if os.path.isdir(OUT): shutil.rmtree(OUT)
for d in ("Meshes", "Collision", "Textures"): os.makedirs(os.path.join(OUT, d), exist_ok=True)
TRI_LIMIT = 18000
C = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))          # Blender (Z-up) -> Roblox (Y-up): X=x, Y=z, Z=-y
SKIP_OBJ = ("Env_Ground",)
sc = bpy.context.scene
tmpcol = bpy.data.collections.new("_export_tmp"); sc.collection.children.link(tmpcol)
def export_mesh(me_src, name, folder, mat_index=None):
    bm = bmesh.new(); bm.from_mesh(me_src)
    if mat_index is not None:
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != mat_index], context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
    if not bm.faces: bm.free(); return []
    # split into chunks under the triangle limit (along the longest axis)
    faces = list(bm.faces); n = math.ceil(len(faces) / TRI_LIMIT)
    lo = Vector((min(v.co.x for v in bm.verts), min(v.co.y for v in bm.verts), min(v.co.z for v in bm.verts)))
    hi = Vector((max(v.co.x for v in bm.verts), max(v.co.y for v in bm.verts), max(v.co.z for v in bm.verts)))
    ax = max(range(3), key=lambda i: hi[i] - lo[i])
    faces.sort(key=lambda f: f.calc_center_median()[ax])
    bm.faces.index_update()
    chunks = [[f.index for f in faces[k * len(faces) // n:(k + 1) * len(faces) // n]] for k in range(n)]
    tmp_me = bpy.data.meshes.new("tmp"); bm.to_mesh(tmp_me); bm.free()
    out = []
    for ci, ch in enumerate(chunks):
        keep = set(ch)
        b2 = bmesh.new(); b2.from_mesh(tmp_me); b2.faces.ensure_lookup_table()
        bmesh.ops.delete(b2, geom=[f for f in b2.faces if f.index not in keep], context='FACES')
        bmesh.ops.delete(b2, geom=[v for v in b2.verts if not v.link_faces], context='VERTS')
        pname = name + (f"_P{ci+1}" if n > 1 else "")
        me = bpy.data.meshes.new(pname); b2.to_mesh(me); b2.free()
        if mat_index is not None: me.materials.append(me_src.materials[mat_index])
        cb = Vector([(min(v.co[i] for v in me.vertices) + max(v.co[i] for v in me.vertices)) / 2 for i in range(3)])
        sz = Vector([max(v.co[i] for v in me.vertices) - min(v.co[i] for v in me.vertices) for i in range(3)])
        o = bpy.data.objects.new(pname, me); tmpcol.objects.link(o)
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, folder, pname + ".fbx"), use_selection=True, object_types={'MESH'},
                                 axis_forward='-Z', axis_up='Y', global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE',
                                 bake_space_transform=True, mesh_smooth_type='FACE', use_mesh_modifiers=True, path_mode='STRIP', add_leaf_bones=False)
        out.append({"name": pname, "tris": len(me.polygons), "center": cb, "size": sz,
                    "material": me_src.materials[mat_index].name if mat_index is not None else None})
        bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
    bpy.data.meshes.remove(tmp_me)
    return out
# ---------- unique meshes ----------
users = {}
for ob in bpy.data.objects:
    if ob.type != 'MESH' or ob.hide_render or ob.name in SKIP_OBJ: continue
    if any(c.hide_render for c in ob.users_collection): continue
    users.setdefault(ob.data.name, []).append(ob)
PARTS = {}; tri_meshes = 0
for mname, obs in users.items():
    me = bpy.data.meshes[mname]; used = sorted({p.material_index for p in me.polygons})
    parts = []
    for mi in used: parts += export_mesh(me, f"{mname}__{me.materials[mi].name}", "Meshes", mi)
    PARTS[mname] = parts; tri_meshes += sum(p["tris"] for p in parts)
# ---------- simplified collision for arch modules (piers + lintel + parapet/column blocks) ----------
COLDEF = {}
def colmesh(name, boxes):
    bm = bmesh.new()
    for (x0, x1, y0, y1, z0, z1) in boxes:
        bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)) @ Matrix.Diagonal((x1 - x0, y1 - y0, z1 - z0, 1)))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(bpy.data.materials["CO_Stone"])
    parts = export_mesh(me, name, "Collision", 0); bpy.data.meshes.remove(me); return parts
def arch_boxes(W, D, H, O, hs, col=False, parapet=False):
    r = O / 2
    b = [(-W / 2, -r, 0, D, 0, H), (r, W / 2, 0, D, 0, H), (-r, r, 0, D, hs + r, H)]
    if col: b.append((-W / 2 - 1.2, -W / 2 + 1.2, -1.4, 0.0, 0, H - 2.6))
    if parapet: b.append((-r, r, 0.35, 1.85, 0, 2.7))
    return b
G = {"__name__": "g"}; _src = open(os.path.join(ROOT, "scripts", "colosseum_v2.py"), encoding="utf-8").read()
exec(_src.split("# ---------------- clean ----------------")[0] + _src.split("# ---------------- ellipse ----------------")[1].split("# ---------------- bmesh builders ----------------")[0], G)
bf = G["bay_frame"]; NB = G["NB"]
W1 = sum(bf(i, 0)[2] for i in range(NB)) / NB; W2 = sum(bf(i, G["R2"])[2] for i in range(NB)) / NB; W3 = sum(bf(i, G["R3"])[2] for i in range(NB)) / NB
for nm, args in {"KIT_R1_Storey1": (W1, 4.0, 18.0, 7.2, 9.6, True, False), "KIT_R1_Storey2": (W1, 4.0, 19.0, 7.2, 10.0, True, True),
                 "KIT_R1_Storey3": (W1, 4.0, 19.0, 7.2, 10.0, True, True), "KIT_R2_Storey1": (W2, 3.0, 18.0, 6.2, 8.8), "KIT_R2_Storey2": (W2, 3.0, 19.0, 6.2, 9.4),
                 "KIT_R3_Storey1": (W3, 3.0, 18.0, 4.8, 6.4), "KIT_R3_Storey2": (W3, 3.0, 19.0, 4.8, 6.6)}.items():
    COLDEF[nm] = colmesh("COL_" + nm, arch_boxes(*args))
COLDEF["KIT_Portal"] = colmesh("COL_KIT_Portal", [(-9, -5, -5, 0.2, 0, 36.6), (5, 9, -5, 0.2, 0, 36.6), (-5, 5, -5, 0.2, 18.5, 36.6), (-7.5, -4.5, -7.4, -4.4, 0, 28), (4.5, 7.5, -7.4, -4.4, 0, 28)])
# ---------- placements (Roblox space) ----------
def cf(mw, c_local):
    pos = mw @ c_local
    R = mw.to_3x3().normalized()
    Rr = C @ R @ C.transposed(); p = C @ pos
    return [round(p.x, 4), round(p.y, 4), round(p.z, 4)] + [round(Rr[i][j], 6) for i in range(3) for j in range(3)]
def scaled(mw, s):
    sc_ = mw.to_scale(); v = Vector((s.x * sc_.x, s.y * sc_.y, s.z * sc_.z))
    return [round(v.x, 4), round(v.z, 4), round(v.y, 4)]
PL = []; counts = {}
for mname, obs in users.items():
    for ob in obs:
        grp = ob.users_collection[0].name
        for p in PARTS[mname]:
            PL.append({"mesh": p["name"], "material": p["material"], "group": grp, "object": ob.name,
                       "cframe": cf(ob.matrix_world, p["center"]), "size": scaled(ob.matrix_world, p["size"]),
                       "collide": not grp.startswith(("DET_Vegetation", "DET_Roots", "DET_Banners", "DET_Inscriptions")) and mname not in COLDEF,
                       "double_sided": mname.startswith(("DET_Grass", "DET_Banner"))})
            counts[grp] = counts.get(grp, 0) + 1
        for p in COLDEF.get(mname, []):
            PL.append({"mesh": p["name"], "material": None, "group": "Collision", "object": ob.name,
                       "cframe": cf(ob.matrix_world, p["center"]), "size": scaled(ob.matrix_world, p["size"]), "collide": True, "invisible": True})
# ---------- materials / textures manifest ----------
MATS = {}
for m in bpy.data.materials:
    if "roblox_texture_set" in m:
        ts = m["roblox_texture_set"]
        MATS[m.name] = {"ColorMap": f"Textures/{ts}_Color.png", "NormalMap": f"Textures/{ts}_Normal.png", "RoughnessMap": f"Textures/{ts}_Roughness.png",
                        "Tint": list(m["roblox_tint"]) if "roblox_tint" in m else [1, 1, 1]}
        for suf in ("_Color", "_Normal", "_Roughness"):
            src = os.path.join(ROOT, "Textures", ts + suf + ".png")
            if os.path.exists(src): shutil.copy2(src, os.path.join(OUT, "Textures"))
uniq = {pl["mesh"] for pl in PL}
inst_tris = 0
tri_of = {p["name"]: p["tris"] for ps in list(PARTS.values()) + list(COLDEF.values()) for p in ps}
for pl in PL:
    if not pl.get("invisible"): inst_tris += tri_of[pl["mesh"]]
json.dump({"units": "studs (1 Blender unit = 1 stud)", "axes": "Roblox: X = Blender X, Y = Blender Z, Z = -Blender Y",
           "origin": "colosseum centre at ground level (arena floor = Y 0); add the site CFrame when placing",
           "mesh_pivot": "each cframe is the centre of the mesh bounding box (Roblox MeshPart pivot)",
           "materials": MATS, "placements": PL}, open(os.path.join(OUT, "colosseum_placements.json"), "w"), indent=0)
bpy.data.collections.remove(tmpcol)
STATS = {"mesh_files": len([f for f in os.listdir(os.path.join(OUT, "Meshes"))]), "collision_files": len(os.listdir(os.path.join(OUT, "Collision"))),
         "placements": len(PL), "unique_part_meshes": len(uniq), "tris_unique": tri_meshes, "tris_rendered": inst_tris,
         "max_part_tris": max(tri_of.values()), "by_group": counts}
