-- ArtifactOdds: the sign by the Treasure Tent, how likely each rarity is in a dig (2027-01-02, owner). The server writes the
-- chances on the sign (attributes Chance_<rarity>, from ArtifactData); this screen shows this player's own: the Luck Boost while it
-- runs (as ArtifactData.lucky), and nothing for One of a Kind once both are found (as ArtifactData.inside: Legendary gets that share).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Look = require(Shared:WaitForChild("Artifacts"):WaitForChild("ArtifactLook"))
local Theme = require(Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local Monetization = require(Shared:WaitForChild("Monetization"))
local player = Players.LocalPlayer
local new = Theme.new
local market = workspace:WaitForChild("Map"):WaitForChild("Market")
local sign = market:WaitForChild("ArtifactOddsSign")
local spots = market:WaitForChild("TreasureTent"):WaitForChild("Spots")

local ORDER = { { "Common", "Common" }, { "Uncommon", "Uncommon" }, { "Rare", "Rare" }, { "Legendary", "Legendary" }, { "OneOfAKind", "One of a Kind" } }
local TOP, STEP = 196, 117

local face = new("SurfaceGui", { Name = "ArtifactOdds", ResetOnSpawn = false, Adornee = sign:WaitForChild("Board"), Face = Enum.NormalId.Front, CanvasSize = Vector2.new(1000, 800), LightInfluence = 0.25 }, player:WaitForChild("PlayerGui"))
Theme.text(face, { Text = "ARTIFACT CHANCES", TextColor3 = Look.Gold, TextSize = 96, Size = UDim2.new(1, 0, 0, 110), Position = UDim2.fromOffset(0, 18) })
local under = Theme.text(face, { TextSize = 46, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 126) })
local percents = {}
for i, rarity in ORDER do
	local color = Look.Rarity[rarity[1]].color
	local row = new("Frame", { Name = rarity[1], BackgroundColor3 = Color3.fromRGB(28, 16, 8), BackgroundTransparency = 0.25, BorderSizePixel = 0, Size = UDim2.fromOffset(924, STEP - 12), Position = UDim2.fromOffset(38, TOP + (i - 1) * STEP) }, face)
	new("UICorner", { CornerRadius = UDim.new(0, 20) }, row)
	new("UIStroke", { Color = color, Thickness = 4, Transparency = 0.35 }, row)
	Theme.text(row, { Text = rarity[2], TextColor3 = color, TextSize = 72, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.66, 0, 1, 0), Position = UDim2.fromOffset(32, 0) })
	percents[rarity[1]] = Theme.text(row, { Name = "Percent", TextSize = 78, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.34, 0, 1, 0), Position = UDim2.new(0.66, -32, 0, 0) })
end

-- 4.50 -> "4.5%"
local function percent(n)
	return (string.format("%.2f", n):gsub("0+$", ""):gsub("%.$", "")) .. "%"
end
local function allFound()
	local any = false
	for _, spot in spots:GetChildren() do
		if spot:GetAttribute("Rarity") == "OneOfAKind" then
			any = true
			if (player:GetAttribute("Art_" .. spot.Name) or 0) == 0 and player:GetAttribute("Shelf_" .. spot.Name) ~= true then
				return false
			end
		end
	end
	return any
end

local function show()
	local left = Monetization.boostLeft(player, "Luck")
	local times = Monetization.times(player, "Luck")
	local chance, rest = {}, 100
	for i = 2, #ORDER do
		local id = ORDER[i][1]
		chance[id] = (sign:GetAttribute("Chance_" .. id) or 0) * times
		rest -= chance[id]
	end
	chance.Common = rest
	local found = allFound()
	if found then
		chance.Legendary, chance.OneOfAKind = chance.Legendary + chance.OneOfAKind, 0
	end
	for id, label in percents do
		label.Text = if found and id == "OneOfAKind" then "Found!" else percent(chance[id])
	end
	under.Text = if left > 0 then "Luck Boost is on: your chances now" else "What each dig can find"
	under.TextColor3 = if left > 0 then Look.Rarity.Uncommon.color else Color3.new(1, 1, 1)
	return left
end

local turn = 0
local function refresh()
	turn += 1
	local mine, left = turn, show()
	if left > 0 then -- back to the plain chances when the boost ends
		task.delay(left + 0.2, function()
			if mine == turn then
				refresh()
			end
		end)
	end
end
refresh()
sign.AttributeChanged:Connect(refresh)
spots.ChildAdded:Connect(refresh)
player.AttributeChanged:Connect(function(name)
	if name == "Boost_Luck" or name:match("^Shelf_") or name:match("^Art_") then
		refresh()
	end
end)
