-- ArtifactShelf: this player's own shelf in the Treasure Tent (2026-12-28). Every screen fills the tent's twelve spots
-- (Map.Market.TreasureTent.Spots.<id>) itself: an artifact the player has sold (attribute Shelf_<id>) stands there in full
-- colour, one they have not is a dark shape with "???". One just sold flies there from the counter.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = require(ReplicatedStorage.Shared:WaitForChild("Artifacts"):WaitForChild("ArtifactLook"))
local Theme = require(ReplicatedStorage.Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local models = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("Artifacts")
local player = Players.LocalPlayer
local new = Theme.new
local tent = workspace:WaitForChild("Map"):WaitForChild("Market"):WaitForChild("TreasureTent")
local spots, board = tent:WaitForChild("Spots"), tent:WaitForChild("SignBoard")
local folder = new("Folder", { Name = "MyShelf" }, workspace)
local standing = {} -- [id] = { model, found }
local RunService = game:GetService("RunService")
local counter = tent.Parent:WaitForChild("ArtifactSellSpot")
local flights = 0 -- how many are in the air, so they leave one after another

local face = new("SurfaceGui", { Name = "TreasureSign", ResetOnSpawn = false, Adornee = board, Face = Enum.NormalId.Front, CanvasSize = Vector2.new(900, 200), LightInfluence = 0.25 }, player:WaitForChild("PlayerGui"))
Theme.text(face, { Text = "TREASURE TENT", TextColor3 = Look.Gold, TextSize = 92, Size = UDim2.new(1, 0, 0.6, 0), Position = UDim2.fromScale(0, 0.02) })
local signText = Theme.text(face, { TextSize = 58, Size = UDim2.new(1, 0, 0.36, 0), Position = UDim2.fromScale(0, 0.58) })
local function sign()
	local count = 0
	for _, spot in spots:GetChildren() do
		if player:GetAttribute("Shelf_" .. spot.Name) == true then
			count += 1
		end
	end
	signText.Text = `Your collection: {count} / {Look.Total}`
end

-- from the counter to its place, in a bow, turning; then a burst in its rarity's colour
local function fly(model, goal, rarity)
	local full = model:GetScale()
	model.Plate.Enabled = false
	model:ScaleTo(full * 0.35)
	flights += 1
	local wait, seconds = (flights - 1) * 0.35, 1.1
	local from = CFrame.new(counter.Position) * goal.Rotation
	local began = os.clock() + wait
	model:PivotTo(from)
	local run
	run = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - began) / seconds, 0, 1)
		local ease = t * t * (3 - 2 * t)
		if model.Parent then
			model:ScaleTo(full * (0.35 + 0.65 * ease))
			model:PivotTo(CFrame.new(from.Position:Lerp(goal.Position, ease) + Vector3.new(0, math.sin(math.pi * t) * 3, 0)) * goal.Rotation * CFrame.Angles(0, (1 - ease) * math.pi * 2, 0))
		end
		if t < 1 and model.Parent then
			return
		end
		run:Disconnect()
		flights -= 1
		if model.Parent then
			model.Plate.Enabled = true
			local burst = new("ParticleEmitter", { Texture = Look.Sparkle, Color = ColorSequence.new(Color3.new(1, 1, 1), Look.Rarity[rarity].color), LightEmission = 1, LightInfluence = 0, Enabled = false, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(180, 180), Drag = 3, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) }) }, model.Body)
			burst:Emit(40)
			task.delay(2, burst.Destroy, burst)
			Look.dress(model, rarity)
		end
	end)
end

local function stand(spot, sold)
	local id = spot.Name
	local found = player:GetAttribute("Shelf_" .. id) == true
	local now = standing[id]
	if now and now.found == found then
		return
	end
	if now then
		now.model:Destroy()
	end
	local model = models:WaitForChild(id):Clone()
	model:ScaleTo(spot:GetAttribute("Scale") or 1)
	model:PivotTo(spot.CFrame)
	if not found then
		for _, part in model:GetChildren() do
			if part:IsA("MeshPart") and part.Name ~= "Pedestal" then
				part.TextureID, part.Color, part.Reflectance = "", Color3.fromRGB(16, 13, 18), 0
			end
		end
	end
	local rarity = spot:GetAttribute("Rarity")
	local front = new("Attachment", { Name = "PlateSpot", Position = Vector3.new(0, -0.62, -1.75) }, model:WaitForChild("Pedestal")) -- on the shelf's front edge
	local plate = new("BillboardGui", { Name = "Plate", Adornee = front, Size = UDim2.fromScale(3.9, 0.66), StudsOffset = Vector3.new(0, 0, 1.6), MaxDistance = 44, LightInfluence = 0 }, model)
	Theme.text(plate, { Text = if found then spot:GetAttribute("DisplayName") else "???", TextColor3 = if found then Look.Rarity[rarity].color else Color3.fromRGB(150, 140, 150), TextScaled = true, Size = UDim2.fromScale(1, 1) })
	model.Parent = folder
	if found and sold == true then
		fly(model, spot.CFrame, rarity)
	elseif found then
		Look.dress(model, rarity)
	end
	standing[id] = { model = model, found = found }
end

for _, spot in spots:GetChildren() do
	task.spawn(stand, spot)
end
spots.ChildAdded:Connect(function(spot)
	stand(spot)
end)
sign()
player.AttributeChanged:Connect(function(name)
	local id = name:match("^Shelf_(.+)$")
	local spot = id and spots:FindFirstChild(id)
	if spot then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		stand(spot, player:GetAttribute("DataLoaded") == true and root ~= nil and (root.Position - counter.Position).Magnitude < 60) -- not while the save loads
		sign()
	end
end)
