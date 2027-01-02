# AquaExoSuit — SPEC (V4, CURRENT)

## Changed in V4 (2027-01-02)
- The suit flies on touch screens. It switches jumping off, and Roblox then hides its jump button, which was the only "up". Now a FLY / UP button stands in that place.
- Touch buttons BEAM, BOMB, DOWN, BOOST, ROLL and the new TRAIL use the shared grid (TouchButtons_V1), clear of the hotbar; BEAM was hidden behind it.
- On touch the state card stands beside the water card; it lay on the coins.
- Tested in Studio's device simulator (iPhone 13): every button, landing; FLY also on Galaxy S25 and iPad 9. PC: Space still takes off. Not tested: a real phone, two fingers at once.

**Files changed (exact Studio source):** `ReplicatedStorage.Shared.Exo.ExoState`, `StarterPlayer.StarterPlayerScripts.Features.ExoFlight`, `StarterPlayer.StarterPlayerScripts.Features.ExoHud`.

## Changed in V3 (2027-01-02)
- The Restoration Boost: twice the ground with every splash (`Monetization.widen`). Beam, trail, bomb and landing.
- Checked: beam and trail with the boost on, in Studio. Bomb and landing not tried.

## Changed in V2 (2027-01-01)
- The beam no longer goes dead after 60 seconds. The aim is sent to others at most about 30 times a second. Ground is paid once.
- Checked by reading; the suit flew and fired in play tests.

- The Aqua Exo-Suit, a premium Robux item (pass `ExoSuit`, 1,299 Robux as a placeholder). The wearer becomes the suit: the avatar is hidden and a body of 30 plates on 27 joints is drawn in its place, the same size for everyone.
- Suit-up of 3.7 s (short version when put on again within 90 s): a storm of water, plates that fly in and lock on, a slam with impact frames and broken ground, and the camera round to the visor.
- Free flight in every direction that never ends: 64 studs/s, 130 with boost, ceiling 300, roll, landing, and a slam out of a dive. Only growing costs water (tank 400): trail, beam, bombs, slam. It fills by itself low over water.
- Aqua Beam (hold): 0.5 s charge, almost no camera shake, and the light goes dim like for the Terraformer's Hydro Beam.
- Water bomb: a click throws a small one (12 water, radius 24); held, it grows over the raised hand for 1.5 s (up to 45 water, radius 46) and is thrown when let go. Opening a menu cancels it for nothing.
- The server works out water, ranges, rates, charge time and everything that turns green (`ExoServer`); screens only say what their player does. Every screen draws every suit (`ExoClient`).
- All numbers are in `ExoConfig` and are TBD. 23 moves made in Blender (`AquaExoSuit.blend`, sampled into `ExoAnims`); all sounds were synthesised for it (`sounds.py`, `sounds2.py`).
- Tested in Studio: every move, out of water and refilling, menus, little water, the suit as another player's screen shows it; average 7 to 8 ms a frame, no script errors. Not tested: a real phone, a gamepad, two real players, and how the sounds sound.
- The pass is not created yet (id 0), so in live servers nobody can have it. In Studio it is free.
- Uploaded (user 4196286786): suit 121112859360114, effects 82973296177401 and 88910109430143, sounds 75140808273882, 107695883239141, 90163776600061, 94370404717123, 120769010075960, 119749208124623, 78352047175559, 103695080125821. Texture ids are in `ExoConfig` and `Build_AquaExoSuit.luau`.
- `Build_AquaExoSuit.luau` is put together from the steps that built the models in the place; it compiles but was not run as one piece.
- The remotes `ReplicatedStorage.ExoRemotes` (RemoteEvent `Act`, UnreliableRemoteEvent `Aim`) are in the place file.

