-- ThunderBottles (2026-12-06, owner spec "Thunder Cloud in a Bottle"): the single-use Thunder Cloud bottle, all decided
-- here on the server (settings: Shared.ThunderBottle).
--   Owning: the player attribute ThunderBottles lists their unopened bottles' variants in order ("Original,Grey"),
--   saved by Water.PlayerData; each one is a Tool in the backpack (attribute Variant), rebuilt on every respawn.
--   Getting one: the Robux developer product (GameEvents.ThunderBottle "buy"). Its colour is the buyer's next one
--   (blue and grey take turns, Shared.ThunderBottle) and never changes. At most MAX unopened bottles (the buy is refused at MAX).
--   ProcessReceipt grants once per PurchaseId (ThunderReceipts, saved) and only after the save has loaded.
--   Using one ("release", tool): the tool must be in the player's hand and its variant in their list; the bottle is
--   taken off the list and saved, every screen plays the release at the spot in front of the player ("release",
--   owner, variant, position, seed), and the storm there waters a RAIN.size square for LENGTH seconds (the owner earns
--   the coins), the same for both variants.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

if require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then
	return -- lobby servers run none of this
end

local B = require(ReplicatedStorage.Shared.ThunderBottle)
local PlayerData = require(ServerScriptService.Water.PlayerData)
local Analytics = require(ServerScriptService.Analytics)
local Boosts = require(ServerScriptService:WaitForChild("Boosts"))
local Monetization = require(ReplicatedStorage.Shared.Monetization)
local Packs = require(ServerScriptService:WaitForChild("Packs")) -- (2027-01-02)

local events = ReplicatedStorage:FindFirstChild("GameEvents") or Instance.new("Folder")
events.Name = "GameEvents"
events.Parent = ReplicatedStorage
local remote = events:FindFirstChild("ThunderBottle") or Instance.new("RemoteEvent")
remote.Name = "ThunderBottle"
remote.Parent = events

local rng = Random.new()
local Bottles = {}
local function clockNow()
	return workspace:GetServerTimeNow()
end

-- ---------- the list ----------
function Bottles.list(player)
	return B.decode(player:GetAttribute("ThunderBottles"))
end
local function setList(player, list)
	player:SetAttribute("ThunderBottles", B.encode(list))
end

-- Gives the player a new bottle in their next colour (B.take). Returns the variant, or nil when they are full
-- (unless `force`, used only for a paid receipt that raced past the full check).
function Bottles.award(player, force)
	local list = Bottles.list(player)
	if #list >= B.MAX and not force then
		return nil
	end
	local variant = B.take(player)
	table.insert(list, variant)
	setList(player, list)
	return variant
end

-- ---------- the tools ----------
-- The bottle model: the Blender meshes in ReplicatedStorage.ThunderBottleAssets (Bottle_Glass is the handle; the
-- others keep their place relative to it), or plain stand-in parts until they are imported. SCALE: the Blender bottle
-- is ~2 studs tall; in the hand it is 1.6.
local SCALE = 0.8
-- a Weld (not a WeldConstraint) so the screens can swirl the inner cloud by moving its C0
local function weld(a, b)
	local w = Instance.new("Weld")
	w.Name = b.Name .. "Weld"
	w.Part0, w.Part1 = a, b
	w.C0 = a.CFrame:ToObjectSpace(b.CFrame)
	w.Parent = a
