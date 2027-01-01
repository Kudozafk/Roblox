-- ScarabClient: draws every player's scarab on this screen (2026-12-28, owner: "have around you", "animations like walking",
-- "pet them"). Which one is out is the server's (player attribute Scarab); where it walks is each screen's own, so a scarab
-- costs no network at all. It walks beside its player, wanders a little when they stand still, flies over water, up to a
-- jetpack and when it falls far behind (the ridden one swims). P pats it: remote ScarabEvents.Pet.
-- A mount being ridden (Workspace.ScarabMounts.<UserId>) carries the scarab: it is drawn exactly on it.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local eyeOf = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("SkyView"):WaitForChild("Eye")) -- (2026-12-31) the camera, or the player in the sky view
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local shared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Scarabs")
local Config = require(shared:WaitForChild("ScarabConfig"))
local ScarabBody = require(shared:WaitForChild("ScarabBody"))
local HoverFx = require(shared:WaitForChild("ScarabHoverFx"))
local events = ReplicatedStorage:WaitForChild("ScarabEvents")
local petRemote, rideRemote = events:WaitForChild("Pet"), events:WaitForChild("Ride")
local mounts = workspace:WaitForChild("ScarabMounts")
local player = Players.LocalPlayer
local UP = Vector3.yAxis
local random = Random.new()

local folder = Instance.new("Folder")
folder.Name = "Scarabs"
folder.Parent = workspace
local pets = {} -- [player] = the scarab drawn for them

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function ease(from, to, rate, dt)
	return from + (to - from) * (1 - math.exp(-rate * dt))
end
local function turnTo(from, to, most)
	local d = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + math.clamp(d, -most, most), d
end
local function yawOf(v)
	return math.atan2(-v.X, -v.Z)
end

-- ---------- the ground ----------
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.RespectCanCollide = true
rays.IgnoreWater = false
local function refreshRays()
	local list = { folder, mounts }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	rays.FilterDescendantsInstances = list
end
local function groundAt(x, z, from)
	return workspace:Raycast(Vector3.new(x, from, z), Vector3.new(0, -90, 0), rays)
end

-- ---------- sounds and patting ----------
local function sound(pet, name, volume, looped)
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.Volume, s.Looped = "Scarab" .. name, Config.Sounds[name], volume, looped or false
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 8, 70
	s.PlaybackSpeed = pet.voice
	s.SoundGroup = SoundService:FindFirstChild("Effects")
	s.Parent = pet.body.slots.Body.part
	return s
end

local patting = {} -- [character] = when their hand went out
local function pat(owner, who)
	local pet = pets[owner]
	if not pet or not pet.body then
		return
	end
	pet.patAt, pet.patBy = os.clock(), who
	pet.chirp.PlaybackSpeed = pet.voice * random:NextNumber(0.94, 1.08)
	pet.chirp:Play()
	pet.purr:Play()
	pet.hearts:Emit(if player:GetAttribute("ReducedEffects") == true then 2 else 7)
	if who.Character then
		patting[who.Character] = os.clock()
	end
end
petRemote.OnClientEvent:Connect(function(owner, who)
	if owner and who then
		pat(owner, who)
	end
end)

-- the hand that pats: over the arm's own animation, for a second and a half
RunService.PreSimulation:Connect(function()
	for character, began in patting do
		local t = (os.clock() - began) / 1.5
		local arm = character:FindFirstChild("RightUpperArm")
		local joint = arm and arm:FindFirstChild("RightShoulder")
		if t >= 1 or not character.Parent or not joint or not joint:IsA("Motor6D") then
			patting[character] = nil
			continue
		end
		local out = math.min(1, t * 5, (1 - t) * 5)
		joint.Transform = joint.Transform:Lerp(CFrame.Angles(math.rad(62) + math.sin(t * 26) * 0.16, 0, math.rad(8)), out)
	end
end)

-- ---------- one scarab ----------
local function prompt(parent, props)
	local p = Instance.new("ProximityPrompt")
	p.HoldDuration, p.RequiresLineOfSight, p.Enabled = 0, false, false
	for key, value in props do
		p[key] = value
	end
	p.Parent = parent
	return p
end

