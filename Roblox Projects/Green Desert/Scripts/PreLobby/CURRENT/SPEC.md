# PreLobby — SPEC (V2, CURRENT)

## What changed in V2 (2026-12-06)
Changed from V1: `LobbyUI` refills the leaderboard YOU row when a board streams in.
Folder `PreLobby_V2/` holds the exact Studio source (file names are Studio paths).


**What it is:** the pre-lobby: public servers are an oasis outpost where players form a party at a spring and are sent to a reserved desert server played on the leader's save slot. Native Luau source in `PreLobby_V2/`.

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
- **Not in this save:** the outpost world itself (`Workspace.Lobby`: springs, boards, buildings) is in the place file only.
- Verified: all 7 files match Studio by git blob SHA-1. Not verified: reserved servers and teleports (live only).
