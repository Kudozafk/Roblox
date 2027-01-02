-- BoostHud (2026-12-30): the running 15 minute boosts beside the coin pill, each with its picture and the time left. It blinks
-- in its last 30 seconds. What runs, and until when, is the server's (Shared.Monetization, attributes Boost_<key>).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Monetization = require(Shared:WaitForChild("Monetization"))
local Milestones = require(Shared:WaitForChild("Milestones")) -- (2027-01-01) the milestones' rewards run here too
local HudIcons = require(Shared:WaitForChild("UI"):WaitForChild("HudIcons"))
local Theme = require(Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local new, C = Theme.new, Theme.Colors
local LOOK = { DoubleGold = { HudIcons.Coin, "2x" }, DoubleWater = { HudIcons.Drop, "2x" }, Growth = { HudIcons.Leaf, "2x" }, Luck = { HudIcons.Clover, "+10%" } }
local W, H = 104, 118

local gui = new("ScreenGui", { Name = "BoostHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromOffset((W + 8) * 9, H) }, gui)
local size = new("UIScale", {}, row)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
local chips = {}
local GOLD = Color3.fromRGB(255, 206, 74) -- the edge of a milestone's reward
local list = {}
for _, key in Milestones.Order do
	LOOK[key] = { HudIcons[Milestones.Looks[key][1]], Milestones.Looks[key][2] }
	table.insert(list, key)
end
for _, key in Monetization.BoostOrder do
	table.insert(list, key)
end
for order, key in list do
	local calm = if Milestones.Effects[key] then GOLD else C.leaf
	local chip = new("Frame", { Name = key, BackgroundColor3 = Color3.fromRGB(10, 46, 28), BackgroundTransparency = 0.12, BorderSizePixel = 0, Size = UDim2.fromOffset(W, H), LayoutOrder = order, Visible = false }, row)
	new("UICorner", { CornerRadius = UDim.new(0, 16) }, chip)
	local edge = new("UIStroke", { Color = calm, Thickness = 3 }, chip)
	new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. LOOK[key][1], ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(68, 68) }, chip)
	Theme.text(chip, { Text = LOOK[key][2], TextSize = 25, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, -8, 0, 26), ZIndex = 3 })
	local time = Theme.text(chip, { Name = "Time", TextSize = 25, TextColor3 = C.pale, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -7), Size = UDim2.new(1, 0, 0, 28), ZIndex = 3 })
	chips[key] = { frame = chip, time = time, edge = edge, calm = calm }
end

local pill
while true do
	local any = false
	for key, chip in chips do
		local left = if Milestones.Effects[key] then Milestones.left(player, key) else Monetization.boostLeft(player, key)
		local on = left > 0
		any = any or on
		chip.frame.Visible = on
		if on then
			chip.time.Text = string.format("%d:%02d", left // 60, left % 60)
			local late = left < 30
			chip.time.TextColor3 = if late then C.low else C.pale
			chip.edge.Color = if late and left % 1 < 0.5 then C.low else chip.calm
		end
	end
	if not pill or not pill.Parent then
		pill = playerGui:FindFirstChild("CoinPill", true)
	end
	local title = playerGui:FindFirstChild("TitleScreen")
	local hud = pill and pill:FindFirstAncestorOfClass("ScreenGui")
	gui.Enabled = any and hud ~= nil and hud.Enabled and not (title and title:IsA("ScreenGui") and title.Enabled)
	if gui.Enabled and pill.AbsoluteSize.Y > 0 then
		local at = pill.AbsolutePosition - gui.AbsolutePosition
		size.Scale = math.clamp(pill.AbsoluteSize.Y / 92, 0.5, 1.2) * 0.82
		local x, y = at.X + pill.AbsoluteSize.X + 12, at.Y
		-- (2027-01-02) under the restoration bar where it reaches over them (tablets, phones): they lay half behind it
		local bar = hud:FindFirstChild("DesertGreenBar", true)
		if bar and bar.Visible then
			local wide = 0
			for _, chip in chips do
				wide += if chip.frame.Visible then (W + 8) * size.Scale else 0
			end
			local left, top, big = bar.AbsolutePosition.X - gui.AbsolutePosition.X, bar.AbsolutePosition.Y - gui.AbsolutePosition.Y, bar.AbsoluteSize
			if x + wide > left and x < left + big.X then
				y = math.max(y, top + big.Y * 0.84) -- (the bar's frame is a little taller than what it shows)
			end
		end
		row.Position = UDim2.fromOffset(x, y)
	end
	task.wait(0.2)
end
