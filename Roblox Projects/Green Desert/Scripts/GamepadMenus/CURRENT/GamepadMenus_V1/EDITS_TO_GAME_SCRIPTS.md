# GamepadMenus_V1: edits to shared scripts

The full files are not saved here: in Studio they also hold work saved with other assets or not approved yet (the repo's newest whole copy is WaterSystem_V16). Lines with `-` were there before, lines with `+` are new.

The `rock` line in this diff belongs to PlayTestFixes_V1.

## StarterPlayer.StarterPlayerScripts.UI.GameUI
```diff
@@ -503,6 +503,8 @@
 	if openWrap and openWrap ~= wrap then
 		openWrap.Visible = false
+		openWrap:RemoveTag("OpenPanel")
 	end
 	wrap.Visible = true
+	wrap:AddTag("OpenPanel") -- (2026-12-29) Features.GamepadMenus puts a controller's cursor on it
 	openWrap = wrap
 	HUD.action.Visible = false
@@ -512,4 +514,5 @@
 local function closePanel(wrap)
 	wrap.Visible = false
+	wrap:RemoveTag("OpenPanel")
 	if openWrap == wrap then
 		openWrap = nil
@@ -1837,4 +1840,5 @@
 		farWater = { ICONS.LocationPin, "Step closer to the water to refill." },
 		maxed = { ICONS.Info, "That upgrade is at its top level." },
+		rock = { ICONS.Info, "Nothing grows on rock. Aim at the sand!" },
 		nosave = { ICONS.Warning, "Your save couldn't load yet. Trying again; what you earn now is kept." },
 		loaded = { ICONS.Checkmark, "Your save loaded. Your progress is back!" },
@@ -3480,4 +3484,11 @@
 	local open = events:FindFirstChild("Open") or new("BindableEvent", { Name = "Open" }, events)
 	local _editHud = events:FindFirstChild("EditHud") or new("BindableEvent", { Name = "EditHud" }, events)
+	-- (2026-12-29) a controller's B button (Features.GamepadMenus)
+	local close = events:FindFirstChild("Close") or new("BindableEvent", { Name = "Close" }, events)
+	close.Event:Connect(function()
+		if openWrap then
+			closePanel(openWrap)
+		end
+	end)
 	open.Event:Connect(function(name)
 		if fx.titleOpen then
```
