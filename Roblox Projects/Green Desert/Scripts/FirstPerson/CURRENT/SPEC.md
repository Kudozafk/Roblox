# FirstPerson — SPEC (V5, CURRENT)

## Changed in V5 (2026-12-31)
The body, worn tools and hose are shown, and the centre dot hidden, while the sky view looks from outside (attribute `SkyBody`).

**Files changed (exact Studio source):** `StarterPlayer.StarterPlayerScripts.Features.FirstPerson`.

**What it is:** the camera script (first person by default, third person on C).

Files are in `FirstPerson_V5/`.

## Changes from V3 (new in V4)
- What a tool puts on the body (its Model `Backpack`: the Water Sprayer's tank) and the hose beam are hidden with the body in first person.
- While the player attribute `ThirdPersonOnly` is set (WaterJetpack_V2) no key, button or setting can switch to first person.

Verified: sprayer clean in first person, tank and hose back in third. Not verified: phone.

---
## Carried over from the previous SPEC (still accurate unless changed above)

File: `FirstPerson_V3.luau` (exact Studio source, 3,362 bytes).

## Changes from V2 (new in V3)
- One-line lobby guard at the top (lobby servers run none of it). Nothing else changed.

---
## Carried over from the previous SPEC (still accurate unless changed above)

**What it is:** the camera script `StarterPlayer.StarterPlayerScripts.Features.FirstPerson` (LocalScript). File: `FirstPerson_V2.luau` (exact Studio source, 3193 bytes).

- First person by default: camera locked to the eyes, own body hidden (tools stay visible), white dot crosshair.
- Third person: camera 10 to 24 studs behind, body visible, crosshair hidden. Survives death and respawn.
- **The mode is the LocalPlayer attribute `ThirdPerson`.** C toggles it (ignored while typing); the Settings panel's Camera switch and the touch-only Camera button (GameUI_V1) set it too; this script applies whatever it says.

## Changes from V1
- C no longer flips a local flag; it sets the `ThirdPerson` attribute, and a listener applies the mode, so Settings and the touch button share one source of truth.

## Notes
- While a panel or the title screen is open, GameUI_V1 frees the mouse each frame (after the camera), so first person never locks the cursor over a panel.
