-- OutroConfig: the ending cutscene (2026-12-30, owner: "as soon as you reach 100% ... the outro is going to play": the animals
-- come back, the canyon's waterfall and lake fill again, Soalar returns in the sky and thanks the player). Every time and word
-- is here. Who sees it and when: ServerScriptService.Outro.OutroServer. What it shows: OutroScene. Screen, lock and sound:
-- StarterPlayerScripts.Features.OutroClient. Times are seconds from the start; the three sound files are cut to them.
-- It plays on the real map, over the green the player grew.
local Config = {}
local function id(n)
	return "rbxassetid://" .. n
end

Config.Duration = 126
Config.SkipAt = 10 -- (2027-01-01 owner) the Skip button appears (Shared.Intro.SkipButton); a skip counts as seen
Config.Drip = 35.9 -- the first drops at the dry cliff
Config.Burst = 39.8 -- the river comes over the edge
Config.Land = 41.3 -- it reaches the pool
Config.Over = 47.4 -- it runs over the second step
Config.Fill, Config.Full = 48.6, 59 -- the lake rises
Config.Rise = 65.5 -- the light starts to leave the land
Config.Flash = 76 -- the light bursts and he is in it
Config.Wake = 83 -- his sun lights, he opens his eyes
Config.Joy = 115.05 -- his arms go up and the land answers

Config.Subtitles = true
Config.Lines = { -- as they are said. The last value: who says it ("Soalar" is written in gold)
	{ 1.8, 6.2, "The sand is gone. The land is green again." },
	{ 9.3, 12.9, "And one by one, they came home." },
	{ 31.1, 35.6, "But there was one place the green had not yet woken." },
	{ 42.5, 46.3, "And the old river remembered the way." },
	{ 65.6, 69.6, "Then, the whole sky began to glow." },
	{ 86.7, 91.9, "I can feel it. The grass. The water. Every living thing.", "Soalar" },
	{ 92.9, 98.7, "I slept beneath the sand for so long. And you never gave up on me.", "Soalar" },
	{ 99.9, 106.2, "You carried the water, one drop at a time. And you turned the desert green.", "Soalar" },
	{ 107.5, 111.6, "Thank you, my friend. Thank you, from all of us.", "Soalar" },
	{ 112.3, 116.6, "This land is alive again. And so am I!", "Soalar" },
}
Config.Title = "The desert is green again."
Config.Thanks = "Thank you for playing"
Config.TitleAt, Config.TitleEnd = 118.4, 124.6

Config.Music = { id = id("110352854053456"), volume = 0.8 }
Config.Sounds = { id = id("72623644145513"), volume = 0.75 }
Config.Voice = { id = id("137039503778384"), volume = 1.7 }
Config.Leaf = id("79374476539571")
Config.Glow = id("131692756305194") -- the golden light in the sky

-- how open Soalar's mouth is while he speaks: one digit (0 to 9) every 1/20 second from MouthFrom, taken from the recording
Config.MouthFrom, Config.MouthRate = 86, 20
Config.Mouth = "00000000000000002799438883226998665211000553499985433432100000006878898842466642100399458767836765221376554221000000000000000000000000000000289944359951110588885101544448776556731244337886678876542210000000000279799999697348985477521356666543210000000000000000000000000000000000002993499999952476678884244653200003799996449941242332334776543331100000000002687425699996375217875444111266665433321000000000000000000000000000000000000011799863489987622279865765211000000149997226644431377447988646653333310000000000000000000000000019964279999986644444767766777344245544210000000048454899656566565443321100000000000000000000"

-- the server's checks: a finish that comes sooner than this is not believed; no word this long after the start ends it
Config.EarliestFinish = Config.Duration - 1.5
Config.GiveUp = Config.Duration + 90
Config.AfterFireworks = 63 -- seconds between the last green cell and the film: (2027-01-01, owner) the whole minute of fireworks goes first (Shared.Milestones)
Config.Focus = Vector3.new(660, 30, 580) -- what a player's screen must have loaded: the basin and the meadow before it
return Config
