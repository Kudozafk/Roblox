-- ToolEffects: how each water tool looks and sounds when anyone uses it. For every WaterEvents.Effect (origin, target,
-- mode, radius, restoreRadius, restored, userId, toolId) it plays the tool's own sound at its nozzle and throws real-
-- looking water (RealWater: droplet streaks on true ballistic arcs, a water "rope" whose front travels out and whose
-- tail leaves the nozzle, spray, mist; a splash crown, flung droplets, a foam ripple and wet sand where it lands),
-- the way each tool works:
--   Water Bottle   a thin pour that arcs down from the bottle's mouth
--   Watering Can   a shower of fine streams from the rose (one per patch of its fan)
--   Water Bucket   a heavy sheet of water thrown out, a big splash and smaller ones round it
--   Water Sprayer  an atomised cone of fine droplets and mist that drifts and settles
--   Water Tank     a flat fan of water from a wide nozzle (one stream per patch)
--   Water Blaster  a fast, nearly straight high-pressure jet that kicks up a big splash
--   Sprinkler      streams thrown out in a turning circle each pulse, landing round its ring
-- Restored ground adds a green ring and sparkles, and the player's own restoring plays a soft chime. Taking a water
-- tool in hand drips a little water from it. With the Settings switch ReducedEffects only the sound, a ring and the
-- green ring play.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local WorldConfig = require(ReplicatedStorage.Shared.World.WorldConfig)
local WaterFX = require(ReplicatedStorage.Shared.Water:WaitForChild("WaterFX"))
local effect = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Effect")
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local S = WorldConfig.Sounds

-- stream: how the water travels; drops: how many; time: seconds in the air; arc: studs of rise; size: droplet size.
local LOOKS = {
	WaterBottle = { sound = S.BottlePour, pitch = 1.15, volume = 0.6, seconds = 0.55, stream = "pour", drops = 10, time = 0.4, arc = 1.2, size = 0.28 },
	WateringCan = { sound = S.CanTrickle, pitch = 1.05, volume = 0.75, seconds = 0.5, stream = "sprinkle", drops = 9, time = 0.45, arc = 2, size = 0.24 },
	WaterBucket = { sound = S.BucketSplash, pitch = 1.12, volume = 0.9, seconds = 1.4, stream = "dump", drops = 28, time = 0.45, arc = 1.6, size = 0.45 },
	WaterSprayer = { sound = S.HoseSpray, pitch = 1.35, volume = 0.4, seconds = 0.25, stream = "spray", drops = 10, time = 0.25, arc = 0.6, size = 0.2 },
	WaterTank = { sound = S.HoseSpray, pitch = 1.15, volume = 0.5, seconds = 0.4, stream = "spray", drops = 9, time = 0.32, arc = 1.2, size = 0.3 },
	WaterBlaster = { sound = S.HoseSpray, pitch = 1.6, volume = 0.8, seconds = 0.4, stream = "jet", drops = 24, time = 0.3, arc = 0.3, size = 0.32 },
	Sprinkler = { sound = S.HoseSpray, pitch = 1.05, volume = 0.45, seconds = 1, stream = "sprinkler", drops = 18, time = 0.7, arc = 3, size = 0.26 },
}
local WATER = rgb(110, 185, 255)

-- ---------- sounds ----------
local effects = SoundService:WaitForChild("Effects", 10)
local lastSound = {} -- [userId] = time, so a fan's three patches play one sound
local function playAt(position, look)
	local point = Instance.new("Attachment")
	point.WorldPosition = position
	point.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = look.sound
	sound.PlaybackSpeed = look.pitch * (0.95 + math.random() * 0.1)
	sound.Volume = look.volume
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 90
	sound.SoundGroup = effects
	sound.Parent = point
	sound:Play()
	task.delay(look.seconds, function()
		TweenService:Create(sound, TweenInfo.new(0.15), { Volume = 0 }):Play()
	end)
	Debris:AddItem(point, look.seconds + 0.3)
end

