-- AreaCelebration (2026-12-30, owner: "if an area is restored to 100% that area gets a bunch of fireworks and a prompt along
-- the lines of Soalar is getting power"). The server (Water.Areas) tells every screen once when an area is fully green
-- (WaterEvents.Feedback, "areaFull", areaId). Then, on this screen:
--   Fireworks go up over that area for SHOW_SECONDS, more and more of them; near this player if they stand in it, spread over
--   the whole area (higher and bigger) if they look at it from outside. The finale ends with Soalar's sun in the sky.
--   A banner names the area and says what it does for Soalar, with one sun for every land and how many shine already.
-- With the setting ReducedEffects: a few soft shells, no finale. Waits quietly on the title screen and in the intro.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Water.Config)
local AreaMap = require(Shared.Water.AreaMap)
local Fireworks = require(Shared.World:WaitForChild("Fireworks"))
local HudIcons = require(Shared.UI.HudIcons)
local player = Players.LocalPlayer

local SHOW_SECONDS, BANNER_SECONDS = 24, 11
local LANDS = { Config.Areas.Oasis } -- every land that can be restored to 100%
for _, area in Config.Areas.List do
	table.insert(LANDS, area)
end
-- what the banner says, by how many lands are fully green now
local WORDS = {
	"Soalar feels the green again. His power is waking!",
	"Soalar is getting stronger!",
	"Soalar's power is almost back!",
	"Every land is green. Soalar's power is whole again!",
}
local STYLES = { "Peony", "Peony", "Crackle", "Ring", "Comet", "Willow" }
local COLOURS = { "Sun", "Oasis", "Leaf", "Bloom", "Ember", "Dusk" }
local rgb = Color3.fromRGB
local GOLD, INK = rgb(255, 206, 74), rgb(58, 28, 8)

local function make(class, props, parent)
	local thing = Instance.new(class)
	for key, value in props do
		thing[key] = value
	end
	thing.Parent = parent
	return thing
end
local function tween(thing, seconds, goal, style, direction)
	local t = TweenService:Create(thing, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local function landById(id)
	for _, area in LANDS do
		if area.id == id then
			return area
		end
	end
	return nil
end
local function isFull(area)
	return (tonumber(workspace:GetAttribute("Area_" .. area.id)) or 0) >= 100
end

-- ---------- where the rockets start ----------
local onTerrain = RaycastParams.new()
onTerrain.FilterType = Enum.RaycastFilterType.Include
onTerrain.FilterDescendantsInstances = { workspace.Terrain }
local function groundAt(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 320, z), Vector3.new(0, -420, 0), onTerrain)
	return Vector3.new(x, if hit then hit.Position.Y else 12, z)
end
local function inArea(area, x, z)
	local at = AreaMap.at(x, z)
	return at ~= nil and at.id == area.id
end
local function anywhereIn(area)
	for _ = 1, 30 do
		local a, r = math.random() * math.pi * 2, area.radius * 1.3 * math.sqrt(math.random())
		local x, z = area.center.X + math.cos(a) * r, area.center.Y + math.sin(a) * r
		if inArea(area, x, z) then
			return x, z
		end
	end
	return area.center.X, area.center.Y
end
-- returns the ground spot, how high it bursts and how big
local function pickSpot(area)
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	if inArea(area, eye.X, eye.Z) and math.random() < 0.8 then
		local look = math.atan2(camera.CFrame.LookVector.Z, camera.CFrame.LookVector.X)
		for _ = 1, 12 do -- mostly where the player looks, never right overhead
			local a, r = look + (math.random() - 0.5) * 2.1, 150 + math.random() * 150
			local x, z = eye.X + math.cos(a) * r, eye.Z + math.sin(a) * r
			if inArea(area, x, z) then
				return groundAt(x, z), 105 + math.random() * 75, 0.85 + math.random() * 0.5
			end
		end
	end
	local x, z = anywhereIn(area)
	local far = math.clamp((Vector3.new(x, eye.Y, z) - eye).Magnitude / 420, 1, 2.4)
	return groundAt(x, z), 110 * far + math.random() * 70, (0.9 + math.random() * 0.4) * far
end

