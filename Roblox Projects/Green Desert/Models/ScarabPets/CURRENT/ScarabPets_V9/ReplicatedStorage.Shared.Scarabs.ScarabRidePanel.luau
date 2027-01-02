-- ScarabRidePanel (2027-01-01, owner: "add a little panel for Nubi so players know how to hover with him"): a small card at the bottom
-- left while you ride him: his picture, what he is doing, and the keys. The hover key glows until you have hovered once this visit;
-- after that it is only lit while he floats. On touch screens the HOVER button itself pulses and the card says what it does.
-- Features.ScarabRider calls step() every frame with its ride (nil: not riding).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent:WaitForChild("ScarabConfig"))
local Look = require(ReplicatedStorage.Shared:WaitForChild("UILook"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local def = Config.List.OneOfAKind
local VIOLET, PALE, DEEP = def.neon, def.line, Color3.fromRGB(40, 18, 66)

local Panel = { hovered = false } -- hovered: they know how now
local W, H = 372, 104

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function words(parent, props)
	props.BackgroundTransparency = 1
	props.FontFace = Look.font
	props.TextColor3 = props.TextColor3 or Look.text
	local label = new("TextLabel", props, parent)
	new("UIStroke", { Color = Look.stroke, Thickness = 1.8 }, label)
	return label
end

local ui
local function build()
	local gui = new("ScreenGui", { Name = "ScarabRidePanel", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, playerGui)
	local card = new("Frame", { Name = "Card", BackgroundColor3 = Look.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(W, H) }, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, card)
	new("UIStroke", { Color = Look.edge, Thickness = 3 }, card)
	local scale = new("UIScale", {}, card)
	-- his picture on a violet tile
	local tile = new("Frame", { Name = "Tile", BackgroundColor3 = DEEP, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(84, 84) }, card)
	new("UICorner", { CornerRadius = UDim.new(0, 10) }, tile)
	local ring = new("UIStroke", { Color = VIOLET, Thickness = 3 }, tile)
	local art = new("ImageLabel", { BackgroundTransparency = 1, Image = Config.Icons.OneOfAKind, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.05, 1.05) }, tile)
	words(card, { Name = "Title", Text = def.short or def.name, TextSize = 24, TextColor3 = PALE, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(106, 8), Size = UDim2.fromOffset(100, 28) })
	local state = words(card, { Name = "State", Text = "", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(160, 24) })
	local chips = {}
	local x = 106
	for _, spec in { { "hover", 104, "Hover" }, { "run", 72, "Run" }, { "off", 70, "Get off" } } do
		local chip = new("Frame", { Name = spec[1], BackgroundColor3 = Look.track, BorderSizePixel = 0, Position = UDim2.fromOffset(x, 42), Size = UDim2.fromOffset(spec[2], 52) }, card)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, chip)
		local edge = new("UIStroke", { Color = VIOLET, Thickness = 3, Transparency = 1 }, chip)
		local key = words(chip, { Name = "Key", Text = "", TextSize = if spec[1] == "hover" then 22 else 16, TextColor3 = PALE, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 25) })
		local label = words(chip, { Name = "Label", Text = spec[3], TextSize = 16, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 20) })
		chips[spec[1]] = { frame = chip, edge = edge, key = key, label = label }
		x += spec[2] + 6
	end
	-- the first time: a line over the card
	local tip = words(card, { Name = "Tip", Text = "", TextSize = 23, TextColor3 = PALE, TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(4, -8), Size = UDim2.fromOffset(W, 30) })
	ui = { gui = gui, card = card, scale = scale, ring = ring, art = art, state = state, chips = chips, tip = tip, clock = 0 }
end

local function device()
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch or player:GetAttribute("ForceMobileHud") == true then
		return "touch"
	end
	return if input == Enum.PreferredInput.Gamepad then "pad" else "keys"
end

