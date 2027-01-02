-- Parties: the party springs of the lobby (pre-lobby). Each spring in Workspace.Lobby.Springs is a pad:
--   idle       "PLAY - step into the spring to start a desert"
--   choosing   the first player in leads: they pick the party size (1-4) and a save slot (1-3) within CHOOSE seconds;
--              everyone else is moved out ("RESERVED")
--   open       "1/3 JOIN!": players who step in join until the party is full (the leader can start it early)
--   starting   "STARTING IN 3": anyone leaving stops the countdown
--   teleporting the party goes to a reserved server of this place, which plays the leader's slot (Party, PlayerData)
-- Leaving the spring, the Leave button or leaving the game takes a player out; the leader leaving resets the spring.
-- Everything is decided here; screens only send create / cancel / leave / start / delete (checked, rate limited).
-- (2027-01-02, owner) delete: the leader, while choosing, deletes one of their own save slots (Store.deleteSlot).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Store = require(script.Parent.Store)

local CHOOSE = 30
local COUNTDOWN = 3
local TICK = 0.2
local REQUEST_GAP = 0.25
local SLOTS = 3
local MAX_SIZE = 4
local SIZE_NAMES = { "SOLO", "DUO", "TRIO", "SQUAD" }

local Parties = {}
local remote = nil
local pads = {}
local padOf = {} -- [player] = the spring they are in (leader or member)
local profiles = {} -- [player] = { data, at }
local lastRequest = {}

local COLORS = {
	idle = Color3.fromRGB(60, 170, 240),
	choosing = Color3.fromRGB(255, 196, 60),
	open = Color3.fromRGB(110, 230, 90),
	starting = Color3.fromRGB(255, 255, 255),
	teleporting = Color3.fromRGB(255, 255, 255),
}

-- ---------- profiles (slot summaries, coins, board values) ----------
function Parties.profile(player, fresh)
	local cached = profiles[player]
	if cached and not fresh and os.clock() - cached.at < 20 then
		return cached.data
	end
	local data = Store.profile(player.UserId)
	profiles[player] = { data = data, at = os.clock() }
	return data
end

local function slotText(profile, slot)
	local s = profile and profile.slots[slot]
	if not s or not s.exists then
		return "A new desert"
	end
	if s.green then
		return string.format("Desert %s%% restored", if s.green < 0.1 then string.format("%.2f", s.green * 100) else string.format("%.1f", s.green * 100))
	end
	return "Saved desert"
end

-- ---------- the spring itself ----------
local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart")
end

local function isInside(pad, player)
	local root = rootOf(player)
	if not root then
		return false
	end
	local offset = root.Position - pad.zone.Position
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= pad.radius and math.abs(offset.Y) <= 8
end

local function pushOut(pad, player)
	local character = player.Character
	if character and character.Parent then
		local side = (math.random() - 0.5) * 6
		character:PivotTo(pad.exit.CFrame * CFrame.new(side, 3, 0))
	end
end

local function setSign(pad, title, sub, line)
	pad.title.Text = title
	pad.sub.Text = sub
	pad.line.Text = line or ""
	pad.water.Color = COLORS[pad.state]
	if pad.light then
		pad.light.Color = COLORS[pad.state]
	end
	for _, accent in pad.accents do -- (2026-12-27) the glowing rings of the gate follow the spring's colour
		accent.Color = COLORS[pad.state]
	end
end

local function memberCount(pad)
	return #pad.members
end

