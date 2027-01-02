# Learnings (all Roblox games)

Format: problem > cause > fix > rule. Source in brackets. Newest source wins on conflict.
UNCONFIRMED = not verified in a real game or on real devices.

## UI and touch (phones)
- Flight buttons hidden on phones. Cause: flight disables the Jumping state, which hides Roblox's jump button. Fix: a FLY/UP pad where the jump button sits. Rule: never rely on the default jump button once a state changes it. [Green Desert mobile pass, 2027-01-02 doc; commit c72ed3d]
- HUD pads covering other HUD. Cause: fixed-position pads and cards. Fix: one shared Thumbs grid measured from the real jump button and hotbar. Rule: place touch pads from measured HUD, never fixed pixels. [commit c72ed3d; AquaExoSuit_V4 history]
- BEAM button hidden behind the hotbar. Fix: shared grid. [AquaExoSuit_V4 history]
- Coin counter grew over the water card after the first coins. Cause: pop effect ended at scale 1, not the phone fit scale. Fix: store a Rest attribute and return to it. [GameUI_V18 work, 2027-01-02 session; commit c72ed3d]
- Goggles button covered by the water card on touch screens. Fix: move button clear of the card. [ScoutGoggles_V2 history]
- Long area names ran out of the panel. Fix: text gets smaller instead of overflowing. [GameUI history]
- Long tutorial headlines cut off. Fix: text shrinks to fit. [GameUI history]

## Avatar gear
- Goggles wrap shrank away from the face and skin showed through. Cause: Roblox resized the accessory Handle to the avatar head. Fix: the wrap is no longer the Handle; it is its own part. Rule: never put a visible mesh on an accessory Handle that Roblox resizes. [ScoutGoggles_V3 history]
- Goggles tiers tested in Studio at the first and last tier only. Rule (owner, 2027-01-02): test the middle tiers after each update. [ScoutGoggles_V4 history]

## Saving data
- Save slots mixed progress. Cause: one shared save. Fix: each slot is its own game. Rule: every new save starts as a fresh run. [commit 6f221d6; owner decision 2027-01-02]
- Owner's real save must never change in tests. Rule: set FreshTestRun before Play, unset after. Never fire HudLayoutSave in a test (it writes the live DataStore). [owner rules; Green Desert mobile pass doc]
- Real DataStore, session lock and real purchases are UNCONFIRMED: Studio can't test real purchases. [WaterSystem_V27 "Not verified" notes; GameUI history]

## Testing
- Approvals often lacked real-world checks. Rule: list what was not tested (real phone, two players, live server, real purchase). [WaterSystem_V17 to V27 approvals]
- Long test scripts reset the camera to Scriptable, so flight looked broken. Not a game bug. Fix: reset CameraType to Custom, and wait for the intro from the server side. [Green Desert mobile pass doc, 2027-01-02]
- Studio device simulator used for phone sizes (iPhone, Galaxy, iPad, Fire tablet) with an overlap scan at each size. [commit c72ed3d]
- Restore Studio settings after a test (device simulation, camera, party settings). [Green Desert mobile pass doc]

## Game logic and world
- Hidden springs at Y = -1,000,000, so nobody could find them. Cause: bottomOf returned -inf for invisible parts. Fix: measure hidden parts and fall back to ground height. [DesertMap_V3 history]
- Sky did not draw. Cause: Lighting had no Sky. Fix: add Lighting.DesertSky. [WorldAtmosphere_V5 history]
- Back-to-lobby players landed in the same server. Fix: ForcePublicServer per player. [PreLobby history]
- Camel shook on mount and held fire poured nonstop. Fixed. [CamelRide_V8 history]
- Refill with empty hands filled every tool. Fix: only the tool in hand. [WaterSystem_V22 history]
- Staff hold ignored during cooldown. Fix: wait for cooldown to end before charging. [commit c72ed3d]
- Robux shop items are hidden until delivered. Status: UNFINISHED. [RobuxShop history]
- Luck Boost is never pushed to players (paid random items rule). [ShopSpotlight history]

## Performance
- UNCONFIRMED: no performance lessons are recorded yet. Add them here with a source when found.

## Tooling and workflow
- Large Studio exports returned too big to read. Fix: split exports, save to files, unpack, check checksums. [Green Desert mobile pass doc]
- Re-exporting every script wasted time. Rule: compare hashes first, export only changed files. [Green Desert mobile pass doc]
- Rebuilding tools that already exist wasted time. Rule: keep reusable scripts in the repo. [owner questionnaire, 2027-01-02]
