import sys; sys.path.insert(0,'/home/claude/icons')
import bpy; from kit import *
R='/tmp/repo/Roblox/Roblox Projects/Green Desert/Models/'
import glob,math
for k,g,v in(('JetpackPic',glob.glob(R+'WaterJetpack/CURRENT/**/WaterJetpack.glb',recursive=True)[0],(0,8)),('StaffPic',glob.glob(R+'MagicWaterStaff/CURRENT/**/MagicWaterStaff.glb',recursive=True)[0],(0,6))):
    for back in (0,180):
        co=setup(640,48); before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=g); new=[o for o in bpy.data.objects if o not in before]
        frame(co,v[0]+back+(-20),v[1]); bpy.context.scene.render.filepath=f'/home/claude/icons/out/{k}_{back}.png'; bpy.ops.render.render(write_still=True)
