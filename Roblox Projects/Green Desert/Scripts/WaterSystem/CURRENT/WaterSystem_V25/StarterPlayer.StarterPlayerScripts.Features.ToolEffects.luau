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
--   Dual Water Guns  short bursts from one gun at a time, left then right (replaced the Water Blaster, 2026-12-07)
--   Magic Water Staff  OASIS AWAKENING (2026-12-09): the orb wakes, a water conduit, an ancient seal and a whirlpool
--                  where it lands, then a wave of water and new life when the server turns the ground green
--                  (all of it WaterVFX.Modules.MagicStaffFX; the idle orb is Features.MagicStaffIdle)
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
-- (2026-12-06, owner: "each tool should be unique with sounds, pattern, coverage, animation") Every tool has its own
-- sound now (the sprayer, tank, blaster and Terraformer shared one hose sound) and an impact sound where its water
-- lands (impact = { id, volume, pitch, delay }); `hand` is how the tool moves in the hand on each use (HAND below).
-- All sounds are Pro Sound Effects (Creator Store, licensed for Roblox).
local SPRAY_SPURT = "rbxassetid://9119525847" -- Spray Propellant 5
local HISS_BURST = "rbxassetid://9119991930" -- Hissing burst
local PUDDLE_HIT = "rbxassetid://9125703162" -- Mud puddle splash
local POOL_SPLASH = "rbxassetid://9117823374" -- Pool splash
local LOOKS = {
	WaterBottle = { sound = S.BottlePour, pitch = 1.15, volume = 0.6, seconds = 0.55, stream = "pour", hand = "pour" },
	WateringCan = { sound = S.CanTrickle, pitch = 1.05, volume = 0.75, seconds = 0.5, stream = "sprinkle", hand = "sprinkle" },
	WaterBucket = { sound = S.BucketSplash, pitch = 1.12, volume = 0.9, seconds = 1.4, stream = "dump", hand = "heave",
		impact = { PUDDLE_HIT, 0.7, 0.9, 0.42 } },
	WaterSprayer = { sound = SPRAY_SPURT, pitch = 1.25, volume = 0.55, seconds = 0.3, stream = "spray", hand = "squeeze" },
	-- (2026-12-07) the Large Water Tank is now a big water jug: it tips forward to pour (hand "jug")
	WaterTank = { sound = S.HoseSpray, pitch = 1.0, volume = 0.55, seconds = 0.4, stream = "spray", hand = "jug",
		impact = { PUDDLE_HIT, 0.3, 1.2, 0.35 } },
	Terraformer = { sound = S.HoseSpray, pitch = 0.7, volume = 0.9, seconds = 0.45, stream = "blast", hand = nil, -- (2027-01-01) both hands hold it now: Features.ToolPoser moves the body and the gun
		impact = { POOL_SPLASH, 0.8, 1.0, 0.4 } },
	CamelWater = { sound = S.BucketSplash, pitch = 0.85, volume = 0.9, seconds = 1.2, stream = "dump", hand = "heave",
		impact = { POOL_SPLASH, 0.7, 0.9, 0.45 } },
	-- (2026-12-07, owner brief "Dual Water Guns") one-shot "pshh" per shot (no loop); the right gun plays a touch higher
	-- (rightPitch) so the left-right rhythm is easy to hear, at the same loudness
	DualWaterGuns = { sound = SPRAY_SPURT, pitch = 1.3, rightPitch = 1.4, volume = 0.55, seconds = 0.2, stream = "dual", hand = "dualkick" },
	-- (2026-12-09) its sounds are MagicStaffFX.SOUNDS (Cast, Conduit, ImpactSigil, Vortex, OasisWave, WaterReturn)
	MagicWaterStaff = { sound = HISS_BURST, pitch = 1.6, volume = 0.35, seconds = 0.5, stream = "oasis", hand = "staffcast" },
}

