# WaterBucket — SPEC (V1, CURRENT)

**What it is:** Water Bucket (galvanized), the 3D model `ReplicatedStorage.Assets.Models.WaterBucket`, made in Blender from the owner's concept board. A galvanized metal bucket: tapered body with pressed bands and a rolled rim, clear water inside, a wire bail with a wooden grip (the bucket hangs below the hand) and the leaf emblem on the front. Pours from its front lip.

**Used by:** tool `WaterBucket`, built by ToolModels.BUILD.WaterBucket (mode `splash`). The script side is saved in WaterSystem_V16 (ItemsKit for the bottle).

**Fidelity:** this save is a property list, not a native model file. The model lives in the place file; the Blender source
is on the owner's PC: `Roblox Projects/Green Desert/WaterBucket/` (`WaterBucket_Source.blend`, `WaterBucket.fbx`, `WaterBucket.glb`,
`_previews/`). Uploaded model asset: 79409485101285 (creator user 1376127518, moderation Approved). Triangles: see the .blend.

## Model
- Model attribute `Source` points at the .blend and the asset id.
- Imported at 100x and scaled with `ScaleTo` (scale 0.0100); extents 1.82 x 3.06 x 1.89 studs.
- Markers: Bucket_GripPoint (the wooden grip), Bucket_FrontPoint, Bucket_UpPoint, Bucket_MuzzlePoint (the front lip). BUCKET_GRIP = identity. Marker parts are invisible (Transparency 1); the tool builder reads them and does not copy them.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material | Transparency |
|---|---|---|---|---|---|---|
| Bucket_Band | MeshPart | rbxassetid://129093443966036 | 1.824, 2.057, 1.730 | 0.549, 0.584, 0.612 | Metal | 0.00 |
| Bucket_FrontPoint.001 (marker) | MeshPart | rbxassetid://99433343960164 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Bucket_GripPoint.001 (marker) | MeshPart | rbxassetid://104969452551291 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Bucket_Leaf.001 | MeshPart | rbxassetid://82468100054836 | 0.407, 0.510, 0.075 | 0.471, 0.839, 0.294 | SmoothPlastic | 0.00 |
| Bucket_LeafVein.001 | MeshPart | rbxassetid://72108805195987 | 0.304, 0.422, 0.015 | 0.243, 0.561, 0.165 | SmoothPlastic | 0.00 |
| Bucket_Metal | MeshPart | rbxassetid://95230234352131 | 1.640, 1.300, 1.640 | 0.639, 0.675, 0.702 | Metal | 0.00 |
| Bucket_MuzzlePoint.001 (marker) | MeshPart | rbxassetid://129037797433343 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Bucket_UpPoint.001 (marker) | MeshPart | rbxassetid://128253110111041 | 0.050, 0.050, 0.050 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Bucket_Water.001 | MeshPart | rbxassetid://115602336161460 | 1.525, 0.020, 1.525 | 0.247, 0.682, 0.941 | SmoothPlastic | 0.20 |
| Bucket_Wood | MeshPart | rbxassetid://125507111519184 | 0.500, 0.170, 0.170 | 0.604, 0.416, 0.227 | Wood | 0.00 |

## Verified / not verified
- Verified (Studio play tests, 2026-12-07 and 2026-12-09): Hangs below the hand, splash from the lip. All seven water-tool templates build with no warnings.
- Not verified: a real phone, two players at once. Concept-board balance stats were not applied (Config numbers unchanged, all TBD).
