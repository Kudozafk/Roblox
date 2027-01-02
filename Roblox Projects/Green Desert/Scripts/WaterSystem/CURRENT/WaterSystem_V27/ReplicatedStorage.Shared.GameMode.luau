-- GameMode: which kind of server this is. The place runs two ways:
--   "Lobby"  public servers: the oasis outpost with the party springs (pre-lobby); no water system.
--            (2027-01-02) also a reserved server whose id starts with LOBBY_ID: the way back when no public server can be reached.
--   "Desert" reserved servers made by the lobby for one party: the desert, played on the party leader's save slot.
-- The server decides once and sets the Workspace attributes GameMode and PartyServer; screens read them.
-- In Studio the Workspace attribute StudioMode ("Lobby" or "Desert", default "Desert") picks the mode, since Studio
-- cannot make reserved servers; StudioParty = true makes a Studio desert act as a party server (landing screen, the
-- Menu's Lobby button) without a party.
local RunService = game:GetService("RunService")

local GameMode = {}
local LOBBY_ID = "10BB7001" -- (hexadecimal) the first 8 letters of a reserved lobby's id

-- the id of a new reserved server that will be a lobby (Lobby.Party)
function GameMode.lobbyId()
	return LOBBY_ID .. game:GetService("HttpService"):GenerateGUID(false):sub(9)
end
function GameMode.isLobbyId(id)
	return id:gsub("[{}]", ""):sub(1, #LOBBY_ID):upper() == LOBBY_ID
end

local function decide()
	if RunService:IsStudio() then
		local wanted = workspace:GetAttribute("StudioMode")
		local lobby = wanted == "Lobby"
		return if lobby then "Lobby" else "Desert", not lobby and workspace:GetAttribute("StudioParty") == true
	end
	local reserved = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 and not GameMode.isLobbyId(game.PrivateServerId)
	return if reserved then "Desert" else "Lobby", reserved
end

-- "Lobby" or "Desert". On a screen this waits until the server has said.
function GameMode.get()
	if RunService:IsServer() and workspace:GetAttribute("GameMode") == nil then
		local mode, party = decide()
		workspace:SetAttribute("PartyServer", party) -- first: screens wait for GameMode only
		workspace:SetAttribute("GameMode", mode)
	end
	while workspace:GetAttribute("GameMode") == nil do
		workspace:GetAttributeChangedSignal("GameMode"):Wait()
	end
	return workspace:GetAttribute("GameMode")
end

function GameMode.isLobby()
	return GameMode.get() == "Lobby"
end

-- A reserved server made for a party (live only).
function GameMode.isPartyServer()
	GameMode.get()
	return workspace:GetAttribute("PartyServer") == true
end

return GameMode
