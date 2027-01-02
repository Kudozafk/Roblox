-- TestMode (2026-12-16, owner: "do option c"): a Studio-only fresh test run.
-- Tick the Workspace attribute FreshTestRun, then press Play: every save (PlayerData, Tutorial, HudLayoutStore, the
-- lobby's reads) is kept in memory for that session only. Each Play starts as a brand-new player (0 coins, the free
-- bottle, tutorial step 1) and the real saves are never read or written. Untick it to play on your real save again.
-- Does nothing on a live server: RunService:IsStudio() is false there.
local RunService = game:GetService("RunService")

local TestMode = {}

function TestMode.fresh()
	return RunService:IsStudio() and workspace:GetAttribute("FreshTestRun") == true
end

-- A stand-in for a DataStore that lives in memory (GetAsync / SetAsync / RemoveAsync / UpdateAsync).
function TestMode.memoryStore()
	local data = {}
	return {
		GetAsync = function(_, key)
			return data[key]
		end,
		SetAsync = function(_, key, value)
			data[key] = value
		end,
		RemoveAsync = function(_, key)
			local old = data[key]
			data[key] = nil
			return old
		end,
		UpdateAsync = function(_, key, transform)
			local result = transform(data[key])
			if result ~= nil then
				data[key] = result
			end
			return result
		end,
	}
end

return TestMode
