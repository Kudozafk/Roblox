# MagicWaterStaff — SPEC (V1, CURRENT)

**What it is:** the Magic Water Staff, a future Robux item (owner brief "Magic Water Staff", 2026-12-09: "make this for a robux
item for the future"). A tall twisted wooden staff with gold collars, turquoise gems, a glass orb in a gold frame with a
spiral of water inside, and a gold finial with a gem. Its signature effect is OASIS AWAKENING. The model is
`ReplicatedStorage.Assets.Models.MagicWaterStaff`; the scripts are in WaterSystem_V16 and Monetization_V2.

**Fidelity:** a property list, not a native model file. Blender source on the owner's PC:
`Roblox Projects/Green Desert/MagicWaterStaff/` (`MagicWaterStaff_Source.blend`, `MagicWaterStaff.fbx`, `MagicWaterStaff.glb`,
`_previews/` front, side, back, top, three-quarter, orb and gem/grip close-ups). Uploaded model asset: 106648840010843
(creator user 1376127518, moderation Approved). About 17,900 triangles; 8 material meshes plus 4 markers.

## Not on sale yet
- Game pass `MagicStaff` in `Shared.Monetization`: id 0, price 499 R$ (TBD), not `freeUntilCreated`, so nobody has the staff.
  To sell it: create the pass on the Creator Hub, set its id there, and add it to the Shop's pass list (GameUI).
- Owners get it like an owned tool (Water.Tools.ensure, also when Pass_MagicStaff is set during play).

## Blender layout (collections)
MagicWaterStaff_Root > Staff_Shaft (Shaft_Core, Shaft_TwistedWoodDetail, Shaft_GrainAccents, Grip_Section, Grip_Band, Lower_EndCap),
Orb_Assembly (Orb_OuterCrystal, Orb_InnerWaterCore, Orb_InternalDroplet, Orb_GoldFrame, Orb_GoldFrame_Cross, Orb_TopRing,
Orb_BottomMount, Orb_RuneEtching + glyphs), Upper_Finial (Finial_Base, Finial_GoldPoint, Finial_Prong1/2, Gem_Top),
Gold_Decorations (Upper/Mid/Lower collars, Upper_Filigree spirals, Gem_Mounts front and back, Engraved_Details),
Gemstones (Gem_Lower/Mid/Upper, front and back), Roblox_Attachments (markers). Export_Roblox = the same merged by material.
Palette: wood #59351F, grain #8A5730, gold #C99436, bronze #70451F, orb #62DFFF, water #159EEB, gem #20D6D0, rune #6BEFFF.

## Model in game
- Scale 0.0100 (imported at 100x); extents 0.98 x 6.55 x 0.99 studs (6.55 tall).
- Markers: `Staff_GripPoint` (grip, 2.6 studs up from the foot), `Staff_FrontPoint` (in front of it), `Staff_UpPoint` (up the
  shaft), `Staff_MuzzlePoint` (the orb's centre, 2.9 above the grip). The cast origin and the orb glow (the brief's
  CastOriginAttachment and OrbGlowAttachment) are the tool's part `Muzzle` at the orb's centre.
- `Staff_Water` gets attribute SpinAbout; Tools joins it with a Motor6D `OrbSpin` so it turns in the orb.

| Part | Class | MeshId | Size (studs) | Colour (RGB 0-1) | Material | Transparency |
|---|---|---|---|---|---|---|
| Staff_Bronze | MeshPart | rbxassetid://105995740802745 | 0.218, 3.451, 0.218 | 0.439, 0.271, 0.122 | Metal | 0.00 |
| Staff_FrontPoint.001 (marker) | MeshPart | rbxassetid://88889880913446 | 0.040, 0.040, 0.040 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Staff_Gem | MeshPart | rbxassetid://110526204312187 | 0.098, 5.381, 0.242 | 0.125, 0.839, 0.816 | Neon | 0.15 |
| Staff_Gold | MeshPart | rbxassetid://101798405197296 | 0.980, 6.550, 0.926 | 0.788, 0.580, 0.212 | Metal | 0.00 |
| Staff_Grain | MeshPart | rbxassetid://115262708978516 | 0.188, 4.402, 0.188 | 0.541, 0.341, 0.188 | WoodPlanks | 0.00 |
| Staff_GripPoint.001 (marker) | MeshPart | rbxassetid://120311534855248 | 0.040, 0.040, 0.040 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Staff_MuzzlePoint.001 (marker) | MeshPart | rbxassetid://72997586486345 | 0.040, 0.040, 0.040 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Staff_Orb | MeshPart | rbxassetid://77623086350839 | 0.800, 0.800, 0.800 | 0.384, 0.875, 1.000 | Glass | 0.55 |
| Staff_Rune | MeshPart | rbxassetid://81262476849753 | 0.828, 0.060, 0.828 | 0.420, 0.937, 1.000 | Neon | 0.00 |
| Staff_UpPoint.001 (marker) | MeshPart | rbxassetid://123760058515102 | 0.040, 0.040, 0.040 | 0.639, 0.635, 0.647 | Plastic | 1.00 |
| Staff_Water | MeshPart | rbxassetid://94057801454855 | 0.406, 0.582, 0.415 | 0.082, 0.620, 0.922 | Glass | 0.15 |
| Staff_Wood | MeshPart | rbxassetid://90035429662257 | 0.176, 4.560, 0.176 | 0.349, 0.208, 0.122 | Wood | 0.00 |

## Tool and server rules (Config.Tools.MagicWaterStaff, all TBD)
- mode `oasis` (one patch at the aimed spot), capacity 120, cost 5 per cast (24 casts), restore 8 studs (Power 15 in the brief;
  above every coin tool's best 7.5, below the camel's 15), amount 4, radius 9, range 35, spread 20 (the wave's on-screen reach),
  cooldown 0.75 s, startFill 1, pass `MagicStaff`. Never sold for coins, never upgraded, not in "use every water tool".
- Server checks (Water.Use): tool in hand and alive, pass owned, one water tool held, cooldown, water left, aim pulled in to
  range, conversion and coins by Restore. The cast starts at the orb. The ground turns green after the flight time plus the
  whirlpool (`hold` 0.65 s, WaterEmitterConfig profile Staff).

## OASIS AWAKENING (ReplicatedStorage.WaterVFX.Modules.MagicStaffFX, every screen, cosmetic only)
| Stage | What plays | When |
|---|---|---|
| Cast | orb flare, 3 water ribbons round the head, 6 rune fragments circle once then fall as droplets | at the cast |
| Conduit | RealWater stream with a bright core, 2 spiralling filaments, 3 rune marks travelling inside | flight (0.2-0.55 s) |
| Seal | outer ring, six-pointed star, inner ring and 8 glyphs draw in order, a water disc, 4 streams arcing in; turns slowly | on landing |
| Whirlpool | glass column with a bright core, 3 rings of droplets, rising leaves; squeezes into a glowing sphere | 0.15 s after landing, until the green |
| Wave | sphere bursts; two ripple rings run out, wet shimmer, droplets then leaf motes | when the server turns the ground green |
| Bloom | 2-6 sprouts, leaf spiral, green shimmer (batched, at most one per 0.15 s) | same moment, if ground turned green |
| Return | droplets curve back into the orb, a pulse closes round it | after the wave |
| Upgrade | orb dims and lights, gem flash, highlight, rings at the feet, ribbons spiral up | Pass_MagicStaff set after the save loaded |
| Completion | big seal at the feet, water column breaking into falling leaf motes, orb flash | an area stage earned while holding it |
Idle (Features.MagicStaffIdle): orb water turns (0.9 rad/s, 5x for 1.1 s after a cast), 3 droplets orbit the core, a breathing
cyan light, the rune band brightens and dims, an equip pulse. Measured in play: the full sequence peaks at about 114
instances and cleans up to the 3 idle droplets.
Quality: LOW (or ReducedEffects) drops glyphs, filaments, rune marks and arcs and uses fewer droplets; the seal, whirlpool
and wave always play. At most 2 whirlpools per player at once; effects beyond 180 studs from the camera are skipped.

## Sound manifest (MagicStaffFX.SOUNDS; Roblox library sounds, licensed; replace with original recordings later)
| Name | Asset | Volume | Pitch | Rolloff | Loop / cut | Trigger |
|---|---|---|---|---|---|---|
| MagicStaff_OrbIdle | 9118859146 | 0.06 | 1.7 | 4-22 | loop | while in hand |
| MagicStaff_Cast | 9119991930 + tone 9125646918 (0.12, 1.8) | 0.35 | 1.6 | 8-70 | 0.5 s | cast |
| MagicStaff_WaterConduit | 9118859146 | 0.3 | 1.3 | 6-60 | 0.6 s | cast |
| MagicStaff_ImpactSigil | 9125703162 + ring 9125646918 (0.1, 1.5, +0.3 s) | 0.45 | 1.35 | 8-80 | one-shot | landing |
| MagicStaff_Vortex | 9119525847 | 0.35 | 0.55 | 8-70 | 0.7 s | whirlpool |
| MagicStaff_OasisWave | 9117823374 | 0.35 | 1.25 | 8-80 | 1.2 s | wave |
| MagicStaff_GrassBloom | WaterAudioController growth bank | shared | shared | shared | one-shot | ground turned green |
| MagicStaff_WaterReturn | 9120608131 | 0.25 | 1.5 | 5-45 | 0.8 s | return |
| MagicStaff_Upgrade | 135385970610304 | 0.5 | 1.1 | 8-70 | one-shot | unlock |
| MagicStaff_Completion | 1841180330 (APM) + chime 9125646918 (0.35) | 0.45 | 1.0 | 10-120 | 6 s | completion |

## Animations (procedural, no uploaded animation assets)
Equip = orb wake pulse and the arm eased to the hold pose (0.25 s); Idle = the hold pose (shoulder lowered 50 degrees, wrist turned
back, so the staff stands upright with its foot about 0.8 studs off the ground) with the orb alive; Cast = ToolEffects HAND
`staffcast` (lift 0.25, head tilted toward the target, 0.7 s); Recovery = the return droplets; Upgrade and Completion = the
effects above. One-handed throughout.

## Verified / not verified (Studio play tests, 2026-12-09)
- Verified with the pass made free for the test only (reverted afterwards): given on Pass_MagicStaff, equips; a cast spends 5
  water, starts at the orb, Impact 0.92 s later (flight 0.91 s); on sand it restored 22 cells and paid 44 coins; sprouts shown;
  orb water turns; hold pose foot 0.80 studs, staff upright; cast stages in order (cast 0.07 s, seal 0.45, whirlpool 0.55,
  wave 1.03, return 1.87) and cleanup; without the pass nobody gets it; all 8 tool templates build; console clean.
- Not verified: how it looks (Studio's 3D view captures black here), a real phone, two players at once, the upgrade and
  completion effects in play, original audio (library sounds used).
