-- Sources: where a player can refill their water tools.
-- (2026-11-30, owner: "fix water refill, including the top of the waterfalls") Refilling no longer depends on prompts
-- placed by hand. Any terrain water (the oasis, the spring ponds above the falls, the plunge pools, streams) and any
-- part tagged WaterSource (unless it is a hidden spring not found yet) is a place to refill. The client shows one
-- "Refill" prompt while the player stands at such water and a tool needs it (Features.RefillPrompt); holding it asks
-- the server (WaterEvents.Refill), which checks the player really is at water (Sources.near) before filling.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local Tools = require(script.Parent.Tools)
local Areas = require(script.Parent.Areas)
local Progress = require(script.Parent.Progress)

local Sources = {}
local events
local last = setmetatable({}, { __mode = "k" })
local refillHooks = {} -- (2026-12-15) function(player) after a refill that really filled a tool (Tutorial)

-- (2026-12-30) a tankful given by the Auto Refill pass counts for "refill a tool" too, or its owners could never do those goals
Tools.autoFilled = function(player)
	Progress.add(player, "refills", 1)
end

function Sources.onRefill(hook)
	table.insert(refillHooks, hook)
end

local Refill = require(ReplicatedStorage.Shared.Water.Refill)

function Sources.init(waterEvents)
	events = waterEvents
end

-- (2026-12-25) `done`: the result of a fill that took a while (the Water Jetpack), told when it is full
function Sources.refill(player, done)
	local result = done or Tools.refill(player)
	events.Feedback:FireClient(player, result)
	-- (2026-12-06) a refill that really filled a tool at water counts for the achievements and daily goals
	if result == "refilled" then
		Progress.add(player, "refills", 1)
		for _, hook in refillHooks do
			task.spawn(hook, player)
		end
	end
end

Sources.near = Refill.near

local function onRequest(player)
	local now = os.clock()
	if now - (last[player] or 0) < 0.4 then
		return
	end
	last[player] = now
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	if Sources.near(feet, 4, { character }) then
		Sources.refill(player)
	else
		events.Feedback:FireClient(player, "farWater")
	end
end

function Sources.start(refillRemote)
	-- old hand-placed prompts are no longer used: the one client prompt replaces them
	for _, source in CollectionService:GetTagged(Config.Tags.Source) do
		for _, prompt in source:GetDescendants() do
			if prompt:IsA("ProximityPrompt") and prompt.Name == "RefillPrompt" then
				prompt:Destroy()
			end
		end
	end
	refillRemote.OnServerEvent:Connect(onRequest)
end

return Sources
