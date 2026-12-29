-- VillagerVoice (2026-11-30, owner: "implement voice lines for shopkeeper"): the Desert Villager speaks his lines aloud on
-- this screen with Roblox text-to-speech (AudioTextToSpeech): an older British man's voice, a little lower and slower.
-- Each line is generated once and kept, so it is not asked for again (Roblox limits how often an experience may ask).
-- Loudness follows the distance to him and the Settings sound volume (SfxVolume); a new line cuts off the last one.
-- If speech cannot be made (offline, the service busy), he simply stays silent: the speech bubble still shows.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local VOICE = "1" -- British male
local PITCH = -2.5 -- semitones: older
local SPEED = 0.92
local RANGE = 40 -- silent beyond this many studs
local LOUD = 1.6

local VillagerVoice = {}
local player = Players.LocalPlayer
local output, cache, current = nil, {}, nil

local function device()
	if not output then
		output = Instance.new("AudioDeviceOutput")
		output.Name = "VillagerVoiceOut"
		output.Parent = SoundService
	end
	return output
end

-- style (optional): { id, pitch, speed }, another speaker's voice (2026-12-28, the Treasure Keeper)
local function voiceFor(text, style)
	local entry = cache[text]
	if entry then
		return entry
	end
	local tts = Instance.new("AudioTextToSpeech")
	tts.Name = "VillagerLine"
	tts.VoiceId = if style then style.id else VOICE
	tts.Pitch = if style then style.pitch else PITCH
	tts.Speed = if style then style.speed else SPEED
	tts.Text = string.sub(text, 1, 300)
	tts.Parent = SoundService
	local wire = Instance.new("Wire")
	wire.SourceInstance = tts
	wire.TargetInstance = device()
	wire.Parent = tts
	entry = { tts = tts, ready = false, failed = false }
	cache[text] = entry
	task.spawn(function()
		local ok, status = pcall(tts.LoadAsync, tts)
		entry.ready = ok and status == Enum.AssetFetchStatus.Success
		entry.failed = not entry.ready
		if entry.failed then
			-- (review) not kept as failed forever: the next time this line is needed it is asked for again
			task.delay(1, function()
				if cache[text] == entry then
					cache[text] = nil
					tts:Destroy()
				end
			end)
		end
	end)
	return entry
end

-- Speaks `text` from `from` (a BasePart: his head). Waits up to a few seconds for a new line to be generated.
local latest = 0
function VillagerVoice.speak(text, from, style)
	local entry = voiceFor(text, style)
	latest += 1
	local mine = latest
	task.spawn(function()
		local started = os.clock()
		while not entry.ready and not entry.failed and os.clock() - started < 4 do
			task.wait(0.1)
		end
		if not entry.ready or mine ~= latest then
			return -- (review) a newer line was asked for while this one was generating: only the newest plays
		end
		-- how far the player stands from him (the camera can be anywhere, e.g. on the title screen)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local distance = if root and from then (root.Position - from.Position).Magnitude else 0
		if distance > RANGE then
			return
		end
		if current and current ~= entry.tts then
			current:Pause()
		end
		local sfx = math.clamp(tonumber(player:GetAttribute("SfxVolume")) or 1, 0, 1)
		local near = 1 - math.clamp((distance - 10) / (RANGE - 10), 0, 1) * 0.85
		entry.tts.Volume = LOUD * sfx * near
		entry.tts.TimePosition = 0
		entry.tts:Play()
		current = entry.tts
	end)
end

-- Starts generating lines ahead of time (a few at once), so the first time they are needed they play at once.
function VillagerVoice.prepare(lines)
	task.spawn(function()
		for _, text in lines do
			voiceFor(text)
			task.wait(0.6)
		end
	end)
end

return VillagerVoice
