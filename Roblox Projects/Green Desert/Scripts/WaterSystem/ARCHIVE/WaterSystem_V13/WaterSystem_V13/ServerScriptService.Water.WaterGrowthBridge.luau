-- WaterGrowthBridge (2026-12-06, owner brief "Universal Water VFX & SFX System"): hands a water impact to the existing
-- growth system (Growth + Restore) exactly once, and only when the water has actually reached the ground. Use works
-- out where the water lands (server-checked aim, ground raycast) and how long it flies (WaterEmitterConfig.flightTime,
-- the same time every screen flies the stream for); this waits that long, then runs the watering once and tells every
-- screen through WaterEvents.Impact (target, cells turned green, waterer's UserId, tool id, impact id). The grass
-- (Restore -> Cells -> GroundDecor / GrowthJuice), the coins and the growth sound all follow that event, so nothing
-- grows before contact and one contact never grows twice. Already-green ground follows Restore's own rules.
local Bridge = {}

local nextId = 0
local pending = {} -- [impact id] = player
local perPlayer = setmetatable({}, { __mode = "k" }) -- [player] = impacts waiting
local MAX_PENDING = 40 -- per player (the tool cooldowns keep it far below this)

-- Runs `land(impactId)` once, `delay` seconds from now, if the player is still here. Returns the impact id, or nil
-- when the player already has too many in the air.
function Bridge.schedule(player, delay, land)
	if (perPlayer[player] or 0) >= MAX_PENDING then
		return nil
	end
	nextId += 1
	local id = nextId
	pending[id] = player
	perPlayer[player] = (perPlayer[player] or 0) + 1
	task.delay(math.clamp(delay or 0, 0, 2), function()
		if pending[id] ~= player then
			return -- already landed (never twice)
		end
		pending[id] = nil
		perPlayer[player] = math.max((perPlayer[player] or 1) - 1, 0)
		if not player.Parent then
			return
		end
		local ok, err = pcall(land, id)
		if not ok then
			warn("[WaterGrowthBridge] " .. tostring(err))
		end
	end)
	return id
end

-- the id the next impact will get (so the effect sent before landing can name it)
function Bridge.peek()
	return nextId + 1
end

return Bridge