-- (2026-12-06) Hand animations, on every screen for every player: the tool's grip (RightGrip) is moved through these
-- keyframes, smoothly, then eased back. Each key: { seconds from the start, pose offset }. The poses are in the hand's
-- space: X tips the tool forward (pour), Z twists it, a position pushes it.
local rad = math.rad
local HAND = {
	pour = { { 0.12, CFrame.Angles(rad(-55), 0, 0) }, { 0.45, CFrame.Angles(rad(-60), 0, rad(4)) }, { 0.7, CFrame.new() } },
	sprinkle = { { 0.1, CFrame.Angles(rad(-40), 0, 0) }, { 0.2, CFrame.Angles(rad(-44), 0, rad(8)) }, { 0.3, CFrame.Angles(rad(-40), 0, rad(-8)) }, { 0.4, CFrame.Angles(rad(-44), 0, rad(6)) }, { 0.65, CFrame.new() } },
	heave = { { 0.15, CFrame.new(0, 0.3, 0.5) * CFrame.Angles(rad(25), 0, 0) }, { 0.32, CFrame.new(0, 0.4, -0.8) * CFrame.Angles(rad(-80), 0, 0) }, { 0.8, CFrame.new() } },
	squeeze = { { 0.04, CFrame.new(0, 0, 0.18) * CFrame.Angles(rad(6), 0, 0) }, { 0.16, CFrame.new() } },
	sweep = { { 0.1, CFrame.Angles(0, rad(-14), 0) }, { 0.3, CFrame.Angles(0, rad(14), 0) }, { 0.45, CFrame.new() } },
	recoil = { { 0.03, CFrame.new(0, 0.05, 0.45) * CFrame.Angles(rad(14), 0, 0) }, { 0.14, CFrame.new(0, 0, 0.1) }, { 0.26, CFrame.new(0, -0.1, -0.15) }, { 0.38, CFrame.new() } },
	cannon = { { 0.12, CFrame.new(0, -0.1, 0.25) * CFrame.Angles(rad(-6), 0, 0) }, { 0.16, CFrame.new(0, 0.2, 0.8) * CFrame.Angles(rad(22), 0, 0) }, { 0.55, CFrame.new() } },
	-- (2026-12-07) Dual Water Guns: a short toy-blaster kick back and up of the one gun that fired, then back to ready
	dualkick = { { 0.04, CFrame.new(0, 0.04, 0.24) * CFrame.Angles(rad(12), 0, 0) }, { 0.2, CFrame.new() } },
	-- (2026-12-07) the water jug tips its neck forward to pour, then rights itself
	jug = { { 0.1, CFrame.Angles(rad(-30), 0, 0) }, { 0.24, CFrame.Angles(rad(-34), 0, rad(3)) }, { 0.4, CFrame.new() } },
	-- (2026-12-09) the Magic Water Staff: lifted a little and its head angled toward the target, held, then back (one hand)
	staffcast = { { 0.12, CFrame.new(0, 0.25, 0) * CFrame.Angles(rad(-22), 0, 0) }, { 0.38, CFrame.new(0, 0.25, 0) * CFrame.Angles(rad(-24), 0, rad(3)) }, { 0.7, CFrame.new() } },
}
local gripBase = setmetatable({}, { __mode = "k" }) -- [RightGrip weld] = its resting C0
local gripRun = setmetatable({}, { __mode = "k" })
-- `jointName`: the grip joint to move (default the tool's RightGrip; the Dual Water Guns' left gun is LeftGunGrip)
local function animateHand(userId, style, jointName)
	local keys = HAND[style]
	local who = Players:GetPlayerByUserId(userId or 0)
	local character = who and who.Character
	local grip = character and character:FindFirstChild(jointName or "RightGrip", true)
	if not keys or not grip or not grip:IsA("JointInstance") then
		return
	end
	if (workspace.CurrentCamera.CFrame.Position - grip.Part0.Position).Magnitude > 150 then
		return
	end
	gripBase[grip] = gripBase[grip] or grip:GetAttribute("RestC0") or grip.C0 -- (2027-01-01) RestC0: Features.ToolPoser moves it too
	local base = gripBase[grip]
	gripRun[grip] = (gripRun[grip] or 0) + 1
	local mine = gripRun[grip]
	local started = os.clock()
	local connection
	connection = RunService.RenderStepped:Connect(function()
		if gripRun[grip] ~= mine or not grip.Parent then
			connection:Disconnect()
			return
		end
		local t = os.clock() - started
		local from, fromT = CFrame.new(), 0
		for _, key in keys do
			if t < key[1] then
				local a = (t - fromT) / (key[1] - fromT)
				a = a * a * (3 - 2 * a) -- smooth
				grip.C0 = base * from:Lerp(key[2], a)
				return
			end
			from, fromT = key[2], key[1]
		end
		grip.C0 = base
		connection:Disconnect()
	end)
end
local function impactSound(position, impact)
	if not impact then
		return
	end
	task.delay(impact[4] or 0.3, function()
		local point = Instance.new("Attachment")
		point.WorldPosition = position + Vector3.new(0, 0.5, 0)
		point.Parent = workspace.Terrain
		local sound = Instance.new("Sound")
		sound.SoundId = impact[1]
		sound.Volume = impact[2]
		sound.PlaybackSpeed = impact[3] * (0.94 + math.random() * 0.12)
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 8
		sound.RollOffMaxDistance = 80
		sound.SoundGroup = SoundService:FindFirstChild("Effects")
		sound.Parent = point
		sound:Play()
		Debris:AddItem(point, 3)
	end)
