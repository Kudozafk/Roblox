-- ExoHud (2027-01-01): the Aqua Exo-Suit's own display: the sight in the middle of the screen (it closes while the beam gathers and opens
-- with every bomb), a card over the game's water card with what the suit does and its keys, the buttons on touch screens, and the words
-- from the owner's board the first time the suit is put on. Shown only while the suit is worn.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local folder = ReplicatedStorage.Shared:WaitForChild("Exo")
local Config = require(folder:WaitForChild("ExoConfig"))
local State = require(folder:WaitForChild("ExoState"))
local Milestones = require(ReplicatedStorage.Shared:WaitForChild("Milestones"))
local Look = require(ReplicatedStorage.Shared:WaitForChild("UILook"))
local Thumbs = require(ReplicatedStorage.Shared:WaitForChild("UI"):WaitForChild("Thumbs")) -- (2027-01-02) the touch buttons
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rgb = Color3.fromRGB
local CYAN, RED, ORANGE, WHITE = rgb(120, 220, 255), rgb(255, 96, 80), rgb(255, 190, 90), Color3.new(1, 1, 1)

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local gui = new("ScreenGui", { Name = "ExoHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local function words(parent, props)
	props.BackgroundTransparency = 1
	props.FontFace = Look.font
	props.TextColor3 = props.TextColor3 or Look.text
	local label = new("TextLabel", props, parent)
	new("UIStroke", { Color = Look.stroke, Thickness = 1.6 }, label)
	return label
end

-- ---------- the sight ----------
local sight = new("Frame", { Name = "Sight", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(64, 64) }, gui)
local dot = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = 45 }, sight)
new("UIStroke", { Color = rgb(10, 40, 70), Thickness = 1 }, dot)
local brackets = {}
for i = 0, 3 do -- four corners, turned on their point
	local arm = new("Frame", { Name = "Arm" .. i, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CYAN, BorderSizePixel = 0, Size = UDim2.fromOffset(3, 12), Rotation = i * 90 + 45 }, sight)
	new("UIStroke", { Color = rgb(10, 40, 70), Thickness = 1 }, arm)
	brackets[i] = arm
end
local gauge = new("Frame", { Name = "Gauge", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(44, 4), BackgroundColor3 = rgb(10, 40, 70), BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false }, sight)
local gaugeFill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = CYAN, BorderSizePixel = 0 }, gauge)
local maxed = words(gui, { Name = "Maxed", Text = "FULL POWER: let go!", TextSize = 20, TextColor3 = ORANGE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 58), Size = UDim2.fromOffset(320, 26), Visible = false })
local dry = words(gui, { Name = "Dry", Text = "OUT OF WATER: fly low over a pool", TextSize = 20, TextColor3 = RED, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 46), Size = UDim2.fromOffset(420, 26), Visible = false })

-- ---------- the card ----------
local card = new("Frame", { Name = "Card", BackgroundColor3 = Look.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(398, 74) }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, card)
new("UIStroke", { Color = Look.edge, Thickness = 3 }, card)
local scale = new("UIScale", {}, card)
local title = words(card, { Name = "State", Text = "", TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(0.6, 0, 0, 28) })
local speedText = words(card, { Name = "Speed", Text = "", TextSize = 16, TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 5), Size = UDim2.new(0.4, 0, 0, 28) })
local row = new("Frame", { Name = "Keys", BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 37), Size = UDim2.new(1, -18, 0, 28) }, card)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), VerticalAlignment = Enum.VerticalAlignment.Center }, row)
local chips = {}
local KEYS = { { "beam", "L CLICK", "Beam", "R2" }, { "bomb", "HOLD R", "Bomb", "L1" }, { "up", "SPACE", "Up", "A" }, { "down", "CTRL", "Down", "B" }, { "boost", "SHIFT", "Boost", "L2" }, { "roll", "C", "Roll", "R3" }, { "trail", "Z", "Trail", "D-PAD" } }
for order, spec in KEYS do
	local chip = new("Frame", { Name = spec[1], LayoutOrder = order, BackgroundColor3 = Look.track, BorderSizePixel = 0, Size = UDim2.fromOffset(50, 28) }, row)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, chip)
	local key = words(chip, { Text = spec[2], TextSize = 10, TextColor3 = CYAN, Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 0, 13) })
	words(chip, { Text = spec[3], TextSize = 13, Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 15) })
	chips[spec[1]] = { frame = chip, key = key, spec = spec }
