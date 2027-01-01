-- Analytics: server-authoritative AnalyticsService events for Green. One central module, small hooks at the
-- server sites where progress really happens (Water.*, Kits.Items.Loot, ThunderBottles); nothing here trusts the
-- client, and no event fires twice for the same thing in one session.
--   Onboarding funnel (new players only, the same rule FirstSteps uses: no Watering Can and under 100 pours saved):
--     1 Joined  2 First Pour  3 First Refill  4 First Coins  5 First Tool
--   AreaReward funnel (funnel session = the area's id, so earn and claim line up; repeats in a session are ignored):
--     1 Earned  2 Claimed
--   Economy (the currency is Gold, the player attribute Coins; Water is a resource, not a currency):
--     sources: restore, area rewards, hidden springs, codes  sinks: tools, upgrades, loot containers
--   Custom: WaterCapacityUp (AreaBonus grew), CamelRide, ThunderBottleReleased, SessionSeconds, SessionPours
local AnalyticsService = game:GetService("AnalyticsService")

local Analytics = {}

local CURRENCY = "Gold"
local AREA_FUNNEL = "AreaReward"
local FIRST_TOOL = "WateringCan"
local SKIP_POURS = 100 -- a player with this many pours saved already knows the loop (FirstSteps' rule)

local sessions = {} -- [player] = { joinedAt, armed, pours, areas, fired = { [step] = true }, lastBonus }

local function ftueActive(player)
	return player:GetAttribute("Owns_" .. FIRST_TOOL) ~= true
		and (tonumber(player:GetAttribute("StatPours")) or 0) < SKIP_POURS
end

local flushPours -- (below, with the economy)

local function once(session, step)
	if session.fired[step] then
		return false
	end
	session.fired[step] = true
	return true
end

local function sessionOf(player)
	return sessions[player]
end

-- ---------- sessions ----------

function Analytics.onJoin(player)
	if sessions[player] then
		return
	end
	sessions[player] = { joinedAt = os.clock(), fired = {} }
end

-- The save is in (PlayerData sets DataLoaded): snapshot the loaded numbers, and count the player in the onboarding
-- funnel if they are still learning the loop.
function Analytics.arm(player)
	local session = sessionOf(player)
	if not session or session.armed then
		return
	end
	session.armed = true
	session.pours = tonumber(player:GetAttribute("StatPours")) or 0
	session.areas = tonumber(player:GetAttribute("StatAreas")) or 0
	session.lastBonus = tonumber(player:GetAttribute("AreaBonus")) or 0
	if ftueActive(player) and once(session, "Joined") then
		AnalyticsService:LogOnboardingFunnelStepEvent(player, 1, "Joined")
	end
end

function Analytics.onLeave(player)
	local session = sessions[player]
	sessions[player] = nil
	if not session or not player.Parent then
		return
	end
	flushPours(player, session)
	AnalyticsService:LogCustomEvent(player, "SessionSeconds", os.clock() - session.joinedAt)
	if session.armed then
		local pours = (tonumber(player:GetAttribute("StatPours")) or 0) - session.pours
		if pours > 0 then
			AnalyticsService:LogCustomEvent(player, "SessionPours", pours)
		end
	end
end

-- ---------- onboarding funnel ----------

-- Areas.bump: the first pour ever (StatPours reaches 1; a loaded save can never look like this).
function Analytics.firstPour(player)
	local session = sessionOf(player)
	if session and ftueActive(player) and once(session, "FirstPour") then
		AnalyticsService:LogOnboardingFunnelStepEvent(player, 2, "First Pour")
	end
end

-- Tools.refill: the first refill of a player still learning the loop.
function Analytics.firstRefill(player)
	local session = sessionOf(player)
	if session and ftueActive(player) and once(session, "FirstRefill") then
		AnalyticsService:LogOnboardingFunnelStepEvent(player, 3, "First Refill")
	end
end

-- Analytics.earn: the first coins ever (the whole balance came from this one earn).
local function firstCoins(player)
	local session = sessionOf(player)
	if session and ftueActive(player) and once(session, "FirstCoins") then
		AnalyticsService:LogOnboardingFunnelStepEvent(player, 4, "First Coins")
	end
end

-- Shop.buy: the first tool a player ever owns (their first Owns_ attribute).
function Analytics.firstTool(player)
	local session = sessionOf(player)
	if session and once(session, "FirstTool") then
		AnalyticsService:LogOnboardingFunnelStepEvent(player, 5, "First Tool")
	end
end

-- ---------- economy ----------

-- (2027-01-01) Coins from pouring come several times a second, and Roblox silently drops events past 120 + 20 per player a
-- minute, so they are added up and sent as one event every POUR_SECONDS, before a purchase and on leaving.
local POUR_SECONDS = 20
function flushPours(player, session)
	local amount = session.poured or 0
	session.poured = 0
	if amount > 0 and player.Parent then
		AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source, CURRENCY, amount,
			math.max(tonumber(player:GetAttribute("Coins")) or 0, 0), "Gameplay", "restore")
	end
end

-- Called after the coins are added. `source` says where they came from; `sku` (optional) names the thing.
function Analytics.earn(player, amount, source, sku)
	if not player or not player.Parent or type(amount) ~= "number" or amount <= 0 then
		return
	end
	local balance = tonumber(player:GetAttribute("Coins")) or 0
	local session = sessionOf(player)
	if session and source == "restore" then
		if balance == amount then
			firstCoins(player)
		end
		session.poured = (session.poured or 0) + amount
		if not session.pourTimer then
			session.pourTimer = true
			task.delay(POUR_SECONDS, function()
				session.pourTimer = false
				if sessions[player] == session then
					flushPours(player, session)
				end
			end)
		end
		return
	end
	AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source, CURRENCY, amount,
		math.max(balance, 0), "Gameplay", sku or source)
	if balance == amount then
		firstCoins(player)
	end
