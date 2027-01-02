-- Admin panel (client). The server hands this script to the two admins only (ServerScriptService.DevPanel.Admins) and
-- checks every request again, so nothing here is a lock: it is only the buttons. F4 or the ADMIN tab opens it.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer

local remote = RS:WaitForChild("DevPanelRemote", 10)
if not remote then
	return
end

local function try(path)
	local ok, module = pcall(function()
		local at = RS
		for _, name in string.split(path, ".") do at = at:WaitForChild(name, 5) end
		return require(at)
	end)
	return ok and module or nil
end
local WaterConfig = try("Shared.Water.Config")
local Money = try("Shared.Monetization")
local ItemsConfig = try("Shared.Kits.Items.Config")

local tools, areas, lands, items = {}, {}, {}, {}
if WaterConfig then
	for id, def in WaterConfig.Tools do
		if not def.rideOnly then table.insert(tools, id) end
	end
	for _, a in WaterConfig.Areas.List do
		table.insert(areas, { id = a.id, name = a.name })
	end
	table.insert(lands, { id = WaterConfig.Areas.Oasis.id, name = WaterConfig.Areas.Oasis.name })
	for _, a in areas do table.insert(lands, a) end
end
if ItemsConfig then
	for id in ItemsConfig.Items do table.insert(items, id) end
end
table.sort(tools)
table.sort(items)

-- ---------- window ----------
local DARK, MID, LIGHT = Color3.fromRGB(28, 28, 34), Color3.fromRGB(55, 55, 70), Color3.fromRGB(220, 220, 225)
local GREEN, RED = Color3.fromRGB(40, 120, 60), Color3.fromRGB(130, 45, 45)

local old = player:WaitForChild("PlayerGui"):FindFirstChild("DevPanelGui") -- left over from before a respawn
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "DevPanelGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- or the picker's own buttons draw behind it
gui.Parent = player.PlayerGui

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do inst[key] = value end
	if inst:IsA("GuiObject") then inst.BorderSizePixel = 0 end
	if inst:IsA("TextButton") or inst:IsA("TextLabel") or inst:IsA("TextBox") then
		inst.Font = Enum.Font.GothamMedium
		inst.TextSize = 13
		inst.TextColor3 = props.TextColor3 or LIGHT
		inst.TextWrapped = true
	end
	if inst:IsA("TextButton") or inst:IsA("TextBox") then
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, inst)
	end
	inst.Parent = parent
	return inst
end

local toggle = new("TextButton", { Name = "Toggle", Size = UDim2.fromOffset(52, 32), AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = RED, BackgroundTransparency = 0.3, Text = "ADMIN" }, gui)
-- (2027-01-02) on a touch screen the middle of the left edge is full (goggles, lantern, scarab): there it stands beside the Shop button
task.spawn(function()
	while toggle.Parent do
		local touch = (UIS.TouchEnabled and (not UIS.KeyboardEnabled or UIS.PreferredInput == Enum.PreferredInput.Touch)) or Players.LocalPlayer:GetAttribute("ForceMobileHud") == true
		local shop = touch and gui.Parent and gui.Parent:FindFirstChild("ShopButton", true)
		if shop and shop.AbsoluteSize.X > 1 then
			local at = shop.AbsolutePosition - gui.AbsolutePosition
			toggle.AnchorPoint, toggle.Position = Vector2.new(1, 0.5), UDim2.fromOffset(at.X - 10, at.Y + shop.AbsoluteSize.Y / 2)
		else
			toggle.AnchorPoint, toggle.Position = Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, 0)
		end
		task.wait(1)
	end
end)
local panel = new("Frame", { Name = "Panel", Size = UDim2.new(0, 336, 0.88, 0), AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 56, 0.5, 0), BackgroundColor3 = DARK, Visible = false, Active = true }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, panel)
new("UISizeConstraint", { MaxSize = Vector2.new(336, 600) }, panel)

new("TextLabel", { Size = UDim2.new(1, -50, 0, 30), Position = UDim2.fromOffset(10, 2), BackgroundTransparency = 1,
	Text = "Admin Panel  (F4)", TextXAlignment = Enum.TextXAlignment.Left }, panel)