end

-- ---------- touch ----------
-- (2027-01-02) on the phone's one grid of buttons (Shared.UI.Thumbs). FLY stands where Roblox's jump button was.
local pads = {}
for name, spec in {
	up = { "FLY", 0, 1, rgb(60, 180, 255) }, beam = { "BEAM", 1, 1, rgb(60, 180, 255) }, bomb = { "BOMB", 2, 1, rgb(40, 120, 235) }, down = { "DOWN", 3, 1, rgb(85, 200, 245) },
	boost = { "BOOST", 2, 2, rgb(255, 180, 70) }, roll = { "ROLL", 3, 2, rgb(120, 220, 235) }, trail = { "TRAIL", 1, 2, rgb(70, 190, 150), 0.8 },
} do
	pads[name] = Thumbs.pad({
		name = "Exo_" .. name, text = spec[1], col = spec[2], row = spec[3], color = spec[4], scale = spec[5],
		down = function()
			if name == "trail" then
				State.trail()
				return
			end
			State.touch[name] = true
			if name == "roll" and State.roll then
				State.roll()
			end
		end,
		up = function()
			if name ~= "trail" then
				State.touch[name] = false
			end
		end,
	})
end

-- ---------- the words of the board, once a visit ----------
local told = false
local function tell()
	if told then
		return
	end
	told = true
	local label = words(gui, { Name = "Words", Text = "", TextSize = 27, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.64, 0), Size = UDim2.new(0.8, 0, 0, 70), TextTransparency = 1 })
	if Thumbs.on() then -- clear of the buttons and the hotbar
		label.TextSize, label.Position, label.Size = 20, UDim2.fromScale(0.5, 0.36), UDim2.new(0.4, 0, 0, 56)
	end
	local stroke = label:FindFirstChildOfClass("UIStroke")
	stroke.Transparency = 1
	label.TextColor3 = rgb(206, 244, 255)
	task.spawn(function()
		task.wait(2.5)
		for _, line in Config.Words do
			if not State.worn then
				break
			end
			label.Text = line
			TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.35), { Transparency = 0 }):Play()
			task.wait(2)
			TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			task.wait(0.34)
		end
		label:Destroy()
	end)
end

-- over the water card (on a touch screen beside it: there the coins are over it), wherever the HUD's layout (or the player's own HUD edit) has put it
local waterCard
local function place()
	if not waterCard or not waterCard.Parent then
		local hud = playerGui:FindFirstChild("GameUI", true)
		waterCard = (hud and hud:FindFirstChild("WaterCard", true)) or playerGui:FindFirstChild("WaterCard", true)
	end
	if waterCard and waterCard.AbsoluteSize.X > 0 then
		local at, size = waterCard.AbsolutePosition - gui.AbsolutePosition, waterCard.AbsoluteSize
		-- over it: beside it there is only room up to the hotbar
		local s = math.clamp(size.Y / 108, if Thumbs.on() then 0.8 else 0.55, 1.3)
		scale.Scale = s
		card.Position = if Thumbs.on() then UDim2.fromOffset(math.max(at.X, 8) + size.X + 26 * s, at.Y + size.Y) else UDim2.fromOffset(math.max(at.X, 8), at.Y - 12 * s)
	else
		card.Position = UDim2.new(0, 20, 1, -140)
	end
end

