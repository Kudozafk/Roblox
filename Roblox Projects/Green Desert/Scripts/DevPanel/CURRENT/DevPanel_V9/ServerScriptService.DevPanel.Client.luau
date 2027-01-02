-- DevPanel (client). Developer-only test panel. The server gives this to allowed players only, and every action is
-- checked again on the server (ServerScriptService.DevPanel.Main).
-- REMOVE BEFORE RELEASE: delete the whole DevPanel folder from ServerScriptService.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local remote = RS:WaitForChild("DevPanelRemote", 10)
if not remote then
	return
end

local tools, areas = {}, {}
local okConfig, WaterConfig = pcall(function()
	return require(RS.Shared.Water.Config)
end)
if okConfig and WaterConfig then
	for id, def in pairs(WaterConfig.Tools) do
		if not def.rideOnly then
			table.insert(tools, id)
		end
	end
	table.sort(tools)
	for _, a in ipairs(WaterConfig.Areas.List) do
		table.insert(areas, { id = a.id, name = a.name })
	end
end
if #tools == 0 then
	tools = { "WaterBottle" }
end
if #areas == 0 then
	areas = { { id = "KingdomOfSolara", name = "Kingdom of Solara" } }
end

-- ---------- picking the target ----------
local targetIndex = 1
local function targets()
	local list = { player }
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			table.insert(list, p)
		end
	end
	return list
end
local function currentTarget()
	local list = targets()
	targetIndex = ((targetIndex - 1) % #list) + 1
	return list[targetIndex]
end

local toolIndex, areaIndex = 1, 1

-- ---------- GUI ----------
local old = player:WaitForChild("PlayerGui"):FindFirstChild("DevPanelGui") -- left over from before a respawn
if old then
	old:Destroy()
end
local gui = Instance.new("ScreenGui")
gui.Name = "DevPanelGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = player:WaitForChild("PlayerGui")

local toggle = Instance.new("TextButton")
toggle.Name = "Toggle"
-- (2026-12-15, owner brief "DEV is admin only, not part of the player HUD") The tab sits on the left edge at mid
-- height, away from the HUD (it covered the coin pill at top-left). Only allowed players ever get this script.
toggle.Size = UDim2.fromOffset(44, 28)
toggle.AnchorPoint = Vector2.new(0, 0.5)
toggle.Position = UDim2.new(0, 0, 0.5, 0)
toggle.BackgroundTransparency = 0.35
toggle.BackgroundColor3 = Color3.fromRGB(120, 40, 40)
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 14
toggle.Text = "DEV"
toggle.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 320, 0.9, 0) -- fits a short phone screen; capped at 460 below
do
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(320, 460)
	cap.Parent = panel
end
panel.AnchorPoint = Vector2.new(0, 0.5)
panel.Position = UDim2.new(0, 50, 0.5, 0)
panel.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
panel.BackgroundTransparency = 0.05
panel.Visible = false
panel.Parent = gui

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -12, 1, -12)
scroll.Position = UDim2.fromOffset(6, 6)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 6
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local status = Instance.new("TextLabel")
status.Name = "Status"
status.Size = UDim2.new(1, -4, 0, 36)
status.BackgroundTransparency = 1
status.TextWrapped = true
status.TextColor3 = Color3.fromRGB(220, 220, 220)
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.Text = "Ready. Pick a target, then press a button."
status.LayoutOrder = 0
status.Parent = scroll

local order = 1
local function row(height)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -4, 0, height or 30)
	f.BackgroundTransparency = 1
	f.LayoutOrder = order
	order += 1
	local h = Instance.new("UIListLayout")
	h.FillDirection = Enum.FillDirection.Horizontal
	h.Padding = UDim.new(0, 4)
	h.SortOrder = Enum.SortOrder.LayoutOrder
	h.Parent = f
	f.Parent = scroll
	return f
end

local function button(parent, text, width, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, width, 1, 0)
	b.BackgroundColor3 = Color3.fromRGB(55, 55, 70)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 13
	b.TextWrapped = true
	b.Text = text
	b.AutoButtonColor = true
	b.Parent = parent
	b.Activated:Connect(function()
		onClick(b)
	end)
	return b
end

local function box(parent, placeholder, width)
	local t = Instance.new("TextBox")
	t.Size = UDim2.new(0, width, 1, 0)
	t.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	t.TextColor3 = Color3.new(1, 1, 1)
	t.PlaceholderText = placeholder
	t.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
	t.Font = Enum.Font.Gotham
	t.TextSize = 13
	t.ClearTextOnFocus = false
	t.Text = ""
	t.Parent = parent
	return t
