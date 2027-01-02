-- Log (2027-01-02): the last admin requests, kept in this server's memory only (gone when the server closes).
local MOST = 150
local entries = {}
local Log = {}

function Log.add(player, action, target, detail, result, reason)
	local entry = {
		at = os.time(), admin = player.UserId, name = player.Name, action = string.sub(tostring(action), 1, 30),
		target = target, detail = string.sub(detail or "", 1, 120), result = result, reason = reason and string.sub(tostring(reason), 1, 120) or nil,
	}
	table.insert(entries, entry)
	if #entries > MOST then table.remove(entries, 1) end
	print(`[Admin] {entry.admin} {entry.action} -> {entry.target or "-"} [{entry.detail}] {result}{if entry.reason then ": " .. entry.reason else ""}`)
end

-- newest first, at most `count`
function Log.recent(count)
	local out = {}
	for i = #entries, math.max(1, #entries - (count or 50) + 1), -1 do
		table.insert(out, entries[i])
	end
	return out
end

return Log
