-- DualGunsPose (2026-12-07, owner brief "Dual Water Guns"): how a player holds the two water guns, drawn on every
-- screen for every player (cosmetic only; nothing here goes to the server).
--   Hold pose: the right arm holds the tool with Roblox's normal tool pose; every frame that pose is mirrored onto the
--     left arm (shoulder, elbow, wrist), so both blasters point forward together and the left arm does not swing
--     while walking. A slow breathing sway (BREATHE degrees) keeps the idle pose alive.
--   Equip / stop: taking the guns raises the left arm over RAISE seconds; putting them away lowers it over LOWER.
--   Shot kicks are ToolEffects' ("dualkick", only the gun that fired moves).
--   (2026-12-07) The Large Water Tank (the water jug) is held the same way, hugged with both arms (TWO_HANDED).
--   Upgrade pulse: buying or upgrading the guns (or the jug) gives a cyan-and-green pulse round both blasters (no shot fires).
--   Completion burst: earning an area stage while holding them throws a bright green leaf burst and lights both
--     blasters cyan for a moment.
-- Tune the pose here: RAISE, LOWER, BREATHE. Grip offsets are in ServerScriptService.Water.ToolModels (GUN_GRIP,
-- LEFT_GRIP).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

if require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then
	return -- lobby servers (pre-lobby) run none of this
end

local TOOL_ID = "DualWaterGuns"
-- (2026-12-07) tools held with both arms: the guns (one per hand) and the Large Water Tank (the water jug, hugged)
local TWO_HANDED = { DualWaterGuns = true, WaterTank = true }
local RAISE = 0.25
local LOWER = 0.2
local BREATHE = 0.8
local DRAW_RANGE = 200
local LEAF_TEXTURE = "rbxassetid://113126461860557"
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local UPGRADE_SOUND = "rbxassetid://135385970610304"
local COMPLETE_SOUND = "rbxassetid://9125646918"
local rgb = Color3.fromRGB
local CYAN, GREEN = rgb(85, 200, 245), rgb(120, 214, 75)

-- [right part, right joint, left part, left joint]; R6 joints live in the Torso
local R15 = {
	{ "RightUpperArm", "RightShoulder", "LeftUpperArm", "LeftShoulder" },
	{ "RightLowerArm", "RightElbow", "LeftLowerArm", "LeftElbow" },
	{ "RightHand", "RightWrist", "LeftHand", "LeftWrist" },
}
local R6 = { { "Torso", "Right Shoulder", "Torso", "Left Shoulder" } }

-- A joint pose seen in a mirror down the middle of the body (X flipped). R15 shoulders, elbows and wrists have
-- unrotated joint frames, so this turns the right arm's pose into the same pose of the left arm. (R6: its shoulders'
-- frames are mirror images about the same axis; not play-tested, the game's avatars are R15.)
local function mirror(cf)
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end

local holders = {} -- [character] = { holding, weight, phase, joints = { { right, left, shoulder } } }

-- Classic rigs join limbs with Motor6Ds; avatars with Roblox's joint upgrade use AnimationConstraints. Both have a
-- Transform the animator writes each frame, and their rig attachments are unrotated, so the same mirror works.
local function isJoint(joint)
	return joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")
end

-- the joints of the arms; also how many there should be (a character still loading may not have them all yet)
local function jointsOf(character)
	local list = {}
	local rig = if character:FindFirstChild("UpperTorso") then R15 else R6
	for index, names in rig do
		local rightPart, leftPart = character:FindFirstChild(names[1]), character:FindFirstChild(names[3])
		local right = rightPart and rightPart:FindFirstChild(names[2])
		local left = leftPart and leftPart:FindFirstChild(names[4])
		if right and left and isJoint(right) and isJoint(left) then
			table.insert(list, { right, left, index == 1 })
		end
	end
	return list, #rig
end

local function isGuns(thing)
	return thing:IsA("Tool") and TWO_HANDED[thing:GetAttribute("WaterTool") or ""] == true