local function build(pet)
	local def = pet.def
	local body = ScarabBody.new(pet.id, folder)
	pet.body = body
	pet.voice = if def.ride then 0.62 else 1.25 - def.scale * 0.1
	pet.chirp, pet.purr, pet.wings = sound(pet, "Chirp", 0.55), sound(pet, "Purr", 0.45), sound(pet, "Wings", 0, true)
	local head = Instance.new("Attachment")
	head.Name = "Hearts"
	head.Position = Vector3.new(0, 0.72, -0.58) * def.scale - body.slots.Head.offset.Position -- just over its brow
	head.Parent = body.slots.Head.part
	local hearts = Instance.new("ParticleEmitter")
	hearts.Texture, hearts.LightEmission, hearts.LightInfluence, hearts.Enabled = Config.Images.Heart, 0.3, 0, false
	hearts.Lifetime, hearts.Speed, hearts.SpreadAngle, hearts.Drag = NumberRange.new(0.9, 1.5), NumberRange.new(2.5, 4.5), Vector2.new(38, 38), 1.6
	hearts.Rotation, hearts.RotSpeed, hearts.ZOffset = NumberRange.new(-18, 18), NumberRange.new(-20, 20), 0.6
	local size = 0.35 + def.scale * 0.12
	hearts.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, size), NumberSequenceKeypoint.new(0.75, size * 0.85), NumberSequenceKeypoint.new(1, 0) })
	hearts.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.1), NumberSequenceKeypoint.new(1, 1) })
	hearts.Parent = head
	pet.hearts = hearts
	-- its own keys, so it never takes E from the thing the player stands at
	pet.petPrompt = prompt(body.slots.Body.part, { Name = "PetPrompt", ActionText = "Pet", ObjectText = def.name, KeyboardKeyCode = Config.PetKey, GamepadKeyCode = Config.PetPad, MaxActivationDistance = Config.PetReach + def.scale * 0.6, UIOffset = Vector2.new(0, if def.ride and pet.owner == player then 78 else 0) })
	pet.petPrompt.Triggered:Connect(function()
		if os.clock() - (pet.patAt or 0) > Config.PetWait then
			petRemote:FireServer(pet.owner)
		end
	end)
	if def.ride and pet.owner == player then
		pet.ridePrompt = prompt(body.slots.Body.part, { Name = "RideScarab", ActionText = "Ride", ObjectText = def.name, KeyboardKeyCode = Config.RideKey, GamepadKeyCode = Config.RidePad, MaxActivationDistance = 16 })
		pet.ridePrompt.Triggered:Connect(function()
			rideRemote:FireServer(pet.position, CFrame.Angles(0, pet.yaw, 0).LookVector)
		end)
	end
end

local function puff(pet)
	local at = Instance.new("Part")
	at.Anchored, at.CanCollide, at.CanQuery, at.CanTouch, at.Transparency, at.Size = true, false, false, false, 1, Vector3.one * pet.def.scale
	at.CFrame = CFrame.new(pet.position)
	at.Parent = folder
	local dust = Instance.new("ParticleEmitter")
	dust.Texture, dust.LightEmission, dust.Enabled = "rbxasset://textures/particles/sparkles_main.dds", 1, false
	dust.Color, dust.Lifetime, dust.Speed, dust.SpreadAngle, dust.Drag = ColorSequence.new(Color3.new(1, 1, 1), pet.def.line), NumberRange.new(0.5, 1), NumberRange.new(4, 10), Vector2.new(180, 180), 4
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	dust.Parent = at
	dust:Emit(26)
	task.delay(1.2, at.Destroy, at)
end

local function remove(owner)
	local pet = pets[owner]
	pets[owner] = nil
	if pet and pet.body then
		puff(pet)
		pet.body:destroy()
		if pet.hoverFx then
			pet.hoverFx:destroy()
		end
	end
end

local function start(owner, id, root)
	local def = Config.List[id]
	local look = flat(root.CFrame.LookVector)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local at = root.Position + UP:Cross(look) * def.beside + look * def.ahead * 0.6
	local hit = groundAt(at.X, at.Z, root.Position.Y + 4)
	local pet = {
		owner = owner, id = id, def = def, position = Vector3.new(at.X, if hit then hit.Position.Y else root.Position.Y - 3, at.Z), velocity = Vector3.zero, yaw = yawOf(look), spin = 0,
		heading = look, normal = UP, fly = 0, flyGoal = 0, flyHeld = 0, open = 0, crouch = 0, idle = 0, headYaw = 0, headPitch = 0, nextWander = 0, still = 0, nextChirp = os.clock() + random:NextNumber(12, 30),
	}
	pets[owner] = pet
	build(pet)
	puff(pet)
	return pet
end

local function feet(root, humanoid)
	return root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
end

