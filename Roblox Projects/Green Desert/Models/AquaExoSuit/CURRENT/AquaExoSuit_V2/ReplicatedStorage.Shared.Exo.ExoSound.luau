-- ExoSound (2027-01-01): the suit's sounds (ExoConfig.Hits is one file, a slot for each). All of them were made for it.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage.Shared.Exo.ExoConfig)

local Sound = {}
local function group()
	return SoundService:FindFirstChild("Effects")
end

-- at: a part, an attachment, a place, or nil (heard by this player alone, everywhere)
function Sound.play(name, at, loud, speed, from)
	local clip = Config.Clips[name]
	if not clip then
		return nil
	end
	local parent = at
	if typeof(at) == "Vector3" then
		parent = Instance.new("Attachment")
		parent.Position = at
		parent.Parent = workspace.Terrain
		Debris:AddItem(parent, clip[2] + 2)
	end
	local sound = Instance.new("Sound")
	sound.Name = "Exo" .. name
	sound.SoundId = clip[3] or Config.Hits
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(clip[1] + (from or 0), clip[1] + clip[2])
	sound.Volume = (Config.Volume[name] or 0.6) * (loud or 1)
	sound.PlaybackSpeed = speed or 1
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 26, 420
	sound.SoundGroup = group()
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, clip[2] / (speed or 1) + 1.5)
	return sound
end

function Sound.loop(name, parent, near)
	local sound = Instance.new("Sound")
	sound.Name = "Exo" .. name
	sound.SoundId = Config.Loops[name]
	sound.Looped = true
	sound.Volume = 0
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance, sound.RollOffMaxDistance = near or 14, 260
	sound.SoundGroup = group()
	sound.Parent = parent
	return sound
end
-- follows a wanted volume; it only plays while it can be heard
function Sound.to(sound, volume, dt, quick)
	local now = sound.Volume + (volume - sound.Volume) * math.min(1, dt * (quick or 8))
	sound.Volume = now
	if now > 0.004 and not sound.Playing then
		sound:Play()
	elseif now <= 0.004 and volume <= 0 and sound.Playing then
		sound:Stop()
	end
end

return Sound
