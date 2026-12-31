-- Footsteps (2026-12-29, owner: "the sound effects for the walking on different terrain is horrible ... know what type of
-- material or terrain is being walked on"): every step is a real recording of the ground it lands on, played when the foot
-- itself comes down. Shared.World.GroundSense says what the ground is. Roblox's own running and landing sounds are silenced.
-- All on this screen, for every player near by. Other scripts hear each step through GroundSense.stepped (BootsClient).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local GroundSense = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("World"):WaitForChild("GroundSense"))

-- one file: for each ground 6 steps, then 2 landings, SLOT seconds each (made of CC0 recordings, see the repo's CREDITS.md)
local FILE, SLOT, STEPS, LANDS = "rbxassetid://93452426610291", 0.6, 6, 2
local ROW = { sand = 0, shore = 1, grass = 2, dirt = 3, rock = 4, stone = 5, wood = 6, cloth = 7, water = 8 }
local LOUD = { sand = 0.62, shore = 0.6, grass = 0.6, dirt = 0.6, rock = 0.58, stone = 0.58, wood = 0.62, cloth = 0.5, water = 0.62 }
local HEAR = 70 -- studs: beyond this no steps are made for others
local STRIDE_MIN = 0.16 -- seconds between two steps at the very least
local DEFAULT = { Running = true, Landing = true }

local bodies = {} -- [character] = its feet, sounds and where it is in its walk

local function silence(thing)
	if DEFAULT[thing.Name] and (thing:IsA("Sound") or thing:IsA("AudioPlayer")) then
		thing.Volume = 0
		thing:GetPropertyChangedSignal("Volume"):Connect(function()
			if thing.Volume ~= 0 then
				thing.Volume = 0
			end
		end)
	end
end

local function play(body, ground, land, strength, speed)
	body.turn = body.turn % #body.sounds + 1
	local s = body.sounds[body.turn]
	local from, count = if land then STEPS else 0, if land then LANDS else STEPS
	local pick = math.random(0, count - 1)
	if pick == body.pick then
		pick = (pick + 1) % count -- never the same step twice
	end
	body.pick = pick
	local at = (ROW[ground] * (STEPS + LANDS) + from + pick) * SLOT
	s:Stop()
	s.PlaybackRegion = NumberRange.new(at, at + SLOT - 0.08)
	-- the left and the right foot sound a little different, faster feet a little lighter
	s.PlaybackSpeed = (if body.side == 1 then 0.975 else 1.02) + (math.random() - 0.5) * 0.07 + math.clamp((speed - 16) / 200, 0, 0.06)
	s.Volume = LOUD[ground] * strength * (0.92 + math.random() * 0.16)
	s:Play()
	if not land then
		GroundSense.step(body.character, body.side, ground)
	end
end

local FEET = { { "LeftFoot", "RightFoot" }, { "Left Leg", "Right Leg" } }
local function add(character)
	local root = character:WaitForChild("HumanoidRootPart", 20)
	local humanoid = character:WaitForChild("Humanoid", 20)
	if not root or not humanoid or bodies[character] then
		return
	end
	for _, thing in root:GetChildren() do
		silence(thing)
	end
	root.ChildAdded:Connect(silence)
	local body = {
		character = character, root = root, humanoid = humanoid, sounds = {}, turn = 0, pick = -1, side = 1, gone = 0, last = root.Position,
		air = false, at = 0, feet = { {}, {} },
	}
	for i = 1, 4 do
		local s = Instance.new("Sound")
		s.Name = "Step" .. i
		s.SoundId = FILE
		s.PlaybackRegionsEnabled = true
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance, s.RollOffMaxDistance = 10, HEAR
		s.SoundGroup = SoundService:FindFirstChild("Effects")
		s.Parent = root
		body.sounds[i] = s
	end
	bodies[character] = body
	character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(game) then
			bodies[character] = nil
		end
	end)
end
local function join(player)
	if player.Character then
		task.spawn(add, player.Character)
	end
	player.CharacterAdded:Connect(add)
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	join(player)
end

-- Has this foot just come down? Its sole's height under the hip is followed: a foot that was lifted and is back near the
-- lowest point of its swing has landed.
local function cameDown(body, index, dt)
	local foot = body.feet[index]
	local part = foot.part
	if not part or not part.Parent then
		part = nil
		for _, names in FEET do
			local found = body.character:FindFirstChild(names[index])
			if found and found:IsA("BasePart") then
				part = found
				break
			end
		end
		foot.part, foot.low, foot.high, foot.up = part, nil, nil, false
		if not part then
			return false
		end
	end
	local h = body.root.CFrame:PointToObjectSpace((part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0)).Position).Y
	-- the swing's lowest and highest point; both drift back so a new walk is learned within a second
	local low, high = foot.low or h, foot.high or h
	local drift = math.min(1, dt * 0.8) * (high - low)
	low = math.min(h, low + drift)
	high = math.max(h, high - drift)
	foot.low, foot.high = low, high
	local swing = high - low
	if swing < 0.18 then
		foot.up = false
		return false
	end
	local share = (h - low) / swing
	if share > 0.5 then
		foot.up = true
	elseif foot.up and share < 0.2 then
		foot.up = false
		return true
	end
	return false
end

RunService.PreRender:Connect(function(dt)
	local ear = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for character, body in bodies do
		local root, humanoid = body.root, body.humanoid
		if not root.Parent or humanoid.Health <= 0 then
			continue
		end
		local move = (root.Position - body.last) * Vector3.new(1, 0, 1)
		body.last = root.Position
		if (root.Position - ear).Magnitude > HEAR or humanoid.SeatPart or humanoid.PlatformStand or root.Anchored then
			body.gone, body.air = 0, false
			continue
		end
		local left, right = cameDown(body, 1, dt), cameDown(body, 2, dt)
		if humanoid.FloorMaterial == Enum.Material.Air then
			body.air = body.air or now
			continue
		end
		local velocity = root.AssemblyLinearVelocity
		local speed = (velocity * Vector3.new(1, 0, 1)).Magnitude
		if body.air then -- landed: harder after a longer fall
			local fell = now - body.air
			body.air = false
			if fell > 0.18 then
				local ground = GroundSense.under(character, root, humanoid)
				if ground then
					play(body, ground, true, math.clamp(0.7 + fell * 0.5, 0.75, 1.35), speed)
				end
				body.gone, body.at = 0, now
				continue
			end
		end
		local far = move.Magnitude
		if far > 6 then
			continue -- teleported
		end
		body.gone += far
		if speed < 0.8 or humanoid.MoveDirection.Magnitude < 0.05 and character == Players.LocalPlayer.Character then
			body.gone = math.min(body.gone, 1.2)
			continue
		end
		-- a foot that lands makes the step; a walk with no feet to follow steps by distance
		local stride = 2.1 + 0.19 * speed
		local side = if left then 1 elseif right then 2 else nil
		if not side and body.gone >= stride * 1.45 then
			side = 3 - body.side
		end
		if side and now - body.at >= STRIDE_MIN and body.gone >= stride * 0.35 then
			body.gone, body.at, body.side = 0, now, side
			local ground = GroundSense.under(character, root, humanoid)
			if ground then
				play(body, ground, false, math.clamp(0.5 + speed / 36, 0.55, 1.05), speed)
			end
		end
	end
end)