end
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

-- (2026-12-07, owner brief "Dual Water Guns") the nozzle of the gun that fired (LeftMuzzle / RightMuzzle)
local function dualNozzle(userId, side, fallback)
	local who = Players:GetPlayerByUserId(userId or 0)
	local tool = who and who.Character and who.Character:FindFirstChildOfClass("Tool")
	local muzzle = tool and tool:FindFirstChild(if side == "L" then "LeftMuzzle" else "RightMuzzle", true)
	return if muzzle and muzzle:IsA("BasePart") then muzzle.Position else fallback
end

-- A quick cyan water pulse at the firing gun's nozzle (water, not a muzzle flash): a ring that opens and fades and a
-- puff of droplets. Only the gun that fired gets it.
local function muzzlePulse(at, toward)
	local disc = Instance.new("Part")
	disc.Name = "MuzzlePulse"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.05, 0.25, 0.25)
	disc.CFrame = CFrame.lookAt(at, toward) * CFrame.Angles(0, math.rad(90), 0)
	disc.Color = rgb(167, 236, 255)
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.2
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Parent = workspace
	TweenService:Create(disc, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, 1.1, 1.1),
		Transparency = 1,
	}):Play()
	Debris:AddItem(disc, 0.25)
	burst(at, {
		Color = ColorSequence.new(rgb(167, 236, 255), rgb(53, 189, 245)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.15, 0.3), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(45, 45),
		Acceleration = Vector3.new(0, -25, 0), LightEmission = 0.4, Transparency = NumberSequence.new(0.1, 1),
	}, 8)
end

-- One accepted Dual Water Guns shot, at the gun that fired only: its sound, its kick (the other gun stays still).
local function dualShot(who, side, nozzle, look)
	local sideLook = table.clone(look)
	if side == "R" then
		sideLook.pitch = look.rightPitch or look.pitch
	end
	playAt(nozzle, sideLook)
	animateHand(who, look.hand, if side == "L" then "LeftGunGrip" else "RightGrip")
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
			if child:GetAttribute("WaterTool") == "WaterTank" then
				-- (2026-12-07) picking up the water jug: a short slosh of the water inside
				playAt(handle.Position, { sound = S.BucketSplash, pitch = 1.45, volume = 0.25, seconds = 0.35 })
			end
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
-- (2026-12-06, owner brief "Universal Water VFX & SFX System") How water leaves each tool and travels is still each
-- tool's own (RealWater streams below). Where it lands is now the ONE shared impact for every tool (WaterVFX
-- WaterImpactController: splash crown, tendrils, droplets, outward ring, damp patch, ripples), sized by the tool's
-- profile (WaterEmitterConfig). The server sends how long the water flies, so the splash lands exactly when the server
-- waters the ground. Sounds are WaterAudioController's layers (emission, travel, impact, settle, growth). The green
-- ring, sparkles and growth sound follow WaterEvents.Impact (contact), not the use.
local VFX = ReplicatedStorage:WaitForChild("WaterVFX"):WaitForChild("Modules")
local Emitter = require(VFX:WaitForChild("WaterEmitterConfig"))
local Impact = require(VFX:WaitForChild("WaterImpactController"))
local Audio = require(VFX:WaitForChild("WaterAudioController"))
local StaffFX = require(VFX:WaitForChild("MagicStaffFX"))
local StaffAnim = require(ReplicatedStorage.Shared:WaitForChild("Staff"):WaitForChild("StaffAnim"))
local CamelSignals = require(ReplicatedStorage.Shared:WaitForChild("Camel"):WaitForChild("CamelSignals"))
local camelRadius = 25 -- the camel's last green radius, for the leaves when its Impact comes
local staffRadius = {} -- [impact id] = the green patch's radius, for the Magic Water Staff's wave when the Impact comes