-- over the water card, wherever the HUD's layout has put it; without one, in its corner
local waterCard
local function place()
	if not waterCard or not waterCard.Parent then
		waterCard = playerGui:FindFirstChild("WaterCard", true)
	end
	local tall = workspace.CurrentCamera.ViewportSize.Y
	ui.scale.Scale = math.clamp(tall / 1000, 0.58, 1.1)
	if waterCard and waterCard.AbsoluteSize.X > 0 and (waterCard.Visible or device() == "touch") then -- (on a touch screen its place is free with empty hands, the corner is not)
		local at = waterCard.AbsolutePosition - ui.gui.AbsolutePosition
		if at.Y < tall * 0.5 then -- on a phone the water card is at the top: then beside it (2027-01-02: under it, it lay under the hotbar and the thumbstick)
			local top = at.Y + 4
			local boosts = playerGui:FindFirstChild("BoostHud")
			if boosts and boosts.Enabled then
				top = math.max(top, boosts.Row.AbsolutePosition.Y + boosts.Row.AbsoluteSize.Y - ui.gui.AbsolutePosition.Y + 6)
			end
			ui.card.Position = UDim2.fromOffset(math.max(at.X, 8) + waterCard.AbsoluteSize.X + 34, top + ui.card.Size.Y.Offset * ui.scale.Scale)
			ui.tip.AnchorPoint, ui.tip.Position = Vector2.zero, UDim2.new(0, 4, 1, 6)
		else
			ui.card.Position = UDim2.fromOffset(math.max(at.X, 8), at.Y - 12)
		end
	else
		ui.card.Position = UDim2.new(0, 16, 1, -18)
	end
end

local KEYS = {
	keys = { hover = Config.HoverKey.Name, run = "SHIFT", off = "SPACE", tip = `Press {Config.HoverKey.Name} to hover!` },
	pad = { hover = "Y", run = "STICK", off = "A", tip = "Press Y to hover!" },
	touch = { hover = "HOVER", run = "PUSH", off = "JUMP", tip = "Tap HOVER to float!" },
}

-- ride: ScarabRider's own (hover, speed), or nil
function Panel.step(dt, ride)
	if not ride then
		if ui and ui.gui.Enabled then
			ui.gui.Enabled = false
		end
		return
	end
	if not ui then
		build()
	end
	local shown = player:GetAttribute("PanelOpen") ~= true
	if shown and not ui.gui.Enabled then
		place()
		ui.scale.Scale *= 0.8
		TweenService:Create(ui.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = ui.scale.Scale / 0.8 }):Play()
		ui.clock = -0.4 -- (the pop first, then the place is kept up to date)
	end
	ui.gui.Enabled = shown
	if ride.hover then
		Panel.hovered = true
	end
	ui.clock += dt
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * 5)
	local teach = not Panel.hovered
	local hover = ui.chips.hover
	hover.edge.Transparency = if teach then 0.7 * (1 - pulse) elseif ride.hover then 0 else 1
	hover.frame.BackgroundColor3 = if ride.hover then VIOLET elseif teach then Look.track:Lerp(VIOLET, 0.25 + 0.45 * pulse) else Look.track
	ui.art.Position = UDim2.new(0.5, 0, 0.5, if ride.hover then math.sin(os.clock() * 2.3) * 3 - 3 else 0)
	if ui.clock < 0.1 then
		return
	end
	ui.clock = 0
	place()
	local keys = KEYS[device()]
	for name, chip in ui.chips do
		chip.key.Text = keys[name]
	end
	local moving = math.abs(ride.speed)
	local running = moving > (if ride.hover then Config.Hover.Walk else Config.Ride.Walk) + 2
	hover.label.Text = if ride.hover then "Land" else "Hover"
	ui.chips.run.frame.BackgroundColor3 = if running then VIOLET else Look.track
	ui.state.Text = if ride.hover then (if running then "Hovering fast" else "Hovering") elseif running then "Running" elseif moving > 1 then "Walking" else "Standing"
	ui.ring.Color = if ride.hover then PALE else VIOLET
	ui.tip.Text = if teach then keys.tip else ""
end

return Panel
