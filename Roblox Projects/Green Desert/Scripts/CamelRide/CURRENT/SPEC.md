# CamelRide — SPEC (V1, CURRENT)

**What it is:** the rideable camel. `ServerScriptService.CamelRide` (Script) builds it from `ReplicatedStorage.Assets.Models.Camel`, seats the rider and moves it; `StarterPlayer.StarterPlayerScripts.Features.CamelRider` (LocalScript) sends the rider's move keys as throttle and steer, jingles the bells and swishes on dismount. Exact Studio source in `CamelRide_V1/`; each file name is its Studio path.

## Behaviour
- Spawns at the stone bridge's landing, (292, 0, 247), facing back at the island (`SPAWN`, v5 map).
- Speed 24 studs/s, turn 90 degrees/s, steered through the `GameEvents.CamelInput` remote. The server rejects NaN and non-number input and anyone who is not riding (the fix saved in SecurityFixes_V1, kept here).
- **No more phasing through objects (v5, owner request):** the camel is anchored and moved by script, so it checks the world itself. A Blockcast sweep of its body box slides along what it hits; it steps up ground and stairs of up to 3 studs (`MAX_STEP`); a ground raycast that respects CanCollide keeps it on the surface and deep water blocks it; turning in place is checked with an invisible probe part and `GetPartsInPart` (a turn is allowed when the space is clear or the camel is already touching something, so it cannot get stuck against a post); descents are eased.
- Starts with the one-line lobby guard `if GameMode.isLobby() then return end`.

## Dependencies
- WaterSystem_V11 (`ReplicatedStorage.Shared.GameMode`), DesertMap_V1 (the ground, bridge and stairs it rides over), `ReplicatedStorage.Assets.Models.Camel` (in the place file, not in this save).
- Supersedes the CamelRide file inside SecurityFixes_V1 (that asset's other file, the items Playtest fix, stands).

## Verified / not verified
- Verified in play on 2026-11-29: the camel stops at objects and walls instead of passing through them, climbs steps up to 3 studs, and a turn next to a post no longer sticks.
- Not verified: behaviour with several riders at once, phones.

## Fidelity
- Native script source, matches Studio by length and checksum at save time. The Camel model is not part of this save.