-- `side` ("L"/"R"): the Dual Water Guns gun that fired, decided by the server (nil for every other tool)
effect.OnClientEvent:Connect(function(origin, target, mode, radius, restoreRadius, restored, who, toolId, flight, impactId, side, windup)
	if toolId == "CamelWater" then
		-- (2026-12-26, camel rework) the camel sprays it from its mouth: Features.CamelAnimator and CamelEffects
		camelRadius = restoreRadius
		CamelSignals.fire("Spray", { who = who, target = target, flight = flight or 0.9, windup = windup or 0.45, radius = restoreRadius, id = impactId })
		return
	end
	local look = LOOKS[toolId or ""] or LOOKS.WaterSprayer
	local profile, _, size = Emitter.profileFor(toolId)
	local reduced = player:GetAttribute("ReducedEffects") == true
	local dual = side == "L" or side == "R"
	local nozzle = if dual then dualNozzle(who, side, origin) else nozzleOf(who, origin)
	local distance = (target - nozzle).Magnitude
	local function fly(default)
		return if type(flight) == "number" then flight else default
	end
	if look.stream == "oasis" then
		-- (2026-12-09) the Magic Water Staff: the conduit flies for the travel part of the flight; the seal and the
		-- whirlpool fill the profile's `hold`; the wave and the new grass come with WaterEvents.Impact (below)
		local hold = profile.hold or 0
		local total = fly(0.6 + hold)
		local travel = math.max(total - hold, 0.15)
		if impactId then
			staffRadius[impactId] = restoreRadius
			-- each entry is removed when its Impact arrives; this only forgets any whose Impact never came
			task.delay(total + 5, function()
				staffRadius[impactId] = nil
			end)
		end
		StaffAnim.play(who, "QuickCast") -- (2026-12-26) the staff's own animations: Shared.Staff.StaffAnim, Features.StaffControl
		StaffFX.cast(nozzle, who, reduced)
		StaffFX.conduit(nozzle, target, travel, reduced)
		task.delay(travel, StaffFX.awaken, target, restoreRadius, hold, who, reduced)
		task.delay(total + 0.15, StaffFX.returnDroplets, who, reduced)
		return
	end
	local now = os.clock()
	if dual then
		dualShot(who, side, nozzle, look)
	elseif now - (lastSound[who or 0] or 0) > 0.12 then
		lastSound[who or 0] = now
		Audio.emission(profile, nozzle, who)
		Audio.travel(nozzle:Lerp(target, 0.5), fly(0.4), who)
		animateHand(who, look.hand)
	end
	-- the shared impact; satellite splashes are silent so one use is one splash sound
	local function land(position, scale, main)
		Impact.splash(position, { profile = profile, scale = scale * size, source = who, sound = main })
	end
	if reduced then
		task.delay(fly(0.4), land, target, 1, true)
		return
	end
	local stream = look.stream
	if stream == "dual" then
		-- (2026-12-07) one short, bright burst from the firing gun's nozzle with a few trailing droplets, then a medium
		-- splash and the damp patch (the shared impact) where the server watered
		muzzlePulse(nozzle, target)
		local T = fly(math.clamp(distance / 50, 0.15, 0.5))
		RealWater.stream(nozzle, target, { T = T, duration = 0.12, rate = 220, size = { 0.12, 0.22 }, spread = 1.6, beam = 0.3, beamSpeed = 6, beamSpread = 1.4, spray = 14 })
		task.delay(T, land, target, 1.15, true)
	elseif stream == "pour" then
		-- a thin pour from the bottle's mouth, arcing down
		local T = RealWater.stream(nozzle, target, { T = fly(0.32), duration = 0.45, rate = 80, size = { 0.16, 0.24 }, spread = 2.5, beam = 0.16, beamSpeed = 2.5, beamSpread = 1.8 })
		task.delay(T, land, target, 0.8, true)
	elseif stream == "sprinkle" then
		-- a controlled pour of fine streams, spread over the patch
		local spread = math.deg(math.atan(restoreRadius / math.max(distance, 1))) * 0.8
		local T = RealWater.stream(nozzle, target, { T = fly(0.42), duration = 0.45, rate = 150, size = { 0.14, 0.22 }, spread = spread, spray = 16, beam = 0.22, beamSpeed = 2.5, beamSpread = 1.6 })
		-- (the server already sends one effect per patch of the can's three, so one splash each)
		task.delay(T, land, target, 0.8, true)
	elseif stream == "dump" then
		-- a heavy sheet of water thrown out of the bucket, landing in a big splash with smaller ones round it
		local T = RealWater.stream(nozzle, target, { T = fly(0.42), duration = 0.28, rate = 220, size = { 0.3, 0.5 }, spread = 14, beam = 2.4, beamTexture = "Sheet", beamSpeed = 2, beamSpread = 1.8, spray = 45, mist = 10 })
		task.delay(T, land, target, 2.4, true)
		for k = 1, 5 do
			task.delay(T + 0.05 * k, land, around(target, restoreRadius), 0.9, false)
		end
	elseif stream == "spray" and toolId == "WaterSprayer" then
		-- an atomised cone of fine droplets and mist that drifts and settles
		local T = fly(math.clamp(distance / 40, 0.2, 0.6))
		RealWater.stream(nozzle, target, { T = T, duration = 0.22, rate = 170, size = { 0.07, 0.12 }, spread = 7, drag = 1.2, mist = 30 })
		task.delay(T, land, target, 0.5, true)
		task.delay(T + 0.06, land, around(target, math.max(restoreRadius * 0.6, 1)), 0.4, false)
		task.delay(T * 0.8, RealWater.mist, target + Vector3.new(0, 1, 0), 1)
	elseif stream == "spray" then
		-- the tank (sprinkler profile): one stream per patch of its wide spray
		local T = fly(math.clamp(distance / 30, 0.3, 0.7))
		RealWater.stream(nozzle, target, { T = T, duration = 0.3, rate = 90, size = { 0.14, 0.22 }, spread = 10, spreadY = 2, beam = 0.22, spray = 14 })
		task.delay(T, land, target, 1, true)
	elseif stream == "jet" then
		-- a fast, nearly straight high-pressure jet that kicks up a concentrated splash
		local T = fly(math.clamp(distance / 55, 0.18, 0.75))
		RealWater.stream(nozzle, target, { T = T, duration = 0.35, rate = 260, size = { 0.2, 0.3 }, spread = 1.2, beam = 0.42, beamSpeed = 7, beamSpread = 1.6, spray = 40, mist = 12 })
		task.delay(T, land, target, 2, true)
		task.delay(T + 0.14, land, target, 1.2, false)
	elseif stream == "blast" then
		-- the Terraformer: a glowing water orb with a trail flies on a low arc to the spot, then bursts: the shared
		-- impact, a blue shock ring and green leaves thrown up
		local T = fly(math.clamp(distance / 60, 0.2, 0.75))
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
			land(target, 2.6, true)
			ring(target, math.max(restoreRadius, 3), rgb(90, 200, 255), 0.45)
			burst(target + Vector3.new(0, 0.6, 0), {
				Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(90, 230, 90), rgb(40, 170, 60)),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.2) }), Lifetime = NumberRange.new(0.8, 1.4),
				Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -14, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
				EmissionDirection = Enum.NormalId.Top, LightEmission = 0.3,
			}, 26)
		end)
		task.delay(T + 0.1, land, target, 1.4, false)
	else
		task.delay(fly(0.4), land, target, 1, true)
	end
