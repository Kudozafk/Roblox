-- StaffSFX: the staff's sounds (names, ids and volumes in StaffConfig.Sounds). One-shots at a place in the world come
-- from a small reused pool; loops hang on whatever makes them.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local StaffConfig = require(script.Parent.StaffConfig)

local StaffSFX = {}
local POOL = 18
local pool, nextOne = {}, 0

local function dress(sound, name, volume, pitch)
	local def = StaffConfig.Sounds[name]
	sound.SoundId = def[1][math.random(#def[1])]
	sound.Volume = def[2] * StaffConfig.SOUND_VOLUME * (volume or 1)
	sound.PlaybackSpeed = (def[3] + (def[4] - def[3]) * math.random()) * (pitch or 1)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance, sound.RollOffMaxDistance = def[5], def[6]
	sound.SoundGroup = SoundService:FindFirstChild("Effects")
end

function StaffSFX.at(position, name, volume, pitch)
	nextOne = nextOne % POOL + 1
	local s = pool[nextOne]
	if not s or not s.point.Parent then
		s = { point = Instance.new("Attachment"), sound = Instance.new("Sound") }
		s.point.Name = "StaffSound"
		s.sound.Parent = s.point
		s.point.Parent = workspace.Terrain
		pool[nextOne] = s
	end
	s.point.WorldPosition = position
	dress(s.sound, name, volume, pitch)
	s.sound.TimePosition = 0
	s.sound:Play()
	return s.sound
end

-- a sound on a part or attachment, removed when it ends
function StaffSFX.on(parent, name, volume, pitch)
	local sound = Instance.new("Sound")
	sound.Name = "Staff_" .. name
	dress(sound, name, volume, pitch)
	sound.Parent = parent
	sound:Play()
	Debris:AddItem(sound, 3)
	return sound
end

function StaffSFX.loop(parent, name, fadeIn)
	local sound = Instance.new("Sound")
	sound.Name = "Staff_" .. name
	dress(sound, name)
	sound.Looped = true
	sound.Parent = parent
	if fadeIn then
		local full = sound.Volume
		sound.Volume = 0
		TweenService:Create(sound, TweenInfo.new(fadeIn), { Volume = full }):Play()
	end
	sound:Play()
	return sound
end

function StaffSFX.stop(sound, fade)
	if sound and sound.Parent then
		TweenService:Create(sound, TweenInfo.new(fade or 0.2), { Volume = 0 }):Play()
		Debris:AddItem(sound, (fade or 0.2) + 0.05)
	end
end

-- loads the sounds before the first cast, so the first one is not silent
function StaffSFX.preload()
	local list = {}
	for _, def in StaffConfig.Sounds do
		for _, id in def[1] do
			local s = Instance.new("Sound")
			s.SoundId = id
			table.insert(list, s)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	for _, s in list do
		s:Destroy()
	end
end

return StaffSFX