end

local function refresh(character)
	local holding = false
	for _, child in character:GetChildren() do
		if isGuns(child) then
			holding = true
		end
	end
	local state = holders[character]
	if holding and not state then
		state = { holding = true, weight = 0, phase = math.random() * 6, retry = 0, clean = {}, wrote = {} }
		holders[character] = state
	end
	if state then
		state.holding = holding
		if holding then
			-- (2026-12-07) found again on every equip: a tool put in hand while the character is still being built
			-- (the saved tool at spawn) used to keep an incomplete list for good
			state.joints, state.expected = jointsOf(character)
		end
	end
end

-- the animator's pose of a joint: what is on it now, or the last one it wrote if this script's own is still there
local function fresh(state, joint)
	local now, mine = joint.Transform, state.wrote[joint]
	if not mine or not now:FuzzyEq(mine, 1e-5) then
		state.clean[joint] = now
	end
	return state.clean[joint]
end
local function write(state, joint, pose)
	joint.Transform = pose
	state.wrote[joint] = joint.Transform
end

RunService.Stepped:Connect(function(_, dt)
	local camera = workspace.CurrentCamera
	for character, state in holders do
		if not character.Parent then
			holders[character] = nil
			continue
		end
		local goal = if state.holding then 1 else 0
		local step = dt / (if state.holding then RAISE else LOWER)
		-- (2026-12-30, owner: "the dual guns stutter when you are standing still") at the goal it stays there: it used to
		-- drop one step and climb back on every other frame, which shook the left arm and its gun
		state.weight = if goal >= state.weight then math.min(state.weight + step, goal) else math.max(state.weight - step, goal)
		if state.weight <= 0 and not state.holding then
			holders[character] = nil
			continue
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root or (camera and (camera.CFrame.Position - root.Position).Magnitude > DRAW_RANGE) then
			continue
		end
		if #state.joints < state.expected and os.clock() > state.retry then
			state.retry = os.clock() + 0.5 -- arms still loading: look again shortly
			state.joints, state.expected = jointsOf(character)
		end
		local w = state.weight * state.weight * (3 - 2 * state.weight)
		local sway = CFrame.Angles(math.rad(math.sin(os.clock() * 1.6 + state.phase) * BREATHE), 0, 0)
		for _, pair in state.joints do
			local right, left, shoulder = pair[1], pair[2], pair[3]
			if right.Parent and left.Parent then
				-- Roblox animates far-off players on fewer frames; in between, this script's own pose is still on the joint.
				-- The sway starts from the animator's last pose (`clean`), so it is never added twice.
				local pose = fresh(state, right)
				if shoulder and state.holding then
					pose = pose * sway
					write(state, right, pose)
				end
				write(state, left, fresh(state, left):Lerp(mirror(pose), w))
			end
		end
	end
end)

-- ---------- upgrade pulse and completion burst ----------
local function gunsOf(character)
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool or not isGuns(tool) then
		return nil
	end
	local list = {}
	for _, name in { "Handle", "LeftHandle" } do
		local part = tool:FindFirstChild(name, true)
		if part then
			table.insert(list, part)
		end
	end
	return tool, list
end

local function sparkle(position, colorA, colorB, texture, count, speed, size)
	local anchor = Instance.new("Part")
	anchor.Name = "DualGunsFX"
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Position = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(colorA, colorB)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Lifetime = NumberRange.new(0.5, 1.1)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.Acceleration = Vector3.new(0, 2, 0)
	emitter.LightEmission = 0.5
	emitter.Parent = anchor
	anchor.Parent = workspace
	emitter:Emit(count)
	Debris:AddItem(anchor, 1.6)
end

