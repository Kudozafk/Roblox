-- AnalyticsRunner: starts the Analytics module's per-player work. Joining and leaving (session length and pours),
-- arming when the save is in (PlayerData sets DataLoaded; until then a loaded number could be mistaken for progress)
-- and the AreaBonus watcher (water capacity progression). Camel rides are logged by CamelRide itself, at the seat.
local Players = game:GetService("Players")

local Analytics = require(script.Parent.Analytics)

local function armWhenLoaded(player)
	if player:GetAttribute("DataLoaded") == true then
		Analytics.arm(player)
		return
	end
	local connection
	connection = player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
		if player:GetAttribute("DataLoaded") == true then
			connection:Disconnect()
			Analytics.arm(player)
		end
	end)
end

local function watch(player)
	-- water capacity: every claimed area reward and found hidden spring raises AreaBonus
	player:GetAttributeChangedSignal("AreaBonus"):Connect(function()
		Analytics.areaBonusChanged(player)
	end)
end

local function onPlayerAdded(player)
	Analytics.onJoin(player)
	armWhenLoaded(player)
	watch(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	Analytics.onLeave(player)
end)

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		Analytics.onLeave(player)
	end
end)
