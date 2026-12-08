-- FirstSteps (2026-12-05, owner: "add one clear arrow: pour here, refill there, visit the Villager at 60 coins"):
-- a small card for a new player's first goal, one step at a time:
--   1. pour water on the sand   2. refill at the water   3. earn the Watering Can's price in coins
--   4. buy it from the Desert Villager (a gold line from the player to him and a marker over his head)
-- It is not shown to a player who already owns the Watering Can or has poured a lot before (their save says so), and
-- it goes away for good once the can is bought. The title screen hides it like every other screen (GameUI).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Water.Config)

local player = Players.LocalPlayer
local TARGET_TOOL = "WateringCan"
local PRICE = Config.Tools[TARGET_TOOL].price or 60
local SKIP_POURS = 100 -- a player with this many pours saved already knows the loop

-- wait for the save (PlayerData sets DataLoaded), at most a while
local waited = 0
while player:GetAttribute("DataLoaded") ~= true and waited < 15 do
	waited += task.wait(0.5)
end
if player:GetAttribute("Owns_" .. TARGET_TOOL) or (tonumber(player:GetAttribute("StatPours")) or 0) >= SKIP_POURS then
	return
end

local done = { pour = false, refill = false }
local startPours = tonumber(player:GetAttribute("StatPours")) or 0

-- the card
local gui = Instance.new("ScreenGui")
gui.Name = "FirstSteps"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 2
local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0, 0.5)
card.Position = UDim2.new(0, 16, 0.36, 0)
card.Size = UDim2.fromOffset(400, 150)
card.BackgroundColor3 = Color3.fromRGB(40, 30, 20)
card.BackgroundTransparency = 0.15
card.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = card
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 208, 0)
stroke.Thickness = 3
stroke.Parent = card
local function label(name, text, size, y, height, color)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.Position = UDim2.fromOffset(16, y)
	l.Size = UDim2.new(1, -32, 0, height)
	l.Parent = card
	return l
end
local title = label("Title", "FIRST GOAL", 25, 10, 28, Color3.fromRGB(255, 208, 0))
local body = label("Body", "", 26, 42, 98, Color3.new(1, 1, 1))
gui.Parent = player:WaitForChild("PlayerGui")

-- fit small screens (the card is drawn for a 900-pixel-tall screen)
local function fit()
	local camera = workspace.CurrentCamera
	local h = camera and camera.ViewportSize.Y or 900
	scale.Scale = math.clamp(h / 900, 0.6, 1)
end
fit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

-- the way to the villager: a marker over his head and a gold line from the player to him
local market = workspace:WaitForChild("Map", 30) and workspace.Map:WaitForChild("Market", 30)
local villager = market and market:WaitForChild("DesertVillager", 30)
local villagerPart = villager and (villager:FindFirstChild("Head", true) or villager.PrimaryPart or villager:FindFirstChildWhichIsA("BasePart", true))
local marker, beam, a0, a1
if villagerPart then
	marker = Instance.new("BillboardGui")
	marker.Name = "FirstStepsVillager"
	marker.Adornee = villagerPart
	marker.AlwaysOnTop = true
	marker.Size = UDim2.fromOffset(220, 60)
	marker.StudsOffset = Vector3.new(0, 4, 0)
	marker.Enabled = false
	local tag = Instance.new("TextLabel")
	tag.BackgroundTransparency = 1
	tag.Size = UDim2.fromScale(1, 1)
	tag.Font = Enum.Font.FredokaOne
	tag.Text = "Tools here!"
	tag.TextSize = 30
	tag.TextColor3 = Color3.fromRGB(255, 208, 0)
	tag.TextStrokeTransparency = 0
	tag.Parent = marker
	marker.Parent = player.PlayerGui
	a1 = Instance.new("Attachment")
	a1.Name = "FirstStepsTarget"
	a1.Parent = villagerPart
end

local function lineTo(on)
	if not a1 then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if on and root then
		if not a0 or a0.Parent ~= root then
			if a0 then
				a0:Destroy()
			end
			a0 = Instance.new("Attachment")
			a0.Name = "FirstStepsFrom"
			a0.Position = Vector3.new(0, -1.5, 0)
			a0.Parent = root
		end
		if not beam then
			beam = Instance.new("Beam")
			beam.Name = "FirstStepsLine"
			beam.Color = ColorSequence.new(Color3.fromRGB(255, 208, 0))
			beam.Transparency = NumberSequence.new(0.35)
			beam.LightEmission = 0.6
			beam.FaceCamera = true
			beam.Width0, beam.Width1 = 0.35, 0.35
			beam.Segments = 1
			beam.Parent = workspace.Terrain
		end
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Enabled = true
	elseif beam then
		beam.Enabled = false
	end
	if marker then
		marker.Enabled = on
	end
end

local finished = false
local function finish()
	finished = true
	lineTo(false)
	title.Text = "FIRST GOAL DONE!"
	body.Text = "Great! Now restore the desert's areas: open your Journal (J)."
	task.delay(6, function()
		TweenService:Create(card, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
		TweenService:Create(title, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		TweenService:Create(body, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		task.wait(0.7)
		gui:Destroy()
		if marker then
			marker:Destroy()
		end
		if beam then
			beam:Destroy()
		end
		if a0 then
			a0:Destroy()
		end
		if a1 then
			a1:Destroy()
		end
	end)
end

local lastStep
local function update()
	if finished then
		return
	end
	if player:GetAttribute("Owns_" .. TARGET_TOOL) then
		finish()
		return
	end
	local pours = tonumber(player:GetAttribute("StatPours")) or 0
	local coins = tonumber(player:GetAttribute("Coins")) or 0
	done.pour = done.pour or pours > startPours
	local step, text
	if not done.pour then
		step, text = 1, "Equip your bottle and pour water on the sand."
	elseif not done.refill and coins < PRICE then
		step, text = 2, "Out of water? Refill your bottle at the water's edge."
	elseif coins < PRICE then
		step, text = 3, `Restore ground to earn coins: {math.floor(coins)} / {PRICE}`
	else
		step, text = 4, "Buy the Watering Can! Follow the gold line to the Villager."
	end
	title.Text = `FIRST GOAL  ({step}/4)`
	body.Text = text
	lineTo(step == 4)
	if step ~= lastStep then
		lastStep = step
		stroke.Thickness = 6
		TweenService:Create(stroke, TweenInfo.new(0.5), { Thickness = 3 }):Play()
	end
end

for _, name in { "StatPours", "Coins", "Owns_" .. TARGET_TOOL } do
	player:GetAttributeChangedSignal(name):Connect(update)
end
player.CharacterAdded:Connect(function()
	task.wait(1)
	update()
end)
local feedback = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Feedback")
feedback.OnClientEvent:Connect(function(kind)
	if kind == "refilled" then
		done.refill = true
		update()
	end
end)
update()
