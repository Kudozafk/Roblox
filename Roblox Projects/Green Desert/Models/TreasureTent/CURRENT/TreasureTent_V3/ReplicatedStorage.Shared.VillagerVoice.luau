-- VillagerVoice: the Desert Villager and the Treasure Keeper speak their lines aloud on this screen.
-- (2026-12-30, owner: "make the villager voice lines less robotic") Every line is a recording now, made with a neural voice,
-- phrase by phrase, with pauses between them (it was Roblox text-to-speech). Each speaker has one audio file with all their
-- lines in it; LINES says where each one starts and how long it is, by the exact words the speech bubble shows. A line that
-- has no recording yet falls back to text-to-speech, so a new line in the game is never silent: record it and add it here.
-- The voice comes from the speaker's head and follows the Settings sound volume (SfxVolume); a new line cuts off the last one.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local RANGE = 40 -- silent beyond this many studs
local LOUD = 1.5
local AUDIO = { villager = "rbxassetid://92048056509102", keeper = "rbxassetid://113447598064647" }
local LINES = { -- [the words] = { start, length } in seconds
	villager = {
		["Peace, traveler. Have a look at my wares."] = { 0.3, 3.492 },
		["Fill your bottle at the pond, then pour it on the dry sand. A better tool waters more."] = { 4.292, 5.817 },
		["Every drop counts. The more you restore, the more the land gives back."] = { 10.609, 5.14 },
		["This hourglass keeps the sun's time. Day or night, there's always work to do."] = { 16.249, 5.233 },
		["Welcome, welcome! Come closer, see what the oasis has to offer."] = { 21.982, 4.72 },
		["Oh! A restorer! The sands have been waiting for you."] = { 27.202, 4.083 },
		["Back again, friend? The desert grows greener every day."] = { 31.785, 4.195 },
		["A fine choice! May it carry much water."] = { 36.48, 3.651 },
		["Splendid! The dunes won't know what hit them!"] = { 40.631, 3.432 },
		["Stronger already! The desert will thank you."] = { 44.563, 3.575 },
		["Ha! Now that is a proper tool."] = { 48.638, 3.02 },
		["Not enough coins yet, friend. Restore more ground and come back."] = { 52.158, 4.737 },
		["Patience. Every green patch brings a coin."] = { 57.395, 3.806 },
		["Safe travels, restorer."] = { 61.702, 2.32 },
		["Mind the sandstorms out there!"] = { 64.522, 2.147 },
		["Go well. Bring the desert back to life."] = { 67.168, 3.597 },
	},
	keeper = {
		["Welcome to the Treasure Tent! Come in, look around."] = { 0.3, 3.132 },
		["Come in, come in! Every shelf here has a story."] = { 3.932, 2.986 },
		["Oh! What did you dig up? Show me!"] = { 7.418, 2.337 },
		["I see sand on your hands. You found something!"] = { 10.255, 2.963 },
		["Dig up an artifact in the desert and bring it to me. I pay in coins."] = { 13.719, 4.384 },
		["Look for glints in the sand. The rarest ones hide the best."] = { 18.602, 3.578 },
		["The first one of each kind goes on your shelf. Can you find all twelve?"] = { 22.68, 4.212 },
		["A dark shape on the shelf? That one's still out there."] = { 27.392, 3.145 },
		["Beautiful! Here are your coins."] = { 31.036, 2.248 },
		["A fine piece. The desert was hiding it well."] = { 33.785, 3.11 },
		["Ha! I knew you had a good eye."] = { 37.395, 2.062 },
		["A new one! It goes on your shelf right now."] = { 39.957, 2.597 },
		["I've never had one of these. Look at it shine!"] = { 43.054, 2.871 },
		["All twelve! My friend, your collection is complete!"] = { 46.425, 3.374 },
		["Happy digging!"] = { 50.3, 1.02 },
		["Come back when your bag is heavy!"] = { 51.819, 1.77 },
	},
}

local VillagerVoice = {}
local player = Players.LocalPlayer
local voices = {} -- [speaker] = their Sound
local current = nil -- stops whoever speaks now

local function volume()
	return LOUD * math.clamp(tonumber(player:GetAttribute("SfxVolume")) or 1, 0, 1)
end
local function voiceOf(speaker, head)
	local sound = voices[speaker]
	if not sound or not sound.Parent then
		sound = Instance.new("Sound")
		sound.Name = "Voice"
		sound.SoundId = AUDIO[speaker]
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 11, 70
		sound.PlaybackRegionsEnabled = true
		voices[speaker] = sound
	end
	sound.Parent = head or SoundService
	return sound
end
local function recording(text)
	for speaker, lines in LINES do
		if lines[text] then
			return speaker, lines[text]
		end
	end
	return nil
end

-- the fallback for a line without a recording. style (optional): { id, pitch, speed }
local spoken, output = {}, nil
local function textToSpeech(text, from, style)
	local tts = spoken[text]
	if not tts then
		if not output then
			output = Instance.new("AudioDeviceOutput")
			output.Name = "VillagerVoiceOut"
			output.Parent = SoundService
		end
		tts = Instance.new("AudioTextToSpeech")
		tts.Name = "VillagerLine"
		tts.VoiceId, tts.Pitch, tts.Speed = if style then style.id else "1", if style then style.pitch else -2.5, if style then style.speed else 0.92
		tts.Text = string.sub(text, 1, 300)
		tts.Parent = SoundService
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance = tts, output
		wire.Parent = tts
		local ok, status = pcall(tts.LoadAsync, tts)
		if not ok or status ~= Enum.AssetFetchStatus.Success then
			tts:Destroy()
			return nil
		end
		spoken[text] = tts
	end
	tts.Volume, tts.TimePosition = volume(), 0
	tts:Play()
	return function()
		tts:Pause()
	end
end

-- Speaks `text` from `from` (a BasePart: the speaker's head).
local latest = 0
function VillagerVoice.speak(text, from, style)
	latest += 1
	local mine = latest
	-- how far the player stands (the camera can be anywhere, e.g. on the title screen)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and from and (root.Position - from.Position).Magnitude > RANGE then
		return
	end
	if current then
		current()
		current = nil
	end
	local speaker, clip = recording(text)
	if speaker then
		local sound = voiceOf(speaker, from)
		sound:Stop()
		sound.PlaybackRegion = NumberRange.new(clip[1], clip[1] + clip[2])
		sound.PlaybackSpeed = 0.985 + math.random() * 0.03 -- never exactly the same twice
		sound.Volume = volume()
		sound:Play()
		current = function()
			sound:Stop()
		end
		return
	end
	task.spawn(function()
		local stop = textToSpeech(text, from, style)
		if stop and mine == latest then
			current = stop
		elseif stop then
			stop() -- a newer line was asked for while this one was generating
		end
	end)
end

-- Loads the recordings ahead of time, so the first line plays at once.
function VillagerVoice.prepare()
	task.spawn(function()
		local list = {}
		for speaker in AUDIO do
			table.insert(list, voiceOf(speaker, nil))
		end
		ContentProvider:PreloadAsync(list)
	end)
end

return VillagerVoice