local close = new("TextButton", { Size = UDim2.fromOffset(32, 28), Position = UDim2.new(1, -38, 0, 4), BackgroundColor3 = RED, Text = "X" }, panel)
local targetButton = new("TextButton", { Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 34), BackgroundColor3 = Color3.fromRGB(45, 70, 110), Text = "Target: Me" }, panel)
local tabBar = new("Frame", { Size = UDim2.new(1, -12, 0, 56), Position = UDim2.fromOffset(6, 68), BackgroundTransparency = 1 }, panel)
new("UIGridLayout", { CellSize = UDim2.new(1 / 6, -4, 0, 26), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)
local status = new("TextLabel", { Name = "Status", Size = UDim2.new(1, -12, 0, 44), Position = UDim2.new(0, 6, 1, -48), BackgroundColor3 = Color3.fromRGB(20, 20, 26),
	Text = "Ready." }, panel)

local pages, tabButtons, order = {}, {}, 0
local page
local function openTab(name)
	for other, frame in pages do
		frame.Visible = other == name
		tabButtons[other].BackgroundColor3 = if other == name then Color3.fromRGB(90, 90, 130) else MID
	end
end
local function tab(name)
	order += 1
	page = new("ScrollingFrame", { Name = name, Size = UDim2.new(1, -12, 1, -182), Position = UDim2.fromOffset(6, 128), BackgroundTransparency = 1,
		ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	pages[name] = page
	tabButtons[name] = new("TextButton", { Name = name, LayoutOrder = order, BackgroundColor3 = MID, Text = name }, tabBar)
	tabButtons[name].TextSize = 11
	tabButtons[name].Activated:Connect(function() openTab(name) end)
end
local function row(height)
	order += 1
	local f = new("Frame", { Size = UDim2.new(1, -8, 0, height or 34), BackgroundTransparency = 1, LayoutOrder = order }, page)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	return f
end
local function button(parent, text, width, onClick)
	local b = new("TextButton", { Size = UDim2.new(0, width, 1, 0), BackgroundColor3 = MID, Text = text }, parent)
	b.Activated:Connect(function() onClick(b) end)
	return b
end
local function box(parent, placeholder, width)
	return new("TextBox", { Size = UDim2.new(0, width, 1, 0), BackgroundColor3 = Color3.fromRGB(20, 20, 26), PlaceholderText = placeholder, Text = "", ClearTextOnFocus = false }, parent)
end
local function label(parent, text, width)
	return new("TextLabel", { Size = UDim2.new(0, width, 1, 0), BackgroundTransparency = 1, Text = text }, parent)
end
local function head(text)
	label(row(22), text, 312).Font = Enum.Font.GothamBold
end
local function cycle(parent, prefix, list, width, show)
	local at = 1
	local b = button(parent, prefix .. (list[1] and show(list[1]) or "-"), width, function(b)
		if #list == 0 then return end
		at = at % #list + 1
		b.Text = prefix .. show(list[at])
	end)
	return function() return list[at] end, b
end

-- ---------- target ----------
local target = player -- a Player, or "all"
local function targetPlayer() -- for lights and counts
	return if target == "all" then player else target
end
local function setTarget(who)
	target = who
	targetButton.Text = "Target: " .. (if who == "all" then "EVERYONE (only some buttons)" elseif who == player then "Me" else who.Name)
end
local picker = new("Frame", { Size = UDim2.new(1, -12, 1, -74), Position = UDim2.fromOffset(6, 68), BackgroundColor3 = DARK, Visible = false, ZIndex = 5, Active = true }, panel)
local search = new("TextBox", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.fromRGB(20, 20, 26), PlaceholderText = "Search players", Text = "", ClearTextOnFocus = false }, picker)
local found = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -38), Position = UDim2.fromOffset(0, 38), BackgroundTransparency = 1, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, picker)
new("UIListLayout", { Padding = UDim.new(0, 4) }, found)
local function fillPicker()
	for _, child in found:GetChildren() do
		if child:IsA("TextButton") then child:Destroy() end
	end
	local want = string.lower(search.Text)
	local function entry(text, who)
		local b = new("TextButton", { Size = UDim2.new(1, -8, 0, 32), BackgroundColor3 = MID, Text = text }, found)
		b.Activated:Connect(function()
			setTarget(who)
			picker.Visible = false
		end)
	end
	if want == "" then
		entry("Me", player)
		entry("Everyone in this server", "all")
	end
	for _, p in Players:GetPlayers() do
		if p ~= player and (want == "" or string.find(string.lower(p.Name), want, 1, true) or string.find(string.lower(p.DisplayName), want, 1, true)) then
			entry(`{p.DisplayName} (@{p.Name})`, p)
		end
	end