local chime = SoundService:WaitForChild("Sfx"):WaitForChild("QuestClaim")
local lastChime = 0
local function chimeAt(position)
	if os.clock() - lastChime < 0.6 then
		return
	end
	lastChime = os.clock()
	local point = Instance.new("Attachment")
	point.WorldPosition = position
	point.Parent = workspace.Terrain
	local sound = chime:Clone()
	sound.PlaybackSpeed = 1.45 + math.random() * 0.25
	sound.Volume = 0.25
	sound.RollOffMaxDistance = 80
	sound.Parent = point
	sound:Play()
	Debris:AddItem(point, 2)
end

local RealWater = require(ReplicatedStorage.Shared.Water:WaitForChild("RealWater"))

-- ---------- splashes ----------
local function ring(position, radius, color, seconds)
	local disc = Instance.new("Part")
	disc.Name = "Ring"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.2, 1, 1)
	disc.CFrame = CFrame.new(position + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Color = color
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.35
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Parent = workspace
	TweenService:Create(disc, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(disc, seconds + 0.2)
end

local function burst(position, props, count)
	local anchor = Instance.new("Part")
	anchor.Name = "Burst"
	anchor.Size = Vector3.new(1, 0.2, 1)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Position = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	for key, value in props do
		emitter[key] = value
	end
	emitter.Parent = anchor
	anchor.Parent = workspace
	emitter:Emit(count)
	Debris:AddItem(anchor, 2.5)
end

local function restoredLook(position, radius, restored)
	ring(position, math.max(radius, 3), rgb(120, 235, 110), 0.9)
	burst(position + Vector3.new(0, 1, 0), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(150, 255, 120), rgb(255, 240, 130)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) }), Lifetime = NumberRange.new(0.9, 1.6),
		Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 4, 0), LightEmission = 0.6,
	}, math.min(restored * 3, 40))
end

-- ---------- the tool's nozzle: where its water comes out ----------
local NOZZLES = { "Muzzle", "Nozzle", "Rose", "Spout", "Water" }
local function nozzleOf(userId, fallback)
	local who = Players:GetPlayerByUserId(userId or 0)
	local tool = who and who.Character and who.Character:FindFirstChildOfClass("Tool")
	if not tool then
		return fallback
	end
	for _, name in NOZZLES do
		local part = tool:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part.Position
		end
	end
	local handle = tool:FindFirstChild("Handle")
	return if handle then handle.Position + handle.CFrame.UpVector * handle.Size.Y / 2 else fallback
end

local function around(position, radius)
	local angle = math.random() * math.pi * 2
	local distance = math.sqrt(math.random()) * radius
	return position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
end

-- ---------- equipping a water tool: a little water drips from it ----------
local FLOURISH_RANGE = 80
local function watchCharacter(character)
	character.ChildAdded:Connect(function(child)
		if not (child:IsA("Tool") and child:GetAttribute("WaterTool")) then
			return
		end
		local handle = child:WaitForChild("Handle", 2)
		if handle and child.Parent == character and (workspace.CurrentCamera.CFrame.Position - handle.Position).Magnitude < FLOURISH_RANGE then
			RealWater.drips(handle, 1.2)
		end
	end)