-- Soalar's sun: it opens in the sky, turns slowly and melts away
local function soalarsSun(at, studs)
	local part = make("Part", { Name = "SoalarsSun", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = at }, workspace)
	local gui = make("BillboardGui", { Adornee = part, Size = UDim2.fromScale(studs, studs), LightInfluence = 0, Brightness = 1.25, MaxDistance = 6000, ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))
	local sun = make("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. HudIcons.Sun, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.05, 0.05), ImageTransparency = 0.1 }, gui)
	tween(sun, 1.1, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
	tween(sun, 6, { Rotation = 50 }, Enum.EasingStyle.Sine)
	task.delay(4, function()
		tween(sun, 1.8, { ImageTransparency = 1, Size = UDim2.fromScale(1.25, 1.25) }).Completed:Wait()
		gui:Destroy()
		part:Destroy()
	end)
end

local showing = 0
local function show(area, calm)
	showing += 1
	local mine = showing
	local start = os.clock()
	local seconds = if calm then 10 else SHOW_SECONDS
	if not calm then -- it opens with a volley
		for k = 1, 6 do
			local ground, height, size = pickSpot(area)
			task.delay(k * 0.13, Fireworks.launch, ground, height, if k % 2 == 0 then "Comet" else "Peony", COLOURS[k], size)
		end
		task.wait(1.9)
	end
	while os.clock() - start < seconds and showing == mine do
		local t = (os.clock() - start) / seconds
		local together = if calm then 1 else math.random(2, 3 + math.floor(t * 2.5))
		for _ = 1, together do
			local ground, height, size = pickSpot(area)
			local style = if calm then "Peony" else STYLES[math.random(#STYLES)]
			Fireworks.launch(ground, height, style, if style == "Willow" then "Sun" else COLOURS[math.random(#COLOURS)], if calm then size * 0.7 else size)
			task.wait(0.08 + math.random() * 0.16)
		end
		task.wait(if calm then 1.4 else 0.8 - 0.4 * t)
	end
	if calm or showing ~= mine then
		return
	end
	-- the finale: a fan of comets, then gold rain, and his sun in the middle of it
	task.wait(1.6)
	local ground, height = pickSpot(area)
	local distance = (ground - workspace.CurrentCamera.CFrame.Position).Magnitude
	local big = math.clamp(distance / 190, 1, 3.2)
	local top = ground + Vector3.new(0, height + 40 * big, 0)
	local right = workspace.CurrentCamera.CFrame.RightVector * Vector3.new(1, 0, 1)
	for k = -3, 3 do
		task.delay(math.abs(k) * 0.16, function()
			local at = ground + right * k * 30 * big
			Fireworks.launch(groundAt(at.X, at.Z), (70 + 12 * (3 - math.abs(k))) * big, if k % 2 == 0 then "Comet" else "Ring", COLOURS[(k + 3) % #COLOURS + 1], 0.95 * big)
		end)
	end
	task.wait(2.4)
	Fireworks.burst(top, "Willow", "Sun", 1.75 * big)
	Fireworks.burst(top, "Ring", "Sun", 1.6 * big)
	soalarsSun(top, 74 * big)
	task.wait(0.9)
	Fireworks.burst(top, "Crackle", "Sun", 1.5 * big)
end

-- ---------- the banner ----------
local screen = make("ScreenGui", { Name = "AreaCelebration", ResetOnSpawn = false, DisplayOrder = 25, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local function banner(area)
	screen:ClearAllChildren()
	local count = 0
	for _, land in LANDS do
		if land.id == area.id or isFull(land) then
			count += 1
		end
	end
	local view = workspace.CurrentCamera.ViewportSize
	local card = make("CanvasGroup", { Name = "Banner", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(1100, 400), GroupTransparency = 1 }, screen)
	-- 1080 px tall is full size; a phone never goes under 0.52, and it always fits the width
	local full = math.min(math.clamp(view.Y / 1080, 0.52, 1.3), view.X / 1120)
	local scale = make("UIScale", { Scale = full * 0.8 }, card)
	card.Position = UDim2.new(0.5, 0, 0, 158 * math.clamp(view.Y / 1080, 0.6, 1.3))
	local function words(str, size, y, colour, thick, props)
		local label = make("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, Text = str, TextSize = size, TextColor3 = colour, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(1080, size + 12), ZIndex = 3 }, card)
		make("UIStroke", { Color = INK, Thickness = thick }, label)
		for key, value in props or {} do
			label[key] = value
		end
		return label
	end
	local rays = make("ImageLabel", { Name = "Rays", BackgroundTransparency = 1, Image = "rbxassetid://" .. HudIcons.Sun, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(550, 78), Size = UDim2.fromOffset(150, 150), ZIndex = 2 }, card)
	tween(rays, BANNER_SECONDS + 1, { Rotation = 160 }, Enum.EasingStyle.Linear)
	local name = words(area.name, 66, 150, rgb(255, 255, 255), 5)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 250, 214), GOLD) }, name)
	words("100% restored!", 38, 222, rgb(160, 246, 110), 4)
	words(WORDS[math.clamp(count, 1, #WORDS)], 36, 272, rgb(255, 255, 255), 4)
	-- one sun for every land
	local row = make("Frame", { Name = "Suns", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 326), Size = UDim2.fromOffset(#LANDS * 62, 58) }, card)
	for k = 1, #LANDS do
		local lit = k <= count
		local sun = make("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. HudIcons.Sun, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(k * 62 - 31, 29), Size = UDim2.fromOffset(50, 50), ImageColor3 = if lit and k < count then rgb(255, 255, 255) else rgb(70, 58, 50), ImageTransparency = if lit and k < count then 0 else 0.25 }, row)
		if k == count then -- the new one lights up as you watch
			task.delay(1.3, function()
				sun.ImageColor3, sun.ImageTransparency = rgb(255, 255, 255), 0
				sun.Size = UDim2.fromOffset(92, 92)
				tween(sun, 0.7, { Size = UDim2.fromOffset(54, 54) }, Enum.EasingStyle.Bounce)
			end)
		end
	end
	tween(card, 0.35, { GroupTransparency = 0 })
	tween(scale, 0.6, { Scale = full }, Enum.EasingStyle.Back)
	task.delay(BANNER_SECONDS, function()
		if card.Parent then
			tween(card, 0.7, { GroupTransparency = 1 }).Completed:Wait()
			card:Destroy()
		end
	end)
end

local function busy()
	return player:GetAttribute("OnTitle") == true or player:GetAttribute("InIntro") == true
end
ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Feedback").OnClientEvent:Connect(function(kind, id, always)
	local area = if kind == "areaFull" then landById(id) else nil
	if not area or busy() then
		return
	end
	local sfx = SoundService:FindFirstChild("Sfx")
	local fanfare = sfx and sfx:FindFirstChild("RestorationMilestone")
	if fanfare then
		SoundService:PlayLocalSound(fanfare)
	end
	banner(area)
	-- (2027-01-01) the last land of a finished desert: the whole minute of fireworks is Features.MilestoneShow's (`always`: the DEV panel)
	if always == true or (workspace:GetAttribute("RestorationPercent") or 0) < 100 then
		show(area, player:GetAttribute("ReducedEffects") == true)
	end
end)