-- where it wants to be, and how it gets there
local function walk(pet, root, humanoid, dt, now)
	local def, S = pet.def, pet.def.scale
	local moving = flat(root.AssemblyLinearVelocity)
	local speed = moving.Magnitude
	if speed > 2 then
		pet.heading = pet.heading:Lerp(moving.Unit, math.min(1, dt * 3.5))
		pet.heading = if pet.heading.Magnitude > 0.05 then pet.heading.Unit else moving.Unit
		pet.idle, pet.wander = 0, nil
	else
		pet.idle += dt
	end
	local me, them = flat(pet.position), flat(root.Position)
	local ground = feet(root, humanoid)
	local gap = (me - them).Magnitude
	if gap > 75 or math.abs(pet.position.Y - ground) > 90 then -- left far behind: it appears beside them
		local at = them + UP:Cross(pet.heading) * def.beside
		pet.position = Vector3.new(at.X, ground, at.Z)
		pet.velocity = Vector3.zero
		me, gap = flat(pet.position), def.beside
		puff(pet)
	end

	local patted = pet.patAt and now - pet.patAt < 1.8
	local want = Vector3.zero
	local target = them + UP:Cross(pet.heading) * def.beside + pet.heading * def.ahead
	if speed > 2 then
		want = (target - me) * 2.4 + moving * 0.95
		local most = math.max(speed * 1.6 + 5, 12)
		want = if want.Magnitude > most then want.Unit * most else want
	elseif not patted then
		local far = def.ahead + def.beside + 2.5
		if gap > far then
			pet.wander = target
		elseif pet.idle > 3 and now > pet.nextWander then
			pet.nextWander = now + random:NextNumber(5, 11)
			local a = random:NextNumber(-1.1, 1.1)
			local dir = CFrame.Angles(0, a, 0):VectorToWorldSpace(pet.heading)
			pet.wander = them + dir * random:NextNumber(3.5 + S, 5.5 + S * 1.6)
		end
		if pet.wander then
			local d = pet.wander - me
			if d.Magnitude < 0.5 then
				pet.wander = nil
			else
				want = d.Unit * math.min(d.Magnitude * 2, if gap > far then 14 else 3 + S * 0.9)
			end
		end
	end
	-- never on top of its player
	local room = 1.4 + S * 0.72
	if gap < room and not patted then
		want += (if gap > 0.05 then (me - them).Unit else UP:Cross(pet.heading)) * (room - gap) * 6
	end
	local change = want - pet.velocity
	local most = (if S > 4 then 45 else 70) * dt
	pet.velocity += if change.Magnitude > most then change.Unit * most else change
	if pet.velocity.Magnitude < 0.25 and want.Magnitude < 0.05 then
		pet.velocity = Vector3.zero
	end
	pet.position += pet.velocity * dt

	-- facing
	local rate = if S > 4 then 3.2 else 7
	local face = pet.yaw
	if patted and pet.patBy and pet.patBy.Character then
		local d = flat(pet.patBy.Character:GetPivot().Position) - me
		face = if d.Magnitude > 0.5 then yawOf(d) else pet.yaw
		rate *= 0.5
	elseif pet.velocity.Magnitude > 1.2 then
		face = yawOf(pet.velocity)
	end
	local before = pet.yaw
	pet.yaw = turnTo(pet.yaw, face, rate * dt)
	pet.spin = ease(pet.spin, (pet.yaw - before) / math.max(dt, 1e-3), 14, dt)

	-- up and down: the ground, the wings, the water
	local from = math.max(pet.position.Y - pet.fly * 2, math.min(ground, pet.position.Y + 14)) + 4
	local hit = groundAt(pet.position.X, pet.position.Z, from)
	local y = if hit then hit.Position.Y else ground
	local wet = hit ~= nil and hit.Material == Enum.Material.Water
	local surface = Config.water(pet.position.X, from, pet.position.Z)
	if surface then -- its player dives: it stays over the water
		y, wet = surface, true
	end
	local high = ground - y > 11 and not humanoid.SeatPart
	if not def.ride then
		local need = wet or high or (gap > 30 and speed > 10)
		if need then
			pet.flyGoal, pet.flyHeld = 1, now + 0.8
		elseif now > pet.flyHeld then
			pet.flyGoal = 0
		end
	end
	pet.fly = ease(pet.fly, pet.flyGoal, 5, dt)
	local air = if high then math.max(ground + 0.5, y + 2.2) else y + 1.6 + S * 0.35
	local goal = y + (air + math.sin(now * 2.6) * 0.25 - y) * pet.fly
	if wet and def.ride then
		goal -= Config.Ride.Sink
	end
	pet.swim = wet and def.ride
	pet.position = Vector3.new(pet.position.X, ease(pet.position.Y, goal, if goal > pet.position.Y then 14 else 10, dt), pet.position.Z)
	-- it lies along a slope
	local normal = if hit and not wet and pet.fly < 0.5 and hit.Normal.Y > 0.55 then hit.Normal else UP
	if S > 4 and hit and not wet then -- the big one feels the ground under its whole body
		local turn = CFrame.Angles(0, pet.yaw, 0)
		local function at(x, z)
			local p = pet.position + turn:VectorToWorldSpace(Vector3.new(x, 0, z) * S)
			local h = groundAt(p.X, p.Z, from)
			return Vector3.new(p.X, if h and math.abs(h.Position.Y - y) < 3 then h.Position.Y else y, p.Z)
		end
		local f, b, l, r = at(0, -0.6), at(0, 0.6), at(-0.6, 0), at(0.6, 0)
		normal = (r - l):Cross(f - b).Unit
	end
	pet.normal = ease(pet.normal, normal, 8, dt).Unit
	local look = CFrame.Angles(0, pet.yaw, 0).LookVector
	local right = look:Cross(pet.normal).Unit
	return CFrame.fromMatrix(pet.position + UP * Config.Rise * S, right, pet.normal, -(pet.normal:Cross(right)))
