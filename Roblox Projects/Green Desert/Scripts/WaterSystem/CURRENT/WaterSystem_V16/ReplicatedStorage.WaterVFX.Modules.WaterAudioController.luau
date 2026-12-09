-- WaterAudioController (2026-12-06): every water sound, on each screen, in five independent layers (settings in
-- WaterEmitterConfig.Audio):
--   Emission  the tool's own sound at its nozzle          Audio.emission(profile, position, sourceKey)
--   Travel    a soft airy rush while water is in the air  Audio.travel(position, seconds, sourceKey)
--   Impact    the splash at contact (light/medium/heavy) Audio.impact(profile, position, strength, sourceKey)
--   Settle    drips and trickles as it settles          Audio.settle(position, strength, sourceKey)
--   Growth    leafy rustle + a soft chime, only when ground turns green   Audio.growth(position, amount, mine)
-- Sounds are spatial (an Attachment in the world), go through SoundService.Effects (the Settings volume), never play
-- the same variation twice in a row, get a small pitch change each time, and duck when one source keeps playing
-- (holding the sprayer does not hammer the same splash at full volume).
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.WaterVFX.Modules.WaterEmitterConfig)
local A = Config.Audio

local Audio = {}
local effects = SoundService:FindFirstChild("Effects")
local lastVariant = {} -- [bank key] = index played last
local lastPlay = {} -- [layer .. source] = time
local recent = {} -- [layer .. source] = { times }

local function pick(key, ids)
	if #ids == 1 then
		return ids[1]
	end
	local index
	repeat
		index = math.random(1, #ids)
	until index ~= lastVariant[key]
	lastVariant[key] = index
	return ids[index]
end

-- how loud the next play of this layer from this source may be (1 = full), and whether it may play at all
local function gate(layerName, source)
	local layer = A.Layers[layerName]
	local key = layerName .. ":" .. tostring(source or "")
	local now = os.clock()
	if now - (lastPlay[key] or -1e9) < layer.cooldown then
		return nil
	end
	lastPlay[key] = now
	local list = recent[key] or {}
	local kept = {}
	for _, t in list do
		if now - t < A.duckWindow then
			table.insert(kept, t)
		end
	end
	table.insert(kept, now)
	recent[key] = kept
	return math.max(layer.duckFloor, 1 - layer.duck * (#kept - 1))
end

local function play(layerName, soundId, position, volume, pitch, seconds)
	local layer = A.Layers[layerName]
	local point = Instance.new("Attachment")
	point.Name = "WaterSound_" .. layerName
	point.WorldPosition = position
	point.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = volume * layer.volume
	sound.PlaybackSpeed = pitch * (1 + (math.random() * 2 - 1) * layer.pitchRandom)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = layer.rolloff[1]
	sound.RollOffMaxDistance = layer.rolloff[2]
	sound.SoundGroup = effects or SoundService:FindFirstChild("Effects")
	sound.Parent = point
	sound:Play()
	local life = seconds or 4
	sound.Ended:Once(function()
		point:Destroy()
	end)
	if seconds then
		task.delay(seconds, function()
			if sound.Parent then
				TweenService:Create(sound, TweenInfo.new(0.18), { Volume = 0 }):Play()
			end
		end)
		life = seconds + 0.3
	end
	Debris:AddItem(point, life)
	return sound
end

function Audio.emission(profile, position, source)
	local e = profile.emission
	local duck = gate("Emission", source)
	if not duck or not e then
		return
	end
	play("Emission", pick("emission:" .. tostring(e), e.ids), position, e.volume * duck, e.pitch, e.seconds)
end

function Audio.travel(position, seconds, source)
	local duck = gate("Travel", source)
	if not duck then
		return
	end
	local b = A.Banks.travel
	play("Travel", pick("travel", b.ids), position, b.volume * duck, b.pitch, math.min(seconds + 0.15, b.seconds))
end

function Audio.impact(profile, position, strength, source)
	local duck = gate("Impact", source)
	if not duck then
		return
	end
	local bankName = profile.impactBank or "medium"
	local b = A.Banks[bankName]
	strength = strength or 1
	-- a stronger hit is a little louder and lower
	local volume = b.volume * (profile.soundIntensity or 1) * math.clamp(0.75 + 0.25 * strength, 0.6, 1.3) * duck
	play("Impact", pick(bankName, b.ids), position, volume, b.pitch * (1.08 - 0.08 * strength), b.seconds)
end

function Audio.settle(position, strength, source)
	local duck = gate("Settle", source)
	if not duck then
		return
	end
	local b = A.Banks.settle
	play("Settle", pick("settle", b.ids), position, b.volume * math.clamp(0.5 + 0.5 * (strength or 1), 0.4, 1.2) * duck, b.pitch, b.seconds)
end

-- only when the server says ground turned green (never before contact)
function Audio.growth(position, amount, mine)
	local duck = gate("Growth", "all")
	if not duck then
		return
	end
	local b = A.Banks.growth
	local loud = math.clamp(0.55 + math.log(1 + (amount or 1)) * 0.25, 0.55, 1.3) * (if mine then 1 else 0.6) * duck
	play("Growth", pick("growth", b.ids), position + Vector3.new(0, 1, 0), b.volume * loud, b.pitch * (0.92 + math.random() * 0.2))
	if mine and (amount or 0) >= 3 then
		local c = A.Banks.growthChime
		play("Growth", c.ids[1], position + Vector3.new(0, 1, 0), c.volume * duck, c.pitch, 1.4)
	end
end

return Audio