local function refresh(pad)
	local now = os.clock()
	local leaderName = pad.leader and pad.leader.DisplayName or ""
	if pad.state == "idle" then
		setSign(pad, "PLAY", "Step into the spring to start a desert")
	elseif pad.state == "choosing" then
		setSign(pad, "RESERVED", "Choosing party size...", "Leader: " .. leaderName)
	elseif pad.state == "open" then
		setSign(pad, `{memberCount(pad)}/{pad.size}`, "JOIN!", `Leader: {leaderName} · {pad.slotLine}`)
	elseif pad.state == "starting" then
		setSign(pad, `{memberCount(pad)}/{pad.size}`, `STARTING IN {math.max(0, math.ceil(pad.startAt - now))}`, `Leader: {leaderName} · {pad.slotLine}`)
	elseif pad.state == "teleporting" then
		setSign(pad, "OFF WE GO", "To the desert...", "Leader: " .. leaderName)
	end
	-- the party bar on each member's screen
	for _, player in pad.members do
		remote:FireClient(player, "party", {
			state = pad.state,
			count = memberCount(pad),
			size = pad.size,
			seconds = if pad.state == "starting" then math.max(0, math.ceil(pad.startAt - now)) else nil,
			leader = leaderName,
			isLeader = player == pad.leader,
			slot = pad.slot,
			slotLine = pad.slotLine,
		})
	end
end

local function reset(pad)
	for _, player in pad.members do
		padOf[player] = nil
		if player.Parent then
			remote:FireClient(player, "party", nil)
		end
	end
	if pad.leader then
		padOf[pad.leader] = nil
		if pad.leader.Parent then
			remote:FireClient(pad.leader, "choose", nil)
		end
	end
	pad.state = "idle"
	pad.leader = nil
	pad.members = {}
	pad.size = 0
	pad.slot = 1
	pad.slotLine = ""
	pad.deleting = nil
	pad.version += 1
	refresh(pad)
end

local function removeMember(pad, player, why)
	local index = table.find(pad.members, player)
	if not index then
		return
	end
	table.remove(pad.members, index)
	padOf[player] = nil
	if player.Parent then
		remote:FireClient(player, "party", nil)
		if why then
			remote:FireClient(player, "notice", why)
		end
	end
	if pad.state == "starting" then
		pad.state = "open"
	end
	refresh(pad)
end

-- ---------- going to the desert ----------
local function teleport(pad)
	pad.state = "teleporting"
	local version = pad.version
	refresh(pad)
	local members = table.clone(pad.members)
	local ids = {}
	for _, player in members do
		table.insert(ids, player.UserId)
		remote:FireClient(player, "teleporting", { slotLine = pad.slotLine })
	end
	task.spawn(function()
		local function fail(message)
			for _, player in members do
				if player.Parent then
					remote:FireClient(player, "teleportFailed", message)
				end
			end
			task.wait(0.5)
			if pad.version == version then
				for _, player in members do
					if player.Parent then
						pushOut(pad, player)
					end
				end
				reset(pad)
			end
		end
		if RunService:IsStudio() then
			task.wait(2.5)
			fail("Teleports work only in the published game (Studio cannot reserve servers).")
			return
		end
		local ok, code = false, nil
		for attempt = 1, 3 do
			ok, code = pcall(TeleportService.ReserveServer, TeleportService, game.PlaceId)
			if ok then
				break
			end
			task.wait(attempt)
		end
		if not ok then
			warn("[Lobby] ReserveServer failed: " .. tostring(code))
			fail("Could not open a desert right now. Try again.")
			return
		end
		local present = {}
		for _, player in members do
			if player.Parent then
				table.insert(present, player)
			end
		end
		if #present == 0 or not pad.leader or not pad.leader.Parent then
			fail("The leader left before the trip.")
			return
		end
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		options:SetTeleportData({ leader = pad.leader.UserId, slot = pad.slot, size = #present, members = ids, world = pad.world,
			at = os.time(), -- (2027-01-02) a desert takes only players who were sent just now (Party.judge)
			vip = if game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0 then game.PrivateServerId else nil, -- their own private server: the way back
		})
		local sent, err = pcall(TeleportService.TeleportAsync, TeleportService, game.PlaceId, present, options)
		if not sent then
			warn("[Lobby] teleport failed: " .. tostring(err))
			fail("The trip failed. Try again.")
			return
		end
		-- the players leave this server; free the spring shortly after
		task.wait(8)
		if pad.version == version then
			reset(pad)
		end
	end)
end