end

local function step(pet, root, humanoid, dt)
	local now = os.clock()
	local def, S = pet.def, pet.def.scale
	local mount = mounts:FindFirstChild(tostring(pet.owner.UserId))
	local base = mount and mount:FindFirstChild("Root")
	local frame
	local high = 0 -- how much it floats (2027-01-01): read from how far a ridden one is off the ground, so it costs no network
	local under, wetUnder
	if base then
		-- ridden: exactly on the mount; its speed and turning are read from how it moves
		local at = base.CFrame
		if not pet.mounted then
			pet.mounted, pet.mountFrom, pet.lastFrame = now, pet.frame or at, at
		end
		local moved = flat(at.Position - pet.lastFrame.Position) / math.max(dt, 1e-3)
		local yaw = yawOf(at.LookVector)
		local _, turned = turnTo(yawOf(pet.lastFrame.LookVector), yaw, 9)
		pet.velocity = ease(pet.velocity, if moved.Magnitude < 90 then moved else Vector3.zero, 12, dt)
		pet.spin = ease(pet.spin, turned / math.max(dt, 1e-3), 12, dt)
		pet.lastFrame, pet.yaw = at, yaw
		pet.position = at.Position - UP * Config.Rise * S
		pet.normal, pet.fly, pet.idle = at.UpVector, 0, 0
		local hit = groundAt(at.X, at.Z, at.Y + 3)
		under = hit and hit.Position
		local up = at.Y - Config.Rise * S - (if hit then hit.Position.Y else at.Y - 99)
		high = math.clamp((up - 0.9) / (Config.Hover.Height * 0.6), 0, 1)
		wetUnder = hit ~= nil and hit.Material == Enum.Material.Water
		pet.swim = high < 0.3 and (wetUnder or Config.water(at.X, at.Y + 3, at.Z) ~= nil)
		local blend = math.clamp((now - pet.mounted) / 0.3, 0, 1)
		frame = if blend < 1 then pet.mountFrom:Lerp(at, blend) else at
	else
		pet.mounted = nil
		frame = walk(pet, root, humanoid, dt, now)
	end
	pet.frame = frame

	pet.hover = ease(pet.hover or 0, high, 9, dt)
	if pet.hover < 0.01 then
		pet.hover = 0
	end
	if mount then
		mount:SetAttribute("HoverShown", pet.hover) -- for the rider's pose (Features.RiderPoser)
	end
	if pet.hover > 0 or pet.hoverFx then
		pet.hoverFx = pet.hoverFx or HoverFx.new(def, folder)
		pet.hoverFx:step(pet.hover, frame, if high > 0 then under else nil, wetUnder == true, pet.velocity.Magnitude)
	end

	-- patted: it ducks, wiggles, opens its shell and flutters
	local t = if pet.patAt then (now - pet.patAt) / 1.8 else 1
	local happy = if t < 1 then math.clamp(math.min(t * 7, (1 - t) * 4), 0, 1) else 0
	pet.crouch = ease(pet.crouch, happy, 12, dt)
	local shell = math.max(pet.fly, if t > 0.3 and t < 0.85 then 0.55 * happy else 0)
	pet.open = if def.ride then 0 else ease(pet.open, shell, 11, dt)
	local loud = if pet.open > 0.25 then 0.3 * pet.open elseif pet.hover > 0.1 then 0.42 * pet.hover else 0
	if pet.hover > 0 then
		pet.wings.PlaybackSpeed = pet.voice * (1.05 + 0.25 * math.clamp(pet.velocity.Magnitude / Config.Hover.Run, 0, 1))
	end
	if loud > 0 and not pet.wings.Playing then
		pet.wings:Play()
	elseif loud == 0 and pet.wings.Playing then
		pet.wings:Stop()
	end
	pet.wings.Volume = loud
	-- it looks at whoever pats it, else at its player when they are near
	local yaw, pitch = 0, 0
	local friend = if t < 1 and pet.patBy and pet.patBy.Character then pet.patBy.Character:FindFirstChild("Head") else root.Parent:FindFirstChild("Head")
	if friend and not base then
		local d = frame:PointToObjectSpace(friend.Position) - Vector3.new(0, 0.5 * S, -0.5 * S)
		if d.Z < 0.4 * math.abs(d.X) then
			yaw, pitch = math.clamp(math.atan2(-d.X, -d.Z), -0.55, 0.55), math.clamp(math.atan2(d.Y, flat(d).Magnitude), -0.25, 0.4)
		end
	end
	pet.headYaw, pet.headPitch = ease(pet.headYaw, yaw, 5, dt), ease(pet.headPitch, pitch, 5, dt)
	if now > pet.nextChirp then
		pet.nextChirp = now + random:NextNumber(20, 45)
		if not base then
			pet.chirp.Volume = 0.2
			pet.chirp:Play()
			task.delay(1, function()
				pet.chirp.Volume = 0.55
			end)
		end
	end

	local from = frame.Y + 2.5
	pet.body:pose(frame, {
		dt = dt, velocity = pet.velocity, spin = pet.spin, fly = pet.fly, open = pet.open, crouch = pet.crouch,
		wiggle = if happy > 0 then math.sin(now * 17) * happy else 0, headYaw = pet.headYaw, headPitch = pet.headPitch, hover = pet.hover,
		footY = if pet.near and not pet.swim and pet.hover < 0.5 then function(p)
			local hit = groundAt(p.X, p.Z, from)
			return hit and hit.Material ~= Enum.Material.Water and hit.Position.Y or nil
		end else nil,
	})
