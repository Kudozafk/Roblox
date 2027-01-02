-- GearSound (screens): which sound to play for the gear. Each of the gear's own sounds is tried once; while one does not load
-- (not allowed in this game yet) its spare from GearConfig.Spare, a sound the game already uses, is played instead.
local SoundService = game:GetService("SoundService")

local Gear = require(script.Parent.GearConfig)
local GearSound = {}
local loaded = {} -- [id] = true once it has loaded here

function GearSound.try(id)
	if loaded[id] ~= nil then
		return
	end
	loaded[id] = false
	local probe = Instance.new("Sound")
	probe.Name, probe.SoundId, probe.Volume = "GearProbe", id, 0
	probe.Parent = SoundService
	task.spawn(function()
		for _ = 1, 60 do
			if probe.IsLoaded and probe.TimeLength > 0 then
				loaded[id] = true
				break
			end
			task.wait(0.5)
		end
		probe:Destroy()
	end)
end

function GearSound.pick(id)
	GearSound.try(id)
	return if loaded[id] then id else Gear.Spare[id] or id
end

return GearSound