end
targetButton.Activated:Connect(function()
	picker.Visible = not picker.Visible
	if picker.Visible then fillPicker() end
end)
search:GetPropertyChangedSignal("Text"):Connect(fillPicker)
Players.PlayerAdded:Connect(function() if picker.Visible then fillPicker() end end)
Players.PlayerRemoving:Connect(function(p)
	if target == p then
		setTarget(player)
		status.Text = p.Name .. " left. Target is you again."
	end
	if picker.Visible then task.defer(fillPicker) end
end)

-- ---------- confirm box ----------
local ask = new("Frame", { Size = UDim2.new(1, -30, 0, 150), Position = UDim2.new(0, 15, 0.5, -75), BackgroundColor3 = Color3.fromRGB(60, 40, 40), Visible = false, ZIndex = 10, Active = true }, panel)
new("UICorner", {}, ask)
local askText = new("TextLabel", { Size = UDim2.new(1, -16, 1, -54), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 1, Text = "", ZIndex = 10 }, ask)
local yes = new("TextButton", { Size = UDim2.new(0.5, -12, 0, 36), Position = UDim2.new(0, 8, 1, -44), BackgroundColor3 = GREEN, Text = "Yes, do it", ZIndex = 11 }, ask)
local no = new("TextButton", { Size = UDim2.new(0.5, -12, 0, 36), Position = UDim2.new(0.5, 4, 1, -44), BackgroundColor3 = MID, Text = "Cancel", ZIndex = 11 }, ask)
local waiting -- the request the confirm box is about

-- ---------- calling the server ----------
local busy = false
local function say(ok, message)
	status.Text = (if ok then "OK: " else "Failed: ") .. tostring(message)
	status.TextColor3 = if ok then Color3.fromRGB(150, 235, 160) else Color3.fromRGB(255, 160, 150)
end
local function send(action, who, args)
	busy = true
	status.Text, status.TextColor3 = "Working...", LIGHT
	task.spawn(function()
		local ok, success, message, needs = pcall(function()
			return remote:InvokeServer(action, who, args, HttpService:GenerateGUID(false))
		end)
		busy = false
		if not ok then
			say(false, "No answer from the server")
		elseif needs == "confirm" then
			waiting = { action = action, who = who, args = args }
			askText.Text = tostring(message)
			ask.Visible = true
			status.Text = "Waiting for your yes."
		else
			say(success, message)
		end
	end)
end
local function call(action, args)
	if busy or ask.Visible then return end -- no double presses
	local who = if target == "all" then "all" else target.UserId
	send(action, who, args or {})
end
yes.Activated:Connect(function()
	ask.Visible = false
	local w = waiting
	waiting = nil
	if w and not busy then
		local args = table.clone(w.args)
		args.confirm = true
		send(w.action, w.who, args)
	end
end)
no.Activated:Connect(function()
	ask.Visible, waiting = false, nil
	status.Text = "Cancelled."
end)
local function number(textBox)
	return tonumber(textBox.Text)
end

local lights = {}
local function light(b, on)
	table.insert(lights, function()
		b.BackgroundColor3 = if on(targetPlayer()) then GREEN else MID
	end)
end

-- ---------- Players ----------
tab("Players")
local r = row()
button(r, "Heal", 102, function() call("heal") end)
button(r, "Kill", 102, function() call("kill") end)
button(r, "Respawn", 102, function() call("respawn") end)
r = row()
button(r, "God ON", 154, function() call("god", { on = true }) end)
button(r, "God OFF", 154, function() call("god", { on = false }) end)
r = row()
button(r, "Bring target", 154, function() call("bring") end)
button(r, "Go to target", 154, function() call("tp_to") end)

-- ---------- Items ----------
tab("Items")
head("Water tools (saved)")
r = row()
local tool = cycle(r, "Tool: ", tools, 180, tostring)
button(r, "Give", 60, function() call("water_give", { id = tool() }) end)
button(r, "Give all", 64, function() call("water_give_all") end)
head("Bag items (this visit only)")
r = row()
local item = cycle(r, "Item: ", items, 200, tostring)
local itemAmount = box(r, "amount", 108)
itemAmount.Text = "1"
r = row()
button(r, "Give item", 102, function() call("item_give", { id = item(), amount = number(itemAmount) }) end)
button(r, "Take item", 102, function() call("item_take", { id = item(), amount = number(itemAmount) }) end)
button(r, "Empty bag", 102, function() call("item_clear") end)

