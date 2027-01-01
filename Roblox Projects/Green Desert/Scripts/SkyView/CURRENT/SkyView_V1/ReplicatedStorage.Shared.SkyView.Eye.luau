-- Eye (2026-12-31): where this player sees small effects from. The camera, except in the sky view (Features.SkyView), where the
-- camera is hundreds of studs up: then it is the player's own body, so splashes, spells and scarabs near them still play.
local player = game:GetService("Players").LocalPlayer
return function()
	if player:GetAttribute("SkyStage") ~= nil then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			return root.Position
		end
	end
	return workspace.CurrentCamera.CFrame.Position
end
