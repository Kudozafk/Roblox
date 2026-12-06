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
--   Terraformer    a glowing water blast that flies to the aimed spot, bursts in a big splash and a
--                  shower of green leaves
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
	Terraformer = { sound = S.HoseSpray, pitch = 0.8, volume = 0.9, seconds = 0.45, stream = "blast", drops = 18, time = 0.4, arc = 1.5, size = 0.3 },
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

-- (2026-11-30, owner: "sound fixes for growing grass") Ground turning green used to play the quest-reward jingle
-- (QuestClaim, outside the Effects volume) on every pour. Now grass springing up sounds like grass: a soft leafy rustle
-- where it grows, a little louder the more ground turned green, a second rustle for a big patch, timed with the
-- grass popping up (GrowthJuice), through the Effects group (the Settings volume). Other players' grass is quieter.
local lastGrass = 0
local function grassSound(id, position, volume, pitch, delay)
	task.delay(delay, function()
		local point = Instance.new("Attachment")
		point.WorldPosition = position + Vector3.new(0, 1, 0)
		point.Parent = workspace.Terrain
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.Volume = volume
		sound.PlaybackSpeed = pitch
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 6
		sound.RollOffMaxDistance = 70
		sound.SoundGroup = effects
		sound.Parent = point
		sound:Play()
		Debris:AddItem(point, 3)
	end)
end
local function growAt(position, restored, mine)
	local now = os.clock()
	if now - lastGrass < 0.22 then
		return
	end
	lastGrass = now
	local loud = math.clamp(0.25 + math.log(1 + restored) * 0.12, 0.25, 0.6) * (if mine then 1 else 0.6)
	grassSound(S.GrassGrow, position, loud, 0.9 + math.random() * 0.25, 0.12)
	if restored >= 6 then
		grassSound(S.GrassGrowSoft, position, loud * 0.7, 0.95 + math.random() * 0.15, 0.35)
	end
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
	local nozzle = nozzleOf(who, origin)
	local now = os.clock()
	if now - (lastSound[who or 0] or 0) > 0.12 then
		lastSound[who or 0] = now
		playAt(nozzle, look)
	end
	if restored and restored > 0 then
		restoredLook(target, restoreRadius, restored)
		growAt(target, restored, who == player.UserId)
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
	elseif stream == "blast" then
		-- the Terraformer: a glowing water orb with a trail flies on a low arc to the spot, then bursts: a big splash,
		-- a blue shock ring and green leaves thrown up where the desert turns green
		local T = math.clamp(distance / 60, 0.2, 0.75)
		RealWater.stream(nozzle, target, { T = T, duration = 0.18, rate = 160, size = { 0.22, 0.34 }, spread = 1.5, beam = 0.5, beamSpeed = 8, beamSpread = 1.4, spray = 20 })
		local orb = Instance.new("Part")
		orb.Name = "TerraformerBlast"
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(1.1, 1.1, 1.1)
		orb.Color = rgb(60, 200, 255)
		orb.Material = Enum.Material.Neon
		orb.Transparency = 0.15
		orb.Anchored = true
		orb.CanCollide = false
		orb.CanTouch = false
		orb.CanQuery = false
		orb.CastShadow = false
		orb.CFrame = CFrame.new(nozzle)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.45, 0), Vector3.new(0, -0.45, 0)
		a0.Parent, a1.Parent = orb, orb
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.25
		trail.LightEmission = 0.8
		trail.Color = ColorSequence.new(rgb(140, 225, 255), rgb(40, 150, 255))
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.FaceCamera = true
		trail.Parent = orb
		local light = Instance.new("PointLight")
		light.Color = rgb(80, 200, 255)
		light.Range = 10
		light.Brightness = 2
		light.Parent = orb
		orb.Parent = workspace
		local start = os.clock()
		local rise = math.min(distance * 0.08, 3)
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = math.min((os.clock() - start) / T, 1)
			orb.CFrame = CFrame.new(nozzle:Lerp(target, t) + Vector3.new(0, math.sin(t * math.pi) * rise, 0))
			if t >= 1 then
				conn:Disconnect()
				orb:Destroy()
			end
		end)
		task.delay(T, function()
			RealWater.splash(target, 2.6)
			ring(target, math.max(restoreRadius, 3), rgb(90, 200, 255), 0.45)
			burst(target + Vector3.new(0, 0.6, 0), {
				Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(90, 230, 90), rgb(40, 170, 60)),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.2) }), Lifetime = NumberRange.new(0.8, 1.4),
				Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -14, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
				EmissionDirection = Enum.NormalId.Top, LightEmission = 0.3,
			}, 26)
		end)
		task.delay(T + 0.1, RealWater.splash, target, 1.6)
	end
end)
