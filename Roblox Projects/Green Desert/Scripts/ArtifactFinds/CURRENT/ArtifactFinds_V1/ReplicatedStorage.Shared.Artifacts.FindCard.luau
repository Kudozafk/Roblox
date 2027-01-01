-- FindCard (2027-01-01): the nameplate of a find. One for each rarity, modelled in Blender: chipped stone, bronze and leaves, silver
-- and crystal, winged gold with a crown, and the one of its own. It says what was found, how rare it is, and that it is theirs:
-- "In your bag: n" is the number the server keeps (player attribute Art_<id>), not one this screen made up.
--   FindCard.show(info, rarity settings of FindConfig, seconds)   info as the server sent it. Goes away by itself, blocks nothing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent:WaitForChild("FindConfig"))
local Look = require(script.Parent:WaitForChild("ArtifactLook"))
local player = Players.LocalPlayer
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local WHITE = Color3.new(1, 1, 1)
local FindCard = {}
local showing = nil

local function new(class, set, parent)
	local inst = Instance.new(class)
	for key, value in set do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function tween(thing, seconds, goal, style, direction)
	local t = TweenService:Create(thing, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
local gui = new("ScreenGui", { Name = "ArtifactCard", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 43, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	return math.clamp(math.min(view.X / 1560, view.Y / 1120), 0.36, 0.95)
end

-- how each one comes in: { start, seconds, style }
local ENTER = {
	slide = function(card, grow, size) -- up from below
		local rest = card.Position
		card.Position = UDim2.new(0.5, 0, 1, 260)
		tween(card, 0.35, { Position = rest })
		grow.Scale = size
	end,
	pop = function(card, grow, size)
		grow.Scale = size * 0.2
		tween(grow, 0.42, { Scale = size }, Enum.EasingStyle.Back)
	end,
	unfold = function(card, grow, size) -- opens like a fan, from its middle
		grow.Scale = size
		card.Size = UDim2.fromOffset(60, 512)
		tween(card, 0.5, { Size = UDim2.fromOffset(1024, 512) }, Enum.EasingStyle.Quint)
	end,
	stamp = function(card, grow, size) -- falls onto the screen
		grow.Scale = size * 2.4
		tween(grow, 0.28, { Scale = size }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end,
	bloom = function(card, grow, size)
		grow.Scale = size * 0.55
		tween(grow, 0.9, { Scale = size }, Enum.EasingStyle.Elastic)
	end,
}

function FindCard.hide()
	local old = showing
	showing = nil
	if old then
		tween(old.card, 0.3, { Position = old.card.Position + UDim2.fromOffset(0, 420) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.32, function()
			if old.link then
				old.link:Disconnect()
			end
			old.card:Destroy()
			if not showing then
				gui.Enabled = false
			end
		end)
	end
end

function FindCard.show(info, c, seconds)
	FindCard.hide()
	gui.Enabled = true
	local size = fit()
	local card = new("Frame", { Name = "Card", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -math.floor(141 * size)), Size = UDim2.fromOffset(1024, 512) }, gui) -- lower on a small screen
	local grow = new("UIScale", { Scale = size }, card)
	new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Image = Look.Images.Glow, ImageColor3 = c.glow, ImageTransparency = if c.bars then 0.5 else 0.65, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.75), Size = UDim2.fromScale(1.15, 0.62), ZIndex = 1 }, card)
	new("ImageLabel", { Name = "Frame", BackgroundTransparency = 1, Image = c.frame, ScaleType = Enum.ScaleType.Stretch, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, card)
	-- a gleam that runs over it
	local gleam = new("ImageLabel", { Name = "Gleam", BackgroundTransparency = 1, Image = c.frame, ImageColor3 = WHITE, ImageTransparency = 0.25, Size = UDim2.fromScale(1, 1), ZIndex = 3 }, card)
	local band = new("UIGradient", { Rotation = 22, Color = ColorSequence.new(WHITE), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }), Offset = Vector2.new(-1, 0) }, gleam)
	local function words(name, text, y, height, color, wide)
		local label = new("TextLabel", { Name = name, BackgroundTransparency = 1, FontFace = FONT, Text = text, TextColor3 = color, TextScaled = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(512, y), Size = UDim2.fromOffset(wide or 560, height), ZIndex = 4 }, card)
		new("UITextSizeConstraint", { MaxTextSize = height }, label)
		new("UIStroke", { Color = Color3.fromRGB(10, 6, 14), Thickness = 2.4 }, label)
		return label
	end
	local rare = words("Rarity", string.upper(info.rarityName), 300, 32, c.ink)
	local name = words("ArtifactName", info.name, 345, 56, WHITE, 590)
	local held = player:GetAttribute("Art_" .. tostring(info.id)) or 1
	words("Owned", if info.preview then "Preview: nothing was added to your bag" else `{if info.lucky then "Lucky find!  " elseif info.first then "New!  " else ""}It is yours. In your bag: {held}`, 389, 27, Color3.fromRGB(150, 255, 150))
	words("Price", `Sells for {Look.commas(info.price)} coins at the Treasure Tent`, 462, 30, Color3.fromRGB(255, 232, 170), 700)
	local this = { card = card }
	showing = this
	local ok = ENTER[c.enter] or ENTER.slide
	ok(card, grow, size)
	local sound = new("Sound", { Name = "ArtifactCard", SoundId = Config.CardSound[1], Volume = Config.CardSound[2], SoundGroup = SoundService:FindFirstChild("Effects") }, SoundService)
	sound:Play()
	task.delay(1.5, sound.Destroy, sound)
	task.delay(0.45, tween, band, 0.9, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine)
	if c.silhouette then -- the one of its own never stands still: its colours run, the gleam comes again
		local t = 0
		this.link = RunService.RenderStepped:Connect(function(dt)
			t += dt
			local k = (t * 0.5) % 1
			rare.TextColor3 = c.main:Lerp(c.second, 0.5 + 0.5 * math.sin(t * 2.4)):Lerp(c.third, 0.35 + 0.35 * math.sin(t * 1.7 + 2)):Lerp(WHITE, 0.25)
			name.TextColor3 = WHITE:Lerp(c.second, 0.25 + 0.25 * math.sin(t * 3))
			if t > 1.6 then
				band.Offset = Vector2.new(-1 + 2 * k, 0)
			end
		end)
	end
	task.delay(seconds, function()
		if showing == this then
			FindCard.hide()
		end
	end)
	return this
end

return FindCard
