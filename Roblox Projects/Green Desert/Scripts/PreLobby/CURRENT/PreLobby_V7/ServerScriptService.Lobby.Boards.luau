-- Boards: the leaderboard wall of the lobby: three stone tablets (Workspace.Lobby.Boards: Cells, Areas, Water), the top
-- 10 of all time from the OrderedDataStores the desert servers write (PlayerData), refreshed every REFRESH seconds.
-- Each tablet's bottom row is the viewer's own value: the server sends every player theirs and their screen fills it.
local Players = game:GetService("Players")

local Store = require(script.Parent.Store)

local REFRESH = 60
local ROWS = 10

local Boards = {}
local names = {}

local function nameOf(userId)
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = if ok and name then name else "Player"
	return names[userId]
end

local function commas(n)
	local s = tostring(math.floor(n))
	while true do
		local changed
		s, changed = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if changed == 0 then
			return s
		end
	end
end
Boards.commas = commas

local function fill(board, rows)
	local list = board:FindFirstChild("Rows", true)
	if not list then
		return
	end
	for index = 1, ROWS do
		local row = list:FindFirstChild("Row" .. index)
		if row then
			local entry = rows[index]
			row.Name_.Text = if entry then nameOf(entry.userId) else "-"
			row.Value.Text = if entry then commas(entry.value) else ""
		end
	end
end

function Boards.start(folder)
	task.spawn(function()
		while true do
			for key in Store.BOARDS do
				local board = folder:FindFirstChild(key:sub(1, 1):upper() .. key:sub(2))
				if board then
					local ok, err = pcall(fill, board, Store.top(key, ROWS))
					if not ok then
						warn("[Lobby] board " .. key .. ": " .. tostring(err))
					end
				end
			end
			task.wait(REFRESH)
		end
	end)
end

return Boards
