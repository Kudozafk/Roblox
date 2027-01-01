# Edits this version makes to five existing scripts

Only these edits belong to the staff. The full files are not saved here: in Studio they also hold later water work that has not
been saved as a WaterSystem version yet (the repo's newest is WaterSystem_V16, 2026-12-09). Complete copies of the files as they
were before the edits are in the place, in `ServerStorage.Archive.MagicWaterStaff_V1.EditedScripts`.

Removed from the live game (kept in the same archive): `Features.MagicStaffIdle` (in WaterSystem_V16), and `Features.VerdantSeal`
and `WaterVFX.Modules.VerdantSealFX`, an earlier single-seal charged spell of 2026-12-15 that was never saved in this repo.
`WaterVFX.Modules.MagicStaffFX` stays in use for the quick cast, the unlock and the completion effects.

## ServerScriptService.Water.Use
The whole earlier `Use.charge` (and its `chargeStart` and `chargeReady` tables) is replaced by:
```diff
+-- (2026-12-26, owner brief "Verdant Oasis Seal") The Magic Water Staff's charged spell: ServerScriptService.Staff.StaffServer
+-- checks and casts it. After a cast the quick cast waits its own cooldown too.
+local StaffServer = require(script.Parent.Parent:WaitForChild("Staff"):WaitForChild("StaffServer"))
+function Use.charge(player, phase, tool, aim, clientFeet)
+	if StaffServer.handle(events, player, phase, tool, aim, clientFeet) then
+		lastUse[tool] = os.clock()
+	end
+end
```
`Water.Run` already passes every `WaterEvents.StaffCharge` message to `Use.charge`, and `WaterEvents.Seal` already existed.

## ReplicatedStorage.Shared.Water.Config (Tools.MagicWaterStaff)
The earlier `charged = { ... }` table is replaced by:
```diff
+		-- (2026-12-26, owner brief "Verdant Oasis Seal") hold the cast for the staff's charged spell: every number of it is in
+		-- Shared.Staff.StaffConfig (Spell). A tap is the normal cast above.
+		charged = require(ReplicatedStorage.Shared.Staff.StaffConfig).Spell,
```

## StarterPlayer.StarterPlayerScripts.Features.WaterClient
The earlier charge code (`chargeRemote`, `SealFX`, `charging`, `SealFX.onLocalCancel`, `cancelCharge` and the charging loop in
`startFiring`) is removed. In its place:
```diff
+-- (2026-12-26, owner brief "Verdant Oasis Seal") the Magic Water Staff: holding the button charges its spell, letting go casts
+-- it; a tap is the normal cast. The hold is Shared.Staff.StaffCharge's; this script hands it the presses and the aim.
+local StaffCharge = require(ReplicatedStorage.Shared:WaitForChild("Staff"):WaitForChild("StaffCharge"))
```
In `startFiring`, when the button goes down:
```diff
+		if def.charged then
+			StaffCharge.begin(tool, aimPoint, feetNow)
+			return
+		end
```
When it comes up (or the hold is cut off):
```diff
+		if def and def.charged and holding then
+			if not StaffCharge.finish(tool, released == true) and tool.Parent == player.Character then
+				useRemote:FireServer(tool, aimPoint(), feetNow(), true) -- a tap: the normal quick cast
+			end
+		end
```
Aim rings:
```diff
-	if not def or def.wearable or not humanoid or not root then
+	if not def or def.wearable or StaffCharge.casting(def) or not humanoid or not root then
```
```diff
+		if def.charged then
+			-- while the staff charges, the rings show where its orbs will come down
+			local ahead = (spot - feet) * Vector3.new(1, 0, 1)
+			patches = StaffCharge.patches(def, spot, if ahead.Magnitude > 1 then ahead.Unit else look) or patches
+		end
```

## StarterPlayer.StarterPlayerScripts.Features.ToolEffects
```diff
+local StaffAnim = require(ReplicatedStorage.Shared:WaitForChild("Staff"):WaitForChild("StaffAnim"))
```
```diff
-		animateHand(who, look.hand)
+		StaffAnim.play(who, "QuickCast") -- (2026-12-26) the staff's own animations: Shared.Staff.StaffAnim, Features.StaffControl
```
```diff
-		return -- (2026-12-15) the staff's charged spell draws its own wave and bloom (Features.VerdantSeal)
+		return -- (2026-12-26) the staff's charged spell draws its own wave and bloom (Features.StaffEffects)
```

## ReplicatedStorage.Shared.Monetization
```diff
-	MagicStaff = { id = 0, price = 499, name = "Magic Water Staff", about = "An ancient staff that awakens oases wherever its water lands." },
+	-- freeInStudio (2026-12-26): while the pass does not exist, the staff can be tried in Studio play tests only.
+	MagicStaff = { id = 0, price = 499, freeInStudio = true, name = "Magic Water Staff", about = "An ancient staff that awakens oases wherever its water lands." },
```
```diff
-		return pass.freeUntilCreated == true -- not created yet: the camel stays free, the others stay locked
+		return pass.freeUntilCreated == true or (pass.freeInStudio == true and game:GetService("RunService"):IsStudio()) -- not created yet: the camel stays free, the others stay locked
```
