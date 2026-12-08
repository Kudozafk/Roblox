local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Clips = require(script.Parent.Clips)
local Config = require(script.Parent.Config)

local FADE = 0.1
local DEFAULT_SWING = 0.5
local MOVING = 4
local ROOT_SHARE = 0.5
local JOINTS = {
	RightArm = { "Right Shoulder", "RightShoulder" },
	LeftArm = { "Left Shoulder", "LeftShoulder" },
	RightElbow = { "RightElbow" },
	LeftElbow = { "LeftElbow" },
	Waist = { "Waist", "RootJoint" },
	Neck = { "Neck" },
}
local FOLDS = { RightElbow = "RightArm", LeftElbow = "LeftArm" }
local EASES = {
	Linear = function(a)
		return a
	end,
	Sine = function(a)
		return 1 - math.cos(a * math.pi / 2)
	end,
	Quad = function(a)
		return a * a
	end,
}
local DIRECTIONS = {
	In = function(ease, a)
		return ease(a)
	end,
	Out = function(ease, a)
		return 1 - ease(1 - a)
	end,
	InOut = function(ease, a)
		return if a < 0.5 then ease(2 * a) / 2 else 1 - ease(2 - 2 * a) / 2
	end,
}

local Pose = {}
local swung = {}
local tracks = {}
local states = setmetatable({}, { __mode = "k" })
local rigs = setmetatable({}, { __mode = "k" })

local function checkKey(name, index, key, length, last)
	local at = `Items clips: {name} key {index}`
	if type(key.time) ~= "number" or key.time < last or key.time > length then
		error(`{at} needs a time from the key before it to the clip's length {length}`, 0)
	end
	if (key.ease ~= nil and not EASES[key.ease]) or (key.direction ~= nil and not DIRECTIONS[key.direction]) then
		error(`{at} has an ease that is not Linear, Sine or Quad, or a direction that is not In, Out or InOut`, 0)
	end
	for _, joints in { key.joints, key.r6 or {} } do
		for joint, value in joints do
			if not JOINTS[joint] or typeof(value) ~= "CFrame" then
				error(`{at}: {joint} must be RightArm, LeftArm, RightElbow, LeftElbow, Waist or Neck, with a CFrame`, 0)
			end
		end
	end
end

local function addKey(tracks, key, joints)
	for joint, value in joints do
		tracks[joint] = tracks[joint] or {}
		table.insert(tracks[joint], { time = key.time, value = value, ease = EASES[key.ease or "Linear"], direction = DIRECTIONS[key.direction or "In"] })
	end
end

local function compile(name, clip)
	local compiled, last = { all = {}, r6 = {} }, 0
	for index, key in clip.keys do
		checkKey(name, index, key, clip.length, last)
		last = key.time
		addKey(compiled.all, key, key.joints)
		addKey(compiled.r6, key, key.r6 or {})
	end
	return compiled
end

for name, clip in Clips do
	tracks[name] = compile(name, clip)
end

for _, kind in Config.Nodes do
	for name in kind.tools or {} do
		local item = Config.Items[name]
		swung[name] = item ~= nil and item.tool == true and item.use == nil
	end
end