end
local function plain(p)
	p.Anchored = false -- (2026-12-30) the imported meshes are anchored: held like that, they pulled the player to them
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	return p
end
local function buildModel(tool, variant)
	local palette = B.palette(variant)
	local assets = ReplicatedStorage:FindFirstChild("ThunderBottleAssets")
	local glassSource = assets and assets:FindFirstChild("Bottle_Glass")
	local handle
	if glassSource then
		handle = plain(glassSource:Clone())
		handle.Name = "Handle"
		handle.Size *= SCALE
		handle.CFrame = CFrame.new()
		handle.Parent = tool
		for _, name in { "Bottle_Cork", "Bottle_Wire", "Bottle_Stones", "Cloud_Core", "Lightning_A", "Lightning_B" } do
			local source = assets:FindFirstChild(name)
			if source then
				local p = plain(source:Clone())
				p.Size *= SCALE
				local rel = glassSource.CFrame:ToObjectSpace(source.CFrame)
				p.CFrame = CFrame.new(rel.Position * SCALE) * rel.Rotation
				p.Parent = tool
				weld(handle, p)
			end
		end
	else
		handle = plain(Instance.new("Part"))
		handle.Name = "Handle"
		handle.Shape = Enum.PartType.Cylinder
		handle.Size = Vector3.new(1.4, 1, 1) * SCALE
		handle.CFrame = CFrame.Angles(0, 0, math.rad(90))
		handle.Parent = tool
		local cork = plain(Instance.new("Part"))
		cork.Name = "Bottle_Cork"
		cork.Shape = Enum.PartType.Cylinder
		cork.Size = Vector3.new(0.3, 0.5, 0.5) * SCALE
		cork.CFrame = CFrame.new(0, 0.85 * SCALE, 0) * CFrame.Angles(0, 0, math.rad(90))
		cork.Parent = tool
		weld(handle, cork)
		local cloud = plain(Instance.new("Part"))
		cloud.Name = "Cloud_Core"
		cloud.Shape = Enum.PartType.Ball
		cloud.Size = Vector3.new(0.7, 0.45, 0.7) * SCALE
		cloud.CFrame = CFrame.new(0, 0.2 * SCALE, 0)
		cloud.Parent = tool
		weld(handle, cloud)
	end
	-- looks (the screens animate them; ThunderBottleClient)
	for _, p in tool:GetChildren() do
		if p:IsA("BasePart") then
			if p.Name == "Handle" then
				p.Material = Enum.Material.Glass
				p.Color = Color3.fromRGB(200, 225, 255)
				p.Transparency = 0.6
			elseif p.Name == "Bottle_Cork" then
				p.Material = Enum.Material.Wood
				p.Color = Color3.fromRGB(150, 98, 52)
			elseif p.Name == "Bottle_Wire" then
				p.Material = Enum.Material.Metal
				p.Color = Color3.fromRGB(150, 155, 162)
			elseif p.Name == "Bottle_Stones" then
				p.Material = Enum.Material.Slate
				p.Color = Color3.fromRGB(30, 34, 44)
			elseif p.Name == "Cloud_Core" then
				p.Material = Enum.Material.SmoothPlastic
				p.Color = palette.INNER
			elseif p.Name:sub(1, 10) == "Lightning_" then
				p.Material = Enum.Material.Neon
				p.Color = palette.BOLT_CORE
				p.Transparency = 1
			end
		end
	end
	local light = Instance.new("PointLight")
	light.Name = "BottleLight"
	light.Color = palette.INNER_GLOW
	light.Range = 7
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = handle
	return handle
end

local function makeTool(variant)
	local tool = Instance.new("Tool")
	tool.Name = "Thunder Cloud"
	tool.ToolTip = "Thunder Cloud in a Bottle"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("ThunderBottle", true)
	tool:SetAttribute("Variant", variant)
	buildModel(tool, variant)
	tool.Grip = CFrame.new(0, -0.1, 0)
	return tool
end

