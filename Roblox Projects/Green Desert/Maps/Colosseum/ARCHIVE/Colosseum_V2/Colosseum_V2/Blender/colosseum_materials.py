
# Green Desert - Colosseum Phase 4: UVs (stud-scale box mapping), recess shading, PBR materials.
import bpy, bmesh, math, os
TEX = r"C:\Users\darkh\OneDrive\Documentos\Roblox Projects\Green Desert\Colosseum\Textures"
STONE, LIGHT, DARK, SAND, WOOD, WARM, SHADE = range(7)
TILE = {STONE: 16.0, LIGHT: 12.0, DARK: 8.0, SAND: 24.0, WOOD: 8.0, WARM: 16.0, SHADE: 16.0}
SETS = {"CO_Stone": ("Travertine_Ashlar", None), "CO_StoneTrim": ("Travertine_Trim", None),
        "CO_StoneDark": ("Rubble_Core", None), "CO_Sand": ("Desert_Sand", None),
        "CO_Wood": ("Rubble_Core", (0.45, 0.33, 0.22)), "CO_StoneWarm": ("Travertine_Ashlar", (1.0, 0.93, 0.84)),
        "CO_StoneShade": ("Travertine_Ashlar_Shade", None)}
def img(name, noncolor):
    path = os.path.join(TEX, name + ".png")
    im = bpy.data.images.get(name + ".png") or bpy.data.images.load(path, check_existing=True)
    im.reload()
    im.colorspace_settings.name = 'Non-Color' if noncolor else 'sRGB'
    return im
def build(mat, prefix, tint):
    mat.use_nodes = True; nt = mat.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); out.location = (600, 0)
    b = nt.nodes.new("ShaderNodeBsdfPrincipled"); b.location = (300, 0)
    c = nt.nodes.new("ShaderNodeTexImage"); c.image = img(prefix + "_Color", False); c.location = (-500, 250)
    r = nt.nodes.new("ShaderNodeTexImage"); r.image = img(prefix + "_Roughness", True); r.location = (-500, -50)
    n = nt.nodes.new("ShaderNodeTexImage"); n.image = img(prefix + "_Normal", True); n.location = (-500, -350)
    nm = nt.nodes.new("ShaderNodeNormalMap"); nm.location = (0, -350); nm.inputs["Strength"].default_value = 1.0
    col = c.outputs["Color"]
    if tint:
        mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.location = (0, 250)
        mx.inputs[0].default_value = 1.0
        mx.inputs[6].default_value = col and (0, 0, 0, 1) or (0, 0, 0, 1)
        nt.links.new(col, mx.inputs[6]); mx.inputs[7].default_value = (tint[0], tint[1], tint[2], 1.0)
        col = mx.outputs[2]
    nt.links.new(col, b.inputs["Base Color"])
    nt.links.new(r.outputs["Color"], b.inputs["Roughness"])
    nt.links.new(n.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    nt.links.new(b.outputs["BSDF"], out.inputs["Surface"])
    mat["roblox_texture_set"] = prefix
    if tint: mat["roblox_tint"] = list(tint)
ORDER = ["CO_Stone", "CO_StoneTrim", "CO_StoneDark", "CO_Sand", "CO_Wood", "CO_StoneWarm", "CO_StoneShade"]
for nme in ORDER:
    m = bpy.data.materials.get(nme) or bpy.data.materials.new(nme)
    build(m, *SETS[nme])
SH = bpy.data.materials["CO_StoneShade"]
ARCH_R = {"KIT_R1": 3.6, "KIT_R2": 3.1, "KIT_R3": 2.4, "KIT_Portal": 5.0}
done = set()
for ob in bpy.data.objects:
    if ob.type != 'MESH' or ob.data.name in done or ob.data.name.startswith('DET_'): continue
    me = ob.data; done.add(me.name)
    while len(me.materials) < 7: me.materials.append(SH)
    if len(me.materials) >= 7 and me.materials[6] != SH: me.materials[6] = SH
    bm = bmesh.new(); bm.from_mesh(me)
    uv = bm.loops.layers.uv.get("UVMap") or bm.loops.layers.uv.new("UVMap")
    rr = None
    for k, v in ARCH_R.items():
        if me.name.startswith(k): rr = v
    for f in bm.faces:
        n = f.normal; c = f.calc_center_median()
        if me.name == "Cavea_Ruins_RibsAndStones" and f.material_index == WARM: f.material_index = DARK
        if f.material_index in (STONE, WARM):
            if n.z < -0.5: f.material_index = SHADE
            elif rr is not None and abs(n.y) < 0.5 and abs(c.x) <= rr + 0.05 and 0.05 < c.z and abs(c.y) < 8:
                f.material_index = SHADE
        S = TILE.get(f.material_index, 16.0) * (3.0 if me.name == 'Env_Ground' else 1.0)
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for l in f.loops:
            p = l.vert.co
            if az >= ax and az >= ay: l[uv].uv = (p.x / S, p.y / S)
            elif ax >= ay: l[uv].uv = (p.y / S, p.z / S)
            else: l[uv].uv = (p.x / S, p.z / S)
    bm.to_mesh(me); bm.free()
