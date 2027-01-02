-- Tools: builds the water tools, keeps each tool's water and capacity, refills them and puts one in the hand.
-- Every water tool is a Tool with the attributes WaterTool (its id in Config.Tools), Capacity and Water.
-- A tool's capacity comes from ToolStats: its base, the player's area rewards (AreaBonus) and its Capacity upgrade.
-- PlayerData saves each tool's water and the tool in hand (waterOf, heldId) and puts them back (setWater, equip).
-- The bottle is the Items kit's HalfWaterBottle (adopted here); every other tool is built from its model in ToolModels.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)
local ToolModels = require(script.Parent.ToolModels)
local Analytics = require(script.Parent.Parent.Analytics)
local Monetization = require(ReplicatedStorage.Shared:WaitForChild("Monetization"))
local TutorialSteps = require(ReplicatedStorage.Shared:WaitForChild("TutorialConfig")).Steps

local Tools = {}
local owned = {} -- [player] = { [toolId] = water left }, so a tool survives death
local kept = {} -- the same for tools the Items kit hands out
local lastHeld = {} -- [player] = the id of the water tool last in hand

-- (2026-12-07, owner brief "Dual Water Guns") The left gun's hand: R15 LeftHand at its LeftGripAttachment, or the R6
-- Left Arm at the same place a Tool's grip uses on the right.
local function leftMount(character)
	local hand = character:FindFirstChild("LeftHand")
	if hand and hand:IsA("BasePart") then
		local attachment = hand:FindFirstChild("LeftGripAttachment")
		return hand, if attachment then attachment.CFrame else CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	end
	local arm = character:FindFirstChild("Left Arm")
	if arm and arm:IsA("BasePart") then
		return arm, CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	end
	return nil
end