local clock, bloom = 0, 0
RunService.RenderStepped:Connect(function(dt)
	for name, pad in pads do
		pad.wanted = State.worn and State.ready and (State.flying or name == "up" or name == "beam" or name == "bomb")
	end
	local body = State.bodies[player]
	local shown = State.worn and player:GetAttribute("PanelOpen") ~= true
	if gui.Enabled ~= shown then
		gui.Enabled = shown
		if shown then
			tell()
		end
	end
	if not shown then
		return
	end
	local now = os.clock()
	local tool = State.tool
	-- the sight
	local calm = State.ready and not State.free
	sight.Visible = calm
	maxed.Visible = maxed.Visible and calm
	if calm then
		local charging = State.beam == "charge" and math.clamp((now - State.beamSince) / Config.Beam.Charge, 0, 1)
		local wait = Config.Bomb.Cooldown * Milestones.pace(player)
		local since = now - State.bombAt
		local growing = State.bombStage == "charge" and State.bombShare
		local wide = if growing then 15 + 16 * growing elseif charging then 17 - 9 * charging elseif State.beam then 9 + math.random() * 2.5 else 15 + 15 * math.max(0, 1 - since / 0.35)
		bloom += (wide - bloom) * math.min(1, dt * 22)
		for i, arm in brackets do
			local a = math.rad(i * 90 + 45)
			arm.Position = UDim2.new(0.5, math.sin(a) * bloom, 0.5, -math.cos(a) * bloom)
			arm.BackgroundColor3 = if State.beam then WHITE else CYAN
		end
		sight.Rotation = if charging then charging * 90 elseif State.beam then (now * 190) % 360 else 0
		gauge.Visible = growing or since < wait
		gauge.Size = if growing then UDim2.fromOffset(92, 7) else UDim2.fromOffset(44, 4)
		gauge.Position = UDim2.new(0.5, 0, 1, if growing then 14 else 2)
		gaugeFill.BackgroundColor3 = if growing and State.bombFull then ORANGE else CYAN
		maxed.Visible = growing and State.bombFull and now % 0.4 < 0.3
		maxed.Text = if State.bombShare > 0.98 then "FULL POWER: let go!" else "ALL YOUR WATER: let go!"
		gauge.Rotation = -sight.Rotation
		gaugeFill.Size = UDim2.fromScale(if growing then growing else math.clamp(since / wait, 0, 1), 1)
	end
	dry.Position = UDim2.new(0.5, 0, 0.5, if Thumbs.on() then -84 else 46)
	dry.Visible = State.emptyAt ~= nil and now - State.emptyAt < 1.8 and now % 0.3 < 0.22
	-- the card
	clock += dt
	if clock < 0.06 then
		return
	end
	clock = 0
	place()
	local water, capacity = tool:GetAttribute("Water") or 0, tool:GetAttribute("Capacity") or 1
	local low = water <= capacity * 0.15
	local text, color = "Ready", CYAN
	if body and body.up then
		text = "Suiting up..."
	elseif tool:GetAttribute("Refilling") then
		text = "Refilling"
	elseif State.bombStage == "charge" then
		text, color = if State.bombFull then "BOMB READY" else string.format("Bomb %d%%", State.bombShare * 100), if State.bombFull then ORANGE else WHITE
	elseif State.beam == "charge" then
		text, color = "Charging", WHITE
	elseif State.beam then
		text, color = "AQUA BEAM", WHITE
	elseif water <= 0 then
		text, color = "No water: refill!", if now % 0.8 < 0.45 then RED else Look.text
	elseif low then
		text, color = "Low water", if now % 0.8 < 0.45 then RED else Look.text
	elseif State.boost then
		text, color = "BOOST", ORANGE
	elseif State.flying then
		text = if State.velocity.Y > 12 then "Climbing" elseif State.velocity.Y < -12 then "Diving" elseif State.speed < 8 then "Hovering" else "Flying"
	end
	title.Text, title.TextColor3 = text, color
	speedText.Text = if State.flying then string.format("%d ft  |  %d mph", math.max(0, State.height) + 0.5, State.speed * 0.682 + 0.5) else ""
	local gamepad = UserInputService:GetLastInputType().Name:find("Gamepad") ~= nil
	local lit = {
		beam = State.beam ~= nil, bomb = State.bombStage ~= nil or now - State.bombAt < 0.3, up = State.flying and UserInputService:IsKeyDown(Enum.KeyCode.Space), down = State.flying and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl), boost = State.boost,
		roll = now - State.rollAt < 0.5, trail = tool:GetAttribute("Trail") == true,
	}
	for name, chip in chips do
		chip.frame.BackgroundColor3 = if lit[name] then rgb(28, 132, 214) else Look.track
		chip.key.Text = if gamepad then chip.spec[4] else chip.spec[2]
	end
	local touchOnly = Thumbs.on()
	pads.up:say(if State.flying then "UP" else "FLY")
	pads.beam:say("BEAM", water <= 0)
	pads.bomb:say("BOMB", water <= 0 or now - State.bombAt < Config.Bomb.Cooldown * Milestones.pace(player))
	pads.trail:say("TRAIL", tool:GetAttribute("Trail") ~= true)
	row.Visible = not touchOnly
	card.Size = UDim2.fromOffset(if touchOnly then title.TextBounds.X / scale.Scale + 26 else 398, if touchOnly then 38 else 74)
	speedText.Visible = not touchOnly
end)
