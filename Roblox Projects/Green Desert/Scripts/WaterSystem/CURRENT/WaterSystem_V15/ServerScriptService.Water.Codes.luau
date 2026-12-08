-- Codes: the Robux shop's code box (GameUI). A player types a code; the server checks it against CODES (kept here on
-- the server, so players can't read the list), gives the reward once per player and remembers it in the saved player
-- attribute Code_<CODE> (PlayerData). Remote: WaterEvents.Code (RemoteFunction), (code) -> ok, message.
-- To add a code, add a line to CODES (upper case letters and digits). To end one, give it expires (os.time()) or remove it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Analytics = require(script.Parent.Parent.Analytics)

local CODES = {
	GREENDESERT = { coins = 250 },
	OASIS = { coins = 100 },
}
local COOLDOWN = 1 -- seconds between tries per player
local MAX_LENGTH = 24

local Codes = {}
local lastTry = setmetatable({}, { __mode = "k" })

local function redeem(player, typed)
	if type(typed) ~= "string" or #typed > MAX_LENGTH * 4 then
		return false, "That code doesn't exist."
	end
	local now = os.clock()
	if now - (lastTry[player] or 0) < COOLDOWN then
		return false, "Slow down a moment."
	end
	lastTry[player] = now
	local code = string.upper((typed:gsub("%s", "")))
	if #code == 0 then
		return false, "Type a code first."
	end
	local reward = #code <= MAX_LENGTH and code:match("^%w+$") and CODES[code]
	if not reward then
		return false, "That code doesn't exist."
	end
	if reward.expires and os.time() > reward.expires then
		return false, "That code has expired."
	end
	if player:GetAttribute("DataLoaded") ~= true then
		return false, "Your save is still loading. Try again in a moment."
	end
	if player:GetAttribute("Code_" .. code) then
		return false, "You already used this code."
	end
	player:SetAttribute("Code_" .. code, true)
	player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + (reward.coins or 0))
	Analytics.earn(player, reward.coins or 0, "code", code)
	return true, `Code redeemed! +{reward.coins or 0} coins`
end

function Codes.start()
	local folder = ReplicatedStorage:WaitForChild("WaterEvents")
	local remote = folder:FindFirstChild("Code") or Instance.new("RemoteFunction")
	remote.Name = "Code"
	remote.OnServerInvoke = redeem
	remote.Parent = folder
end

return Codes
