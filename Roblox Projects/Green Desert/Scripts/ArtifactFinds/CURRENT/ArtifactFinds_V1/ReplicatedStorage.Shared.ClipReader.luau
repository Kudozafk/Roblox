-- ClipReader (2027-01-01): reads body animations made in Blender (modules of int16 joint turns, such as Artifacts.FindClips).
--   local reader = ClipReader.new(module)
--   reader.sample(clip, t, out)   out[joint name] = CFrame turn, out.move = how far the hips move (studs, on a body of the usual size)
local ClipReader = {}

local LOOKUP = {}
do
	local s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		LOOKUP[string.byte(s, i)] = i - 1
	end
	LOOKUP[string.byte("=")] = 0
end
local function decode(text)
	local out, at = buffer.create(#text // 4 * 3), 0
	for i = 1, #text, 4 do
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

function ClipReader.new(source)
	local joints, fps = source.joints, source.fps
	local reader = { clips = source.clips, joints = joints }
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
			for _, name in joints do
				local x, y, z = read(), read(), read()
				row[name] = turn(x, y, z)
			end
			local x, y, z = read(), read(), read()
			row.move = Vector3.new(x, y, z)
			clip.rows[f] = row
		end
		clip.data = nil
	end
	function reader.load(name) -- ahead of time: the longest takes a few thousandths of a second
		if not source.clips[name].rows then
			load(source.clips[name])
		end
	end
	function reader.sample(name, t, out)
		local clip = source.clips[name]
		reader.load(name)
		t = if clip.loop then t % clip.seconds else math.clamp(t, 0, clip.seconds)
		local x = t * fps
		local i = math.clamp(math.floor(x) + 1, 1, clip.frames - 1)
		local a, b, k = clip.rows[i], clip.rows[i + 1], math.clamp(x - (i - 1), 0, 1)
		for _, joint in joints do
			out[joint] = a[joint]:Lerp(b[joint], k)
		end
		out.move = a.move:Lerp(b.move, k)
		return out
	end
	return reader
end

return ClipReader
