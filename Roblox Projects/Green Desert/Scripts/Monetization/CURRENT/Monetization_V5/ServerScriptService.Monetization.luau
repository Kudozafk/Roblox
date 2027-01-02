-- Monetization (2026-11-30): who owns which game pass (Shared.Monetization). Sets Pass_<key> on each player when they
-- join and right after they buy one, so the camel unlocks and the water tools double at once without a rejoin.
-- Clients ask to buy through GameEvents.BuyPass (key); the server opens Roblox's purchase prompt.
-- (2026-12-30) The same remote buys a 15 minute boost (Shared.Monetization.Boosts); ThunderBottles.ProcessReceipt grants it and
-- GameEvents.Boost tells the screen ("bought" / "over").
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Monetization = require(ReplicatedStorage.Shared.Monetization)

local events = ReplicatedStorage:FindFirstChild("GameEvents") or Instance.new("Folder")
events.Name = "GameEvents"
events.Parent = ReplicatedStorage
local buy = events:FindFirstChild("BuyPass") or Instance.new("RemoteEvent")
buy.Name = "BuyPass"
buy.Parent = events

local boostNews = events:FindFirstChild("Boost") or Instance.new("RemoteEvent")
boostNews.Name = "Boost"
boostNews.Parent = events
if not require(ReplicatedStorage.Shared:WaitForChild("GameMode")).isLobby() then
	require(ServerScriptService:WaitForChild("Boosts")).start(function(player, key, text)
		boostNews:FireClient(player, "over", key, text)
	end)
end

local function grant(player, key)
	if player:GetAttribute("Pass_" .. key) == true then
		return
	end
	player:SetAttribute("Pass_" .. key, true)
end

local function check(player)
	for key, pass in Monetization.Passes do
		if pass.id ~= 0 then
			task.spawn(function()
				for attempt = 1, 3 do
					local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
					if ok then
						if owns then
							grant(player, key)
						end
						return
					end
					task.wait(2 * attempt)
				end
			end)
		end
	end
end

Players.PlayerAdded:Connect(check)
for _, player in Players:GetPlayers() do
	check(player)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	for key, pass in Monetization.Passes do
		if pass.id == passId then
			grant(player, key)
		end
	end
end)

local lastAsk = setmetatable({}, { __mode = "k" })
buy.OnServerEvent:Connect(function(player, key)
	local boost = type(key) == "string" and Monetization.Boosts[key]
	if boost then
		if boost.id ~= 0 and os.clock() - (lastAsk[player] or 0) >= 1 then
			lastAsk[player] = os.clock()
			MarketplaceService:PromptProductPurchase(player, boost.id)
		end
		return
	end
	local pass = type(key) == "string" and Monetization.Passes[key]
	if not pass or pass.id == 0 or Monetization.owns(player, key) then
		return
	end
	if os.clock() - (lastAsk[player] or 0) < 1 then
		return
	end
	lastAsk[player] = os.clock()
	MarketplaceService:PromptGamePassPurchase(player, pass.id)
end)