end)

-- ---------- water reached the ground (server, once per impact: WaterGrowthBridge) ----------
-- Ground that turned green gets the green ring and sparkles and the growth sound, at contact.
local impactEvent = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Impact")
impactEvent.OnClientEvent:Connect(function(target, restored, who, toolId, impactId)
	if typeof(target) ~= "Vector3" then
		return
	end
	if toolId == "HydroBeam" or toolId == "WaterDash" then
		-- (2027-01-01) the guns' second abilities draw their own water (Shared.ToolAbility): only the growth sound here
		if restored and restored > 0 then
			Audio.growth(target, restored, who == player.UserId)
		end
		return
	end
	if toolId == "VerdantSeal" then
		return -- (2026-12-26) the staff's charged spell draws its own wave and bloom (Features.StaffEffects)
	end
	if toolId == "MagicWaterStaff" then
		-- (2026-12-09) the staff's whirlpool bursts into the oasis wave, and life blooms where the ground turned green
		local radius = staffRadius[impactId or 0] or 8
		staffRadius[impactId or 0] = nil
		local reduced = player:GetAttribute("ReducedEffects") == true
		StaffFX.wave(target, radius, reduced)
		if restored and restored > 0 then
			StaffFX.bloom(target, radius, restored, reduced)
			Audio.growth(target, restored, who == player.UserId)
		end
		return
	end
	if not restored or restored <= 0 then
		return
	end
	-- (2026-12-25) the watering drone's patch is wide and draws its own water (Shared.Drone.DroneEffects): only the
	-- growth sound here, no green disc
	if toolId == "WateringDrone" then
		Audio.growth(target, restored, false)
		return
	end
	-- (2026-12-25) the jetpack draws its own water (Shared.Jetpack.JetpackEffects): only the growth sound here
	if toolId == "WaterJetpack" or toolId == "AquaExoSuit" then
		Audio.growth(target, restored, who == player.UserId)
		return
	end
	if toolId == "CamelWater" then
		CamelSignals.fire("RestoreArea", target, restored, camelRadius)
		return -- its own leaves, pulse and growth sound; the grass grows from Restore as always
	end
	restoredLook(target, math.max(2.26 * math.sqrt(restored), 3), restored)
	Audio.growth(target, restored, who == player.UserId)
end)
