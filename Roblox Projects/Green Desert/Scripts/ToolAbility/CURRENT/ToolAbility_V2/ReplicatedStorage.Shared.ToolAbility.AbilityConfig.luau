-- AbilityConfig (2027-01-01, owner's boards "Terraformer" and "Dual Water Pistols"): every number, colour and sound of the two
-- guns' second ability, and the colours that show how much water a tool or a drone has left.
--   Terraformer: HYDRO BEAM. Hold to charge (the player steps back and braces, the light around dims), let go for one huge blast
--     that runs along the ground and turns it green. Dual Water Guns: WATER DASH. A burst of about 15 studs; semi-pressurised
--     bullets fly out of both guns all round and water what is near.
-- The server decides everything (ServerScriptService.ToolAbility.AbilityServer). All balance values are TBD: tune here.
local function id(n)
	return "rbxassetid://" .. n
end
local rgb = Color3.fromRGB

local A = {}
A.Key, A.Pad = Enum.KeyCode.Q, Enum.KeyCode.ButtonL2 -- on touch screens: the round BEAM / DASH button

A.Beam = {
	ToolId = "Terraformer", Name = "Hydro Beam", Touch = "BEAM",
	ChargeTime = 1.6, -- seconds to a full charge
	MinCharge = 0.35, -- share of it; let go earlier and nothing happens (no water is spent)
	MaxHold = 9, -- a charge held longer is dropped
	Range = { 42, 92 }, -- studs the beam reaches: just enough charge, full charge (the normal blast reaches 45)
	Radius = { 6.5, 9.5 }, -- half the width of the green it leaves; the tool's Power upgrade widens it
	EndRadius = 1.45, -- the last patch, where it bursts, times Radius
	Spacing = 6.5, -- studs between the patches along its way
	Water = { 10, 22 }, -- what it costs (a normal blast costs 5)
	Growth = 4, -- water each bush or sapling on its way gets
	Cooldown = 6, -- seconds (the Speed upgrade shortens it like the tool's own)
	FireDelay = 0.06, FireTime = 1.3, -- seconds from letting go to the beam, and how long it roars
	Travel = 0.75, -- seconds it takes to run from the player's feet to the far end
	Recoil = 17, -- studs/s the player is pushed back at first
	DimRange = 75, -- studs round the player where the light dims
}
A.Dash = {
	ToolId = "DualWaterGuns", Name = "Water Dash", Touch = "DASH",
	Distance = 15, Time = 0.27, -- studs, seconds
	Water = 7, MinWater = 2, -- (one shot costs 1)
	Cooldown = 3,
	Bullets = 14, Near = 7, Far = 13, -- how many, and how far from the dash they land
	BulletRadius = 2.5, TrailRadius = 3, -- studs each bullet and the dash's own trail turn green (times the Power upgrade)
	Growth = 1,
}

-- ---------- how full it is ----------
-- (owner's "Visual States": Ready, Low Water at 25% or less, Out of Water at 0%) water, web (the light in it), glow (lamps), glass
A.LowShare = 0.25
A.States = {
	Ready = { water = rgb(16, 112, 236), web = rgb(150, 226, 255), glow = rgb(60, 196, 255), glass = rgb(190, 232, 255) },
	Low = { water = rgb(244, 150, 6), web = rgb(255, 232, 140), glow = rgb(255, 196, 44), glass = rgb(255, 232, 180) },
	Out = { water = rgb(206, 14, 20), web = rgb(255, 140, 130), glow = rgb(255, 48, 44), glass = rgb(255, 104, 98) },
}
function A.stateOf(share)
	return if share <= 0.001 then "Out" elseif share <= A.LowShare + 0.001 then "Low" else "Ready"
end

-- ---------- looks ----------
A.Colors = { white = rgb(236, 252, 255), bright = rgb(150, 236, 255), cyan = rgb(70, 206, 255), blue = rgb(18, 120, 255), deep = rgb(8, 64, 190), leaf = rgb(96, 232, 70) }
A.Textures = { Web = id(75824026625257), Streaks = id(109938813749675), Foam = id(72192155152807), Ring = id(86633944426057), Glow = id(85572975361478), Spark = id(73587266126525), Leaf = id(113126461860557) }
A.DRAW_RANGE = 320

-- ---------- sounds: made for these two; `spare` plays while one is still in Roblox's review ----------
A.Sounds = { -- { id, volume, heard from, up to, spare }
	Charge = { id(127123056110911), 0.75, 10, 130, id(126112286697957) },
	Blast = { id(92619589745851), 1.1, 22, 260, id(110702065542946) },
	Dash = { id(134546482234001), 0.65, 9, 110, id(110702065542946) },
	Drop = { id(121533858594670), 0.32, 7, 70, id(9125703162) },
	Refill = { id(113135313664508), 0.55, 8, 80, id(131596044264554) },
}
function A.abilityOf(toolId)
	return if toolId == A.Beam.ToolId then A.Beam elseif toolId == A.Dash.ToolId then A.Dash else nil
end

-- the sound itself, or its spare when Roblox does not let this game play it (yet)
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local known = {}
function A.preload()
	for _, s in A.Sounds do
		if known[s[1]] == nil then
			known[s[1]] = false
			task.spawn(function()
				local probe = Instance.new("Sound")
				probe.SoundId = s[1]
				pcall(function()
					ContentProvider:PreloadAsync({ probe }, function(_, status)
						known[s[1]] = status == Enum.AssetFetchStatus.Success
					end)
				end)
				probe:Destroy()
			end)
		end
	end
end
function A.sound(name, at, pitch, volume)
	local s = A.Sounds[name]
	local holder = at
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.WorldPosition = at
		holder.Parent = workspace.Terrain
	end
	local sound = Instance.new("Sound")
	sound.Name = "Ability" .. name
	sound.SoundId = if known[s[1]] then s[1] else s[5]
	sound.Volume, sound.PlaybackSpeed = s[2] * (volume or 1), pitch or 1
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, s[3], s[4]
	sound.SoundGroup = SoundService:FindFirstChild("Effects")
	sound.Parent = holder
	sound:Play()
	task.delay(4, function()
		sound:Destroy()
		if holder ~= at then
			holder:Destroy()
		end
	end)
	return sound
end

return A
