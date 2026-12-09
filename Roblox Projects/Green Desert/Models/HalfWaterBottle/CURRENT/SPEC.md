# HalfWaterBottle — SPEC (V1, CURRENT)

**What it is:** Half Cut Water Bottle, the 3D model `ReplicatedStorage.Assets.Models.HalfWaterBottle`, made in Blender from the owner's concept board. A cut-off plastic bottle: clear plastic, water inside, white label with a blue stripe, blue cap ring and a leaf mark. Built by the Items kit from this model (not by ToolModels).

**Used by:** tool `WaterBottle (the Items kit's HalfWaterBottle)`, built by ServerScriptService.Kits.Items.Tools fromTemplate (ItemsKit, `upright = true` in Shared.Kits.Items.Config). The script side is saved in WaterSystem_V16 (ItemsKit for the bottle).

**Fidelity:** this save is a property list, not a native model file. The model lives in the place file; the Blender source
is on the owner's PC: `Roblox Projects/Green Desert/HalfWaterBottle/` (`HalfWaterBottle_Source.blend`, `HalfWaterBottle.fbx`, `HalfWaterBottle.glb`,
`_previews/`). Uploaded model asset: 132235520101335 (creator user 1376127518, moderation Approved). Triangles: see the .blend.

## Model
- Model attribute `Source` points at the .blend and the asset id.
- Imported at 100x and scaled with `ScaleTo` (scale 0.0100); extents 0.78 x 1.18 x 0.75 studs.
- Markers: none (the kit places the model by its Handle part, upright). Marker parts are invisible (Transparency 1); the tool builder reads them and does not copy them.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material | Transparency |
|---|---|---|---|---|---|---|
| HWB_Cap | MeshPart | rbxassetid://120483037805588 | 0.380, 0.230, 0.380 | 0.118, 0.357, 0.722 | SmoothPlastic | 0.00 |
| HWB_Label | MeshPart | rbxassetid://122166050795348 | 0.732, 0.210, 0.732 | 1.000, 1.000, 1.000 | SmoothPlastic | 0.00 |
| HWB_LeafVein | MeshPart | rbxassetid://77264553545240 | 0.018, 0.117, 0.010 | 0.243, 0.561, 0.165 | SmoothPlastic | 0.00 |
| HWB_Leaf | MeshPart | rbxassetid://140226764684751 | 0.341, 0.239, 0.012 | 0.494, 0.851, 0.341 | SmoothPlastic | 0.00 |
| HWB_Plastic | MeshPart | rbxassetid://126929722482207 | 0.744, 0.977, 0.744 | 0.851, 0.941, 1.000 | Glass | 0.50 |
| HWB_Stripe | MeshPart | rbxassetid://92689098896269 | 0.736, 0.210, 0.736 | 0.118, 0.357, 0.722 | SmoothPlastic | 0.00 |
| HWB_Water | MeshPart | rbxassetid://128264494739399 | 0.670, 0.710, 0.670 | 0.310, 0.765, 1.000 | SmoothPlastic | 0.25 |
| Handle | Part |  | 0.620, 0.620, 0.620 | 0.639, 0.635, 0.647 | Plastic | 1.00 |

## Verified / not verified
- Verified (Studio play tests, 2026-12-07 and 2026-12-09): Equips upright and pours; console clean. All seven water-tool templates build with no warnings.
- Not verified: a real phone, two players at once. Concept-board balance stats were not applied (Config numbers unchanged, all TBD).
