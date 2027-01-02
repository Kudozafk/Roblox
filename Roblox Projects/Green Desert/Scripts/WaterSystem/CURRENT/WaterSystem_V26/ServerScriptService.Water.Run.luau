-- Starts the water system: the remotes, the water tools, the water sources (and hidden springs), the growth,
-- the areas and the restoration, the tool models and the shop.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Areas = require(script.Parent.Areas)
local Codes = require(script.Parent.Codes)
local Growth = require(script.Parent.Growth)
local Leaderboard = require(script.Parent.Leaderboard)
local PlayerData = require(script.Parent.PlayerData)
local Progress = require(script.Parent.Progress)
local Restore = require(script.Parent.Restore)
local Sources = require(script.Parent.Sources)
local Springs = require(script.Parent.Springs)
local Shop = require(script.Parent.Shop)
local Tagging = require(script.Parent.Tagging)
local ToolModels = require(script.Parent.ToolModels)
local Tools = require(script.Parent.Tools)
local Use = require(script.Parent.Use)

local events = ReplicatedStorage:FindFirstChild("WaterEvents")
if not events then
	events = Instance.new("Folder")
	events.Name = "WaterEvents"
	events.Parent = ReplicatedStorage
end

local function remote(name)
	local found = events:FindFirstChild(name)
	if not found then
		found = Instance.new("RemoteEvent")
		found.Name = name
		found.Parent = events
	end
	return found
end

-- Use: client to server, "I used this tool aiming here". Feedback: server to one client, a short notice.
-- Effect: server to every client, the droplets of a spray or a pour.
-- Shop: client to server, buy / equip / upgrade a water tool.
local useRemote = remote("Use")
remote("Feedback")
remote("Effect")
-- Impact (2026-12-06): server to every client, water reached the ground and this many cells turned green
-- (WaterGrowthBridge; growth, coins and the growth sound follow it, never before contact)
remote("Impact")
local shopRemote = remote("Shop")
-- Cells: server to screens, restored cells for each screen's grass (GroundDecor); screen to server, "sync" once.
remote("Cells")
-- Claim: client to server, ("area", id) claims an area's reward in the journal (Areas checks it).
local claimRemote = remote("Claim")
-- Refill: client to server, "fill my water tools here" (Sources checks the player is at water).
local refillRemote = remote("Refill")
-- (2026-12-15) StaffCharge: client to server, the Magic Water Staff's charged spell ("start" / "release" / "cancel",
-- tool, aim, feet; Use.charge checks it all). Seal: server to every client, what to draw for it.
local chargeRemote = remote("StaffCharge")
remote("Seal")
local waterEvents = {
	Feedback = events.Feedback,
	Effect = events.Effect,
	Impact = events.Impact,
	Cells = events.Cells,
	Seal = events.Seal,
}

Use.init(waterEvents)
Sources.init(waterEvents)

useRemote.OnServerEvent:Connect(Use.handle)
-- at most 12 charge messages a second per player (a hold is three)
local chargeRate = setmetatable({}, { __mode = "k" })
chargeRemote.OnServerEvent:Connect(function(player, phase, tool, aim, feet)
	local now = os.clock()
	local r = chargeRate[player]
	if not r or now - r.t > 1 then
		r = { t = now, n = 0 }
		chargeRate[player] = r
	end
	r.n += 1
	if r.n > 12 then
		return
	end
	Use.charge(player, phase, tool, aim, feet)
end)

Tagging.start()
ToolModels.start()
Tools.start()
Shop.start(waterEvents, shopRemote)
Sources.start(refillRemote)
Springs.start(waterEvents)
Growth.start()
Areas.start(waterEvents, claimRemote)
Restore.start(waterEvents)
Progress.start()
PlayerData.start(waterEvents)
require(script.Parent.Parent:WaitForChild("Milestones")).start(PlayerData, Restore) -- (2027-01-01) the rewards at 15, 25, 35, 50, 75 and 100%
Leaderboard.start()
Codes.start()
