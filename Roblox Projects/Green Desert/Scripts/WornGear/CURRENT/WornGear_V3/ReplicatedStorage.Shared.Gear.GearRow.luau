-- GearRow (2026-12-29): how far down the row of gear buttons (goggles, lantern, scarabs) starts, in its own ScreenGui.
-- `top`: that ScreenGui's AbsolutePosition. `y`: right under the coin pill. On a touch screen the water card sits there
-- (GameUI), so the row goes under the card and the water drop that hangs out of it.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

return function(top, y)
	if not UserInputService.TouchEnabled and Players.LocalPlayer:GetAttribute("ForceMobileHud") ~= true then
		return y
	end
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local card = playerGui and playerGui:FindFirstChild("WaterCard", true)
	if not card or card.AbsoluteSize.Y < 1 then
		return y
	end
	local from = card.AbsolutePosition.Y - top.Y
	if from > workspace.CurrentCamera.ViewportSize.Y * 0.5 then
		return y -- the card is in the bottom corner
	end
	return math.max(y, from + card.AbsoluteSize.Y * 1.2 + 10)
end