local function sampleTrack(track, t)
	if t <= track[1].time then
		return track[1].value
	end
	for index = 1, #track - 1 do
		local from, to = track[index], track[index + 1]
		if t < to.time then
			return from.value:Lerp(to.value, from.direction(from.ease, (t - from.time) / (to.time - from.time)))
		end
	end
	return track[#track].value
end


local function jointNamed(character, names)
	for _, name in names do
		local joint = character:FindFirstChild(name, true)
		if joint and joint:IsA("Motor6D") then
			return joint
		end
	end
	return nil
end

local function rigOf(character)
	local rig = rigs[character]
	if not rig or not (rig.RightArm and rig.RightArm.Parent) then
		rig = {}
		for logical, names in JOINTS do
			rig[logical] = jointNamed(character, names)
		end
		rigs[character] = rig
	end
	return rig
end

local function folded(rig, pose)
	for elbow, arm in FOLDS do
		if pose[elbow] and not rig[elbow] then
			pose[arm] = (pose[arm] or CFrame.identity) * CFrame.identity:Lerp(pose[elbow], 0.5)
			pose[elbow] = nil
		end
	end
	return pose
end

local function sample(rig, name, t, wrap)
	local clip = Clips[name]
	t = if wrap then t % clip.length else math.clamp(t, 0, clip.length)
	local pose = {}
	for joint, track in tracks[name].all do
		pose[joint] = sampleTrack(track, t)
	end
	folded(rig, pose)
	for joint, track in if rig.RightElbow then {} else tracks[name].r6 do
		pose[joint] = sampleTrack(track, t)
	end
	return pose
end

local function toJoint(joint, value)
	local rest = (joint:GetAttribute("MeleeRest") or joint.C0).Rotation
	local share = if joint.Name == "RootJoint" then ROOT_SHARE else 1
	return rest:Inverse() * CFrame.identity:Lerp(value, share) * rest
end

local function write(state, rig, layers)
	local wrote = {}
	for logical, joint in rig do
		local value = nil
		for _, layer in layers do
			local wanted = layer.pose[logical]
			if wanted and layer.weight > 0 then
				local base = state.written[joint]
				value = value or (if base == joint.Transform then CFrame.identity else joint.Transform)
				value = value:Lerp(toJoint(joint, wanted), layer.weight)
			end
		end
		if value then
			joint.Transform = value
			wrote[joint] = value
		end
	end
	for joint, value in state.written do
		if not wrote[joint] and joint.Transform == value then
			joint.Transform = CFrame.identity
		end
	end
	state.written = wrote
end

local function envelope(now, started, ends, fade)
	return math.clamp(math.min((now - started) / fade, (ends - now) / fade), 0, 1)
end

local function held(character)
	local tool = character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("Item")
	if not id or not Config.Items[id] then
		return nil, nil
	end
	return tool, if swung[id] then "Hold" else "Carry"
end

local function moving(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > MOVING
end

local function layersOf(character, rig, state, now, dt)
	local tool, hold = held(character)
	state.holdName = hold or state.holdName
	state.hold = math.clamp(state.hold + (if hold then dt else -dt) / FADE, 0, 1)
	local layers = {}
	if state.holdName and state.hold > 0 then
		table.insert(layers, { pose = sample(rig, state.holdName, 0, false), weight = state.hold })
	end
	local loop = state.loop
	if loop and loop.ends > now + FADE and moving(character) and now - loop.started > FADE then
		loop.ends = now + FADE
	end
	if loop and now < loop.ends then
		table.insert(layers, { pose = sample(rig, loop.name, now - loop.started, true), weight = envelope(now, loop.started, loop.ends, FADE) })
	end
	local shot = state.shot
	if shot and shot.tool and tool ~= shot.tool and shot.tool.Parent and not shot.cut then
		shot.cut, shot.ends = true, math.min(shot.ends, now + shot.fade)
	end
	if shot and now < shot.ends then
		table.insert(layers, { pose = sample(rig, shot.name, (now - shot.started) / shot.scale, Clips[shot.name].loop == true), weight = envelope(now, shot.started, shot.ends, shot.fade) })
	end
	state.loop = if loop and now < loop.ends then loop else nil
	state.shot = if shot and now < shot.ends then shot else nil
	return layers
end

local function stateOf(character)
	local state = states[character]
	if not state then
		state = { hold = 0, holdName = nil, loop = nil, shot = nil, written = {} }
		states[character] = state
	end
	return state
end

local function step(character, now, dt)
	local state = states[character]
	if not state and not held(character) then
		return
	end
	state = state or stateOf(character)
	local rig = rigOf(character)
	local layers = layersOf(character, rig, state, now, dt)
	write(state, rig, layers)
	if #layers == 0 and next(state.written) == nil then
		states[character] = nil
	end
end

function Pose.swings(id)
	return swung[id] == true
end

function Pose.play(character, name, scale, tool)
	local now = os.clock()
	local seconds = Clips[name].length * scale
	stateOf(character).shot = { name = name, started = now, ends = now + seconds, scale = scale, fade = math.min(FADE, seconds / 4), tool = tool, cut = false }
end

function Pose.chop(character, id)
	local scale = math.min(1, (Config.Items[id].swing or DEFAULT_SWING) / DEFAULT_SWING)
	Pose.play(character, "Chop", scale, character:FindFirstChildOfClass("Tool"))
end

function Pose.loop(character, name, seconds)
	local now = os.clock()
	stateOf(character).loop = { name = name, started = now, ends = if seconds then now + seconds else math.huge }
end

function Pose.stop(character, name)
	local state = states[character]
	local loop = state and state.loop
	if loop and loop.name == name then
		loop.ends = math.min(loop.ends, os.clock() + FADE)
	end
end

function Pose.start()
	RunService.Stepped:Connect(function(_, dt)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			if player.Character then
				step(player.Character, now, dt)
			end
		end
	end)
end

return Pose
