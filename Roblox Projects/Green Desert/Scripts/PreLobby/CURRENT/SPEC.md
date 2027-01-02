# PreLobby — SPEC (V8, CURRENT)

## Changed in V8 (2027-01-02)
- The back-to-lobby button: Roblox sent players back into the same server. Each player now goes alone with `ForcePublicServer`, with other ways if that fails.
- Always the lobby first: a desert only takes players the lobby has just sent; anybody else goes to the lobby.
- DELETE SAVE button: asks first, waits 3 seconds. Purchases and other slots stay; the last deleted slot is kept in `deletedslot_<UserId>`.
- The save globe and its bar show the real share. Text for fresh saves and guests.
- No storms in the lobby. Walking speed 20. New closed invisible wall (144 parts) and a rescue for whoever still gets off.
- New Year fireworks at night, 30 s every 2 minutes. No end date: set `FIREWORKS = false` in `Lobby.Care` to stop them.
- `Workspace.Lobby.Colliders.rbxm` replaces the `Colliders` folder inside `Lobby.rbxm`, which is still V4's island.
- Tested in Studio: 30,240 test balls with no leak, rescue, speed, fireworks, delete with real clicks, arrival rules. Not tested: real teleports, two players, the real DataStore.

**Files changed (exact Studio source):** `ServerScriptService.Lobby.Parties`, `ServerScriptService.Lobby.Party`, `ServerScriptService.Lobby.Run`, `ServerScriptService.Lobby.Store`, `StarterPlayer.StarterPlayerScripts.UI.LobbyUI`.
**Files added:** `ServerScriptService.Lobby.Care`, `StarterPlayer.StarterPlayerScripts.Features.LobbyFireworks`, `Workspace.Lobby.Colliders.rbxm`.