end

-- Called after the coins are taken.
function Analytics.spend(player, amount, source, sku)
	if not player or not player.Parent or type(amount) ~= "number" or amount <= 0 then
		return
	end
	if sessionOf(player) then
		flushPours(player, sessionOf(player))
	end
	AnalyticsService:LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Sink, CURRENCY, amount,
		math.max(tonumber(player:GetAttribute("Coins")) or 0, 0), "Shop", sku or source)
end

function Analytics.toolPurchased(player, id, price, wasFirstTool)
	Analytics.spend(player, price, "tool_purchase", id)
	if wasFirstTool then
		Analytics.firstTool(player)
	end
end

function Analytics.upgradePurchased(player, id, stat, level, cost)
	Analytics.spend(player, cost, "tool_upgrade", id .. "_" .. stat .. "_" .. level)
end

-- ---------- area rewards and progression ----------

-- Areas.giveArea: a stage's reward was earned and waits in the journal.
function Analytics.areaEarned(player, id)
	if player and player.Parent then
		AnalyticsService:LogFunnelStepEvent(player, AREA_FUNNEL, id, 1, "Earned")
	end
end

-- Areas.claim: a waiting reward was claimed.
function Analytics.areaClaimed(player, id)
	if player and player.Parent then
		AnalyticsService:LogFunnelStepEvent(player, AREA_FUNNEL, id, 2, "Claimed")
	end
end

-- The runner watches AreaBonus: every claim and hidden spring can raise it (a claim that adds nothing is skipped).
function Analytics.areaBonusChanged(player)
	local session = sessionOf(player)
	if not session or not session.armed then
		return
	end
	local bonus = tonumber(player:GetAttribute("AreaBonus")) or 0
	if bonus > (session.lastBonus or 0) then
		session.lastBonus = bonus
		AnalyticsService:LogCustomEvent(player, "WaterCapacityUp", bonus)
	end
end

-- ---------- features ----------

function Analytics.camelRide(player)
	if player and player.Parent then
		AnalyticsService:LogCustomEvent(player, "CamelRide")
	end
end

function Analytics.thunderBottleReleased(player, variant)
	if player and player.Parent then
		AnalyticsService:LogCustomEvent(player, "ThunderBottleReleased", 1)
	end
end

return Analytics