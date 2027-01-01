-- IntroConfig: the first-time story cutscene (2026-12-29, owner's "Intro cutscene" brief; second cut the same day: two
-- followers, his staff, the Prism Scarab, a narrator, whole buildings that become the map's ruins). Every time and word is here.
-- Who plays it and when: ServerScriptService.Intro.IntroServer. What it shows: IntroScene. Screen, lock and sound:
-- StarterPlayerScripts.Features.IntroClient. Times are seconds from the start; the three sound files are cut to them.
local Config = {}
local function id(n)
	return "rbxassetid://" .. n
end

Config.Duration = 88.5
Config.SkipAt = 10 -- (2027-01-01 owner) the Skip button appears (Shared.Intro.SkipButton); a skip counts as seen
Config.Cut = 46 -- the storm's hard cut to black
Config.Back = 48 -- the picture comes back on the dunes
Config.Strike = 15.3 -- his staff wakes the land
Config.Slam = 36.15 -- his staff holds the storm
Config.Break = 43.2 -- his shield breaks
Config.Origin = Vector3.new(0, 600, -14000) -- where each screen builds its own set, far from the map

Config.Subtitles = true
Config.Lines = { -- the narrator's words, as he says them
	{ 1.9, 5.8, "Long ago, this land was green." },
	{ 7.5, 12.6, "The god Soalar walked upon it, and life grew where he stepped." },
	{ 14.5, 18.4, "His strength came from the green itself." },
	{ 21.1, 25.2, "Then, one day, the sky turned dark." },
	{ 30.3, 34.2, "A great sandstorm swept over the land." },
	{ 35.5, 39.2, "Soalar raised his staff, and he held it back!" },
	{ 39.3, 44.6, "But as the green was buried, his power began to fade." },
	{ 49.5, 53.9, "When the storm had passed, Soalar was gone." },
	{ 54.3, 60.0, "Only ruins remained. And two, who would not forget him." },
	{ 61.1, 65.6, "So they planted again. One shoot at a time." },
	{ 66.9, 71.6, "They built a home here, and kept his memory alive." },
	{ 74.9, 79.0, "If the green returns, so will he." },
}
Config.Title = "Bring Soalar back."
Config.TitleAt, Config.TitleEnd = 82.2, 87.0

Config.Music = { id = id("117405571305904"), volume = 0.8 }
Config.Sounds = { id = id("103268736139493"), volume = 0.7 }
Config.Voice = { id = id("90537105849428"), volume = 1.7 }
Config.Leaf = id("79374476539571")

-- the server's checks: a finish that comes sooner than this is not believed; no word this long after the start ends it
Config.EarliestFinish = Config.Duration - 1.5
Config.GiveUp = Config.Duration + 75 -- slow phones get time to build the set
Config.ReadyWait = 0.5 -- seconds between two messages from one player
return Config
