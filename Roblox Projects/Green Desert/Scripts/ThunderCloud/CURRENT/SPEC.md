# ThunderCloud — SPEC (V9, CURRENT)

## Changed in V9 (2027-01-02)
- Bottle colours are no longer random: blue and grey take turns for each player. The next colour is saved (`stormNext`, in WaterSystem_V26).
- A purchase that arrives while the save is still loading waits for it, up to 60 s, then is handed over.
- Tested in Studio: three bottles came blue, grey, blue; the turn survived a simulated rejoin; one bought with the real shop button (test purchase). Not tested: the wait for the save, a real purchase.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.ThunderBottle`, `ServerScriptService.ThunderBottles`.

## Changed in V8 (2027-01-02)
- ProcessReceipt (the only one in the game) also hands over the packs, once per purchase. Studio only: a test receipt.
- Tested in Studio with a brand-new test player and made-up receipts (nothing paid). Not tested: a real purchase, which Studio cannot do. Source: place version 562. The bottle still has one of two looks at random here; the later change (blue and grey take turns) is not in this version.

## Changed in V7 (2027-01-02)
- Cheaper boosts (Robux): 2x Gold 49 (was 129), 2x Water 29 (was 99), Luck Boost 29 (was 99), Thunder Cloud 25 (was 99). Set on Roblox as well. The passes are unchanged.
- Checked: the prices on Roblox and in the shop in Studio.

## Changed in V6 (2027-01-01)
- A receipt that Roblox repeats is confirmed only once the save really worked.
- Checked by reading; not tested with a real purchase.

## Changed in V5 (2026-12-30)
**The Thunder Cloud is bought one storm at a time now; it is no game pass any more.**

- One purchase of the developer product 3756727374 (99 Robux for now, not on sale yet) is one bottle. A player keeps up to 10 (`ThunderBottle.MAX`), saved.
- All bottles are one tool with a count. Opening one lets out a storm that follows its owner for a minute and waters around them (`ThunderCloud.chase`).
- **15 minutes** from opening one until the next can be opened (`ThunderBottle.COOLDOWN`). It is kept in the player attribute `StormReadyAt`, saved, and runs on while the player is away. The server decides; an early try uses nothing and says how long is left.
- `ServerScriptService.ThunderCloud` (storms that came by themselves for pass owners) is gone. The old pass 2107276017 is not used: leave it off sale.
- **Fixed:** the bottle's meshes were anchored, so holding it dragged the player under the map.
- `ReplicatedStorage.ThunderBottleAssets.rbxm`, the bottle's model, is saved here for the first time.

**Tested in Studio Play:** using one, the storm following a walk of 80 studs, an early try, the count and countdown, a rejoin (bottles and wait kept), Buy reaching Roblox. **Not tested:** a finished purchase, two players, a phone.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Monetization`, `ReplicatedStorage.Shared.ThunderBottle`, `ReplicatedStorage.Shared.ThunderCloud`, `ServerScriptService.ThunderBottles`, `StarterPlayer.StarterPlayerScripts.Features.ThunderBottleClient`, `StarterPlayer.StarterPlayerScripts.Features.ThunderCloud`.
**Files added:** `ReplicatedStorage.ThunderBottleAssets.rbxm`, `Previews/Storm_Following.jpg`.
**Files removed:** `ServerScriptService.ThunderCloud.luau`.

