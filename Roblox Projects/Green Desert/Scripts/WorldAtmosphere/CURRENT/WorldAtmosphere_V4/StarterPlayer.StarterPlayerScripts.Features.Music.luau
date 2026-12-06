-- Music (2026-11-30): soothing background music. The calm tracks (WorldConfig.Music.Calm) play shuffled with a quiet
-- gap between them. When a sandstorm rolls in (Workspace attribute Weather = "Sandstorm") the calm track fades out and
-- pauses, and a tense storm track fades in; when the storm passes, the storm track fades out and the calm track picks
-- up where it stopped. Volume: the Settings slider (LocalPlayer attribute MusicVolume) through the SoundGroup "Music".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local WorldConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("World"):WaitForChild("WorldConfig"))
local M = WorldConfig.Music
local player = Players.LocalPlayer

local group = SoundService:FindFirstChild("Music") or Instance.new("SoundGroup")
group.Name = "Music"
group.Parent = SoundService
local function syncVolume()
	group.Volume = math.clamp(tonumber(player:GetAttribute("MusicVolume")) or M.DefaultVolume, 0, 1)
end
player:GetAttributeChangedSignal("MusicVolume"):Connect(syncVolume)
syncVolume()

local function track(name, volume)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundGroup = group
	s.Volume = 0
	s:SetAttribute("Full", volume)
	s.Parent = SoundService
	return s
end
local calm = track("MusicCalm", M.CalmVolume)
local storm = track("MusicStorm", M.StormVolume)
storm.Looped = false

local function fade(sound, to, seconds)
	local tween = TweenService:Create(sound, TweenInfo.new(seconds or M.FadeSeconds, Enum.EasingStyle.Sine), { Volume = to })
	tween:Play()
	return tween
end

local function shuffled(list)
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = math.random(i)
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

local stormy = false
local function isStorm()
	return workspace:GetAttribute("Weather") == "Sandstorm"
end

-- the calm playlist: one track, a quiet gap, the next; it waits while a storm is on
task.spawn(function()
	local queue = {}
	local lastId
	while true do
		if #queue == 0 then
			queue = shuffled(M.Calm)
			if queue[1] == lastId and #queue > 1 then
				queue[1], queue[#queue] = queue[#queue], queue[1]
			end
		end
		lastId = table.remove(queue, 1)
		while stormy do
			task.wait(1)
		end
		calm.SoundId = lastId
		calm.TimePosition = 0
		calm.Volume = 0
		calm:Play()
		fade(calm, calm:GetAttribute("Full"))
		-- until the track ends (paused while a storm is on)
		local started = os.clock()
		repeat
			task.wait(0.5)
			local length = calm.TimeLength
			local ending = length > 0 and calm.TimePosition >= length - M.FadeSeconds - 0.2
			if ending and calm.IsPlaying then
				fade(calm, 0)
				task.wait(M.FadeSeconds)
				calm:Stop()
				break
			end
			-- a track that never loads is skipped
			if not calm.IsLoaded and os.clock() - started > 15 then
				calm:Stop()
				break
			end
			-- (review) a track that ran out by itself (a hitch skipped the fade window) also ends the wait
			if calm.IsLoaded and not calm.IsPlaying and not calm.IsPaused and not stormy and os.clock() - started > 2 then
				break
			end
		until false
		local gap = math.random(M.Gap[1], M.Gap[2])
		local waited = 0
		while waited < gap or stormy do
			task.wait(1)
			waited += 1
		end
	end
end)

-- the storm: the calm music steps aside for a tense track, and comes back after
local stormQueue = {}
local function nextStormTrack()
	if #stormQueue == 0 then
		stormQueue = shuffled(M.Storm)
	end
	storm.SoundId = table.remove(stormQueue, 1)
	storm.TimePosition = 0
	storm.Volume = 0
	storm:Play()
	fade(storm, storm:GetAttribute("Full"), M.FadeSeconds * 0.7)
end
storm.Ended:Connect(function()
	if stormy then
		nextStormTrack()
	end
end)

local function onWeather()
	local now = isStorm()
	if now == stormy then
		return
	end
	stormy = now
	if stormy then
		if calm.IsPlaying then
			local tween = fade(calm, 0, M.FadeSeconds * 0.6)
			tween.Completed:Once(function()
				if stormy then
					calm:Pause()
				end
			end)
		end
		nextStormTrack()
	else
		local tween = fade(storm, 0, M.FadeSeconds * 1.5)
		tween.Completed:Once(function()
			if not stormy then
				storm:Stop()
			end
		end)
		if calm.IsPlaying then
			-- (review) the storm was over before the calm track had finished fading out: bring it straight back
			fade(calm, calm:GetAttribute("Full"), M.FadeSeconds)
		elseif calm.IsPaused and calm.SoundId ~= "" and calm.TimePosition > 0 then
			task.delay(M.FadeSeconds, function()
				if not stormy then
					calm:Resume()
					fade(calm, calm:GetAttribute("Full"), M.FadeSeconds * 1.5)
				end
			end)
		end
	end
end
workspace:GetAttributeChangedSignal("Weather"):Connect(onWeather)
onWeather()
