# WaterSprayer — SPEC (V1, CURRENT)

**What it is:** Water Sprayer (backpack sprayer), the 3D model `ReplicatedStorage.Assets.Models.WaterSprayer`, made in Blender from the owner's concept board. A backpack sprayer: a white tank with a blue cap, pump and straps worn on the back (Model Backpack, PackHandle welded to the upper torso while in hand), a black-and-blue spray wand in the right hand, and a black hose (a Beam from the tank's outlet to the wand's grip).

**Used by:** tool `WaterSprayer`, built by ToolModels.BUILD.WaterSprayer (mode `mist`). The script side is saved in WaterSystem_V16 (ItemsKit for the bottle).

**Fidelity:** this save is a property list, not a native model file. The model lives in the place file; the Blender source
is on the owner's PC: `Roblox Projects/Green Desert/WaterSprayer/` (`WaterSprayer_Source.blend`, `WaterSprayer.fbx`, `WaterSprayer.glb`,
`_previews/`). Uploaded model asset: 130655618553407 (creator user 1376127518, moderation Approved). Triangles: see the .blend.

## Model
- Model attribute `Source` points at the .blend and the asset id.
- Imported at 100x and scaled with `ScaleTo` (scale 0.0100); extents 2.31 x 2.30 x 3.37 studs.
- Markers: Pack_BackPoint, Pack_InPoint, Pack_UpPoint, Pack_HoseOut, Wand_GripPoint, Wand_FrontPoint, Wand_UpPoint, Wand_MuzzlePoint, Wand_HoseIn. WAND_GRIP tips the wand 18 degrees down; PACK_OFFSET places the tank in the Shop picture. Marker parts are invisible (Transparency 1); the tool builder reads them and does not copy them.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material | Transparency |
|---|---|---|---|---|---|---|
| Pack_BackPoint.001 (marker) | MeshPart | rbxassetid://92199559191626 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Pack_Black | MeshPart | rbxassetid://85897367733526 | 1.215, 2.265, 1.125 | 0.133, 0.149, 0.169 | SmoothPlastic | 0.00 |
| Pack_Blue | MeshPart | rbxassetid://76965177430899 | 0.469, 0.220, 0.469 | 0.110, 0.384, 0.788 | SmoothPlastic | 0.00 |
| Pack_HoseOut.001 (marker) | MeshPart | rbxassetid://106637387968357 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Pack_InPoint.001 (marker) | MeshPart | rbxassetid://112208994412332 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Pack_Leaf.001 | MeshPart | rbxassetid://74133917834422 | 0.454, 0.573, 0.020 | 0.471, 0.839, 0.294 | SmoothPlastic | 0.00 |
| Pack_LeafVein.001 | MeshPart | rbxassetid://119428453511237 | 0.338, 0.470, 0.012 | 0.243, 0.561, 0.165 | SmoothPlastic | 0.00 |
| Pack_Metal | MeshPart | rbxassetid://78531013499752 | 0.920, 2.000, 0.550 | 0.722, 0.749, 0.776 | Metal | 0.00 |
| Pack_Panel | MeshPart | rbxassetid://74431280106587 | 1.000, 1.235, 0.045 | 0.749, 0.827, 0.902 | SmoothPlastic | 0.00 |
| Pack_Tank.001 | MeshPart | rbxassetid://103543458393925 | 1.250, 1.650, 0.800 | 0.863, 0.910, 0.953 | SmoothPlastic | 0.00 |
| Pack_UpPoint.001 (marker) | MeshPart | rbxassetid://92281700518387 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Wand_Black | MeshPart | rbxassetid://103492542598897 | 0.180, 0.752, 2.638 | 0.133, 0.149, 0.169 | SmoothPlastic | 0.00 |
| Wand_Blue | MeshPart | rbxassetid://89278240207829 | 0.170, 0.526, 2.314 | 0.110, 0.384, 0.788 | SmoothPlastic | 0.00 |
| Wand_FrontPoint.001 (marker) | MeshPart | rbxassetid://97168955535177 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Wand_GripPoint.001 (marker) | MeshPart | rbxassetid://93495571983769 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Wand_HoseIn.001 (marker) | MeshPart | rbxassetid://88292910989736 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Wand_Metal | MeshPart | rbxassetid://102088088302863 | 0.080, 0.080, 2.000 | 0.722, 0.749, 0.776 | Metal | 0.00 |
| Wand_MuzzlePoint.001 (marker) | MeshPart | rbxassetid://133278290858986 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Wand_UpPoint.001 (marker) | MeshPart | rbxassetid://140581516871905 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |

## Verified / not verified
- Verified (Studio play tests, 2026-12-07 and 2026-12-09): Tank on the back while held, removed on unequip, mist from the wand's nozzle. All seven water-tool templates build with no warnings.
- Not verified: a real phone, two players at once. Concept-board balance stats were not applied (Config numbers unchanged, all TBD).