-- ---------- Coins ----------
tab("Coins")
head("Coins (saved)")
r = row()
local coinsBox = box(r, "amount", 312)
r = row()
button(r, "Add", 102, function() call("coins_add", { amount = number(coinsBox) }) end)
button(r, "Take", 102, function() call("coins_take", { amount = number(coinsBox) }) end)
button(r, "Set to", 102, function() call("coins_set", { amount = number(coinsBox) }) end)

-- ---------- Water ----------
tab("Water")
r = row()
button(r, "Refill water", 312, function() call("water_refill") end)
r = row()
local percent = box(r, "0 to 100 %", 200)
button(r, "Set water %", 108, function() call("water_set", { percent = number(percent) }) end)
head("Endless water, my own, this visit")
r = row()
button(r, "Endless ON", 154, function() call("infinite_water", { on = true }) end)
button(r, "Endless OFF", 154, function() call("infinite_water", { on = false }) end)

-- ---------- Boosts ----------
tab("Boosts")
head("Add boost time (saved until used up)")
r = row()
local boost = cycle(r, "Boost: ", { "DoubleGold", "DoubleWater", "Growth", "Luck" }, 180, tostring)
local minutes = box(r, "minutes", 60)
minutes.Text = "15"
button(r, "Give", 64, function() call("boost_give", { id = boost(), minutes = number(minutes) }) end)
head("On / off (green = running)")
if Money then
	for _, pair in { { { "DoubleGold", "2x Gold" }, { "DoubleWater", "2x Water" } }, { { "Growth", "Restoration" }, { "Luck", "Luck" } } } do
		r = row()
		for _, def in pair do
			local b = button(r, def[2], 154, function() call("boost_toggle", { id = def[1] }) end)
			light(b, function(who) return Money.boostLeft(who, def[1]) > 0 end)
		end
	end
end
head("Lend a pass (this visit only)")
local passes = { { "Camel", "Camel Rider" }, { "Teleport", "Teleport" }, { "Sprint", "Sprint" }, { "AutoRefill", "Auto Refill" }, { "Jetpack", "Water Jetpack" }, { "MagicStaff", "Magic Staff" }, { "ExoSuit", "Exo-Suit" } }
for i, def in passes do
	if i % 2 == 1 then r = row() end
	local b = button(r, def[2], 154, function() call("pass_toggle", { id = def[1] }) end)
	light(b, function(who) return who:GetAttribute("Pass_" .. def[1]) == true end)
end

-- ---------- Unlocks ----------
tab("Unlocks")
head("Tool upgrades (saved)")
r = row()
button(r, "Max upgrades", 154, function() call("upgrades_max") end)
button(r, "Reset upgrades", 154, function() call("upgrades_reset") end)
head("Scout Goggles")
r = row()
button(r, "Ability tier", 102, function() call("goggles_tier", { path = "Core" }) end)
button(r, "Storm tier", 102, function() call("goggles_tier", { path = "Storm" }) end)
button(r, "Ping now", 102, function() call("goggles_ping") end)
head("Milestone rewards (test)")
for i, at in { 15, 25, 35, 50, 75, 100 } do
	if i % 3 == 1 then r = row() end
	button(r, at .. "%", 102, function() call("mile_try", { at = at }) end)
end
r = row()
button(r, "Water cloak on / off", 154, function() call("cloak_toggle") end)
button(r, "Stop the timers", 154, function() call("mile_stop") end)

-- ---------- Finds (artifacts) ----------
local COLORS = { Common = Color3.fromRGB(214, 214, 214), Uncommon = Color3.fromRGB(98, 226, 110), Rare = Color3.fromRGB(74, 178, 255),
	Legendary = Color3.fromRGB(255, 200, 60), OneOfAKind = Color3.fromRGB(206, 120, 255) }
tab("Finds")
head("Discovery scenes (only a show)")
r = row()
for _, def in { { "Common", "Common" }, { "Uncommon", "Uncommon" }, { "Rare", "Rare" } } do
	button(r, def[2], 102, function() call("find_show", { rarity = def[1] }) end).TextColor3 = COLORS[def[1]]
end
r = row()
for _, def in { { "Legendary", "Legendary" }, { "OneOfAKind", "One of a Kind" } } do
	button(r, def[2], 154, function() call("find_show", { rarity = def[1] }) end).TextColor3 = COLORS[def[1]]
