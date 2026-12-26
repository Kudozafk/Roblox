-- CamelSFX: the camel's sounds (names and ids in CamelConfig.Sounds). One-shots reuse a small pool on the camel; sounds
-- at a spot in the world get their own short-lived point.
local SoundService = game:GetService("SoundService")
local Config = require(script.Parent.CamelConfig)

local CamelSFX = {}

local function setup(sound, def)
	sound.SoundId = def[1][math.random(#def[1])]
	sound.Volume = def[2] * Config.SOUND_VOLUME
	sound.PlaybackSpeed = def[3] + (def[4] - def[3]) * math.random()
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = def[5]
	sound.SoundGroup = SoundService:FindFirstChild("Effects")
end

-- a pool of sounds in `parent` (the camel's mouth or reservoir point)
function CamelSFX.pool(parent, size)
	local pool = { next = 1 }
	for i = 1, size do
		local s = Instance.new("Sound")
		s.Name = "CamelSound" .. i
		s.Parent = parent
		pool[i] = s
	end
	return pool
end
function CamelSFX.play(pool, name, volume, pitch)
	local def = Config.Sounds[name]
	local s = pool[pool.next]
	pool.next = pool.next % #pool + 1
	setup(s, def)
	s.Volume *= volume or 1
	s.PlaybackSpeed *= pitch or 1
	s.TimePosition = 0
	s:Play()
	return s
end
function CamelSFX.at(position, name, volume)
	local def = Config.Sounds[name]
	local point = Instance.new("Attachment")
	point.WorldPosition = position
	point.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	setup(s, def)
	s.Volume *= volume or 1
	s.Parent = point
	s:Play()
	task.delay(4, point.Destroy, point)
end
function CamelSFX.loop(parent, name)
	local s = Instance.new("Sound")
	s.Name = name
	setup(s, Config.Sounds[name])
	s.Looped = true
	s.Parent = parent
	return s
end
return CamelSFX
