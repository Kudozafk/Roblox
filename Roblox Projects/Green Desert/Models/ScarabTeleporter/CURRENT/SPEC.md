# ScarabTeleporter — SPEC (V1, CURRENT)

**What it is:** the item of the Teleport Pass: a brass scarab with a glass heart. Its owner opens it, picks one of five places, swings it and is there.

- Five places, one invisible point each (`Workspace.Map.TeleportPoints`); nothing else on the map was changed. The fifth is The Colosseum (owner's choice). Names and points are in `Shared.Teleporter`.
- `ServerScriptService.Teleporter` checks the pass and does the move; the screen only asks.
- Menu by click or keys 1 to 5. The swing, the beam and the two sounds are in `Features.TeleporterClient`.

## Depends on
Monetization_V3 (pass `Teleport`), HudIcons_V1.

## Tested in Studio Play
Given and taken with the pass, travelled to all five places, menu, keys, swing and beam seen. Not tested: two players, a phone, sounds by ear.

**Fidelity:** `.luau` files are the exact Studio source; `.rbxm` files are native Roblox exports (drag into Studio to restore).
