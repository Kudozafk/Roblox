-- ExoPose (2027-01-01): plays the suit's moves (ExoAnims, made in Blender). A frame is a table: [joint] = the joint's turn (CFrame), and
-- [1] = the hips' offset in studs. Poses are mixed with plain weights.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Exo")
local Anims = require(folder:WaitForChild("ExoAnims"))

local Pose = {}
Pose.Joints = Anims.Joints
local moves = {} -- [name] = { loop, length, rate, frames = { frame, ... } }

local VALUE = {}
for i = 1, 64 do
	VALUE[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1
end
local function bytes(text)
	local pad = if text:sub(-2) == "==" then 2 elseif text:sub(-1) == "=" then 1 else 0
	local out = buffer.create(#text // 4 * 3 - pad)
	local size, at = buffer.len(out), 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local v = VALUE[a] * 262144 + VALUE[b] * 4096 + (VALUE[c] or 0) * 64 + (VALUE[d] or 0)
		buffer.writeu8(out, at, v // 65536)
		if at + 1 < size then
			buffer.writeu8(out, at + 1, v // 256 % 256)
		end
		if at + 2 < size then
			buffer.writeu8(out, at + 2, v % 256)
		end
		at += 3
	end
	return out
end

local function move(name)
	local ready = moves[name]
	if ready then
		return ready
	end
	local def = Anims.Moves[name]
	local data, at = bytes(def.data), 0
	local function three(scale)
		local x, y, z = buffer.readi16(data, at) / scale, buffer.readi16(data, at + 2) / scale, buffer.readi16(data, at + 4) / scale
		at += 6
		return x, y, z
	end
	local frames = table.create(def.frames)
	for f = 1, def.frames do
		local frame = { Vector3.new(three(4096)) }
		for _, joint in Anims.Joints do
			local x, y, z = three(32767)
			frame[joint] = CFrame.new(0, 0, 0, x, y, z, math.sqrt(math.max(0, 1 - x * x - y * y - z * z)))
		end
		frames[f] = frame
	end
	ready = { loop = def.loop, length = def.length, rate = Anims.Rate, frames = frames }
	moves[name] = ready
	return ready
end
Pose.move = move

-- The pose of a move at a time, mixed into `out` with `share` (1: replaces what is there). only: a set of joints, nil = all with the hips.
function Pose.mix(out, name, time, share, only)
	local m = move(name)
	local count = #m.frames
	local f = time * m.rate
	local a, b
	if m.loop then
		f %= count
		a, b = math.floor(f) + 1, math.floor(f) + 2
		if b > count then
			b = 1
		end
	else
		f = math.clamp(f, 0, count - 1)
		a = math.floor(f) + 1
		b = math.min(a + 1, count)
	end
	local k = f % 1
	local A, B = m.frames[a], m.frames[b]
	if not only then
		local offset = A[1]:Lerp(B[1], k)
		out[1] = if out[1] and share < 1 then out[1]:Lerp(offset, share) else offset
	end
	for _, joint in only or Anims.Joints do
		local turn = if k > 0.001 then A[joint]:Lerp(B[joint], k) else A[joint]
		out[joint] = if out[joint] and share < 1 then out[joint]:Lerp(turn, share) else turn
	end
end

Pose.Upper = { "Chest", "Head", "UpperArmL", "UpperArmR", "ForearmL", "ForearmR", "HandL", "HandR" }
Pose.Lower = { "ThighL", "ThighR", "ShinL", "ShinR", "BootL", "BootR" }
return Pose