end

local clock, frames = 1, 0
RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	frames += 1
	if clock > 0.5 then
		clock = 0
		refreshRays()
	end
	local eye = eyeOf()
	for _, owner in Players:GetPlayers() do
		local id = owner:GetAttribute("Scarab")
		local character = owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local pet = pets[owner]
		local away = if root then (root.Position - eye).Magnitude else math.huge
		if not Config.List[id or ""] or not root or not humanoid or humanoid.Health <= 0 or away > Config.DrawRange then
			if pet then
				remove(owner)
			end
			continue
		end
		if pet and pet.id ~= id then
			remove(owner)
			pet = nil
		end
		pet = pet or start(owner, id, root)
		-- far away ones move every second or third frame
		pet.wait = (pet.wait or 0) + dt
		local every = if away < 90 then 1 elseif away < 160 then 2 else 3
		pet.near = away < 70
		if frames % every == 0 then
			step(pet, root, humanoid, pet.wait)
			pet.wait = 0
		end
		-- the prompts only while its player stands still, so they never flash past on a walk
		pet.still = if flat(root.AssemblyLinearVelocity).Magnitude < 1.5 and not humanoid.SeatPart then pet.still + dt else 0
		local ready = pet.still > 0.5 and pet.fly < 0.4 and pet.mounted == nil
		if pet.petPrompt.Enabled ~= ready then
			pet.petPrompt.Enabled = ready
		end
		if pet.ridePrompt and pet.ridePrompt.Enabled ~= ready then
			pet.ridePrompt.Enabled = ready
		end
	end
	for owner in pets do
		if not owner.Parent then
			remove(owner)
		end
	end
end)

-- a mount somebody else rides must not push this player about: here it is only a picture
local function soften(mount)
	if mount.Name ~= tostring(player.UserId) then
		local hull = mount:WaitForChild("Hull", 5)
		if hull then
			hull.CanCollide = false
		end
	end
end
mounts.ChildAdded:Connect(soften)
for _, mount in mounts:GetChildren() do
	task.spawn(soften, mount)
end
