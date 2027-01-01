-- FindConfig (2027-01-01, owner's board "Digging Artifact - Find Animations" and its prompt): every number of the scene that plays
-- when somebody digs up an artifact, for each rarity. Features.ArtifactClient starts it, FindStage plays it, FindFx draws it,
-- FindCard is the nameplate. What was found and how rare it is the server decided long before (ServerScriptService.Artifacts).
--
-- Places are { front, side, up } in studs from the finder's feet: front = towards the hole (4.3 studs away), side = the camera's side.
-- seconds   the scene; then the controls come back         reveal   from here a press skips the rest
-- clip      the celebration (FindClips, made in Blender)    calm     what the body does with Reduced effects on (no hops, no flips)
-- card, hold  when the nameplate comes, and how long it stays after the scene
-- path      where the artifact goes, one part after another: { from, to (seconds), kind, settings }
--             rise    { up, back }        out of the hole to this height (back: shoots past it and settles)
--             hover   { bob }             stays
--             move    { to, arc }         to a place
--             orbit   { loops, radius, up, wave }   round the finder, then back in front
--             spiral  { loops, up }       round and up until it is over the finder's head
--             every part can have turns: whole turns about itself (the first one from: how far it is turned already); together a
--             whole number, so its face looks at the camera in the end
-- camera    keys { t, angle, distance, height, look, aim, fov }: angle 0 looks the finder in the face, aim 0 = the hole, 1 = the finder
-- sky       { hour, seconds }: on the finder's screen the day sinks to this hour while the ground trembles, and comes back after
-- fill      { colour, brightness } of the light that goes with the camera at night, so the finder is seen
-- deep      main, second and third as strong as light itself needs them (ribbons, glyphs, cracks)
-- gaze      keys { t, how much the finder's head follows the artifact }
-- cues      { t, what, ... }: the functions of FindStage's CUES
local function id(n)
	return "rbxassetid://" .. n
end
local rgb = Color3.fromRGB

local F = {}
F.Images = { Paper = id("81327492822710"), Streaks = id("109938813749675"), Glow = id("85572975361478"), Ring = id("86633944426057"), Star = "rbxasset://textures/particles/sparkles_main.dds", Smoke = "rbxasset://textures/particles/smoke_main.dds" }
F.CardSound = { id("80185541349109"), 0.5 }
F.Spares = { Find = id("121497919818731") }
F.DRAW_RANGE = 220 -- studs: a find farther away than this is not drawn for the others
F.Witness = { seconds = 3.4, up = 3.4 } -- what everybody else sees: the artifact rises over its hole and turns, one small burst

-- How much is drawn: the player's "Discovery scenes" setting (attribute FindEffects, 0.25 - 1) times this for the device's graphics
-- level (WaterEmitterConfig.quality). trails: ribbons behind the artifact. lights: lamps at once.
F.Quality = { HIGH = { share = 1, trails = 3, lights = 2 }, MEDIUM = { share = 0.6, trails = 2, lights = 1 }, LOW = { share = 0.35, trails = 1, lights = 1 } }

local PARTY = { rgb(255, 92, 92), rgb(255, 206, 70), rgb(96, 220, 110), rgb(80, 180, 255), rgb(206, 120, 255), rgb(255, 255, 255) }
local GOLDS = { rgb(255, 214, 92), rgb(255, 176, 40), rgb(255, 244, 200), rgb(255, 120, 60) }
local DREAM = { rgb(178, 92, 255), rgb(84, 226, 255), rgb(255, 206, 92), rgb(255, 255, 255), rgb(255, 120, 220) }

F.Rarity = {
	-- 1.5 s: it pushes out of the sand, one soft glint; a small nod
	Common = {
		main = rgb(226, 228, 232), second = rgb(222, 190, 140), glow = rgb(255, 240, 214), ink = rgb(236, 232, 224), deep = { rgb(200, 190, 170), rgb(220, 200, 160) },
		seconds = 1.5, reveal = 0.7, clip = "FindCommon", calm = "FindCommon", card = 0.85, hold = 2.4, enter = "slide", size = 1.1, hole = 0.62,
		sound = { id("129262290981111"), 0.7 }, frame = id("122984395865971"),
		path = { { 0.06, 0.62, "rise", up = 2.0, from = 0.6, turns = 0.35 }, { 0.62, 1.5, "hover", bob = 0.05, turns = 0.05 } },
		camera = { { 0, 62, 11, 4.2, 2.2, 0.45, 60 }, { 0.5, 40, 10.2, 3.5, 2.3, 0.45, 58 }, { 1.5, 34, 10.4, 3.0, 1.5, 0.45, 57 } },
		gaze = { { 0, 0.4 }, { 1.0, 0.4 }, { 1.3, 0 } },
		cues = { { 0, "hole" }, { 0.02, "dust", 14 }, { 0.05, "clods", 6, 9 }, { 0.3, "dust", 6 }, { 0.55, "glint", 2.6 }, { 0.58, "sparks", 5, 5 } },
	},
	-- 2.5 s: up through a green swirl, two flashes; a fist pump and a bounce
	Uncommon = {
		main = rgb(84, 236, 122), second = rgb(190, 255, 150), glow = rgb(70, 230, 120), ink = rgb(170, 255, 180), deep = { rgb(24, 200, 70), rgb(16, 190, 130) },
		seconds = 2.5, reveal = 1.1, clip = "FindUncommon", calm = "FindCommon", card = 1.5, hold = 2.6, enter = "pop", size = 1.25, hole = 0.64,
		sound = { id("118075417104671"), 0.75 }, frame = id("117386814743880"),
		path = { { 0.12, 0.9, "rise", up = 3.1, turns = 1 }, { 0.9, 2.5, "hover", bob = 0.14, turns = 0 } },
		camera = { { 0, 62, 11.5, 4.4, 2.4, 0.45, 60 }, { 0.7, 42, 11.4, 3.2, 3.2, 0.5, 58 }, { 1.2, 38, 11.2, 2.8, 3.4, 0.55, 60 }, { 2.5, 32, 11.8, 2.6, 1.9, 0.55, 58 } },
		gaze = { { 0, 0.5 }, { 0.5, 0.9 }, { 0.9, 0.5 }, { 1.05, 0 } },
		cues = {
			{ 0, "hole" }, { 0.04, "dust", 16 }, { 0.05, "clods", 9, 11 }, { 0.1, "swirl", 1.15 }, { 0.15, "ring", 9, 0.7 }, { 0.3, "lamp", 11, 0.9 },
			{ 0.88, "glint", 3.6 }, { 0.88, "blink" }, { 1.10, "glint", 4.4 }, { 1.10, "blink" }, { 1.12, "ring", 11, 0.7 }, { 1.76, "sparks", 26, 13 }, { 1.76, "ring", 13, 0.8 },
		},
	},
	-- 3.5 s: springs up with one clean turn inside a broken ring of blue light; two steps and a whole turn with raised arms
	Rare = {
		main = rgb(74, 178, 255), second = rgb(180, 236, 255), glow = rgb(50, 150, 255), ink = rgb(160, 218, 255), deep = { rgb(16, 104, 255), rgb(40, 186, 255) },
		seconds = 3.5, reveal = 1.2, clip = "FindRare", calm = "FindCommon", card = 2.45, hold = 2.8, enter = "unfold", size = 1.25, hole = 0.66,
		sound = { id("81009017101664"), 0.85 }, frame = id("84189794744884"),
		path = { { 0.28, 0.82, "rise", up = 4.3, back = 1.9, turns = 0 }, { 0.82, 1.15, "hover", bob = 0.1, turns = 0.35 }, { 1.15, 1.75, "move", to = { 2.6, 3.5, 4.5 }, turns = 0.65 }, { 1.75, 2.3, "hover", bob = 0.1, turns = 0 }, { 2.3, 3.5, "hover", bob = 0.14, turns = 0 } },
		camera = { { 0, 62, 11.5, 4.4, 2.2, 0.4, 60 }, { 0.35, 54, 11, 2.6, 2.4, 0.4, 58 }, { 0.9, 36, 13, 2.3, 4.0, 0.5, 62 }, { 1.6, 24, 14, 2.8, 3.6, 0.7, 60 }, { 2.4, 16, 13.4, 2.6, 3.4, 0.75, 60 }, { 3.5, 10, 13.6, 2.6, 2.0, 0.75, 58 } },
		gaze = { { 0, 0.5 }, { 0.4, 1 }, { 1.0, 0.8 }, { 1.25, 0 }, { 2.9, 0 }, { 3.2, 0.5 } },
		cues = {
			{ 0, "hole" }, { 0.02, "dust", 14 }, { 0, "grade", 0.5, -0.05, rgb(206, 226, 255) }, { 0.1, "ring", 7, 0.5 }, { 0.28, "clods", 14, 16 }, { 0.28, "dust", 16 }, { 0.3, "pillar", 2.6, 0.9, 22 }, { 0.3, "trail", true }, { 0.3, "lamp", 13, 1 },
			{ 0.34, "shake", 0.25, 0.3 }, { 0.5, "halo", 2.9 }, { 0.82, "glint", 4 }, { 1.0, "ring", 12, 0.8 }, { 1.0, "trail", false }, { 2.34, "flash", 0.35 }, { 2.34, "wave", 24 }, { 2.34, "glint", 6 }, { 2.36, "sparks", 40, 18 }, { 2.36, "confetti", 22, 17 },
		},
	},
	-- 5 s: the ground cracks with gold, it circles the finder twice, freezes in a spotlight; footwork, two hops, a flip
	Legendary = {
		main = rgb(255, 200, 60), second = rgb(255, 244, 190), glow = rgb(255, 170, 30), ink = rgb(255, 224, 130), deep = { rgb(255, 104, 0), rgb(255, 160, 16) }, confetti = GOLDS,
		seconds = 5, reveal = 2.15, clip = "FindLegendary", calm = "FindCommon", card = 4.2, hold = 3.4, enter = "stamp", size = 1.35, hole = 0.68, duck = 0.25, bars = true, sky = { 18.35, 0.6 }, fill = { rgb(255, 226, 180), 0.55 },
		sound = { id("136239935930775"), 0.95 }, frame = id("136688109021394"),
		path = { { 0.46, 0.64, "rise", up = 3.4, turns = 1 }, { 0.64, 2.06, "orbit", loops = 2, radius = 4.4, up = 4.9, wave = 0.5, turns = 2 }, { 2.06, 2.3, "move", to = { 2.6, 3.7, 4.9 }, turns = 0 }, { 2.3, 5, "hover", bob = 0.12, turns = 0 } },
		camera = {
			{ 0, 62, 11, 3.2, 1.4, 0.25, 58 }, { 0.45, 50, 9.6, 1.9, 1.5, 0.3, 54 }, { 0.75, 36, 15.5, 3.6, 3.8, 0.85, 64 }, { 1.4, 22, 17, 4.6, 3.8, 1, 64 }, { 2.0, 12, 16, 3.4, 4.0, 1, 62 }, { 2.3, 6, 14, 1.9, 4.0, 0.95, 60 },
			{ 3.2, -4, 14.4, 2.4, 3.6, 0.95, 60 }, { 4.1, -8, 16, 2.0, 3.6, 0.95, 62 }, { 5, -4, 15, 2.2, 1.9, 0.95, 58 },
		},
		gaze = { { 0, 0.6 }, { 0.5, 0.3 }, { 0.8, 1 }, { 2.1, 1 }, { 2.35, 0 } },
		cues = {
			{ 0, "hole" }, { 0, "grade", 0.5, -0.08, rgb(255, 232, 196) }, { 0, "cracks", 9, 0.45 }, { 0, "plates", 6, 0.45 }, { 0, "shake", 0.4, 0.5 }, { 0.05, "dust", 10 }, { 0.17, "dust", 10 }, { 0.26, "dust", 12 }, { 0.1, "pillar", 2.2, 0.5, 26 },
			{ 0.46, "flash", 0.5 }, { 0.46, "clods", 22, 21 }, { 0.48, "dust", 20 }, { 0.48, "shake", 0.6, 0.45 }, { 0.48, "wave", 18 }, { 0.5, "trail", true }, { 0.5, "lamp", 16, 0.95 }, { 0.5, "aura" },
			{ 2.15, "flash", 0.55 }, { 2.15, "wave", 34 }, { 2.15, "trail", false }, { 2.2, "spotlight", 6, 2.7 }, { 2.15, "halo", 2.6 }, { 2.15, "glint", 8 }, { 2.16, "sparks", 50, 22 }, { 2.16, "shake", 0.5, 0.35 }, { 2.16, "confetti", 60, 22 },
			{ 3.3, "ring", 10, 0.6 }, { 3.62, "ring", 10, 0.6 }, { 3.95, "ring", 12, 0.7 }, { 4.56, "flash", 0.3 }, { 4.56, "wave", 26 }, { 4.56, "dust", 16 }, { 4.58, "shake", 0.45, 0.3 }, { 4.58, "confetti", 50, 24 },
		},
	},
	-- 11.4 s: see the board's "Full Animation Timeline". 0-1 the ground trembles; 1-2 a dark shape bursts free and hangs among still dust;
	-- 2-4 two orbits; 4-5.5 spirals up over the finder's head, rings of glyphs below; 5.5-7 a beam comes down, the shape clears;
	-- 7.05 the reveal; five hops and three flips; 8.5 it settles beside the finder and the nameplate says it is theirs
	OneOfAKind = {
		main = rgb(190, 104, 255), second = rgb(110, 232, 255), glow = rgb(150, 80, 255), ink = rgb(226, 180, 255), third = rgb(255, 206, 92), deep = { rgb(132, 36, 255), rgb(16, 190, 255), rgb(255, 158, 26) }, confetti = DREAM,
		seconds = 11.4, reveal = 7.1, clip = "FindOneOfAKind", calm = "FindCommon", card = 8.6, hold = 4.5, enter = "bloom", size = 1.55, hole = 0.7, duck = 0.06, bars = true, sky = { 19.6, 1.0 }, fill = { rgb(216, 206, 255), 1.2 }, silhouette = { 5.5, 7.0 },
		sound = { id("94670299602217"), 1.05 }, frame = id("87166840245723"),
		path = {
			{ 1.03, 1.5, "rise", up = 4.6, back = 1.2, turns = 1 }, { 1.5, 2.0, "hover", bob = 0.1, turns = 1 }, { 2.0, 4.0, "orbit", loops = 2, radius = 5.2, up = 4.6, wave = 0.9, turns = 3 },
			{ 4.0, 5.5, "spiral", loops = 1.5, up = 10.2, turns = 2 }, { 5.5, 7.0, "hover", bob = 0.12, turns = 1 }, { 7.0, 8.5, "hover", bob = 0.2, turns = 0 }, { 8.5, 9.9, "move", to = { 1.6, 4.3, 5.2 }, arc = 1, turns = 1 }, { 9.9, 11.4, "hover", bob = 0.16, turns = 0 },
		},
		camera = {
			{ 0, 62, 11, 3.0, 1.3, 0.25, 58 }, { 0.95, 52, 8.8, 1.5, 1.2, 0.2, 50 }, { 1.25, 44, 14, 2.4, 3.6, 0.5, 64 }, { 2.0, 34, 15, 3.0, 4.0, 0.7, 60 }, { 3.0, 14, 19, 5.6, 3.9, 1, 62 }, { 4.0, -4, 19, 5.0, 4.4, 1, 62 }, { 4.8, -12, 19, 6.4, 5.2, 1, 66 },
			{ 5.75, -12, 16.5, 1.6, 7.0, 1, 66 }, { 6.95, -4, 13.6, 1.1, 7.6, 1, 60 }, { 7.25, -2, 20, 2.6, 6.2, 1, 68 }, { 8.4, 6, 19.5, 2.8, 5.9, 1, 66 }, { 9.6, 9, 18.4, 2.6, 3.5, 1, 64 }, { 10.6, 7, 18, 2.4, 3.3, 1, 64 }, { 11.4, 4, 16, 2.6, 2.1, 0.95, 58 },
		},
		gaze = { { 0, 0.5 }, { 1.0, 0.2 }, { 1.6, 0.9 }, { 2.0, 1 }, { 4.0, 1 }, { 4.6, 0.5 }, { 5.4, 0.15 }, { 7.0, 0.15 }, { 7.1, 0 } },
		cues = {
			{ 0, "hole" }, { 0, "grade", 0.9, -0.05, rgb(226, 216, 255) }, { 0, "cracks", 11, 0.95 }, { 0, "plates", 8, 0.95 }, { 0.05, "shake", 0.35, 1.0 }, { 0.2, "dust", 6 }, { 0.42, "dust", 8 }, { 0.55, "dust", 8 }, { 0.68, "dust", 8 }, { 0.88, "dust", 10 }, { 0.3, "pillar", 1.6, 0.75, 30 },
			{ 1.03, "flash", 0.6 }, { 1.03, "burst", 26, 20 }, { 1.03, "dust", 26 }, { 1.03, "wave", 24 }, { 1.03, "shake", 0.9, 0.5 }, { 1.05, "lamp", 18, 1.15 }, { 1.15, "suspend", 0.95 }, { 1.2, "halo", 2.7 },
			{ 1.95, "trail", true }, { 2.0, "sparks", 16, 12 }, { 2.5, "ring", 16, 0.8 }, { 3.0, "sparks", 12, 12 }, { 3.5, "ring", 16, 0.8 },
			{ 4.0, "glyphs" }, { 4.2, "sparks", 12, 10 }, { 4.9, "ring", 14, 0.9 }, { 5.5, "trail", false }, { 5.5, "glint", 5 }, { 5.55, "sky", 5.6 }, { 5.7, "ring", 9, 1.1 }, { 6.3, "ring", 9, 0.9 }, { 6.75, "ring", 9, 0.6 }, { 6.0, "gather", 1.0 }, { 6.5, "shake", 0.2, 0.5 },
			{ 7.05, "flash", 0.9 }, { 7.05, "shake", 1.1, 0.6 }, { 7.05, "wave", 60 }, { 7.05, "grade", 0.5, 0.22, rgb(244, 232, 255) }, { 8.6, "grade", 1.2, 0.04, rgb(244, 234, 255) }, { 7.05, "aura" }, { 7.05, "glint", 14 }, { 7.06, "sparks", 90, 30 }, { 7.06, "confetti", 150, 30 }, { 7.06, "bloom" }, { 7.2, "wave", 40 }, { 7.35, "wave", 30 },
			{ 7.5, "confetti", 50, 24 }, { 8.28, "confetti", 60, 26 }, { 8.58, "ring", 12, 0.7 }, { 9.0, "confetti", 40, 24 }, { 9.84, "ring", 12, 0.7 }, { 10.2, "confetti", 50, 26 }, { 10.94, "flash", 0.35 }, { 10.94, "wave", 34 }, { 10.94, "dust", 18 }, { 10.95, "confetti", 70, 28 }, { 10.95, "shake", 0.5, 0.35 },
		},
	},
}
F.Party = PARTY
-- with Reduced effects on: nobody hops, nothing circles, the camera stands still, no flashes; the same order and sounds in less time
F.Calm = { Common = 1.5, Uncommon = 2.5, Rare = 3, Legendary = 4, OneOfAKind = 5 }

return F
