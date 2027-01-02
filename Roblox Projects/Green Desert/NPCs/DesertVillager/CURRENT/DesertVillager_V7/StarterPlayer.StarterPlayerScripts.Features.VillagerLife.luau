-- VillagerLife: brings the Desert Villager behind the market tent's counter to life on this screen. Everything here is
-- local: nothing is sent to the server, and there is no server script for him (his Humanoid's state machine is off;
-- he is anchored at the HumanoidRootPart and holds the staff with a Weld to his right hand).
--   Idle: he breathes and his upper body sways gently (the Waist joint); the staff moves with his hand.
--   Head: turns toward this player within LOOK_RANGE studs; nods when they talk to him.
--   Shop prompt: he nods, greets the player in a speech bubble (each time the next line) and opens his shop, the
--   merchant's book (GameUI, through PlayerGui.UIEvents.Open "Merchant").
--   Gems: his and the staff's glowing gems (Neon parts named Gem) pulse gently.
--   Staff: stylized water flows around the orb (WaterFX.aura: three ribbon streams orbiting and bobbing, spinning water
--   swirls, bubbles, drips and glints); the orb's light pulses. The hourglass inside follows the world clock
--   (Lighting.ClockTime, run by the server; day is 06:00-18:00): its sand runs down through the day, turns over at dusk
--   and runs down through the night; bright by day, a faint glow at night.
-- Only animates within ANIMATE_RANGE studs of the camera. With the setting ReducedEffects the water streams, droplets
-- and glints stop and his head stays still.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ANIMATE_RANGE = 90
local LOOK_RANGE = 16
local STEP = 1 / 40
local NOD_SECONDS = 1.1
local BUBBLE_SECONDS = 5
local FONT = Enum.Font.FredokaOne
local LINES = {
	"Peace, traveler. Have a look at my wares.",
	"Fill your bottle at the pond, then pour it on the dry sand. A better tool waters more.",
	"Every drop counts. The more you restore, the more the land gives back.",
	"This hourglass keeps the sun's time. Day or night, there's always work to do.",
}
-- (2026-11-30) He also speaks: every line aloud (Shared.VillagerVoice), a greeting when the player walks up to the
-- counter, a word when they buy, upgrade or are short of coins, and a farewell when they walk off after trading.
local GREETINGS = {
	"Welcome, welcome! Come closer, see what the oasis has to offer.",
	"Oh! A restorer! The sands have been waiting for you.",
	"Back again, friend? The desert grows greener every day.",
}
local REACTIONS = {
	bought = { "A fine choice! May it carry much water.", "Splendid! The dunes won't know what hit them!" },
	upgraded = { "Stronger already! The desert will thank you.", "Ha! Now that is a proper tool." },
	nocoins = { "Not enough coins yet, friend. Restore more ground and come back.", "Patience. Every green patch brings a coin." },
	farewell = { "Safe travels, restorer.", "Mind the sandstorms out there!", "Go well. Bring the desert back to life." },
}
local VillagerVoice = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VillagerVoice"))
local WaterFX = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Water"):WaitForChild("WaterFX"))

local player = Players.LocalPlayer
local villager = workspace:WaitForChild("Map"):WaitForChild("Market"):WaitForChild("DesertVillager")
local head = villager:WaitForChild("Head")
local torso = villager:WaitForChild("UpperTorso")
local waist = torso:WaitForChild("Waist")
local neck = head:WaitForChild("Neck")
local staff = villager:WaitForChild("VillagerStaff")
local orb = staff:WaitForChild("Orb")
local radius = orb:GetAttribute("Radius") or 0.5
local k = radius / 0.5 -- the hourglass was drawn for a 0.5-stud orb
local sandTop, sandBottom, stream = staff:WaitForChild("SandTop"), staff:WaitForChild("SandBottom"), staff:WaitForChild("SandStream")
local topMesh = sandTop:FindFirstChildOfClass("SpecialMesh")
local bottomMesh = sandBottom:FindFirstChildOfClass("SpecialMesh")
local sphereLight = staff:WaitForChild("WaterCore"):FindFirstChild("SphereLight")
local prompt = head:WaitForChild("TalkPoint"):WaitForChild("Talk")
local bubblePoint = head:WaitForChild("BubblePoint")
-- the staff's water: orbits just outside the glass orb
local aura = WaterFX.aura(orb, {
	radius = radius * 1.4, height = radius * 0.4, streams = 3, width = radius * 0.95, life = 0.65, scale = radius,
	swirlRate = 2.5, bubbleRate = 2.5, dripRate = 1.8, glintRate = 1.5,
})

