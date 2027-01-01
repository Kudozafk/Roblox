# Edits this version makes to three existing scripts

Only these edits belong to the cutscene. The full files are not saved here: in Studio they also hold work that the owner has not
approved yet. The scripts as they were before are kept in the place at `ServerStorage.Archive["Intro_2026-12-29_Before"]`.

## ServerScriptService.Water.PlayerData
Header note:
```diff
+--   (2026-12-29) introSeen: the first-time story cutscene was watched to its end (ServerScriptService.Intro);
```
In `fresh()` the new record ends with:
```diff
-..., artifacts = {}, scarabs = {} }
+..., artifacts = {}, scarabs = {}, introSeen = false }
```
Where a player is written, after `data.scarabs = ScarabData.save(player)`:
```diff
+	data.introSeen = player:GetAttribute("IntroSeen") == true -- (2026-12-29) the story cutscene (Intro.IntroServer)
```
Where a player is read, after `ArtifactData.load(player, data.artifacts)`:
```diff
+	player:SetAttribute("IntroSeen", data.introSeen == true) -- (2026-12-29)
```
In the Studio-only rejoin test, after `ScarabData.wipe(player)`:
```diff
+			player:SetAttribute("IntroSeen", nil)
```

## StarterPlayer.StarterPlayerScripts.UI.GameUI
At the end of `startPlaying`, after `fx.sound("QuestClaim")`:
```diff
+		player:SetAttribute("EnteredWorld", true) -- (2026-12-29) the first-time story cutscene waits for this (Features.IntroClient)
```
On the party landing screen, just before `screen.finish()`:
```diff
+			player:SetAttribute("EnteredWorld", true) -- (2026-12-29) see startPlaying
```

## StarterPlayer.StarterPlayerScripts.Features.WorldClient
```diff
 RunService.RenderStepped:Connect(function(dt)
+	if player:GetAttribute("InIntro") == true then
+		return -- (2026-12-29) the story cutscene paints its own light (Shared.Intro.IntroScene)
+	end
```

## Not saved: the two dev buttons
"Play Intro" and "Reset My First-Time Flag" are in the DEV panel in Studio only (`ServerScriptService.DevPanel`, actions `intro_play` and
`intro_reset`). The saved DevPanel_V1 does not have them. The cutscene works without them.
