# PreLobby — Version History

## PreLobby_V7 — 2027-01-02 (CURRENT)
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
