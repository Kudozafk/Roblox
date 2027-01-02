-- JetpackHud: a small card beside the game's own water card (which already shows the jetpack's name, droplet and water):
-- what the jetpack is doing, and its keys, each lighting up while it is used. On touch screens it adds the DOWN and BOOST
-- buttons instead (the jump button is up). Shown only while the jetpack is worn.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage.Shared:WaitForChild("Jetpack")
local Own = require(shared:WaitForChild("JetpackState"))
local Look = require(ReplicatedStorage.Shared:WaitForChild("UILook"))
local Thumbs = require(ReplicatedStorage.Shared:WaitForChild("UI"):WaitForChild("Thumbs")) -- (2027-01-02) the touch buttons
local Config = require(shared:WaitForChild("JetpackConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rgb = Color3.fromRGB

local WORDS = {
	GROUNDED = "Ready to fly", ACTIVATING = "Takeoff!", TAKING_OFF = "Takeoff!", HOVERING = "Hovering", FLYING_FORWARD = "Flying", STRAFING = "Flying", TURNING = "Flying", ASCENDING = "Climbing",
	DESCENDING = "Descending", LOW_WATER = "Low water!", EMERGENCY_DESCENT = "Empty: gliding down", LANDING = "Landed", REFILLING = "Refilling",
}
local CYAN, RED, ORANGE = rgb(120, 220, 255), rgb(255, 96, 80), rgb(255, 176, 70)

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end

local gui = new("ScreenGui", { Name = "JetpackHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local card = new("Frame", { Name = "Card", BackgroundColor3 = Look.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(212, 74) }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, card)
new("UIStroke", { Color = Look.edge, Thickness = 3 }, card)
local scale = new("UIScale", {}, card)
local function words(parent, props)
	props.BackgroundTransparency = 1
	props.FontFace = Look.font
	props.TextColor3 = props.TextColor3 or Look.text
	local label = new("TextLabel", props, parent)
	new("UIStroke", { Color = Look.stroke, Thickness = 1.6 }, label)
	return label
end
local title = words(card, { Name = "State", Text = "", TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -20, 0, 28) })
local row = new("Frame", { Name = "Keys", BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 37), Size = UDim2.new(1, -18, 0, 28) }, card)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), VerticalAlignment = Enum.VerticalAlignment.Center }, row)
local chips = {}
for order, spec in { { "up", "SPACE", "Up" }, { "down", "CTRL", "Down" }, { "boost", "SHIFT", "Boost" } } do
	local chip = new("Frame", { Name = spec[1], LayoutOrder = order, BackgroundColor3 = Look.track, BorderSizePixel = 0, Size = UDim2.fromOffset(61, 28) }, row)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, chip)
	local key = words(chip, { Text = spec[2], TextSize = 11, TextColor3 = CYAN, Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 0, 13) })
	words(chip, { Text = spec[3], TextSize = 13, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 15) })
	chips[spec[1]] = { frame = chip, key = key }
end

-- touch: hold to rise, to sink, to boost (the phone's one grid of buttons, Shared.UI.Thumbs; FLY where the jump button was)
local pads = {}
for name, spec in { up = { "FLY", 0, rgb(60, 180, 255) }, boost = { "BOOST", 1, rgb(255, 180, 70) }, down = { "DOWN", 2, rgb(85, 200, 245) } } do
	pads[name] = Thumbs.pad({
		name = "Jetpack_" .. name, text = spec[1], col = spec[2], row = 1, color = spec[3],
		down = function()
			Own.touch[name] = true
		end,
		up = function()
			Own.touch[name] = false
		end,
	})
end

-- beside the water card, wherever the HUD's layout (or the player's own HUD edit) has put it
local water
local function place()
	if not water or not water.Parent then
		local hud = playerGui:FindFirstChild("GameUI", true)
		water = (hud and hud:FindFirstChild("WaterCard", true)) or playerGui:FindFirstChild("WaterCard", true)
	end
	local view = workspace.CurrentCamera.ViewportSize
	local inset = gui.AbsolutePosition
	if water and water.AbsoluteSize.X > 0 then
		local at, size = water.AbsolutePosition - inset, water.AbsoluteSize
		local s = math.clamp(size.Y / 108, if Thumbs.on() then 0.8 else 0.55, 1.3)
		scale.Scale = s
		local x = at.X + size.X + 26 * s
		card.Position = UDim2.fromOffset(math.clamp(x, 8, math.max(view.X - 212 * s - 8, 8)), at.Y + size.Y)
	else
		card.Position = UDim2.new(0, 20, 1, -140)
	end
end

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	local title_ = playerGui:FindFirstChild("TitleScreen")
	local shown = Own.state ~= "UNEQUIPPED" and not (title_ and title_:IsA("ScreenGui") and title_.Enabled)
	if gui.Enabled ~= shown then
		gui.Enabled = shown
	end
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	-- (without the water for it the normal jump, and its button, are back)
	pads.up.wanted = shown and tool ~= nil and (tool:GetAttribute("Water") or 0) >= Config.MinimumWaterToTakeoff
	pads.down.wanted, pads.boost.wanted = shown and Own.flying, shown and Own.flying
	if not shown then
		return
	end
	clock += dt
	if clock < 0.05 then
		return
	end
	clock = 0
	place()
	local state = Own.state
	title.Text = if Own.boost and Own.flying and state ~= "EMERGENCY_DESCENT" and state ~= "LOW_WATER" then "Boost!" else WORDS[state] or ""
	local alarm = state == "LOW_WATER" or state == "EMERGENCY_DESCENT"
	title.TextColor3 = if alarm then (if os.clock() % 0.8 < 0.45 then RED else Look.text) elseif Own.boost then ORANGE else CYAN
	local pressed = {
		up = Own.flying and (UserInputService:IsKeyDown(Enum.KeyCode.Space) or state == "TAKING_OFF"), down = Own.flying and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl), boost = Own.boost,
	}
	for name, chip in chips do
		chip.frame.BackgroundColor3 = if pressed[name] then rgb(28, 132, 214) else Look.track
	end
	local touchOnly = Thumbs.on()
	pads.up:say(if Own.flying then "UP" else "FLY")
	row.Visible = not touchOnly
	card.Size = UDim2.fromOffset(if touchOnly then title.TextBounds.X / scale.Scale + 26 else 212, if touchOnly then 38 else 74)
end)