end

local function label(parent, text, width)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0, width, 1, 0)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(200, 200, 210)
	l.Font = Enum.Font.GothamMedium
	l.TextSize = 13
	l.Text = text
	l.Parent = parent
	return l
end

-- ---------- calling the server ----------
local function call(action, args)
	local target = currentTarget()
	task.spawn(function()
		local ok, success, message = pcall(function()
			return remote:InvokeServer(action, target.UserId, args or {})
		end)
		if not ok then
			status.Text = "Error: " .. tostring(success)
		else
			status.Text = (success and "OK: " or "Failed: ") .. tostring(message)
		end
	end)
end

-- Target
local targetRow = row(30)
local targetButton
targetButton = button(targetRow, "Target: Me", 312, function(b)
	targetIndex += 1
	local t = currentTarget()
	b.Text = "Target: " .. (t == player and "Me" or t.Name)
end)

-- Character
local r1 = row()
button(r1, "Heal", 100, function() call("heal") end)
button(r1, "Kill", 100, function() call("kill") end)
button(r1, "Respawn", 100, function() call("respawn") end)

local r2 = row()
button(r2, "God ON", 154, function() call("god", { on = true }) end)
button(r2, "God OFF", 154, function() call("god", { on = false }) end)

local r3 = row()
label(r3, "Speed", 60)
local speedBox = box(r3, "16", 150)
button(r3, "Set", 100, function() call("speed", { value = tonumber(speedBox.Text) }) end)

local r4 = row()
label(r4, "Jump", 60)
local jumpBox = box(r4, "50", 150)
button(r4, "Set", 100, function() call("jump", { value = tonumber(jumpBox.Text) }) end)

-- Coins
local r5 = row()
label(r5, "Coins", 60)
local coinsBox = box(r5, "amount", 150)
button(r5, "Add", 50, function() call("coins_add", { amount = tonumber(coinsBox.Text) }) end)
button(r5, "Set", 50, function() call("coins_set", { amount = tonumber(coinsBox.Text) }) end)

