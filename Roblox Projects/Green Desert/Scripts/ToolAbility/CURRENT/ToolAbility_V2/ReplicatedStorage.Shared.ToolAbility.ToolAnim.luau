-- ToolAnim (2027-01-01): plays the guns' Blender animations (ToolAbility.Clips, baked from GunAnims.blend) as joint turns.
--   play(userId, clip)   puts a player into a clip on this screen; clips that end go on to the next one (NEXT) or to nothing
--   now(userId)          the clip they are in and for how long, or nil
--   sample(clip, t, out) out[joint name] = CFrame turn, out.move = how far the hips move (studs, on a body of the usual size)
-- Features.ToolPoser writes them onto the characters.
local Clips = require(script.Parent:WaitForChild("Clips"))
local ToolAnim = {}
local JOINTS, FPS = Clips.joints, Clips.fps
local WIDTH = #JOINTS * 3 + 3

local LOOKUP = {}
do
	local s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		LOOKUP[string.byte(s, i)] = i - 1
	end
	LOOKUP[string.byte("=")] = 0
end
local function decode(text)
	local n = #text
	local out, at = buffer.create(n // 4 * 3), 0
	for i = 1, n, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local v = LOOKUP[a] * 262144 + LOOKUP[b] * 4096 + LOOKUP[c] * 64 + LOOKUP[d]
		buffer.writeu8(out, at, v // 65536)
		buffer.writeu8(out, at + 1, v // 256 % 256)
		buffer.writeu8(out, at + 2, v % 256)
		at += 3
	end
	return out
end
local function turn(x, y, z)
	local v = Vector3.new(x, y, z)
	local a = v.Magnitude
	return if a < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(v / a, a)
end
local function load(clip)
	local bytes, at = decode(clip.data), 0
	local function read()
		local v = buffer.readi16(bytes, at) / 10000
		at += 2
		return v
	end
	clip.rows = table.create(clip.frames)
	for f = 1, clip.frames do
		local row = {}
		for _, name in JOINTS do
			local x, y, z = read(), read(), read()
			row[name] = turn(x, y, z)
		end
		local x, y, z = read(), read(), read()
		row.move = Vector3.new(x, y, z)
		clip.rows[f] = row
	end
	clip.data = nil
end

ToolAnim.Clips = Clips.clips
function ToolAnim.sample(name, t, out)
	local clip = Clips.clips[name]
	if not clip.rows then
		load(clip)
	end
	t = if clip.loop then t % clip.seconds else math.clamp(t, 0, clip.seconds)
	local x = t * FPS
	local i = math.clamp(math.floor(x) + 1, 1, clip.frames - 1)
	local a, b, k = clip.rows[i], clip.rows[i + 1], math.clamp(x - (i - 1), 0, 1)
	for _, joint in JOINTS do
		out[joint] = a[joint]:Lerp(b[joint], k)
	end
	out.move = a.move:Lerp(b.move, k)
	return out
end

local NEXT = { BeamCharge = "BeamFull", BeamFire = "BeamRecover", Dash = "DashEnd" }
local playing = {} -- [UserId] = { clip, started }
function ToolAnim.play(userId, clip)
	playing[userId] = if clip then { clip = clip, started = os.clock() } else nil
end
function ToolAnim.now(userId)
	local p = playing[userId]
	while p do
		local clip = Clips.clips[p.clip]
		local t = os.clock() - p.started
		if clip.loop or t < clip.seconds then
			return p.clip, t
		end
		local after = NEXT[p.clip]
		p = if after then { clip = after, started = p.started + clip.seconds } else nil
		playing[userId] = p
	end
	return nil
end
function ToolAnim.stop(userId, ...)
	local p = playing[userId]
	if p and (select("#", ...) == 0 or table.find({ ... }, p.clip)) then
		playing[userId] = nil
	end
end

return ToolAnim
