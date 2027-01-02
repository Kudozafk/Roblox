# AquaExoSuit — Version History

## AquaExoSuit_V4 — 2027-01-02 (CURRENT)
- The suit flies on touch screens. It switches jumping off, and Roblox then hides its jump button, which was the only "up". Now a FLY / UP button stands in that place.
- Touch buttons BEAM, BOMB, DOWN, BOOST, ROLL and the new TRAIL use the shared grid (TouchButtons_V1), clear of the hotbar; BEAM was hidden behind it.
- On touch the state card stands beside the water card; it lay on the coins.
- Tested in Studio's device simulator (iPhone 13): every button, landing; FLY also on Galaxy S25 and iPad 9. PC: Space still takes off. Not tested: a real phone, two fingers at once.
- Approved: "approve" (2027-01-02, 03:43), to the report that said the mobile, lobby and fresh-save work all wait for it.
- Changed scripts match Studio by checksum.
- Previous version: AquaExoSuit_V3, kept in `ARCHIVE/AquaExoSuit_V3/`.

## AquaExoSuit_V3 — 2027-01-02 (archived)
- The Restoration Boost: twice the ground with every splash (`Monetization.widen`). Beam, trail, bomb and landing.
- Checked: beam and trail with the boost on, in Studio. Bomb and landing not tried.
- Approved: "approve" (2027-01-02), to the report on the five new shop items.
- Changed scripts match Studio by length and checksum.
- Previous version: AquaExoSuit_V2, kept in `ARCHIVE/AquaExoSuit_V2/`.

## AquaExoSuit_V2 — 2027-01-01 (archived)
- The beam no longer goes dead after 60 seconds. The aim is sent to others at most about 30 times a second. Ground is paid once.
- Checked by reading; the suit flew and fired in play tests.
- Approved: "yes should be linked do everything you haveto" (2027-01-01), to the list that asked about the pass icons, the Luck Boost, the unfinished bundles and saving everything to GitHub.
- Changed scripts match Studio by length and checksum.
- Previous version: AquaExoSuit_V1, kept in `ARCHIVE/AquaExoSuit_V1/`.

## AquaExoSuit_V1 — 2027-01-01 (archived)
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
- The remotes `ReplicatedStorage.ExoRemotes` (RemoteEvent `Act`, UnreliableRemoteEvent `Aim`) are in the place file.
- Approved: "approved" (2027-01-01), to the report on the Aqua Exo-Suit with its charged bomb and steady beam, with which the milestone rewards and the Legendary Water Cloak were also waiting.
- Changed scripts match Studio by length and checksum.
- First approved version (no previous version).
