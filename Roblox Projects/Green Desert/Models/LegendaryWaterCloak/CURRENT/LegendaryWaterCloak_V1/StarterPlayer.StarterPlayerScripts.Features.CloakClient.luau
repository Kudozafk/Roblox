-- CloakClient (2027-01-01, owner): puts the Legendary Water Cloak on everyone who has it (Owns_WaterCloak, the reward of a desert that is
-- 100% green; Test_WaterCloak is the DEV panel's loan), on this screen, and keeps it flowing (Shared.Gear.CloakRig). GearHidden_WaterCloak:
-- hidden in the merchant's book. It is put away while the wearer has a jetpack or a water tank on the back, and in their own
-- first-person view. What an avatar wears on its own back would stick through the cloth, so it is not drawn meanwhile. The nearest few flow on every frame, others every second or third; far ones are not drawn.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gear = require(Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
local Rig = require(Shared.Gear:WaitForChild("CloakRig"))
local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("WaterCloak")
local player = Players.LocalPlayer

local FAR, NEAR, FULL = 240, 75, 4 -- studs: drawn at all, with drops and streams; how many flow on every frame
local worn = {} -- [player] = { rig, character, torso, away, owed }

-- the avatar's own things on the back: accessories (no hair or hats) whose middle is behind the torso
local HEAD = { Hat = true, Hair = true, Face = true, Eyebrow = true, Eyelash = true }
local function ownBack(character, hide)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	for _, thing in character:GetChildren() do
		local handle = thing:IsA("Accessory") and thing:FindFirstChild("Handle")
		local at = handle and torso and torso.CFrame:PointToObjectSpace(handle.Position)
		if at and not HEAD[thing.AccessoryType.Name] and at.Z > torso.Size.Z * 0.15 and math.abs(at.Y) < torso.Size.Y * 0.8 then
			for _, part in thing:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = if hide then 1 else 0
				end
			end
		end
	end
end

local function takeOff(who)
	local item = worn[who]
	worn[who] = nil
	if item then
		if item.character.Parent then
			ownBack(item.character, false)
		end
		item.rig:destroy()
	end
end

-- something else on the back
local function backTaken(character)
	if character:GetAttribute("ExoSuit") == true then
		return true -- (2027-01-01) the wearer is the Aqua Exo-Suit: no cloak on it
	end
	for _, child in character:GetChildren() do
		if child:IsA("Tool") and child:FindFirstChild("Backpack") then
			return true
		end
	end
	return false
end

local function check()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, who in Players:GetPlayers() do
		local character = who.Character
		local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local item = worn[who]
		local wanted = torso ~= nil and torso:IsA("BasePart") and humanoid ~= nil and humanoid.Health > 0 and Gear.wearsCloak(who) and (torso.Position - eye).Magnitude < FAR
		if item and (not wanted or item.torso ~= torso or item.size ~= torso.Size) then
			takeOff(who)
			item = nil
		end
		if item then
			ownBack(character, item.shown > 0.5)
		elseif wanted then
			local ok, rig = pcall(Rig.new, template, character, torso, player:GetAttribute("ReducedEffects") ~= true)
			if ok then
				worn[who] = { rig = rig, character = character, torso = torso, size = torso.Size, owed = 0, shown = 1 }
			else
				warn(`[CloakClient] {who.Name}: {rig}`)
			end
		end
	end
	for who in worn do
		if not who.Parent then
			takeOff(who)
		end
	end
end
task.spawn(function()
	while true do
		check()
		task.wait(0.4)
	end
end)
Players.PlayerRemoving:Connect(takeOff)

local count = 0
RunService.PreRender:Connect(function(dt)
	count += 1
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local order = {}
	for who, item in worn do
		if item.torso.Parent then
			item.away = (item.torso.Position - eye).Magnitude
			table.insert(order, { who, item })
		end
	end
	table.sort(order, function(a, b)
		return a[2].away < b[2].away
	end)
	for place, pair in order do
		local who, item = pair[1], pair[2]
		-- put away?
		local hidden = backTaken(item.character)
		if who == player and not hidden then
			local head = item.character:FindFirstChild("Head")
			hidden = head ~= nil and (head.Position - eye).Magnitude < 1.6 or item.torso.LocalTransparencyModifier > 0.5
			if hidden then
				item.shown = 0 -- at once: nothing of it swims through the view
			end
		end
		item.shown = math.clamp(item.shown + (if hidden then -dt else dt) * 4, 0, 1)
		item.rig:show(item.shown)
		item.owed += dt
		local every = if item.shown <= 0 then 30 elseif place <= FULL and item.away < NEAR then 1 elseif item.away < 130 then 2 else 4
		if (count + place) % every == 0 or item.owed > 0.5 then
			local _, seen = camera:WorldToViewportPoint(item.torso.Position)
			if seen or item.away < 14 then
				item.rig:update(item.owed, item.away < NEAR and item.shown > 0)
			end
			item.owed = 0
		end
	end
end)