-- Glowing gems: every Neon part named Gem on him or his staff pulses gently.
local gems = {}
for _, d in villager:GetDescendants() do
	if d:IsA("BasePart") and d.Name == "Gem" then
		table.insert(gems, d)
	end
end

-- The hourglass ----------------------------------------------------------------------------------------------------
local function smooth(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Sand in a bulb sits at its bottom: `fill` 0..1 of the part's height, the mesh shifted down to the bulb's floor.
local function setSand(mesh, fill)
	local width = 0.35 + 0.65 * math.sqrt(fill)
	mesh.Scale = Vector3.new(width, math.max(fill, 0.04), width)
	mesh.Offset = Vector3.new(0, (-0.105 + 0.09 * fill) * k, 0)
end

local function hourglass()
	local hour = Lighting.ClockTime
	local day = hour >= 6 and hour < 18
	local run = if day then (hour - 6) / 12 else ((hour - 18) % 24) / 12
	setSand(topMesh, 1 - run)
	setSand(bottomMesh, run)
	local daylight = smooth(5.5, 6.5, hour) * (1 - smooth(17.6, 18.6, hour))
	local fade = 0.55 * (1 - daylight)
	sandTop.Transparency, sandBottom.Transparency = fade, fade
	stream.Transparency = if run < 0.98 then fade else 1
end

-- Talking -----------------------------------------------------------------------------------------------------------
local nodStart = -math.huge
local lineIndex = 0
local bubble = nil

local function say(text)
	if bubble then
		bubble:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "VillagerBubble"
	gui.Adornee = bubblePoint
	gui.Size = UDim2.fromOffset(280, 110)
	gui.LightInfluence = 0
	gui.MaxDistance = 45
	gui.ResetOnSpawn = false
	local group = Instance.new("CanvasGroup")
	group.AnchorPoint = Vector2.new(0.5, 1)
	group.Position = UDim2.fromScale(0.5, 1)
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundTransparency = 1
	group.GroupTransparency = 1
	group.Parent = gui
	local card = Instance.new("TextLabel")
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -10)
	card.Size = UDim2.fromOffset(260, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = Color3.fromHex("F8F0DE")
	card.TextColor3 = Color3.fromHex("4B3520")
	card.Font = FONT
	card.TextSize = 17
	card.TextWrapped = true
	card.RichText = true
	card.Text = `<font color="#B0661A" size="20">Korran</font>\n{text}` -- (2027-01-01, owner) his name over every line
	card.Parent = group
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("D4AF37")
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = card
	local padding = Instance.new("UIPadding")
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	padding.Parent = card
	local tail = Instance.new("Frame")
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 1, -10)
	tail.Size = UDim2.fromOffset(14, 14)
	tail.Rotation = 45
	tail.BackgroundColor3 = card.BackgroundColor3
	tail.BorderSizePixel = 0
	tail.ZIndex = 0
	tail.Parent = group
	gui.Parent = player:WaitForChild("PlayerGui")
	bubble = gui
	VillagerVoice.speak(text, head)
	TweenService:Create(group, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
	task.delay(BUBBLE_SECONDS, function()
		if bubble ~= gui then
			return
		end
		local out = TweenService:Create(group, TweenInfo.new(0.4), { GroupTransparency = 1 })
		out.Completed:Connect(function()
			gui:Destroy()
		end)
		out:Play()
	end)
end

local function pick(list)
	return list[math.random(#list)]
end

-- greeting when the player comes up to the counter (at most once a minute), farewell when they leave after trading
local GREET_RANGE, LEAVE_RANGE = 14, 26
local near, lastGreet, traded = false, -math.huge, false
task.spawn(function()
	VillagerVoice.prepare()
	while true do
		task.wait(0.4)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - head.Position).Magnitude
			if not near and d < GREET_RANGE then
				near = true
				if os.clock() - lastGreet > 60 then
					lastGreet = os.clock()
					nodStart = os.clock()
					say(pick(GREETINGS))
				end
			elseif near and d > LEAVE_RANGE then
				near = false
				if traded then
					traded = false
					say(pick(REACTIONS.farewell))
				end
			end
		end
	end
end)

local feedback = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Feedback")
feedback.OnClientEvent:Connect(function(kind)
	local list = REACTIONS[kind]
	if list and near then
		traded = true
		nodStart = os.clock()
		say(pick(list))
	end
end)

prompt.Triggered:Connect(function(who)
	if who ~= player then
		return
	end
	traded = true
	lineIndex = lineIndex % #LINES + 1
	nodStart = os.clock()
	say(LINES[lineIndex])
	local events = player:WaitForChild("PlayerGui"):FindFirstChild("UIEvents")
	local open = events and events:FindFirstChild("Open")
	if open then
		open:Fire("Merchant")
	end
end)

-- Every frame -------------------------------------------------------------------------------------------------------
local yaw, pitch = 0, 0
local waited = 0
local lastHour = -math.huge
local effectsOn = nil

local function setEffects(on)
	if effectsOn == on then
		return
	end
	effectsOn = on
	aura.setEnabled(on)
end

local function lookTarget(from)
	local character = player.Character
	local target = character and character:FindFirstChild("Head")
	if not target or (target.Position - from.Position).Magnitude > LOOK_RANGE then
		return 0, 0
	end
	local to = from:PointToObjectSpace(target.Position)
	local flat = math.sqrt(to.X * to.X + to.Z * to.Z)
	return math.clamp(math.atan2(-to.X, -to.Z), -0.55, 0.55), math.clamp(math.atan2(to.Y, flat), -0.25, 0.2)
end

RunService.Heartbeat:Connect(function(dt)
	waited += dt
	if waited < STEP then
		return
	end
	local step = waited
	waited = 0
	local now = os.clock()
	if now - lastHour > 0.5 then
		lastHour = now
		hourglass()
	end
	if (workspace.CurrentCamera.CFrame.Position - orb.Position).Magnitude > ANIMATE_RANGE then
		setEffects(false)
		return
	end
	local reduced = player:GetAttribute("ReducedEffects") == true
	setEffects(not reduced)
	local pulse = 0.5 + 0.5 * math.sin(now * math.pi * 2 / 2.6)
	for _, gem in gems do
		gem.Transparency = 0.3 * (1 - pulse)
	end
	if sphereLight then
		sphereLight.Brightness = 0.6 + 0.5 * pulse
	end
	if not reduced then
		aura.step(now)
	end
	if not reduced then
		local breath = math.sin(now * math.pi * 2 / 4.2)
		waist.Transform = CFrame.new(0, 0.03 * breath, 0) * CFrame.Angles(0.014 * breath, 0.01 * math.sin(now * 0.5), 0.008 * math.sin(now * 0.8))
	end
	-- head: looks toward this player, nods when talked to
	local wantYaw, wantPitch = 0, 0
	if not reduced then
		wantYaw, wantPitch = lookTarget(CFrame.new(head.Position) * torso.CFrame.Rotation) -- measured from the body, not the turned head
	end
	local blend = math.min(1, step * 4)
	yaw += (wantYaw - yaw) * blend
	pitch += (wantPitch - pitch) * blend
	local nod = 0
	local since = now - nodStart
	if since < NOD_SECONDS then
		nod = -0.14 * math.sin(since / NOD_SECONDS * math.pi * 4) * (1 - since / NOD_SECONDS)
	end
	neck.Transform = CFrame.Angles(pitch + nod, yaw, 0) -- the rig's joints are AnimationConstraints: Transform, not C0
end)

hourglass()