-- ---------- requests from screens ----------
local function onRequest(player, action, a, b)
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < REQUEST_GAP then
		return
	end
	lastRequest[player] = now
	local pad = padOf[player]
	if not pad then
		return
	end
	if action == "delete" then
		if pad.state ~= "choosing" or pad.leader ~= player or pad.deleting or b ~= "yes" then
			return
		end
		if type(a) ~= "number" or a % 1 ~= 0 or a < 1 or a > SLOTS then
			return
		end
		local version = pad.version
		pad.deleting = true
		pad.deadline = now + CHOOSE
		task.spawn(function()
			local ok, done, why = pcall(Store.deleteSlot, player.UserId, a)
			local gone = ok and (done or why == "empty")
			if not ok then
				warn("[Lobby] delete slot: " .. tostring(done))
			end
			local profile = Parties.profile(player, true)
			if pad.version ~= version or pad.leader ~= player then
				if player.Parent and gone then
					remote:FireClient(player, "notice", `Slot {a} is deleted.`)
				end
				return
			end
			pad.deleting = nil
			pad.deadline = os.clock() + CHOOSE
			remote:FireClient(player, "profile", { coins = profile.coins, stats = profile.stats, read = profile.read })
			remote:FireClient(player, "choose", { seconds = CHOOSE, slots = profile.slots, sizes = SIZE_NAMES, keep = a })
			remote:FireClient(player, "notice", if gone then `Slot {a} is deleted. It is a new desert now.`
				elseif why == "busy" then "Your last desert is still saving. Try again in a minute."
				else "That did not work. Nothing was deleted. Try again.")
		end)
		return
	end
	if action == "create" then
		if pad.state ~= "choosing" or pad.leader ~= player or pad.deleting then
			return
		end
		if type(a) ~= "number" or a % 1 ~= 0 or a < 1 or a > MAX_SIZE then
			return
		end
		if type(b) ~= "number" or b % 1 ~= 0 or b < 1 or b > SLOTS then
			return
		end
		local profile = Parties.profile(player)
		if pad.state ~= "choosing" or pad.leader ~= player or pad.deleting then
			return -- (reading the save can take a moment)
		end
		if not profile.read then -- without it nobody knows whether this slot is new
			profiles[player] = nil
			remote:FireClient(player, "notice", "Your save could not be read. Try again.")
			return
		end
		pad.size = a
		pad.slot = b
		-- (2027-01-02) the world's id: everybody in the party keeps their own progress in it under this (PlayerData). A new one for a new desert
		pad.world = if profile.slots[b].exists then profile.slots[b].id else game:GetService("HttpService"):GenerateGUID(false)
		pad.slotLine = `Slot {b}: {slotText(profile, b)}`
		pad.members = { player }
		remote:FireClient(player, "choose", nil)
		if pad.size == 1 then
			pad.state = "starting"
			pad.startAt = now + COUNTDOWN
		else
			pad.state = "open"
		end
		refresh(pad)
	elseif action == "cancel" then
		if pad.state == "choosing" and pad.leader == player then
			pushOut(pad, player)
			reset(pad)
		end
	elseif action == "leave" then
		if pad.state == "teleporting" then
			return
		end
		pushOut(pad, player)
		if player == pad.leader then
			for _, other in pad.members do
				if other ~= player then
					pushOut(pad, other)
					remote:FireClient(other, "notice", "The leader left the spring.")
				end
			end
			reset(pad)
		else
			removeMember(pad, player)
		end
	elseif action == "start" then
		if pad.state == "open" and pad.leader == player and memberCount(pad) >= 1 then
			pad.size = memberCount(pad)
			pad.state = "starting"
			pad.startAt = now + COUNTDOWN
			refresh(pad)
		end
	end
end