## Changed in V4 (2026-12-30)
- The storm is behind its pass now, in Studio too (`PREVIEW_IN_STUDIO = false`).
- The cloud is a Blender model at storm size (`ReplicatedStorage.Assets.Models.StormCloud`), in the look of the bottle's cloud.
- `ThunderBottles` also grants the 15 minute boosts (Monetization_V3), because a game can have only one `ProcessReceipt`.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Monetization`, `ReplicatedStorage.Shared.ThunderCloud`, `ServerScriptService.ThunderBottles`, `StarterPlayer.StarterPlayerScripts.Features.ThunderCloud`.
**Files added:** `ReplicatedStorage.Assets.Models.StormCloud.rbxm`, `Blender/StormCloud.glb`, `Blender/StormCloud.blend`, `Blender/cloud.py`.

## What changed in V3 (2026-12-07)
Changed from V2 (1 file): `ServerScriptService.ThunderBottles` logs each bottle release (`Analytics.thunderBottleReleased`).
**Dependency added:** `ServerScriptService.Analytics` (Analytics_V1).
Folder `ThunderCloud_V8/` holds the exact Studio source of the changed file; the other 6 are the V2 copies, unchanged.

## What changed in V2 (2026-12-06)
**Added in V2: Thunder Cloud in a Bottle.** New files: `ReplicatedStorage.Shared.ThunderBottle` (settings, palettes, sounds, timing, product), `ServerScriptService.ThunderBottles` (inventory, 50/50 variant, purchase, release, rain), `StarterPlayer.StarterPlayerScripts.Features.ThunderBottleClient` (held effects, release sequence, storm extras). Changed: the three pass files (rain, per-owner timer, palette, cloud lifetime fix, menu hide). Depends on `Water.PlayerData` (WaterSystem_V14) for saving and on `ReplicatedStorage.ThunderBottleAssets` (Studio place, Blender FBX asset 99209275089934; Blender file `Roblox Projects/ThunderBottleProject/ThunderBottle.blend`). **Not finished:** the bottle developer product does not exist (id 0, price 49 is a placeholder).
Folder `ThunderCloud_V8/` holds the exact Studio source (file names are Studio paths).


**What it is:** the Thunder Cloud game pass (99 Robux). Owners get a blue electric storm over their head every 45 s, and one
right after they buy it. Every nearby player sees it. Exact Studio source in `ThunderCloud_V8/`; each file name is its Studio path.

| File | Type | Role |
|---|---|---|
| `ServerScriptService.ThunderCloud.luau` | Script | Decides who gets a storm (pass owners only, cooldown), fires `GameEvents.ThunderCloud` server -> all clients; storm 1 s after purchase; timer every `INTERVAL` with 0-4 s spread |
| `StarterPlayer.StarterPlayerScripts.Features.ThunderCloud.luau` | LocalScript | Draws the storm locally: particle cloud, branching bolts, arcs, sparks, charge glow, ring, sound; follows the owner; removes itself after 8.6 s |
| `ReplicatedStorage.Shared.ThunderCloud.luau` | ModuleScript | Settings: sound ID, interval, height, distance, flash/bolt/ring times, colours, `PUFF_TEXTURE` |
| `ReplicatedStorage.Shared.Monetization.luau` | ModuleScript | Shared game-pass list (not its own saved asset). Saved here because this version adds the `ThunderCloud` pass entry |

## Look (approved 2026-12-05)
From the owner's concept sheet, palette measured with SVFX (knowledge entry `visual-styles/blue-electric-storm-cloud-palette`).
- Cloud: soft particle puffs (built-in `smoke_main.dds`, LightInfluence 0) in 4 layers: dark-blue underside, blue body,
  light tops, glowing blue underlayer. Slow bob and turn.
- Bolts: 3 branching bolts (branches of branches), near-white Neon core in a wider blue Neon halo.
- Before each bolt the inner glow builds for 0.2 s; 8 small arcs crackle over the cloud; sparks burst on each strike;
  shockwave ring on the first strike; PointLight flashes with the 13 sound hits.
- Timing (seconds from sound start) from SVFX recipe `thunder-cloud-with-new-sound`: bolts at 0.30, 2.746, 5.358; ring 0.30.

## Security
- Ownership is decided only on the server (`Monetization.owns` reads `Pass_ThunderCloud`, set by `ServerScriptService.Monetization`).
- The remote only goes server -> clients; clients cannot request a storm.
- `PREVIEW_IN_STUDIO = true` gives every player storms in Studio only (`RunService:IsStudio()` is false on live servers).

## Not finished (place settings, not code)
- Pass id is 0: the pass is not created yet, so the feature is **locked** for everyone live (not free).
- `SOUND_ID = ""`: the storm plays silent until `thunder_cloud_sfx.wav` is uploaded.
- `PUFF_TEXTURE = ""`: a custom round puff texture would give clearer billows between strikes.

## Dependencies
- `UI.GameUI` (Thunder Cloud card in the shop's Game Passes list, Buy fires `GameEvents.BuyPass`): this edit is in the place
  but **not saved** here; GameUI CURRENT is still GameUI_V5 (without the card).
- `ServerScriptService.Monetization` (sets `Pass_<key>`, handles `BuyPass`), `SoundService.Sfx.SfxKit` (optional), `GameEvents` folder.
- Sources outside this repo: SVFX repo (recipe, reference study, knowledge entry); Blender scene `C:\Users\darkh\SVFX_ThunderCloud\ThunderCloud.blend`; sound `thunder_cloud_sfx.wav`.

## Verified / not verified
- Verified 2026-12-05 in Studio play tests: the storm spawns over the player, strikes with branching bolts, flash and ring, removes itself; no console errors.
- Not verified: the real purchase (no pass id), the sound (not uploaded), many owners at once, phones. The look was approved by the owner; it has not been judged on a live server.

## Fidelity
- Native script source; each file matches Studio by length and a 32-bit FNV-1a hash at save time.
