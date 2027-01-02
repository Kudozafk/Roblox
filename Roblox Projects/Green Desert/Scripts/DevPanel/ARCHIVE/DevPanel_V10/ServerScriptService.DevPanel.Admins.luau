-- Admins (2027-01-02): the ONLY list of who may use the admin panel. Server only (ServerScriptService is never sent
-- to players). Numeric UserIds only: no names, group ranks, Studio bypass or "game creator" rule.
-- To change who is an admin, edit this table. There is on purpose no command that adds one.
local IDS = table.freeze({
	[1376127518] = true, -- game owner
	[4196286786] = true, -- co-developer
})

return table.freeze({
	isAdmin = function(player)
		return typeof(player) == "Instance" and player:IsA("Player") and IDS[player.UserId] == true
	end,
})