local function ringAround(position, radius, color, seconds)
	local disc = Instance.new("Part")
	disc.Name = "DualGunsRing"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.08, 0.6, 0.6)
	disc.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	disc.Color = color
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.3
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Parent = workspace
	TweenService:Create(disc, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(disc, seconds + 0.1)
end

local function soundAt(position, id, volume, pitch)
	local point = Instance.new("Attachment")
	point.WorldPosition = position
	point.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = pitch
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 70
	sound.SoundGroup = SoundService:FindFirstChild("Effects")
	sound.Parent = point
	sound:Play()
	Debris:AddItem(point, 4)
end

local function glow(tool, seconds)
	local light = Instance.new("Highlight")
	light.Name = "DualGunsGlow"
	light.FillColor = CYAN
	light.FillTransparency = 0.6
	light.OutlineColor = rgb(167, 236, 255)
	light.OutlineTransparency = 0.1
	light.DepthMode = Enum.HighlightDepthMode.Occluded
	light.Parent = tool
	TweenService:Create(light, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		FillTransparency = 1,
		OutlineTransparency = 1,
	}):Play()
	Debris:AddItem(light, seconds + 0.1)
end

local function nearby(position)
	local camera = workspace.CurrentCamera
	return camera and (camera.CFrame.Position - position).Magnitude < 120
end

-- a cyan-and-green pulse round both blasters (round the player when the guns are not in hand)
local function upgradePulse(who)
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not nearby(root.Position) then
		return
	end
	local tool, guns = gunsOf(character)
	local spots = {}
	for _, part in guns or {} do
		table.insert(spots, part.Position + Vector3.new(0, 0.5, 0))
	end
	if #spots == 0 then
		spots = { root.Position }
	end
	for _, at in spots do
		ringAround(at, 2.2, CYAN, 0.5)
		sparkle(at, CYAN, GREEN, SPARKLE_TEXTURE, 10, 4, 0.5)
	end
	if tool then
		glow(tool, 0.6)
	end
	soundAt(root.Position, UPGRADE_SOUND, 0.4, 1.15)
end

-- a brighter green leaf burst with a soft glow, both blasters lit cyan for a moment
local function completionBurst(who)
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local tool = gunsOf(character)
	if not root or not tool or not nearby(root.Position) then
		return
	end
	ringAround(root.Position - Vector3.new(0, 2.5, 0), 7, GREEN, 0.8)
	sparkle(root.Position, rgb(150, 255, 120), GREEN, LEAF_TEXTURE, 24, 10, 0.9)
	sparkle(root.Position + Vector3.new(0, 1, 0), rgb(255, 250, 200), CYAN, SPARKLE_TEXTURE, 12, 5, 0.7)
	glow(tool, 0.9)
	soundAt(root.Position, COMPLETE_SOUND, 0.5, 1)
end

local function watchPlayer(who)
	local function onCharacter(character)
		character.ChildAdded:Connect(function()
			refresh(character)
		end)
		character.ChildRemoved:Connect(function()
			refresh(character)
		end)
		refresh(character)
	end
	who.CharacterAdded:Connect(onCharacter)
	if who.Character then
		onCharacter(who.Character)
	end
	-- the save sets Owns_, Up_ and AreaReward_ when it loads: only changes after that (and a short settle) are news
	local loadedAt = if who:GetAttribute("DataLoaded") == true then 0 else math.huge
	who:GetAttributeChangedSignal("DataLoaded"):Connect(function()
		if who:GetAttribute("DataLoaded") == true then
			loadedAt = os.clock()
		end
	end)
	who.AttributeChanged:Connect(function(name)
		if os.clock() - loadedAt < 3 then
			return
		end
		local value = who:GetAttribute(name)
		local owned = string.match(name, "^Owns_(.+)$")
		local upgraded = string.match(name, "^Up_([^_]+)_")
		if owned and TWO_HANDED[owned] and value == true then
			upgradePulse(who)
		elseif upgraded and TWO_HANDED[upgraded] then
			upgradePulse(who)
		elseif string.sub(name, 1, 11) == "AreaReward_" and value == "ready" then
			completionBurst(who)
		end
	end)
end

Players.PlayerAdded:Connect(watchPlayer)
for _, who in Players:GetPlayers() do
	watchPlayer(who)
end
