-- ScarabShrine: the stone by the Treasure Tent, as this player sees it (2026-12-28, owner's "Scarab Shrine" sheet). Each of
-- its five scarabs is dark stone until this player has opened that scarab, then it glows in its colour; the one that is out
-- pulses. The One of a Kind floats over the tip. Everyone sees their own; what is open is the server's (ScarabOpen_<id>).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Scarabs"):WaitForChild("ScarabConfig"))
local Theme = require(shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local ArtifactLook = require(shared:WaitForChild("Artifacts"):WaitForChild("ArtifactLook"))
local player = Players.LocalPlayer
local new = Theme.new
local STONE, HOLLOW = Color3.fromRGB(150, 116, 78), Color3.fromRGB(84, 62, 42) -- unlit
local lit

local function dress(shrine)
	if lit then
		lit.stop()
	end
	local spots, links = {}, {}
	local front = shrine:GetPivot()
	for _, id in Config.Order do
		local emblem = shrine:WaitForChild("Scarab_" .. id)
		local lines, cells = emblem:WaitForChild("Lines"), emblem:WaitForChild("Cells")
		local def, top = Config.List[id], id == "OneOfAKind"
		local at = new("Attachment", { Name = "Lamp" }, lines)
		if not top then -- just in front of the stone, so the light falls on it
			at.WorldPosition = lines.Position + front.LookVector * 0.9
		end
		local spot = { id = id, emblem = emblem, lines = lines, cells = cells, on = nil, home = {} }
		spot.light = new("PointLight", { Color = def.neon, Range = if top then 16 else 5.5, Brightness = 0, Shadows = false }, at)
		spot.halo = new("ParticleEmitter", { Texture = ArtifactLook.Images.Glow, Color = ColorSequence.new(def.neon), LightEmission = 1, LightInfluence = 0, LockedToPart = true, Rate = 0, Lifetime = NumberRange.new(1.8), Speed = NumberRange.new(0), ZOffset = if top then -0.8 else -0.1,
			Size = NumberSequence.new(if top then 6.5 else 2.7), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, if top then 0.6 else 0.72), NumberSequenceKeypoint.new(1, 1) }) }, at)
		spot.stars = new("ParticleEmitter", { Texture = ArtifactLook.Sparkle, Color = ColorSequence.new(Color3.new(1, 1, 1), def.line), LightEmission = 1, LightInfluence = 0, Rate = 0, Lifetime = NumberRange.new(1, 2.2), Speed = NumberRange.new(0.3, if top then 1.8 else 0.8), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.5, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, if top then 0.28 else 0.13), NumberSequenceKeypoint.new(1, 0) }), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }, lines)
		if top then
			for _, part in emblem:GetChildren() do
				if part:IsA("BasePart") then
					spot.home[part] = part.CFrame
				end
			end
		end
		-- beside each scarab: whose it is and how far along, for a player who stands close
		local tag = new("Attachment", { Name = "TagSpot" }, lines)
		tag.WorldPosition = lines.Position + front.LookVector * 0.6 - front.RightVector * (if top then 2.1 else 1.75) -- (its right, as the player sees it)
		local plate = new("BillboardGui", { Name = "Tag", Adornee = tag, Size = UDim2.fromScale(3, 0.88), SizeOffset = Vector2.new(0.5, 0), MaxDistance = 26, LightInfluence = 0 }, tag)
		spot.name = Theme.text(plate, { Text = def.name, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromScale(1, 0.55) })
		spot.count = Theme.text(plate, { TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Theme.Colors.pale, Size = UDim2.fromScale(1, 0.42), Position = UDim2.fromScale(0, 0.56) })
		table.insert(spots, spot)
	end

	local function show(first)
		for _, spot in spots do
			local def, top = Config.List[spot.id], spot.id == "OneOfAKind"
			local on = player:GetAttribute("ScarabOpen_" .. spot.id) == true
			local out = player:GetAttribute("Scarab") == spot.id
			local found = math.min(player:GetAttribute("ScarabFound_" .. spot.id) or 0, Config.Need)
			spot.name.TextColor3 = if on then def.line else Color3.fromRGB(196, 180, 158)
			spot.count.Text = if out then "with you now" elseif on then "unlocked" else `{found} / {Config.Need} {def.rarity} artifacts`
			spot.out = out
			if on ~= spot.on then
				local before = spot.on
				spot.on = on
				spot.lines.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				spot.cells.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
								TweenService:Create(spot.lines, TweenInfo.new(if first then 0 else 1.2), { Color = if on then def.neon else STONE }):Play()
				TweenService:Create(spot.cells, TweenInfo.new(if first then 0 else 1.2), { Color = if on then def.deep else HOLLOW }):Play()
				spot.halo.Rate = if on then 1.6 else 0
				spot.stars.Rate = if on then (if top then 16 else 3) else 0
				if on and before == false and not first then
					spot.stars:Emit(if top then 90 else 45)
				end
				if not on then
					spot.light.Brightness = 0
				end
			end
		end
	end
	show(true)
	table.insert(links, player.AttributeChanged:Connect(function(name)
		if name:sub(1, 6) == "Scarab" then
			show(false)
		end
	end))
	table.insert(links, RunService.PreRender:Connect(function()
		local eye = workspace.CurrentCamera.CFrame.Position
		if (front.Position - eye).Magnitude > 180 then
			return
		end
		local clock = os.clock()
		for i, spot in spots do
			if spot.on then
				local pulse = if spot.out then 0.5 + 0.5 * math.sin(clock * 3.2) else 0.4 + 0.12 * math.sin(clock * 1.4 + i)
				spot.light.Brightness = (if spot.id == "OneOfAKind" then 1.2 else 0.5) * (0.7 + pulse * 0.8)
				local def = Config.List[spot.id]
				spot.cells.Color = def.deep:Lerp(def.neon, 0.02 + pulse * 0.16)
			end
			if next(spot.home) then -- the one that floats
				local middle = spot.home[spot.lines].Position
				local sway = CFrame.new(middle + Vector3.new(0, math.sin(clock * 1.1) * 0.16, 0)) * CFrame.Angles(0, math.sin(clock * 0.55) * 0.22, 0) * CFrame.new(-middle)
				for part, home in spot.home do
					part.CFrame = sway * home
				end
			end
		end
	end))
	lit = { stop = function()
		for _, link in links do
			link:Disconnect()
		end
		lit = nil
	end }
end

local market = workspace:WaitForChild("Map"):WaitForChild("Market")
market.ChildAdded:Connect(function(child)
	if child.Name == "ScarabShrine" then
		dress(child)
	end
end)
market.ChildRemoved:Connect(function(child)
	if child.Name == "ScarabShrine" and lit then
		lit.stop()
	end
end)
local shrine = market:FindFirstChild("ScarabShrine")
if shrine then
	dress(shrine)
end
