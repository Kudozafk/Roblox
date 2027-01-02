# PreLobby — Version History

## PreLobby_V8 — 2027-01-02 (CURRENT)
- The back-to-lobby button: Roblox sent players back into the same server. Each player now goes alone with `ForcePublicServer`, with other ways if that fails.
- Always the lobby first: a desert only takes players the lobby has just sent; anybody else goes to the lobby.
- DELETE SAVE button: asks first, waits 3 seconds. Purchases and other slots stay; the last deleted slot is kept in `deletedslot_<UserId>`.
- The save globe and its bar show the real share. Text for fresh saves and guests.
- No storms in the lobby. Walking speed 20. New closed invisible wall (144 parts) and a rescue for whoever still gets off.
- New Year fireworks at night, 30 s every 2 minutes. No end date: set `FIREWORKS = false` in `Lobby.Care` to stop them.
- `Workspace.Lobby.Colliders.rbxm` replaces the `Colliders` folder inside `Lobby.rbxm`, which is still V4's island.
- Tested in Studio: 30,240 test balls with no leak, rescue, speed, fireworks, delete with real clicks, arrival rules. Not tested: real teleports, two players, the real DataStore.
- Approved: "approve" (2027-01-02, 03:43), to the report that said the mobile, lobby and fresh-save work all wait for it.
- Changed scripts match Studio by checksum.
- Previous version: PreLobby_V7, kept in `ARCHIVE/PreLobby_V7/`.

## PreLobby_V7 — 2027-01-02 (archived)
- An empty slot says that it is a fresh start and that the other slots stay safe.
- A slot with progress but no ground of its own yet (a guest's) counts as used. Player numbers are all slots together.
- Tested in Studio: the panel seen; a real save read without writing. Not tested: the trip from the lobby to a desert on a live server.
- Approved: "approve everything" and "approved" (2027-01-02), to the save slots, the artifact chances sign, the Thunder Cloud turns, the Luck Boost odds and the admin panel.
- Changed scripts match Studio by checksum.
- Previous version: PreLobby_V6, kept in `ARCHIVE/PreLobby_V6/`.

## PreLobby_V6 — 2027-01-01 (archived)
- When the party leader does not arrive within 90 seconds the guests go back to the lobby: their world would not be saved. Not when the leader is already back.
- A spring is not freed while its party is on the way.
- Checked by reading; Studio cannot teleport.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: PreLobby_V5, kept in `ARCHIVE/PreLobby_V5/`.

## PreLobby_V5 — 2026-12-30 (archived)
- New icons in the lobby.
- Approved: "approve, we'll work on pricing later" (2026-12-30), to the question whether all of this work is approved.
- Previous version: PreLobby_V4, kept in `ARCHIVE/PreLobby_V4/`.

## PreLobby_V4 — 2026-12-27
- The sky lobby world is new: a big, open, modern desert island. It is also saved here for the first time.
- The old lobby world was never on GitHub; it is in the place file, `ServerStorage.Archive["SkyLobby_2026-12-27_Before"]`.
- Approved: "approved" (2026-12-27), then "Bridge, bar and sky lobby" when asked what to save.
- Previous version: PreLobby_V3, kept in `ARCHIVE/PreLobby_V3/`.

## PreLobby_V3 — 2026-12-27
- Lobby kept for the DEV panel's "Sky lobby" button.
- Approved: "approve" (2026-12-27), answering a report that said it would save this work and the older fixes with it.
- Previous version: PreLobby_V2, kept in `ARCHIVE/PreLobby_V2/`.

## PreLobby_V2 — 2026-12-06
- Streaming: a leaderboard board that streams in after the profile arrived still gets its YOU row (`LobbyUI` keeps the last stats and refills on `Boards.DescendantAdded`). Only `LobbyUI` changed.
- Approved: "approved" (2026-12-06), scope chosen as "Everything in Studio" (streaming plus all other unsaved work). Each file matches Studio by byte length and checksum. Not verified: a real phone, two players at once.
- Previous version preserved in `ARCHIVE/PreLobby_V1/`.

## PreLobby_V1 — 2026-12-05 (archived)
- First save of the pre-lobby scripts (built 2026-11-30, never saved before).
- Approved: "approved", then "save everything where it belongs" (2026-12-05).
- First approved version (no previous version).
