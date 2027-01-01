# The bridge (2027-01-01)

- `ReplicatedStorage.Shared.Water.Config`, `Config.Restore.NoGrow`: `{ path="Map.Landmarks.Bridge", from=Vector2.new(71.7,61.2), to=Vector2.new(294.3,217.3), wide=17 }`
- `ServerScriptService.Water.Restore`, `noGrowShapes`: a rule with `from` is a strip along a line.
- Terrain: Grass and LeafyGrass in the strip are Sand. The old cells are kept in the place as `ServerStorage.Archive.Terrain_UnderBridge_2027-01-01_Before` (TerrainRegion, attribute Corner).

Both scripts are saved in WaterSystem_V22.