## Changed in V7 (2027-01-02)
- An empty slot says that it is a fresh start and that the other slots stay safe.
- A slot with progress but no ground of its own yet (a guest's) counts as used. Player numbers are all slots together.
- Tested in Studio: the panel seen; a real save read without writing. Not tested: the trip from the lobby to a desert on a live server.

**Files changed (exact Studio source):** `ServerScriptService.Lobby.Store`, `StarterPlayer.StarterPlayerScripts.UI.LobbyUI`.

## Changed in V6 (2027-01-01)
- When the party leader does not arrive within 90 seconds the guests go back to the lobby: their world would not be saved. Not when the leader is already back.
- A spring is not freed while its party is on the way.
- Checked by reading; Studio cannot teleport.

## Changed in V5 (2026-12-30)
- The lobby's screens use the new icons (HudIcons_V1).
- `Lobby.Store` holds the Studio test run switch that was already in the game.

**Files changed (exact Studio source):** `ServerScriptService.Lobby.Store`, `StarterPlayer.StarterPlayerScripts.UI.LobbyUI`.

**What it is:** the pre-lobby in the sky where parties form: a big modern desert island, and the scripts that run it.

Files are in `PreLobby_V6/`.

## Changes from V3 (new in V4)
Owner: "Give this whole sky lobby a look makeover upgrade, still want to have a desert vibe but modern and nicer, make it much bigger and spacious."

| New or changed file | What |
|---|---|
| `Lobby.rbxm` | The whole island, `Workspace.Lobby` at (0, 500, 20000), 1,045 parts, with its terrain (`LobbyGround`) inside. The first native copy of the lobby world |
| `SkyLobbyKit.rbxm` | `ServerStorage.SkyLobbyKit`: meshes, `Layout` (every position) and `Build` (ModuleScript that builds the lobby again) |
| `GD_SkyMaterials.rbxm` | 5 MaterialVariants. Parent: `MaterialService` |
| `ServerScriptService.Lobby.Ground.luau` | New: pours the dunes and the water, only where the lobby is used |
| `ServerScriptService.Lobby.Run.luau` | Calls `Ground` instead of filling the old pool |
| `ServerScriptService.Lobby.Parties.luau` | The glowing rings (`Accent`) follow the spring's colour |
| `Source/` | Blender file, textures and the Python that makes them |
| `Preview/` | Pictures from Studio |

- Round plaza 330 studs across (about 440 with the dunes); it was a 200 x 160 room.
- Raised start terrace, fountain with a 46-stud golden sprout, 5 party springs as round gates, three leaderboards, infinity pool, four flower shades with sofas (40 seats), 37 arches, dunes, small islands and a sea of clouds. An invisible wall keeps players on.
- Names the scripts need: Springs.Spring1-5 (Zone, Exit, Water, Sign.Screen), Boards.Cells/Areas/Water (Tablet.Screen), LobbySpawn.
- Mesh model 118588791695195. In Edit mode the island has no dunes or water; `Ground` pours them.
- `Lobby.Store` is still V2's file (see below). The other scripts are unchanged from V3 and match Studio.

## Verified (Studio Play, lobby mode, fresh save)
All 5 springs: step in, sign and colour change, party window opens, cancel. Stairs, pool steps, arches, invisible wall, day and night, 60 fps, no script errors.

## Not verified
Real phone, two players, published server and real teleport, sandstorm in the lobby, sitting on the sofas.

---
## Carried over from the previous SPEC (still accurate unless changed above)

## Changes from V2 (new in V3)
- `Lobby.Run`: on desert servers the lobby is kept in ServerStorage while the DEV panel is in the game, so its "Sky lobby" button can show it. With the DEV panel deleted it is destroyed as before.
- `Lobby.Store` is V2's file. In Studio it also has a five-line test-mode check that is not approved yet.
- The DEV panel itself is not saved: it is removed before release.

---
## Carried over from the previous SPEC (still accurate unless changed above)

## What changed in V2 (2026-12-06)
Changed from V1: `LobbyUI` refills the leaderboard YOU row when a board streams in.
Folder `PreLobby_V6/` holds the exact Studio source (file names are Studio paths).


**What it is:** the pre-lobby: public servers are an oasis outpost where players form a party at a spring and are sent to a reserved desert server played on the leader's save slot. Native Luau source in `PreLobby_V6/`.

| File | Studio location | Bytes |
|---|---|---|
| ReplicatedStorage.Shared.UI.LoadingScreen.luau | `ReplicatedStorage.Shared.UI.LoadingScreen` | 14,286 |
| ServerScriptService.Lobby.Boards.luau | `ServerScriptService.Lobby.Boards` | 1,757 |
| ServerScriptService.Lobby.Parties.luau | `ServerScriptService.Lobby.Parties` | 12,978 |
| ServerScriptService.Lobby.Party.luau | `ServerScriptService.Lobby.Party` | 4,531 |
| ServerScriptService.Lobby.Run.luau | `ServerScriptService.Lobby.Run` | 2,321 |
| ServerScriptService.Lobby.Store.luau | `ServerScriptService.Lobby.Store` | 3,740 |
| StarterPlayer.StarterPlayerScripts.UI.LobbyUI.luau | `StarterPlayer.StarterPlayerScripts.UI.LobbyUI` | 18,974 |

- `Lobby.Run` decides the server mode (`Shared.GameMode`, in WaterSystem_V12) and starts the lobby side; on desert
  servers the outpost is removed and `Lobby.Party` keeps the party and the way back.
- `Lobby.Parties`: party springs (idle, choosing size 1-4 and save slot 1-3, open, starting countdown, teleport).
- `Lobby.Store`: reads saves for the lobby (coins, 3 slots, stats; never writes). `Lobby.Boards`: top-10 tablets.
- `UI.LobbyUI`: the lobby's screens; `Shared.UI.LoadingScreen`: the full-screen loaders (also used by GameUI_V6).
- Remote: `ReplicatedStorage.LobbyEvents.Lobby`.
- Verified: all 7 files match Studio by git blob SHA-1. Not verified: reserved servers and teleports (live only).