## Files in `AquaExoSuit_V3/` (scripts: exact Studio source, checked by length and checksum)
| File |
|---|
| `Build_AquaExoSuit.luau` |
| `ReplicatedStorage.Shared.Exo.ExoAnims.luau` |
| `ReplicatedStorage.Shared.Exo.ExoBody.luau` |
| `ReplicatedStorage.Shared.Exo.ExoBombs.luau` |
| `ReplicatedStorage.Shared.Exo.ExoConfig.luau` |
| `ReplicatedStorage.Shared.Exo.ExoFx.luau` |
| `ReplicatedStorage.Shared.Exo.ExoPose.luau` |
| `ReplicatedStorage.Shared.Exo.ExoRigData.luau` |
| `ReplicatedStorage.Shared.Exo.ExoScreen.luau` |
| `ReplicatedStorage.Shared.Exo.ExoSound.luau` |
| `ReplicatedStorage.Shared.Exo.ExoState.luau` |
| `ServerScriptService.Exo.ExoServer.luau` |
| `ServerScriptService.Exo.Run.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.ExoClient.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.ExoFlight.luau` |
| `StarterPlayer.StarterPlayerScripts.Features.ExoHud.luau` |
| `Textures/BeamCore.png` |
| `Textures/BeamSkin.png` |
| `Textures/Cracks.png` |
| `Textures/Exo_arm_Color.png` |
| `Textures/Exo_arm_Glow.png` |
| `Textures/Exo_arm_Metalness.png` |
| `Textures/Exo_arm_Normal.png` |
| `Textures/Exo_arm_Roughness.png` |
| `Textures/Exo_head_Color.png` |
| `Textures/Exo_head_Glow.png` |
| `Textures/Exo_head_Metalness.png` |
| `Textures/Exo_head_Normal.png` |
| `Textures/Exo_head_Roughness.png` |
| `Textures/Exo_leg_Color.png` |
| `Textures/Exo_leg_Glow.png` |
| `Textures/Exo_leg_Metalness.png` |
| `Textures/Exo_leg_Normal.png` |
| `Textures/Exo_leg_Roughness.png` |
| `Textures/Exo_torso_Color.png` |
| `Textures/Exo_torso_Glow.png` |
| `Textures/Exo_torso_Metalness.png` |
| `Textures/Exo_torso_Normal.png` |
| `Textures/Exo_torso_Roughness.png` |
| `Textures/Flare.png` |
| `Textures/Flow.png` |
| `Textures/FlowGlow.png` |
| `Textures/Foam.png` |
| `Textures/Glow.png` |
| `Textures/Icon.png` |
| `Textures/Ink1.png` |
| `Textures/Ink2.png` |
| `Textures/InkStar.png` |
| `Textures/Orb.png` |
| `Textures/OrbGlow.png` |
| `Textures/Ring.png` |
| `Textures/SplashOut.png` |
| `Textures/SplashUp.png` |
| `Textures/Storm.png` |
| `Textures/StormGlow.png` |
| `Textures/Streak.png` |
| `Textures/Suit_arm.png` |
| `Textures/Suit_head.png` |
| `Textures/Suit_leg.png` |
| `Textures/Suit_torso.png` |
| `Textures/Surge.png` |
| `Textures/SurgeGlow.png` |
| `Blender/AquaExoSuit.blend` |
| `Blender/Exo.glb` |
| `Blender/ExoBomb.blend` |
| `Blender/ExoBomb.glb` |
| `Blender/ExoFx.blend` |
| `Blender/ExoFx.glb` |
| `Blender/Exo_raw.blend` |
| `Blender/anim.py` |
| `Blender/exo.py` |
| `Blender/fxbomb.py` |
| `Blender/fxbombtex.py` |
| `Blender/fxmesh.py` |
| `Blender/fxtex.py` |
| `Blender/icon.py` |
| `Blender/kit.py` |
| `Blender/look.py` |
| `Blender/pack.py` |
| `Blender/pack2.py` |
| `Blender/sheet.py` |
| `Blender/sounds.py` |
| `Blender/sounds2.py` |
| `Previews/Beam_Night.jpg` |
| `Previews/Beam_Steady.jpg` |
| `Previews/Bomb_Blast.jpg` |
| `Previews/Bomb_Charge.jpg` |
| `Previews/Bomb_Charge_Night.jpg` |
| `Previews/Bomb_Meadow.jpg` |
| `Previews/Boost.jpg` |
| `Previews/Front.jpg` |
| `Previews/Front_Side_Back.jpg` |
| `Previews/Impact_Frame.jpg` |
| `Previews/Slam.jpg` |
| `Previews/Suit_Up.jpg` |
| `Audio/BeamLoop.ogg` |
| `Audio/BombHold.ogg` |
| `Audio/ExoBombs.ogg` |
| `Audio/ExoHits.ogg` |
| `Audio/FillLoop.ogg` |
| `Audio/HitLoop.ogg` |
| `Audio/JetLoop.ogg` |
| `Audio/WindLoop.ogg` |
| `Audio/slots.json` |
| `Audio/slots2.json` |
