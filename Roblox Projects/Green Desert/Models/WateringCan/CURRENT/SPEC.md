# WateringCan — SPEC (V1, CURRENT)

**What it is:** Watering Can (galvanized), the 3D model `ReplicatedStorage.Assets.Models.WateringCan`, made in Blender from the owner's concept board. A galvanized can: drum body with a half lid and water inside, a carry handle arched over the top (where the hand holds it), a loop handle at the back, a long spout with a perforated rose and a riveted leaf plate.

**Used by:** tool `WateringCan`, built by ToolModels.BUILD.WateringCan (mode `fan`). The script side is saved in WaterSystem_V16 (ItemsKit for the bottle).

**Fidelity:** this save is a property list, not a native model file. The model lives in the place file; the Blender source
is on the owner's PC: `Roblox Projects/Green Desert/WateringCan/` (`WateringCan_Source.blend`, `WateringCan.fbx`, `WateringCan.glb`,
`_previews/`). Uploaded model asset: 107861593087803 (creator user 1376127518, moderation Approved). Triangles: about 6,100 triangles.

## Model
- Model attribute `Source` points at the .blend and the asset id.
- Imported at 100x and scaled with `ScaleTo` (scale 0.0100); extents 1.20 x 2.45 x 2.62 studs.
- Markers: Can_GripPoint (top of the carry handle), Can_FrontPoint, Can_UpPoint, Can_MuzzlePoint (the rose). CAN_GRIP = identity. Marker parts are invisible (Transparency 1); the tool builder reads them and does not copy them.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material | Transparency |
|---|---|---|---|---|---|---|
| Can_Dark | MeshPart | rbxassetid://135065229030831 | 0.306, 0.257, 0.199 | 0.200, 0.220, 0.239 | SmoothPlastic | 0.00 |
| Can_FrontPoint.001 (marker) | MeshPart | rbxassetid://129037797433343 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Can_GripPoint.001 (marker) | MeshPart | rbxassetid://113434008882033 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Can_LeafVein | MeshPart | rbxassetid://133264438640108 | 0.010, 0.160, 0.015 | 0.184, 0.478, 0.133 | SmoothPlastic | 0.00 |
| Can_Leaf | MeshPart | rbxassetid://90365223084833 | 0.012, 0.168, 0.327 | 0.361, 0.722, 0.227 | SmoothPlastic | 0.00 |
| Can_Metal | MeshPart | rbxassetid://81131261758932 | 1.120, 1.252, 2.254 | 0.663, 0.698, 0.722 | Metal | 0.00 |
| Can_MuzzlePoint.001 (marker) | MeshPart | rbxassetid://136605964581410 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Can_Plate.001 | MeshPart | rbxassetid://84713986185153 | 0.020, 0.340, 0.420 | 0.886, 0.898, 0.906 | SmoothPlastic | 0.00 |
| Can_Trim | MeshPart | rbxassetid://128748740551215 | 1.180, 1.597, 2.618 | 0.557, 0.592, 0.616 | Metal | 0.00 |
| Can_UpPoint.001 (marker) | MeshPart | rbxassetid://96721493808954 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Can_Water.001 | MeshPart | rbxassetid://119830947832658 | 1.060, 0.020, 1.060 | 0.247, 0.682, 0.941 | SmoothPlastic | 0.20 |

## Verified / not verified
- Verified (Studio play tests, 2026-12-07 and 2026-12-09): Equips with the hand near the grip, rose ahead and low, 2 pours used 2 water each, no warnings. All seven water-tool templates build with no warnings.
- Not verified: a real phone, two players at once. Concept-board balance stats were not applied (Config numbers unchanged, all TBD).
