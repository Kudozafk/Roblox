-- RefillPrompt (2026-11-30): one "Refill" prompt that follows the player while they stand at water (any terrain water:
-- the oasis, the spring ponds above the falls, the plunge pools; or a WaterSource part) and one of their water tools is
-- not full. Holding it asks the server to refill (WaterEvents.Refill); the server checks the same rule (Shared.Water.Refill).
-- (2027-01-01, owner) Only the tool in the hand is filled. With empty hands the prompt says to take one out first.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Water.Config)
local Refill = require(ReplicatedStorage.Shared.Water.Refill)
local refillRemote = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Refill")

local player = Players.LocalPlayer

-- an invisible local part carries the prompt, kept just ahead of the player (a prompt on one's own character is not shown)
local holder = Instance.new("Part")
holder.Name = "RefillPromptHolder"
holder.Size = Vector3.new(0.2, 0.2, 0.2)
holder.Transparency = 1
holder.Anchored = true
holder.CanCollide = false
holder.CanTouch = false
holder.CanQuery = false
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "RefillPrompt"
prompt.ActionText = "Refill"
prompt.ObjectText = "Water"
prompt.HoldDuration = Config.RefillSeconds
prompt.MaxActivationDistance = 12
prompt.RequiresLineOfSight = false
-- its own key (F / gamepad X), so it never takes E from the camel's Ride or the villager's Talk prompt by the water
prompt.KeyboardKeyCode = Enum.KeyCode.F
prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
prompt.Parent = holder

prompt.Triggered:Connect(function()
	refillRemote:FireServer()
end)

-- does the tool in hand need water? With none in hand: does any in the bag? The second value: empty-handed
local function needsWater(character)
	local held = character:FindFirstChildOfClass("Tool")
	if held and held:GetAttribute("WaterTool") then
		return (held:GetAttribute("Water") or 0) < (held:GetAttribute("Capacity") or 0), false
	end
	for _, container in { player:FindFirstChildOfClass("Backpack") } do
		if container then
			for _, tool in container:GetChildren() do
				if tool:IsA("Tool") and tool:GetAttribute("WaterTool") then
					if (tool:GetAttribute("Water") or 0) < (tool:GetAttribute("Capacity") or 0) then
						return true, true
					end
				end
			end
		end
	end
	return false, true
end

while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local show = false
	local needs, bare = false, false
	if root and humanoid and humanoid.Health > 0 then
		needs, bare = needsWater(character)
	end
	if needs then
		local feet = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
		local near, name, source = Refill.near(feet, 0, { character, holder, workspace:FindFirstChild("AimRing") })
		if near then
			show = true
			prompt.ObjectText = if bare then "Hold a water tool first" else name or "Water"
			prompt.HoldDuration = Config.RefillSeconds * (source and tonumber(source:GetAttribute("HoldShare")) or 1) -- (2026-12-27) a well's Flow upgrade
			holder.CFrame = CFrame.new(root.Position + root.CFrame.LookVector * 2)
		end
	end
	if show then
		holder.Parent = workspace
	else
		holder.Parent = nil
	end
	task.wait(if show then 0.1 else 0.25)
end