-- Water tools
local r6 = row()
local toolButton
toolButton = button(r6, "Tool: " .. tools[1], 180, function(b)
	toolIndex = (toolIndex % #tools) + 1
	b.Text = "Tool: " .. tools[toolIndex]
end)
button(r6, "Give", 60, function() call("water_give", { id = tools[toolIndex] }) end)
button(r6, "Give all", 68, function() call("water_give_all") end)

local r7 = row()
button(r7, "Refill water", 100, function() call("water_refill") end)
button(r7, "Max upgrades", 100, function() call("upgrades_max") end)
button(r7, "Reset upgrades", 100, function() call("upgrades_reset") end)

-- Areas and movement
local r8 = row()
local areaButton
areaButton = button(r8, "Area: " .. areas[1].name, 230, function(b)
	areaIndex = (areaIndex % #areas) + 1
	b.Text = "Area: " .. areas[areaIndex].name
end)
button(r8, "Go", 80, function() call("tp_area", { id = areas[areaIndex].id }) end)

-- (2026-12-27 owner) up to the pre-game lobby in the sky, and back to where you stood
local rLobby = row()
button(rLobby, "Sky lobby", 154, function() call("tp_lobby") end)
button(rLobby, "Back to desert", 154, function() call("tp_desert") end)

local r9 = row()
button(r9, "Bring target", 154, function() call("bring") end)
button(r9, "Go to target", 154, function() call("tp_to") end)

local r10 = row()
label(r10, "Time (0-24)", 100)
local timeBox = box(r10, "14", 130)
button(r10, "Set", 80, function() call("time", { hour = tonumber(timeBox.Text) }) end)

-- (2026-12-27 owner) quick times, a clock freeze, and weather
local r11 = row()
button(r11, "Dawn", 74, function() call("time", { hour = 6 }) end)
button(r11, "Noon", 74, function() call("time", { hour = 12 }) end)
button(r11, "Dusk", 74, function() call("time", { hour = 18 }) end)
button(r11, "Night", 74, function() call("time", { hour = 0 }) end)

local r12 = row()
button(r12, "Freeze / run clock", 312, function() call("freeze_time") end)

local r13 = row()
button(r13, "Clear", 100, function() call("weather", { kind = "Clear" }) end)
button(r13, "Sandstorm", 100, function() call("weather", { kind = "Sandstorm" }) end)
button(r13, "Heatwave", 100, function() call("weather", { kind = "Heatwave" }) end)

-- Scout Goggles (2027-01-01 owner): every press is one tier up, after the last one back to none
label(row(24), "Scout Goggles", 312).Font = Enum.Font.GothamBold
local rGog = row()
button(rGog, "Ability tier", 100, function() call("goggles_tier", { path = "Core" }) end)
button(rGog, "Storm tier", 100, function() call("goggles_tier", { path = "Storm" }) end)
button(rGog, "Ping now", 100, function() call("goggles_ping") end)

-- Shop offers (2027-01-01 owner): see the next card that slides in for players (Features.ShopSpotlight). Only on my screen.
do
	local OFFERS, at = { "Camel", "DoubleGold", "DoubleWater", "Sprint", "Teleport", "ThunderCloud", "AutoRefill", "Jetpack", "ExoSuit", "MagicStaff" }, 0
	button(row(), "Show a shop offer", 312, function()
		at = at % #OFFERS + 1
		player:SetAttribute("SpotlightNow", OFFERS[at])
	end)
end

-- 100% fireworks (2026-12-30 owner): pick a land, watch its show. It changes nothing in the world or the save.
label(row(24), "100% fireworks (only a show)", 312).Font = Enum.Font.GothamBold
local rShow = row()
local shows, showIndex = {}, 1
if okConfig and WaterConfig then
	table.insert(shows, { id = WaterConfig.Areas.Oasis.id, name = WaterConfig.Areas.Oasis.name })
end
for _, a in ipairs(areas) do
	table.insert(shows, a)
end
button(rShow, "Land: " .. shows[1].name, 230, function(b)
	showIndex = (showIndex % #shows) + 1
	b.Text = "Land: " .. shows[showIndex].name
end)
button(rShow, "Play", 78, function() call("area_show", { id = shows[showIndex].id }) end)

-- Milestone rewards (2027-01-01 owner): the banner, the rewards and the fireworks of each, for the target. Nothing is saved.
label(row(24), "Milestone rewards (test)", 312).Font = Enum.Font.GothamBold
do
	local r
	for i, at in { 15, 25, 35, 50, 75, 100 } do
		if i % 3 == 1 then r = row() end
		button(r, at .. "%", 100, function() call("mile_try", { at = at }) end)
	end
	r = row()
	button(r, "Water cloak on / off", 154, function() call("cloak_toggle") end)
	button(r, "Stop the timers", 154, function() call("mile_stop") end)
end

-- Passes and boosts (2026-12-30 owner): press to lend or take; green = the target has it now
label(row(24), "Passes and boosts (test)", 312).Font = Enum.Font.GothamBold
do
	local ok, money = pcall(function()
		return require(RS.Shared.Monetization)
	end)
	if ok then
		local lights = {}
		local function pair(list, action, on)
			for i = 1, #list, 2 do
				local r = row()
				for k = i, math.min(i + 1, #list) do
					local id, name = list[k][1], list[k][2]
					local b = button(r, name, 154, function() call(action, { id = id }) end)
					table.insert(lights, function()
						b.BackgroundColor3 = if on(currentTarget(), id) then Color3.fromRGB(40, 120, 60) else Color3.fromRGB(55, 55, 70)
					end)
				end
			end
		end
		pair({ { "Camel", "Camel Rider" }, { "Teleport", "Teleport Pass" }, { "Sprint", "Sprint Boost" }, { "AutoRefill", "Auto Refill" }, { "Jetpack", "Water Jetpack" }, { "MagicStaff", "Magic Water Staff" }, { "ExoSuit", "Aqua Exo-Suit" } }, "pass_toggle", function(who, id)
			return who:GetAttribute("Pass_" .. id) == true
		end)
		pair({ { "DoubleGold", "2x Gold" }, { "DoubleWater", "2x Water" }, { "Growth", "Restoration" }, { "Luck", "Luck Boost" } }, "boost_toggle", function(who, id)
			return money.boostLeft(who, id) > 0
		end)
		local rStorm = row()
		button(rStorm, "+1 Thunder Cloud", 154, function() call("storm_give", {}) end)
		button(rStorm, "Skip Its Wait", 154, function() call("storm_ready", {}) end)
		task.spawn(function()
			while gui.Parent do
				if panel.Visible then
					for _, light in lights do
						light()
					end
				end
				task.wait(0.25)
			end
		end)
	end
end

-- Intro cutscene (2026-12-29 owner): always for me, whoever the target is
label(row(24), "Intro cutscene (me)", 312).Font = Enum.Font.GothamBold
button(row(), "Play Intro", 312, function() call("intro_play") end)
button(row(), "Reset My First-Time Flag", 312, function() call("intro_reset") end)

-- Outro cutscene (2026-12-30 owner): always for me, whoever the target is
label(row(24), "Outro cutscene (me)", 312).Font = Enum.Font.GothamBold
button(row(), "Play Outro", 312, function() call("outro_play") end)
button(row(), "Reset This World's Ending", 312, function() call("outro_reset") end)

-- FreshStartRun (2027-01-01 owner): wipes my own save, so it asks for a second press
label(row(24), "Fresh start (me)", 312).Font = Enum.Font.GothamBold
do
	local armed = 0
	button(row(), "FreshStartRun", 312, function(b)
		if os.clock() - armed < 3 then
			armed = 0
			b.Text = "FreshStartRun"
			call("freshstartrun")
		else
			armed = os.clock()
			b.Text = "Press again to wipe your save"
			task.delay(3, function()
				if os.clock() - armed >= 3 then b.Text = "FreshStartRun" end
			end)
		end
	end)
end

local COLORS = { -- of the rarities
	Common = Color3.fromRGB(214, 214, 214), Uncommon = Color3.fromRGB(98, 226, 110), Rare = Color3.fromRGB(74, 178, 255),
	Legendary = Color3.fromRGB(255, 200, 60), OneOfAKind = Color3.fromRGB(206, 120, 255),
}
-- Discovery scenes (2027-01-01 owner): watch what plays when an artifact is dug up. Only a show, nothing is given.
label(row(24), "Discovery scenes (only a show)", 312).Font = Enum.Font.GothamBold
do
	local function show(parent, rarity, text, width)
		button(parent, text, width, function() call("find_show", { rarity = rarity }) end).TextColor3 = COLORS[rarity]
	end
	local r = row()
	show(r, "Common", "Common", 100)
	show(r, "Uncommon", "Uncommon", 100)
	show(r, "Rare", "Rare", 100)
	r = row()
	show(r, "Legendary", "Legendary", 154)
	show(r, "OneOfAKind", "One of a Kind", 154)
	button(row(), "Play all five", 312, function() call("find_show_all") end)
	-- the panel gets out of the picture while a scene plays, and comes back by itself
	local playerGui = player.PlayerGui
	local function clear()
		gui.Enabled = playerGui:GetAttribute("ArtifactReveal") ~= true
	end
	local link = playerGui:GetAttributeChangedSignal("ArtifactReveal"):Connect(clear)
	gui.Destroying:Connect(function() link:Disconnect() end)
	clear()
end

-- Artifacts (2026-12-28 owner): one line each, with what the target carries now; "See" (2027-01-01) plays its scene
local artifactRows = {} -- [artifact id] = its count label
local artifactHead = label(row(24), "Artifacts", 312)
artifactHead.Font = Enum.Font.GothamBold
local rAll = row()
button(rAll, "Add one of each", 154, function() call("artifact_add_all") end)
button(rAll, "Remove all", 154, function() call("artifact_remove_all") end)
local rReset = row()
-- it cannot be undone, so it asks for a second press
local sure = 0
button(rReset, "Reset artifacts, shelf and scarabs", 312, function(b)
	if os.clock() - sure < 3 then
		sure = 0
		b.Text = "Reset artifacts, shelf and scarabs"
		call("artifact_reset")
		return
	end
	local asked = os.clock()
	sure = asked
	b.Text = "Press again to reset"
	task.delay(3, function()
		if sure == asked then
			b.Text = "Reset artifacts, shelf and scarabs"
		end
	end)
end)

local function showCounts()
	local target = currentTarget()
	for id, count in artifactRows do
		local held = target:GetAttribute("Art_" .. id) or 0
		count.Text = if held > 0 then "x" .. held elseif target:GetAttribute("Shelf_" .. id) == true then "sold" else "-"
	end
end

task.spawn(function()
	local list
	for _ = 1, 5 do
		local ok, success, answer = pcall(function()
			return remote:InvokeServer("artifact_list")
		end)
		if ok and success and type(answer) == "table" then
			list = answer
			break
		end
		task.wait(0.5)
	end
	for _, artifact in list or {} do
		local line = row()
		local name = label(line, artifact.name, 106)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = COLORS[artifact.rarity] or name.TextColor3
		artifactRows[artifact.id] = label(line, "-", 30)
		button(line, "See", 36, function() call("find_show", { id = artifact.id }) end)
		button(line, "Remove", 58, function() call("artifact_remove", { id = artifact.id }) end)
		button(line, "Add", 48, function() call("artifact_add", { id = artifact.id }) end)
	end
	while gui.Parent do
		if panel.Visible then
			showCounts()
		end
		task.wait(0.2)
	end
end)

-- Show / hide
toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