end
local function watchPlayer(who)
	who.CharacterAdded:Connect(watchCharacter)
	if who.Character then
		watchCharacter(who.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, who in Players:GetPlayers() do
	watchPlayer(who)
end

-- ---------- every use ----------
effect.OnClientEvent:Connect(function(origin, target, mode, radius, restoreRadius, restored, who, toolId)
	local look = LOOKS[toolId or ""] or LOOKS.WaterSprayer
	local reduced = player:GetAttribute("ReducedEffects") == true
	local nozzle = if mode == "sprinkler" then origin else nozzleOf(who, origin)
	local now = os.clock()
	if mode == "sprinkler" or now - (lastSound[who or 0] or 0) > 0.12 then
		lastSound[who or 0] = now
		playAt(nozzle, look)
	end
	if restored and restored > 0 then
		restoredLook(target, restoreRadius, restored)
		if who == player.UserId then
			chimeAt(target)
		end
	end
	if reduced then
		ring(target, math.max(restoreRadius, 2), rgb(150, 210, 255), 0.5)
		return
	end
	local distance = (target - nozzle).Magnitude
	local stream = look.stream
	if stream == "pour" then
		-- a thin pour from the bottle's mouth, arcing down
		local T = RealWater.stream(nozzle, target, { T = 0.32, duration = 0.45, rate = 80, size = { 0.16, 0.24 }, spread = 2.5, beam = 0.16, beamSpeed = 2.5, beamSpread = 1.8 })
		task.delay(T, RealWater.splash, target, 0.8)
	elseif stream == "sprinkle" then
		-- a shower of fine streams from the rose, spread over the patch
		local spread = math.deg(math.atan(restoreRadius / math.max(distance, 1))) * 0.8
		local T = RealWater.stream(nozzle, target, { T = 0.42, duration = 0.45, rate = 150, size = { 0.14, 0.22 }, spread = spread, spray = 16 })
		for k = 0, 2 do
			task.delay(T + k * 0.15, RealWater.splash, around(target, restoreRadius * 0.7), 0.5)
		end
	elseif stream == "dump" then
		-- a heavy sheet of water thrown out of the bucket, landing in a big splash with smaller ones round it
		local T = RealWater.stream(nozzle, target, { T = 0.42, duration = 0.28, rate = 220, size = { 0.3, 0.5 }, spread = 14, beam = 2.4, beamTexture = "Sheet", beamSpeed = 2, beamSpread = 1.8, spray = 45, mist = 10 })
		task.delay(T, RealWater.splash, target, 2.4)
		for k = 1, 5 do
			task.delay(T + 0.05 * k, RealWater.splash, around(target, restoreRadius), 1)
		end
	elseif stream == "spray" and toolId == "WaterSprayer" then
		-- an atomised cone of fine droplets and mist that drifts and settles
		local T = math.clamp(distance / 40, 0.2, 0.6)
		RealWater.stream(nozzle, target, { T = T, duration = 0.22, rate = 170, size = { 0.07, 0.12 }, spread = 7, drag = 1.2, mist = 30 })
		task.delay(T, RealWater.splash, target, 0.5)
		task.delay(T * 0.8, RealWater.mist, target + Vector3.new(0, 1, 0), 1)
	elseif stream == "spray" then
		-- the tank: a flat fan of water from a wide nozzle (one stream per patch)
		local T = math.clamp(distance / 30, 0.3, 0.7)
		RealWater.stream(nozzle, target, { T = T, duration = 0.3, rate = 90, size = { 0.14, 0.22 }, spread = 10, spreadY = 2, beam = 0.22, spray = 14 })
		task.delay(T, RealWater.splash, target, 1)
	elseif stream == "jet" then
		-- a fast, nearly straight high-pressure jet that kicks up a big splash
		local T = math.clamp(distance / 55, 0.18, 0.75)
		RealWater.stream(nozzle, target, { T = T, duration = 0.35, rate = 260, size = { 0.2, 0.3 }, spread = 1.2, beam = 0.42, beamSpeed = 7, beamSpread = 1.6, spray = 40, mist = 12 })
		task.delay(T, RealWater.splash, target, 2)
		task.delay(T + 0.12, RealWater.splash, target, 1.4)
	elseif stream == "sprinkler" then
		-- streams thrown out in a turning circle, landing round the sprinkler's ring
		local turn = math.random() * math.pi * 2
		for k = 1, 10 do
			local angle = turn + k / 10 * math.pi * 2
			local landingSpot = target + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * (0.55 + math.random() * 0.45)
			local T = RealWater.stream(nozzle, landingSpot, { T = 0.8, duration = 0.5, rate = 45, size = { 0.18, 0.28 }, spread = 4, spray = 6, beam = 0.14, beamSpread = 2 })
			task.delay(T + math.random() * 0.3, RealWater.splash, landingSpot, 0.6)
		end
		RealWater.mist(nozzle, 1)
	end
end)
