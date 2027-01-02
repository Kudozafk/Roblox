-- LobbyFireworks (2027-01-02, owner: "for new years ... fireworks every 2 minutes for 30 seconds" at night in the lobby): draws each show
-- the server starts (Lobby.Care, Workspace attribute LobbyShow = the server time it ends). The plan of a show comes from that
-- number, so everybody in the lobby sees the same rockets at the same time. The rockets themselves: Shared.World.Fireworks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
if not require(Shared:WaitForChild("GameMode")).isLobby() then return end -- lobby servers only
local Fireworks = require(Shared:WaitForChild("World"):WaitForChild("Fireworks"))

local CENTRE = Vector3.new(0, 470, 20000) -- rockets start under the island's edge, out of sight
local SHOW = 30
local STYLES = { "Peony", "Willow", "Ring", "Comet", "Crackle", "Peony", "Willow" }
local COLOURS = { "Sun", "Oasis", "Leaf", "Bloom", "Ember", "Dusk" }
local GAP = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 1.5 else 0.95 -- phones draw fewer

-- angle 0 is straight ahead from the start (north, over the springs)
local function rocket(rng, angle, big)
	local far = rng:NextNumber(255, 330)
	local ground = CENTRE + Vector3.new(math.sin(angle) * far, 0, -math.cos(angle) * far)
	local style = STYLES[rng:NextInteger(1, #STYLES)]
	Fireworks.launch(ground, rng:NextNumber(165, 245), style, if style == "Willow" then "Sun" else COLOURS[rng:NextInteger(1, #COLOURS)], rng:NextNumber(1.2, 1.55) * big)
end

local last = 0
local function show()
	local ends = workspace:GetAttribute("LobbyShow")
	if type(ends) ~= "number" or ends == last then
		return
	end
	last = ends
	local rng = Random.new(math.floor(ends))
	local t, opening = 0, true
	while t < SHOW and workspace:GetAttribute("LobbyShow") == ends do
		local finale = t > SHOW - 6
		local angle = if rng:NextNumber() < 0.6 then rng:NextNumber(-0.9, 0.9) else rng:NextNumber(0.9, math.pi * 2 - 0.9)
		local late = workspace:GetServerTimeNow() - (ends - SHOW + t)
		if late < 0 then
			task.wait(-late)
		end
		if late < 2 then -- somebody who joins in the middle of a show skips what has been
			if opening then -- three at once over the springs
				for k = -1, 1 do
					rocket(rng, k * 0.45, 1.25)
				end
			else
				rocket(rng, angle, if finale then 1.3 else 1)
			end
		end
		opening = false
		t += GAP * (if finale then 0.5 else 1) * rng:NextNumber(0.75, 1.25)
	end
end
workspace:GetAttributeChangedSignal("LobbyShow"):Connect(show)
task.spawn(show)
