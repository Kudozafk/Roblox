-- Monetization (2026-11-30): who owns which game pass (Shared.Monetization). Sets Pass_<key> on each player when they
-- join and right after they buy one, so the camel unlocks and the water tools double at once without a rejoin.
-- Clients ask to buy through GameEvents.BuyPass (key); the server opens Roblox's purchase prompt.
-- (2026-12-30) The same remote buys a 15 minute boost (Shared.Monetization.Boosts); ThunderBottles.ProcessReceipt grants it and
-- GameEvents.Boost tells the screen ("bought" / "over" / "no": why a pack is not for this player now).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Monetization = require(ReplicatedStorage.Shared.Monetization)
local Packs = require(ServerScriptService:WaitForChild("Packs")) -- (2027-01-02) the Starter Pack, the Water Refill, the bundles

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
				for attempt = 1, 10 do
					local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
					if ok then
						if owns then
							grant(player, key)
						end
						return
					end
					task.wait(math.min(2 * attempt, 15))
				end
			end)
		end
	end
end

-- (2027-01-01) The Luck Boost makes rare artifacts likelier. Some countries do not allow paid luck: Roblox says for whom, and only who may
-- buy it sees it (player attribute LuckAllowed, Shared.UI.RobuxShop). No answer means no.
local PolicyService = game:GetService("PolicyService")
local function luck(player)
	for attempt = 1, 6 do
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if not player.Parent then
			return
		end
		if ok and info then
			player:SetAttribute("LuckAllowed", info.ArePaidRandomItemsRestricted ~= true)
			return
		end
		task.wait(3 * attempt)
	end
end

Players.PlayerAdded:Connect(check)
Players.PlayerAdded:Connect(luck)
for _, player in Players:GetPlayers() do
	check(player)
	task.spawn(luck, player)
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
		if key == "Luck" and player:GetAttribute("LuckAllowed") ~= true then
			return
		end
		if boost.id ~= 0 and os.clock() - (lastAsk[player] or 0) >= 1 then
			lastAsk[player] = os.clock()
			MarketplaceService:PromptProductPurchase(player, boost.id)
		end
		return
	end
	local pack = type(key) == "string" and Monetization.Packs[key]
	if pack then
		if os.clock() - (lastAsk[player] or 0) >= 1 then
			lastAsk[player] = os.clock()
			local why = Packs.refusal(player, key)
			if why then
				boostNews:FireClient(player, "no", key, why)
			else
				MarketplaceService:PromptProductPurchase(player, pack.id)
			end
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