-- Makes the player's bottle tool match their list. (2026-12-30) One tool stands for all of them: it is the next bottle to be opened
-- (its variant), its attribute Count says how many there are, and ReadyAt / ReadyFor let the hotbar count the wait down.
local function sync(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local want = Bottles.list(player)
	local have = {}
	for _, holder in { backpack, player.Character } do
		for _, child in if holder then holder:GetChildren() else {} do
			if child:IsA("Tool") and child:GetAttribute("ThunderBottle") then
				table.insert(have, child)
			end
		end
	end
	local kept = nil
	for _, tool in have do
		if not kept and want[1] and tool:GetAttribute("Variant") == want[1] and not tool:GetAttribute("Used") then
			kept = tool
		else
			tool:Destroy()
		end
	end
	if want[1] then
		local tool = kept or makeTool(want[1])
		tool:SetAttribute("Count", #want)
		tool:SetAttribute("ReadyFor", B.COOLDOWN)
		tool:SetAttribute("ReadyAt", player:GetAttribute("StormReadyAt"))
		if not kept then
			tool.Parent = backpack
		end
	end
end

local function watch(player)
	player:GetAttributeChangedSignal("ThunderBottles"):Connect(function()
		sync(player)
	end)
	player:GetAttributeChangedSignal("StormReadyAt"):Connect(function()
		sync(player)
	end)
	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		sync(player)
	end)
	if player.Character then
		sync(player)
	end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end

-- ---------- buying ----------
local function notice(player, text)
	remote:FireClient(player, "notice", text)
end
local lastAsk = setmetatable({}, { __mode = "k" })
local function buy(player)
	if os.clock() - (lastAsk[player] or 0) < 1 then
		return
	end
	lastAsk[player] = os.clock()
	if #Bottles.list(player) >= B.MAX then
		notice(player, `You can keep {B.MAX} Thunder Clouds. Use one first!`)
		return
	end
	if B.Product.id == 0 then
		notice(player, "The Thunder Cloud is coming soon!")
		return
	end
	MarketplaceService:PromptProductPurchase(player, B.Product.id)
end

-- The game's only ProcessReceipt: the bottle, (2026-12-30) the 15 minute boosts and (2027-01-02) the packs. A purchase is granted once: its
-- PurchaseId is kept in ThunderReceipts and saved with the bottle; until the save has loaded, Roblox is asked to try
-- again later.
local function processReceipt(receipt)
	local boost = Boosts.keyOf(receipt.ProductId)
	local pack = Packs.keyOf(receipt.ProductId)
	if not boost and not pack and (receipt.ProductId ~= B.Product.id or B.Product.id == 0) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- (2027-01-02) a purchase made outside the game arrives as they join, before the save is in: wait for it, or Roblox
	-- would only ask again on their next visit
	local waited = 0
	while player.Parent == Players and not PlayerData.isLoaded(player) and waited < 60 do
		waited += task.wait(0.5)
	end
	if player.Parent ~= Players or not PlayerData.isLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local receipts = {}
	for id in string.gmatch(player:GetAttribute("ThunderReceipts") or "", "[^,]+") do
		table.insert(receipts, id)
	end
	if table.find(receipts, receipt.PurchaseId) then -- given already; Roblox asks again when that could not be saved
		return if PlayerData.save(player) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local words = nil
	if boost then
		Boosts.give(player, boost)
	elseif pack then
		words = Packs.give(player, pack, function(to)
			Bottles.award(to, true)
		end)
	else
		Bottles.award(player, true)
	end
	table.insert(receipts, receipt.PurchaseId)
	while #receipts > 30 do
		table.remove(receipts, 1)
	end
	player:SetAttribute("ThunderReceipts", table.concat(receipts, ","))
	if boost then
		events:WaitForChild("Boost"):FireClient(player, "bought", boost, `{Monetization.Boosts[boost].name} is on for {math.ceil(Monetization.boostLeft(player, boost) / 60)} minutes!`)
	elseif pack then
		events:WaitForChild("Boost"):FireClient(player, "bought", pack, words)
	else
		notice(player, "You got a Thunder Cloud! Hold the bottle and click to let the storm out.")
	end
	if PlayerData.save(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	-- not saved yet: kept in play (autosave writes it with its receipt); Roblox asks again and the receipt check above
	-- stops a second bottle
	return Enum.ProductPurchaseDecision.NotProcessedYet
end
MarketplaceService.ProcessReceipt = processReceipt

-- ---------- releasing ----------
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { workspace.Terrain }

local function rain(player, position) -- (2026-12-30) the storm follows its owner, so the rain falls around them
	local ok, Restore = pcall(require, ServerScriptService.Water.Restore)
	local ok2, Growth = pcall(require, ServerScriptService.Water.Growth)
	if not ok or not ok2 then
		return
	end
	task.wait(B.Timing.storm + 0.8)
	local r = B.RAIN
	local ends = os.clock() + B.LENGTH
	while os.clock() < ends and player.Parent == Players do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		position = if root then root.Position else position
		for _ = 1, r.drops do
			local x = position.X + rng:NextNumber(-r.size / 2, r.size / 2)
			local z = position.Z + rng:NextNumber(-r.size / 2, r.size / 2)
			local hit = workspace:Raycast(Vector3.new(x, position.Y + 60, z), Vector3.new(0, -160, 0), terrainOnly)
			if hit and hit.Material ~= Enum.Material.Water then
				pcall(Growth.waterArea, hit.Position, r.radius * 2, r.amount)
				pcall(Restore.water, hit.Position, r.radius, player)
			end
		end
		task.wait(r.every)
	end
end

local function release(player, tool)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") or not tool:GetAttribute("ThunderBottle") or tool:GetAttribute("Used") then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if tool.Parent ~= character or not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	if not PlayerData.isLoaded(player) then
		return -- the saved wait is not known yet
	end
	local left = B.wait(player)
	if left > 0 then
		notice(player, `The next storm needs time to gather: {B.clock(left)}.`)
		return
	end
	local variant = tool:GetAttribute("Variant")
	local list = Bottles.list(player)
	local at = table.find(list, variant)
	if not at then
		return
	end
	-- the spot: a little in front of the player, on the ground
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local ahead = root.Position + look * 4
	groundParams.FilterDescendantsInstances = { character, workspace:FindFirstChild("ActiveWaterEffects") }
	local hit = workspace:Raycast(ahead + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), groundParams)
	local position = if hit then hit.Position else root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
	-- the bottle is used up: off the list (and the tool gone) before anything else, then saved
	tool:SetAttribute("Used", true)
	player:SetAttribute("StormReadyAt", clockNow() + B.COOLDOWN)
	table.remove(list, at)
	setList(player, list)
	task.spawn(PlayerData.save, player)
	local seed = rng:NextInteger(1, 2 ^ 30)
	remote:FireAllClients("release", player, variant, position, seed)
	Analytics.thunderBottleReleased(player, variant)
	Bottles.lastRelease = { player = player, variant = variant, position = position, seed = seed, at = os.clock() }
	task.spawn(rain, player, position)
end

remote.OnServerEvent:Connect(function(player, action, arg)
	if action == "buy" then
		buy(player)
	elseif action == "release" then
		release(player, arg)
	end
end)

-- Studio only: a BindableFunction "Test" under this script for playtests ("award", player) -> variant,
-- ("lastRelease") -> the last release, ("receipt", player, product id, purchase id) -> what ProcessReceipt says. Never made on a live server.
if RunService:IsStudio() then
	local test = Instance.new("BindableFunction")
	test.Name = "Test"
	test.OnInvoke = function(action, player, productId, purchaseId)
		if action == "receipt" then -- (2027-01-02) a purchase as Roblox would report it, with nothing paid
			return processReceipt({ PlayerId = player.UserId, ProductId = productId, PurchaseId = purchaseId })
		end
		if action == "award" then
			return Bottles.award(player)
		elseif action == "lastRelease" then
			local r = Bottles.lastRelease
			return r and { player = r.player.Name, variant = r.variant, position = r.position, at = r.at }
		end
		return nil
	end
	test.Parent = script
end
