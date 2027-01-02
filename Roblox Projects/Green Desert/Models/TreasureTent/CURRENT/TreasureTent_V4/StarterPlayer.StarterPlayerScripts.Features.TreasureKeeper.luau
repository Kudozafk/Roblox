-- TreasureKeeper: the lady behind the counter in the Treasure Tent (2026-12-28, owner: "like a show room and someone in there
-- that we sell it to", then "upgrade the artifact villager to a female and make her model better"). She buys artifacts. Everything here is this screen only: selling itself is the server's
-- (ServerScriptService.Artifacts.ArtifactServer, prompt Map.Market.ArtifactSellSpot.SellArtifacts).
--   Idle: she breathes and looks at this player.   Talk: she answers in a speech bubble and aloud, and waves a hand.
--   Sold: she nods, both hands go up and coins sparkle over the counter.
-- Her body is Shared.Intro.IntroFigure (2026-12-29: remodelled in the Desert Villager's style, with bones): springs move her,
-- she blinks, and her hood, braids and skirt are real cloth in the desert breeze.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Look = require(ReplicatedStorage.Shared:WaitForChild("Artifacts"):WaitForChild("ArtifactLook"))
local Theme = require(ReplicatedStorage.Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local VillagerVoice = require(ReplicatedStorage.Shared:WaitForChild("VillagerVoice"))
local new = Theme.new
local player = Players.LocalPlayer
local market = workspace:WaitForChild("Map"):WaitForChild("Market")
local keeper = market:WaitForChild("TreasureTent"):WaitForChild("Keeper")
local sellSpot = market:WaitForChild("ArtifactSellSpot")
local prompt = sellSpot:WaitForChild("SellArtifacts")
local soldRemote = ReplicatedStorage:WaitForChild("ArtifactEvents"):WaitForChild("Sold")

local VOICE = { id = "4", pitch = 1, speed = 1.02 } -- not the Desert Villager's
local ANIMATE_RANGE, LOOK_RANGE, GREET_RANGE, LEAVE_RANGE = 90, 30, 17, 30
local BUBBLE_SECONDS = 5
local GREETINGS = {
	"Welcome to the Treasure Tent! Come in, look around.",
	"Come in, come in! Every shelf here has a story.",
}
local GREET_FULL = { "Oh! What did you dig up? Show me!", "I see sand on your hands. You found something!" }
local HINTS = {
	"Dig up an artifact in the desert and bring it to me. I pay in coins.",
	"Look for glints in the sand. The rarest ones hide the best.",
	"The first one of each kind goes on your shelf. Can you find all twelve?",
	"A dark shape on the shelf? That one's still out there.",
}
local SOLD = { "Beautiful! Here are your coins.", "A fine piece. The desert was hiding it well.", "Ha! I knew you had a good eye." }
local SOLD_NEW = { "A new one! It goes on your shelf right now.", "I've never had one of these. Look at it shine!" }
local COMPLETE = "All twelve! My friend, your collection is complete!"
local FAREWELL = { "Happy digging!", "Come back when your bag is heavy!" }

-- ---------- her body ----------
local Figure = require(ReplicatedStorage.Shared:WaitForChild("Intro"):WaitForChild("IntroFigure"))
local rootPart, head = keeper:WaitForChild("RootPart"), keeper:WaitForChild("Keeper2_Head")
local base = rootPart.CFrame
while #keeper:GetDescendants() < 90 do -- all her bones, when she streams in
	task.wait(0.2)
end
local figure = Figure.skinned(keeper, keeper.Parent, 1, true)

-- ---------- words ----------
local bubblePoint = new("Attachment", { Name = "BubblePoint", Position = Vector3.new(0, 3.5, 0) }, head)
local bubble = nil
local wave, cheer, nod = -1000, -1000, -1000 -- when each last began (not -math.huge: sin of that is no number, and she loses her head)
local function pick(list)
	return list[math.random(#list)]
end
local function say(text)
	if bubble then
		bubble:Destroy()
	end
	local gui = new("BillboardGui", { Name = "KeeperBubble", Adornee = bubblePoint, Size = UDim2.fromOffset(280, 110), LightInfluence = 0, MaxDistance = 45, ResetOnSpawn = false })
	local group = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1 }, gui)
	local card = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromHex("F8F0DE"), TextColor3 = Color3.fromHex("4B3520"), Font = Enum.Font.FredokaOne, TextSize = 17, TextWrapped = true, RichText = true, Text = `<font color="#1F7F86" size="20">Zarla</font>\n{text}` }, group) -- (2027-01-01, owner) her name over every line
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, card)
	new("UIStroke", { Color = Color3.fromHex("14828A"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, card)
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(14, 14), Rotation = 45, BackgroundColor3 = card.BackgroundColor3, BorderSizePixel = 0, ZIndex = 0 }, group)
	gui.Parent = player:WaitForChild("PlayerGui")
	bubble = gui
	VillagerVoice.speak(text, head, VOICE)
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