-- ---------- the watch over every spring ----------
local function step(pad)
	local now = os.clock()
	if pad.state == "teleporting" then
		return
	end
	-- the leader gone or out of the spring ends the party
	if pad.leader and (not pad.leader.Parent or not isInside(pad, pad.leader)) then
		for _, other in pad.members do
			if other ~= pad.leader and other.Parent then
				pushOut(pad, other)
				remote:FireClient(other, "notice", "The leader left the spring.")
			end
		end
		reset(pad)
		return
	end
	if pad.state == "choosing" and now > pad.deadline then
		local leader = pad.leader
		pushOut(pad, leader)
		remote:FireClient(leader, "notice", "Time ran out. Step in again to start a desert.")
		reset(pad)
		return
	end
	-- members who walked out
	for index = #pad.members, 1, -1 do
		local player = pad.members[index]
		if player ~= pad.leader and (not player.Parent or not isInside(pad, player)) then
			removeMember(pad, player)
		end
	end
	for _, player in Players:GetPlayers() do
		if padOf[player] == nil and isInside(pad, player) then
			if pad.state == "idle" then
				pad.state = "choosing"
				pad.leader = player
				pad.deadline = now + CHOOSE
				padOf[player] = pad
				pad.version += 1
				refresh(pad)
				local version = pad.version
				task.spawn(function()
					local profile = Parties.profile(player, true)
					if pad.version == version and pad.leader == player then
						remote:FireClient(player, "choose", { seconds = math.max(1, math.floor(pad.deadline - os.clock())), slots = profile.slots, sizes = SIZE_NAMES })
					end
				end)
			elseif pad.state == "open" and memberCount(pad) < pad.size then
				table.insert(pad.members, player)
				padOf[player] = pad
				if memberCount(pad) >= pad.size then
					pad.state = "starting"
					pad.startAt = now + COUNTDOWN
				end
				refresh(pad)
			else
				pushOut(pad, player)
				remote:FireClient(player, "notice", if pad.state == "choosing" then "Someone is choosing a party in this spring." else "This party is full.")
			end
		end
	end
	if pad.state == "starting" then
		if now >= pad.startAt then
			teleport(pad)
		elseif math.ceil(pad.startAt - now) ~= pad.shownSeconds then
			pad.shownSeconds = math.ceil(pad.startAt - now)
			refresh(pad)
		end
	end
end

function Parties.start(lobbyRemote, springs)
	remote = lobbyRemote
	for _, model in springs:GetChildren() do
		local zone = model:FindFirstChild("Zone")
		local screen = model:FindFirstChild("Screen", true)
		if zone and screen and model:FindFirstChild("Exit") and model:FindFirstChild("Water") then
			local pad = {
				model = model,
				zone = zone,
				radius = zone:GetAttribute("Radius") or zone.Size.Y / 2,
				exit = model.Exit,
				water = model.Water,
				light = model.Water:FindFirstChildOfClass("PointLight"),
				accents = {},
				title = screen:FindFirstChild("Title", true),
				sub = screen:FindFirstChild("Sub", true),
				line = screen:FindFirstChild("Line", true),
				state = "idle",
				members = {},
				size = 0,
				slot = 1,
				slotLine = "",
				version = 0,
			}
			for _, part in model:GetChildren() do
				if part.Name == "Accent" then
					table.insert(pad.accents, part)
				end
			end
			table.insert(pads, pad)
			refresh(pad)
		else
			warn("[Lobby] spring " .. model:GetFullName() .. " is missing Zone, Exit, Water or Screen")
		end
	end
	remote.OnServerEvent:Connect(onRequest)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		profiles[player] = nil
		local pad = padOf[player]
		if pad and pad.state ~= "teleporting" then -- (2027-01-01) during the trip the spring resets itself once all are away
			if pad.leader == player then
				reset(pad)
			else
				removeMember(pad, player)
			end
		end
		padOf[player] = nil
	end)
	TeleportService.TeleportInitFailed:Connect(function(player, _result, message)
		if player.Parent then
			remote:FireClient(player, "teleportFailed", "The trip failed (" .. tostring(message) .. "). Try again.")
		end
	end)
	task.spawn(function()
		while true do
			for _, pad in pads do
				local ok, err = pcall(step, pad)
				if not ok then
					warn("[Lobby] spring step: " .. tostring(err))
				end
			end
			task.wait(TICK)
		end
	end)
end

return Parties