-- The second gun of a two-handed tool (a Model LeftGun with a LeftHandle): its parts are welded to LeftHandle, and while
-- the tool is in hand LeftHandle is welded to the left hand (LeftGunGrip), so both guns are held and follow the hands.
-- Unequipping drops the weld and ends the firing turn (Use: the next shot is the left gun's again).
local function rigLeftGun(tool)
	local leftGun = tool:FindFirstChild("LeftGun")
	local leftHandle = leftGun and leftGun:FindFirstChild("LeftHandle")
	if not leftHandle then
		return
	end
	for _, part in leftGun:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			if part ~= leftHandle then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = leftHandle
				weld.Part1 = part
				weld.Parent = part
			end
		end
	end
	local grip
	local function drop()
		if grip then
			grip:Destroy()
			grip = nil
		end
	end
	tool.Equipped:Connect(function()
		drop()
		local character = tool.Parent
		local hand, c0 = leftMount(character)
		if not hand then
			return
		end
		grip = Instance.new("Weld")
		grip.Name = "LeftGunGrip"
		grip.Part0 = hand
		grip.Part1 = leftHandle
		grip.C0 = c0
		grip.C1 = ToolModels.LEFT_GRIP:Inverse() -- the gun parts already sit at GUN_GRIP from LeftHandle
		grip.Parent = leftHandle
		tool:SetAttribute("DualNext", "L")
	end)
	tool.Unequipped:Connect(function()
		drop()
		tool:SetAttribute("DualNext", "L")
	end)
end

-- (2026-12-07) A tool with a Model Backpack (the Water Sprayer's tank): its parts are welded to PackHandle, and while
-- the tool is in hand PackHandle is welded to the middle of the upper back (PackGrip), so the tank is worn and the hose
-- (a Beam in the tool) runs from it to the wand in the right hand.
local function rigBackpack(tool)
	local pack = tool:FindFirstChild("Backpack")
	local packHandle = pack and pack:FindFirstChild("PackHandle")
	if not packHandle then
		return
	end
	for _, part in pack:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			if part ~= packHandle and not part:GetAttribute("Rigged") then -- (2026-12-25) Rigged: it has its own joints
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = packHandle
				weld.Part1 = part
				weld.Parent = part
			end
		end
	end
	local grip
	tool.Equipped:Connect(function()
		if grip then
			grip:Destroy()
		end
		local character = tool.Parent
		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if not torso or not torso:IsA("BasePart") then
			return
		end
		grip = Instance.new("Weld")
		grip.Name = "PackGrip"
		grip.Part0 = torso
		grip.Part1 = packHandle
		grip.C0 = CFrame.new(0, 0, torso.Size.Z / 2) * CFrame.new(packHandle:GetAttribute("BackOffset") or Vector3.new(0, 0.1, 0.02)) -- on the back, facing the same way as the body
		grip.Parent = packHandle
	end)
	tool.Unequipped:Connect(function()
		if grip then
			grip:Destroy()
			grip = nil
		end
	end)
end

-- (2026-12-30, owner: Auto Refill "like infinite water") A tool of an Auto Refill owner is full again the moment it spends water:
-- the hand tools, the staff's spells, the camel's canister and the jetpack alike, as all of them keep their water in the
-- attribute Water. It rests during a refill step of the tutorial (that step is about filling a tool at water). Every tankful
-- it gives counts as one refill for the goals: Tools.autoFilled(player), set by Sources.
local fillers = setmetatable({}, { __mode = "k" }) -- [tool] = its fill function
local poured = setmetatable({}, { __mode = "k" }) -- [player] = share of a tank filled since the last one counted
local function endless(player) -- the pass, or (2027-01-01, owner) the minute of infinite water at 25% (Shared.Milestones)
	return Monetization.owns(player, "AutoRefill") or require(ReplicatedStorage.Shared.Milestones).on(player, "Endless")
end
local function keepFull(player, tool)
	if fillers[tool] then
		return
	end
	local function fill()
		local step = TutorialSteps[player:GetAttribute("TutStep") or 0]
		if not endless(player) or (step and step.id == "refill") then
			return
		end
		local capacity, water = tool:GetAttribute("Capacity") or 0, tool:GetAttribute("Water") or 0
		if water < capacity then
			tool:SetAttribute("Water", capacity)
			poured[player] = (poured[player] or 0) + (capacity - water) / capacity
			if poured[player] >= 1 then
				poured[player] -= 1
				if Tools.autoFilled then
					Tools.autoFilled(player)
				end
			end
		end
	end
	fillers[tool] = fill
	for _, name in { "Water", "Capacity" } do
		tool:GetAttributeChangedSignal(name):Connect(function()
			task.defer(fill)
		end)
	end
	task.defer(fill)
end

function Tools.build(id, water, player)
	local def = Config.Tools[id]
	local template = def and ToolModels.template(id)
	if not template then
		return nil
	end
	local tool = Instance.new("Tool")
	tool.Name = id
	tool.ToolTip = def.display
	tool.CanBeDropped = false
	tool.RequiresHandle = not def.wearable
	tool.Grip = ToolModels.GRIP
	local copy = template:Clone()
	local handle = copy.PrimaryPart
	for _, part in copy:GetChildren() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			local pivot = part:GetAttribute("SpinAbout")
			if part ~= handle and typeof(pivot) == "Vector3" then
				-- (2026-12-09) a part that turns in the hand (the Magic Water Staff's orb water): joined by a Motor6D
				-- OrbSpin about that point (the joint's Y is the tool's up), which the screens turn (MagicStaffIdle)
				local motor = Instance.new("Motor6D")
				motor.Name = "OrbSpin"
				motor.Part0 = handle
				motor.Part1 = part
				motor.C0 = handle.CFrame:ToObjectSpace(CFrame.new(pivot))
				motor.C1 = part.CFrame:ToObjectSpace(CFrame.new(pivot))
				motor.Parent = part
			elseif part ~= handle then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = handle
				weld.Part1 = part
				weld.Parent = part
			end
		end
	end
	for _, child in copy:GetChildren() do
		child.Parent = tool
	end
	copy:Destroy()
	rigLeftGun(tool) -- (2026-12-07) Dual Water Guns: the gun for the left hand
	rigBackpack(tool) -- (2026-12-07) Water Sprayer: the tank on the back
	tool:SetAttribute("WaterTool", id)
	tool:SetAttribute("Capacity", ToolStats.capacity(player, id))
	tool:SetAttribute("Water", water)
	keepFull(player, tool)
	return tool
end

local function isWaterTool(thing)
	return thing:IsA("Tool") and thing:GetAttribute("WaterTool") ~= nil
end

-- The player's water tools: the one in hand first, then the backpack.
function Tools.list(player)
	local list = {}
	for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		for _, child in container:GetChildren() do
			if isWaterTool(child) then
				table.insert(list, child)
			end
		end
	end
	return list
end

function Tools.find(player, id)
	for _, tool in Tools.list(player) do
		if tool:GetAttribute("WaterTool") == id then
			return tool
		end
	end
	return nil
end

-- Puts every tool the player owns into the backpack, if it is not already there.
function Tools.ensure(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not backpack or not humanoid or humanoid.Health <= 0 then
		return
	end
	-- (2026-12-09) Robux tools (a Config `pass`, not ride-only like the camel's water skin): a pass owner keeps theirs
	-- like any owned tool (the Magic Water Staff)
	owned[player] = owned[player] or {}
	for id, def in Config.Tools do
		if def.pass and not def.rideOnly and owned[player][id] == nil and ToolStats.owns(player, id) then
			owned[player][id] = ToolStats.capacity(player, id) * def.startFill
		end
	end
	for id, water in owned[player] or {} do
		if not Tools.find(player, id) then
			local tool = Tools.build(id, water, player)
			if tool then
				tool:GetAttributeChangedSignal("Water"):Connect(function()
					if owned[player] then
						owned[player][id] = tool:GetAttribute("Water")
					end
				end)
				tool.Parent = backpack
			end
		end
	end
end

-- Gives a player a tool they keep (through death). Items-kit tools (Config item) come from the kit, not from here.
function Tools.give(player, id)
	local def = Config.Tools[id]
	if not def or def.item or def.rideOnly then -- (2026-12-27) the camel's water only exists on the camel (CamelReserve)
		return false
	end
	owned[player] = owned[player] or {}
	if owned[player][id] == nil then
		owned[player][id] = ToolStats.capacity(player, id) * def.startFill
	end
	Tools.ensure(player)
	return true
end

-- Fills the water tool in hand. (2027-01-01, owner) Only that one: with empty hands it used to fill every tool in the bag.
-- `all` (the DEV panel): every water tool.
-- Returns "refilled", "full" (nothing needed water) or "none" (no water tool in hand).
function Tools.refill(player, all)
	local targets = {}
	local held = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if held and isWaterTool(held) then
		targets = { held }
	elseif all then
		for _, tool in Tools.list(player) do
			table.insert(targets, tool)
		end
	end
	if #targets == 0 then
		return "none"
	end
	-- (2026-12-25) a worn jetpack fills over a few seconds (ServerScriptService.Jetpack sets Tools.fillWorn)
	if held and targets[1] == held and Config.Tools[held:GetAttribute("WaterTool")].wearable and Tools.fillWorn then
		return Tools.fillWorn(player, held)
	end
	local filled = false
	for _, tool in targets do
		local capacity = tool:GetAttribute("Capacity")
		if (tool:GetAttribute("Water") or 0) < capacity then
			tool:SetAttribute("Water", capacity)
			filled = true
		end
	end
	if filled then
		Analytics.firstRefill(player)
	end
	return if filled then "refilled" else "full"
end

-- An Items-kit tool that Config says is a water tool gets water and a capacity. The kit hands it out again
-- after a death, so its water is remembered here and put back.
local function adopt(player, tool)
	local item = tool:IsA("Tool") and tool:GetAttribute("Item")
	if not item or tool:GetAttribute("WaterTool") then
		return
	end
	for id, def in Config.Tools do
		if def.item == item then
			kept[player] = kept[player] or {}
			if kept[player][id] == nil then
				kept[player][id] = def.capacity * def.startFill
			end
			tool:SetAttribute("WaterTool", id)
			tool:SetAttribute("Capacity", ToolStats.capacity(player, id))
			tool:SetAttribute("Water", kept[player][id])
			keepFull(player, tool)
			tool:GetAttributeChangedSignal("Water"):Connect(function()
				if kept[player] then
					kept[player][id] = tool:GetAttribute("Water")
				end
			end)
			return
		end
	end
end

-- The bottom-left water HUD reads the player's Water and WaterCapacity: they follow the water tool in hand
-- (0 and 0 when none is held).
local function showHeld(player)
	local held = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if held and isWaterTool(held) then
		lastHeld[player] = held:GetAttribute("WaterTool")
		player:SetAttribute("WaterCapacity", held:GetAttribute("Capacity") or 0)
		player:SetAttribute("Water", held:GetAttribute("Water") or 0)
	else
		player:SetAttribute("WaterCapacity", 0)
		player:SetAttribute("Water", 0)
	end
end

-- After an area reward or an upgrade: every water tool of the player gets its new capacity (it is not filled by it).
function Tools.refreshCapacity(player)
	for _, tool in Tools.list(player) do
		local id = tool:GetAttribute("WaterTool")
		if Config.Tools[id] then
			local capacity = ToolStats.capacity(player, id)
			tool:SetAttribute("Capacity", capacity)
			if (tool:GetAttribute("Water") or 0) > capacity then -- (2026-12-28) the scarab with the bigger tanks was sent away
				tool:SetAttribute("Water", capacity)
			end
		end
	end
	showHeld(player)
end

-- Every water tool's water, { [toolId] = water } (for the save).
function Tools.waterOf(player)
	local water = {}
	for id, amount in owned[player] or {} do
		water[id] = amount
	end
	for id, amount in kept[player] or {} do
		water[id] = amount
	end
	return water
end

-- The water tool last in hand (for the save).
function Tools.heldId(player)
	return lastHeld[player]
end

-- Puts saved water back into one of the player's tools (now and after any respawn).
function Tools.setWater(player, id, amount)
	local def = Config.Tools[id]
	local water = math.clamp(amount, 0, ToolStats.capacity(player, id))
	local list = if def.item then kept else owned
	if def.item or (owned[player] and owned[player][id] ~= nil) then
		list[player] = list[player] or {}
		list[player][id] = water
	end
	local tool = Tools.find(player, id)
	if tool then
		tool:SetAttribute("Water", water)
	end
end

-- Puts the player's tool `id` in their hand. Returns whether it could.
function Tools.equip(player, id)
	local tool = Tools.find(player, id)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not tool or not humanoid or humanoid.Health <= 0 then
		return false
	end
	if tool.Parent ~= player.Character then
		humanoid:EquipTool(tool)
	end
	return true
end

local function onCharacter(player, character)
	local following
	local function follow()
		if following then
			following:Disconnect()
			following = nil
		end
		local held = character:FindFirstChildOfClass("Tool")
		if held and isWaterTool(held) then
			following = held:GetAttributeChangedSignal("Water"):Connect(function()
				showHeld(player)
			end)
		end
		showHeld(player)
	end
	character.ChildAdded:Connect(function()
		task.defer(follow) -- after the kit's tool has been adopted
	end)
	character.ChildRemoved:Connect(function()
		task.defer(follow)
	end)
	follow()
	character.ChildAdded:Connect(function(child)
		adopt(player, child)
	end)
	for _, child in character:GetChildren() do
		adopt(player, child)
	end
	task.wait(0.1) -- the new Backpack appears a moment after the character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		backpack.ChildAdded:Connect(function(child)
			adopt(player, child)
		end)
		for _, child in backpack:GetChildren() do
			adopt(player, child)
		end
	end
	Tools.ensure(player)
end

local function onPlayer(player)
	owned[player] = {}
	player:GetAttributeChangedSignal("AreaBonus"):Connect(function()
		Tools.refreshCapacity(player)
	end)
	-- (2026-12-09) a game pass bought or found (ServerScriptService.Monetization sets Pass_<key>): hand over its tool
	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 5) == "Pass_" then
			if player:GetAttribute(name) == false then -- (2026-12-30) the DEV panel took the pass away: its tool goes too
				for _, tool in Tools.list(player) do
					local id = tool:GetAttribute("WaterTool")
					if Config.Tools[id].pass == string.sub(name, 6) and not ToolStats.owns(player, id) then
						owned[player][id] = nil
						tool:Destroy()
					end
				end
			end
			Tools.ensure(player)
		end
		if name == "Pass_AutoRefill" or name == "TutStep" or name == "Mile_Endless" then -- bought just now, or the tutorial's refill step is over
			for _, tool in Tools.list(player) do
				if fillers[tool] then
					fillers[tool]()
				end
			end
		end
	end)
	for _, id in Config.StartTools do
		local def = Config.Tools[id]
		owned[player][id] = def.capacity * def.startFill
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

-- (2027-01-01, owner) A heatwave dries the tools out: each loses `drain` water every `drainEvery` seconds, in the hand or in
-- the bag (Config.Economy.Weather.Heatwave). Not while the title or the story plays; an Auto Refill owner's never do.
local function dryOut()
	while true do
		local heat = Config.Economy.Weather.Heatwave
		task.wait(heat.drainEvery)
		if workspace:GetAttribute("Weather") == "Heatwave" then
			for _, player in Players:GetPlayers() do
				if player:GetAttribute("Playing") == true and player:GetAttribute("InIntro") ~= true and not endless(player) then
					for _, tool in Tools.list(player) do
						local water = tool:GetAttribute("Water") or 0
						if water > 0 then
							tool:SetAttribute("Water", math.max(water - heat.drain, 0))
						end
					end
				end
			end
		end
	end
end

function Tools.start()
	task.spawn(dryOut)
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		task.delay(40, function() -- (2026-12-29) not before their last save is written
			owned[player] = nil
			kept[player] = nil
			lastHeld[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return Tools