local function carried()
	local count = 0
	for name, value in player:GetAttributes() do
		if name:sub(1, 4) == "Art_" and type(value) == "number" then
			count += value
		end
	end
	return count
end

local hint = 0
prompt.Triggered:Connect(function(who)
	if who == player and carried() == 0 and os.clock() - cheer > 1.5 then -- nothing to sell: he tells how it works
		hint = hint % #HINTS + 1
		wave = os.clock()
		say(HINTS[hint])
	end
end)

local traded = false
local coins = new("ParticleEmitter", { Name = "Coins", Texture = Look.Sparkle, Color = ColorSequence.new(Color3.fromRGB(255, 244, 200), Look.Gold), LightEmission = 1, LightInfluence = 0, Enabled = false, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(5, 10), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -14, 0), EmissionDirection = Enum.NormalId.Top,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }) }, sellSpot)
soldRemote.OnClientEvent:Connect(function(_, count, fresh, shelf)
	traded = true
	cheer, nod = os.clock(), os.clock()
	coins:Emit(math.min(14 + count * 3, 40))
	say(if #fresh > 0 and shelf >= Look.Total then COMPLETE elseif #fresh > 0 then pick(SOLD_NEW) else pick(SOLD))
end)

-- a greeting at the door (at most once a minute), a word when they leave after selling
task.spawn(function()
	local near, lastGreet = false, -math.huge
	while true do
		task.wait(0.4)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - head.Position).Magnitude
			if not near and d < GREET_RANGE then
				near = true
				if os.clock() - lastGreet > 60 then
					lastGreet = os.clock()
					wave = os.clock()
					say(pick(if carried() > 0 then GREET_FULL else GREETINGS))
				end
			elseif near and d > LEAVE_RANGE then
				near = false
				if traded then
					traded = false
					say(pick(FAREWELL))
				end
			end
		end
	end
end)

-- ---------- moving ----------
local function swell(since, seconds) -- 0 .. 1 .. 0 over a move
	return if since < seconds then math.sin(math.pi * math.clamp(since / seconds, 0, 1)) else 0
end
local waited = 0
local STILL = Vector3.zero
local function pose(now, step)
	local calm = player:GetAttribute("ReducedEffects") == true
	local wantYaw, wantPitch, near = 0, 0, 0
	local target = player.Character and player.Character:FindFirstChild("Head")
	if target and not calm then
		local to = (base * CFrame.new(0, 5.6, 0)):PointToObjectSpace(target.Position)
		if to.Magnitude < LOOK_RANGE then
			near = 1
			wantYaw = math.clamp(math.atan2(-to.X, -to.Z), -0.75, 0.75)
			wantPitch = math.clamp(math.atan2(to.Y, math.sqrt(to.X * to.X + to.Z * to.Z)), -0.2, 0.2)
		end
	end
	local waving, cheering = swell(now - wave, 2.2), swell(now - cheer, 1.6)
	local nodding = -0.16 * math.sin((now - nod) * 9) * swell(now - nod, 1.4)
	local talking = if bubble and bubble.Parent and (now - math.max(wave, cheer)) < 3.2 then 0.35 + 0.35 * math.sin(now * 17) else 0
	local hands = 0.05 * math.sin(now * 1.5)
	figure:update(base, {
		yaw = wantYaw, pitch = wantPitch + nodding, smile = 1, brow = 0.25 * near + 0.7 * cheering, open = math.max(talking, 0.8 * cheering),
		lean = 0.06 * near, drop = -0.12 * cheering, quick = if cheering + waving > 0.02 then 1.7 else 1,
		handR = if waving > 0.02 then { "Body", Vector3.new(1.75 + 0.35 * math.sin(now * 9), 3.6 + 1.5 * waving, -1.1) } elseif cheering > 0.02 then { "Body", Vector3.new(1.3, 3.4 + 2 * cheering, -1.2) } else { "Chest", Vector3.new(0.28, 0.10 + hands, -1.45) },
		handL = if cheering > 0.02 then { "Body", Vector3.new(-1.3, 3.4 + 2 * cheering, -1.2) } else { "Chest", Vector3.new(-0.28, 0.04 + hands, -1.50) },
	}, now, step, if calm then STILL else base:VectorToWorldSpace(Vector3.new(2.6 + 2.4 * math.noise(now * 0.4, 3), 0, 1.2 * math.noise(now * 0.3, 8))))
end
pose(os.clock(), 1 / 60)
RunService.Heartbeat:Connect(function(dt)
	waited += dt
	if waited < 1 / 45 then
		return
	end
	local step = math.min(waited, 0.1)
	waited = 0
	if (workspace.CurrentCamera.CFrame.Position - base.Position).Magnitude < ANIMATE_RANGE and player:GetAttribute("InIntro") ~= true then
		pose(os.clock(), step)
	end
end)
