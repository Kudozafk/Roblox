-- BootsClient: what the Desert Sand Boots leave behind on this screen (2026-12-27, owner's board): a puff of sand and a
-- boot print that fades at each step, a soft creak of leather, and in a sandstorm a soft glow under the sole.
-- (2026-12-29) They follow the real footfall now (GroundSense.stepped); the ground's own sound is Features.Footsteps'. For every wearer near; the boots themselves and the speed are the server's (GearServer, Atmosphere).
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Gear = require(ReplicatedStorage.Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local GearSound = require(ReplicatedStorage.Shared.Gear:WaitForChild("GearSound"))
local GroundSense = require(ReplicatedStorage.Shared:WaitForChild("World"):WaitForChild("GroundSense"))
local B = Gear.Boots
local player = Players.LocalPlayer
local ambience = SoundService:WaitForChild("Ambience", 20)
local rgb = Color3.fromRGB
local NSK = NumberSequenceKeypoint.new
local random = Random.new()
local SAND = { [Enum.Material.Sand] = true, [Enum.Material.Sandstone] = true, [Enum.Material.Salt] = true, [Enum.Material.Ground] = true }

local folder = Instance.new("Folder")
folder.Name = "BootPrints"
folder.Parent = workspace

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	return e
end

-- one boot's effects, made once and kept on it
local function rig(boot)
	local at = Instance.new("Attachment")
	at.Name = "Sole"
	at.Position = Vector3.new(0, -boot.Size.Y / 2 + 0.05, 0)
	at.Parent = boot
	local k = boot.Size.X
	local puff = emitter(at, {
		Name = "Puff", Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(226, 186, 130), rgb(206, 164, 112)), LightEmission = 0, LightInfluence = 1,
		Lifetime = NumberRange.new(0.45, 0.85), Speed = NumberRange.new(1.2, 3), SpreadAngle = Vector2.new(75, 75), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 1, 0), Drag = 3,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50), Size = NumberSequence.new({ NSK(0, 0.35 * k), NSK(1, 1.5 * k) }), Transparency = NumberSequence.new({ NSK(0, 0.45), NSK(1, 1) }),
	})
	local grains = emitter(at, {
		Name = "Grains", Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(236, 200, 140)), LightEmission = 0,
		Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -32, 0),
		Size = NumberSequence.new(0.12 * k, 0.05), Transparency = NumberSequence.new(0.1, 0.7),
	})
	local glow = emitter(at, {
		Name = "Glow", Texture = Gear.Goggles.Glow, Color = ColorSequence.new(rgb(255, 200, 96), rgb(255, 140, 40)), LightEmission = 1, LightInfluence = 0, LockedToPart = true,
		Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0), Size = NumberSequence.new({ NSK(0, 1.2 * k), NSK(1, 2 * k) }), Transparency = NumberSequence.new({ NSK(0, 0.45), NSK(1, 1) }), ZOffset = -0.3,
	})
	return { puff = puff, grains = grains, glow = glow, boot = boot }
end

-- ---------- prints: a fixed number of flat parts, reused oldest first ----------
local prints, nextPrint = {}, 1
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { workspace.Terrain }
local function stamp(boot, look)
	local hit = workspace:Raycast(boot.Position, Vector3.new(0, -4, 0), ray)
	if not hit or not SAND[hit.Material] then
		return
	end
	local entry = prints[nextPrint]
	if not entry then
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Transparency = 1
		local decal = Instance.new("Decal")
		decal.Face, decal.Texture, decal.Color3 = Enum.NormalId.Top, B.Print, rgb(112, 76, 40)
		decal.Parent = part
		part.Parent = folder
		entry = { part = part, decal = decal }
		prints[nextPrint] = entry
	end
	nextPrint = nextPrint % B.MaxPrints + 1
	local up = hit.Normal
	local forward = (look - up * look:Dot(up)).Unit
	-- (a picture on a part's Top face has its top toward the part's -X)
	entry.part.Size = Vector3.new(boot.Size.Z, 0.05, boot.Size.X * 0.95)
	entry.part.CFrame = CFrame.fromMatrix(hit.Position + up * 0.09, -forward, up)
	entry.at = os.clock()
	entry.decal.Transparency = 0.3
end

-- ---------- sounds ----------
local function play(part, id, volume)
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = GearSound.pick(id), volume, random:NextNumber(0.9, 1.12)
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 6, 60
	sound.SoundGroup = ambience
	sound.PlayOnRemove = false
	sound.Parent = part
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(2, sound.Destroy, sound)
	sound:Play()
end

local walkers = {} -- [boots model] = { L, R, side }
local function step(w, ground, root, storm)
	local fx = w[w.side]
	if not fx or not fx.boot.Parent then
		return
	end
	local reduced = player:GetAttribute("ReducedEffects") == true
	local volume = B.Volume + (B.StormVolume - B.Volume) * storm
	if ground == "sand" or ground == "shore" or ground == "dirt" then
		fx.puff:Emit(if reduced then 1 elseif storm > 0.4 then 6 else 3)
		if not reduced then
			fx.grains:Emit(5)
		end
		stamp(fx.boot, root.CFrame.LookVector)
	end
	if random:NextNumber() < 0.35 then
		play(fx.boot, B.Sounds.Leather[random:NextInteger(1, #B.Sounds.Leather)], volume * 0.3)
	end
	if storm > 0.3 then
		fx.glow:Emit(1)
	end
end

GroundSense.stepped:Connect(function(character, side, ground)
	local boots = character:FindFirstChild("DesertSandBoots")
	local root = boots and character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > B.DrawRange then
		return
	end
	local w = walkers[boots]
	if not w then
		local l, r = boots:FindFirstChild("BootL_Body"), boots:FindFirstChild("BootR_Body")
		if not l or not r then
			return
		end
		w = { L = rig(l), R = rig(r), side = "L" }
		walkers[boots] = w
	end
	w.side = if side == 1 then "L" else "R"
	step(w, ground, root, player:GetAttribute("StormStrength") or 0)
end)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for _, entry in prints do
		if entry.at then
			local age = now - entry.at
			if age > B.PrintSeconds then
				entry.at = nil
				entry.decal.Transparency = 1
			elseif age > B.PrintSeconds - B.PrintFade then
				entry.decal.Transparency = 0.3 + 0.7 * (age - B.PrintSeconds + B.PrintFade) / B.PrintFade
			end
		end
	end
	for boots in walkers do
		if not boots.Parent then
			walkers[boots] = nil
		end
	end
end)
