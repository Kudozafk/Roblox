# MapStreaming — SPEC (V1, CURRENT)

**What it is:** Workspace streaming so phones and other weak devices load only the map near the player, plus the script and
settings that keep every system working with it. At spawn a screen holds about 26,000 parts instead of about 51,000
(Studio count, streaming on vs off).

## Place settings (saved in the place file, not as scripts)
| Setting | Value |
|---|---|
| `Workspace.StreamingEnabled` | true |
| `StreamingTargetRadius` | 512 |
| `StreamingMinRadius` | 160 |
| `StreamOutBehavior` | Opportunistic (low-memory devices drop far parts first) |
| `StreamingIntegrityMode` | MinimumRadiusPause (no falling through unloaded ground) |

## Models that are always loaded (`ModelStreamingMode = Persistent`)
`Workspace.Map.Market.DesertVillager`; the camel (set by `CamelRide`); every `WaterSource` (the 11 hidden springs and waterfall sources,
and `Workspace.Gameplay.WaterSources`, a new model holding `OasisWater` and `PondWaterSource`); `Workspace.Lobby.Boards.*`;
`Workspace.Map.CloudWall` (now a Model so it can be Persistent). Planted bushes and trees are `Atomic` (Water.Restore).

## Script
| File | Type | Role |
|---|---|---|
| `ServerScriptService.World.MapGround.luau` | Script | Reads the ground once at start (120 x 120 tiles over restore zone 1) and publishes it as the string attribute `Workspace.MapGround` (one character per tile: material index and height step). The World Map (GameUI_V7) draws far ground from it. Skipped on lobby servers |

## Other scripts changed for streaming (saved in their own assets)
`Water.Restore`, `GrowthJuice` (WaterSystem_V14); `CamelRide` (CamelRide_V4); `WorldClient` (WorldAtmosphere_V4); `LobbyUI` (PreLobby_V2);
`GameUI` (GameUI_V7); the `DesertMap` builder (DesertMap_V3).

## Tested (Studio, PC)
Title screen complete; a far corner (-820, 640) loaded and the player stood on it; 13 of 13 water sources, villager, camel and the tent light present;
the map's ground matched the real ground on all 223 tiles checked near the player; console clean. Streaming on vs off: parts 25,594 vs 53,070,
objects 96,719 vs 128,174.

## Not verified
A real phone (Studio frame rate was about 15 either way, so it can't show device smoothness); two players at once.