end
button(row(), "Play all five", 312, function() call("find_show_all") end)
head("Artifacts (saved)")
r = row()
button(r, "Add one of each", 154, function() call("artifact_add_all") end)
button(r, "Remove all", 154, function() call("artifact_remove_all") end)
button(row(), "Reset artifacts, shelf and scarabs", 312, function() call("artifact_reset") end)
local artifactPage, artifactRows = page, {}

-- ---------- World ----------
tab("World")
head("Time and weather (everyone, this server)")
r = row()
local timeBox = box(r, "0 to 24", 200)
button(r, "Set time", 108, function() call("time", { hour = number(timeBox) }) end)
r = row()
for _, def in { { "Dawn", 6 }, { "Noon", 12 }, { "Dusk", 18 }, { "Night", 0 } } do
	button(r, def[1], 75, function() call("time", { hour = def[2] }) end)
end
button(row(), "Freeze / run clock", 312, function() call("freeze_time") end)
r = row()
for _, kind in { "Clear", "Sandstorm", "Heatwave" } do
	button(r, kind, 102, function() call("weather", { kind = kind }) end)
end
head("Grow ground around target (saved)")
r = row()
for _, radius in { 8, 16, 32 } do
	button(r, radius .. " studs", 102, function() call("restore_here", { radius = radius }) end)
end
head("Restore a whole land (saved, takes 2 min)")
r = row()
local restoreLand = cycle(r, "Land: ", areas, 220, function(a) return a.name end)
button(r, "Restore", 88, function() local a = restoreLand() if a then call("restore_area", { id = a.id }) end end)

-- ---------- Move ----------
tab("Move")
r = row()
local area = cycle(r, "Place: ", areas, 220, function(a) return a.name end)
button(r, "Go", 88, function() local a = area() if a then call("tp_area", { id = a.id }) end end)
r = row()
button(r, "Sky lobby", 154, function() call("tp_lobby") end)
button(r, "Back to desert", 154, function() call("tp_desert") end)
r = row()
local speedBox = box(r, "walk speed, 0 to 120", 200)
button(r, "Set speed", 108, function() call("speed", { value = number(speedBox) }) end)
r = row()
local jumpBox = box(r, "jump power, 0 to 200", 200)
button(r, "Set jump", 108, function() call("jump", { value = number(jumpBox) }) end)
button(row(), "Normal speed and jump", 312, function() call("speed_reset") end)
head("Flight (me). Space up, Left Ctrl down")
r = row()
button(r, "Fly ON", 154, function() call("fly", { on = true }) end)
button(r, "Fly OFF", 154, function() call("fly", { on = false }) end)

-- ---------- Events ----------
tab("Events")
head("Announcement (this server)")
r = row(54)
local words = box(r, "message, up to 150 letters", 220)
button(r, "Send", 88, function() call("announce", { text = words.Text }) end)
head("Fireworks (everyone, only a show)")
r = row()
local show = cycle(r, "Land: ", lands, 220, function(a) return a.name end)
button(r, "Play", 88, function() local a = show() if a then call("area_show", { id = a.id }) end end)
head("Thunder Cloud (saved)")
r = row()
button(r, "+1 Thunder Cloud", 154, function() call("storm_give") end)
button(r, "Skip its wait", 154, function() call("storm_ready") end)
head("Cutscenes (me)")
r = row()
button(r, "Play Intro", 154, function() call("intro_play") end)
button(r, "Reset intro flag", 154, function() call("intro_reset") end)
r = row()
button(r, "Play Outro", 154, function() call("outro_play") end)
button(r, "Reset ending", 154, function() call("outro_reset") end)
head("Shop offer preview (my screen)")
do
	local OFFERS, at = { "Camel", "DoubleGold", "DoubleWater", "Sprint", "Teleport", "ThunderCloud", "AutoRefill", "Jetpack", "ExoSuit", "MagicStaff" }, 0
	button(row(), "Show a shop offer", 312, function()
		at = at % #OFFERS + 1
		player:SetAttribute("SpotlightNow", OFFERS[at])
	end)
end
head("Fresh start (wipes MY save)")
button(row(), "FreshStartRun", 312, function() call("freshstartrun") end).BackgroundColor3 = RED

-- ---------- Log ----------
tab("Log")
local logPage = page
local function showLog()
	local ok, success, entries = pcall(function()
		return remote:InvokeServer("log")
	end)
	for _, child in logPage:GetChildren() do
		if child.Name == "Line" then child:Destroy() end
	end
	if not (ok and success and type(entries) == "table") then return end
	for i, e in entries do
		local who = e.target and Players:GetPlayerByUserId(e.target)
		local line = new("TextLabel", { Name = "Line", Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			LayoutOrder = order + i, TextXAlignment = Enum.TextXAlignment.Left,
			Text = `{os.date("%H:%M:%S", e.at)} {e.name}: {e.action} {e.detail} -> {if who then who.Name else e.target or "-"}  [{e.result}{if e.reason then ": " .. e.reason else ""}]` }, logPage)
		line.TextColor3 = if e.result == "ok" then LIGHT else Color3.fromRGB(255, 160, 150)
	end
end
button(row(), "Refresh", 312, showLog)
tabButtons.Log.Activated:Connect(showLog)
openTab("Players")

-- ---------- artifact lines ----------
task.spawn(function()
	local ok, success, list = pcall(function()
		return remote:InvokeServer("artifact_list")
	end)
	if not (ok and success and type(list) == "table") then return end
	page = artifactPage
	for _, artifact in list do
		local line = row()
		local name = label(line, artifact.name, 110)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = COLORS[artifact.rarity] or LIGHT
		artifactRows[artifact.id] = label(line, "-", 36)
		button(line, "See", 40, function() call("find_show", { id = artifact.id }) end)
		button(line, "Remove", 58, function() call("artifact_remove", { id = artifact.id }) end)
		button(line, "Add", 48, function() call("artifact_add", { id = artifact.id }) end)
	end
end)
task.spawn(function()
	while gui.Parent do
		if panel.Visible then
			for _, update in lights do update() end
			local who = targetPlayer()
			for id, count in artifactRows do
				local held = who:GetAttribute("Art_" .. id) or 0
				count.Text = if held > 0 then "x" .. held elseif who:GetAttribute("Shelf_" .. id) == true then "sold" else "-"
			end
		end
		task.wait(0.25)
	end
end)

-- ---------- open / close ----------
local function flip()
	panel.Visible = not panel.Visible
	if not panel.Visible then picker.Visible, ask.Visible, waiting = false, false, nil end
end
toggle.Activated:Connect(flip)
close.Activated:Connect(flip)
UIS.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.F4 then flip() end
end)
-- out of the picture while a discovery scene plays
local function clear()
	gui.Enabled = player.PlayerGui:GetAttribute("ArtifactReveal") ~= true
end
local link = player.PlayerGui:GetAttributeChangedSignal("ArtifactReveal"):Connect(clear)
gui.Destroying:Connect(function() link:Disconnect() end)
clear()

-- ---------- flight (the server sets AdminFly on the admin; this screen does the moving) ----------
local upDown = new("Frame", { Size = UDim2.fromOffset(60, 124), Position = UDim2.new(1, -150, 0.5, -90), BackgroundTransparency = 1, Visible = false }, gui)
local touchUp, touchDown = 0, 0
local function pad(text, y, set)
	local b = new("TextButton", { Size = UDim2.fromOffset(60, 58), Position = UDim2.fromOffset(0, y), BackgroundColor3 = MID, BackgroundTransparency = 0.3, Text = text }, upDown)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then set(1) end
	end)
	b.InputEnded:Connect(function() set(0) end)
end
pad("UP", 0, function(v) touchUp = v end)
pad("DOWN", 64, function(v) touchDown = v end)

local velocity, attachment
local function land()
	if velocity then velocity:Destroy() velocity = nil end
	if attachment then attachment:Destroy() attachment = nil end
	upDown.Visible = false
end
RunService.Heartbeat:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if player:GetAttribute("AdminFly") ~= true or not (humanoid and root) or humanoid.SeatPart or humanoid.Health <= 0 then
		if velocity then land() end
		return
	end
	if not velocity or velocity.Parent ~= root then
		land()
		attachment = new("Attachment", { Name = "AdminFlyAt" }, root)
		velocity = new("LinearVelocity", { Name = "AdminFlyVelocity", Attachment0 = attachment, MaxForce = 1e7, RelativeTo = Enum.ActuatorRelativeTo.World }, root)
	end
	upDown.Visible = UIS.TouchEnabled
	local typing = UIS:GetFocusedTextBox() ~= nil
	local up = math.max(touchUp, if not typing and UIS:IsKeyDown(Enum.KeyCode.Space) then 1 else 0)
	local down = math.max(touchDown, if not typing and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then 1 else 0)
	velocity.VectorVelocity = humanoid.MoveDirection * 70 + Vector3.new(0, (up - down) * 55, 0)
end)
gui.Destroying:Connect(land)
