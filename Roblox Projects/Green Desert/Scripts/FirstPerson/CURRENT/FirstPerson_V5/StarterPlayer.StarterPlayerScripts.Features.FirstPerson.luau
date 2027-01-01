-- First-person view: the camera sits at the character's eyes, the body is hidden from the player's own view,
-- and a small white dot marks the centre of the screen. Press C to switch to third person and back.
-- The mode is the LocalPlayer attribute ThirdPerson: C, the Settings panel and the touch Camera button all set it.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local THIRD_PERSON_ZOOM = { min = 10, max = 24, start = 14 } -- studs behind the character
local firstZoom = { min = player.CameraMinZoomDistance, max = player.CameraMaxZoomDistance }
local thirdPerson = false

local gui = Instance.new("ScreenGui")
gui.Name = "Crosshair"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")

local dot = Instance.new("Frame")
dot.Name = "Dot"
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.new(0.5, 0, 0.5, 0)
dot.Size = UDim2.fromOffset(6, 6)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderSizePixel = 0
dot.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = dot

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.new(0, 0, 0)
stroke.Thickness = 1
stroke.Parent = dot

-- In first person the character's body is hidden from the player's own view; tools held stay visible.
-- (2026-12-27, owner: "fix water sprayer in first person bugging through player model") What a tool puts on the body (its
-- Model Backpack: the Water Sprayer's tank) is hidden with the body, and so is the hose that runs from it to the hand.
local function worn(d)
	local tool = d:FindFirstAncestorWhichIsA("Tool")
	local pack = tool and tool:FindFirstChild("Backpack")
	return pack ~= nil and d:IsDescendantOf(pack)
end
local function hides(d)
	return d:IsA("BasePart") and (not d:FindFirstAncestorWhichIsA("Tool") or worn(d))
end
local function showHose(d)
	if d:IsA("Beam") and d.Name == "Hose" then
		d.Enabled = thirdPerson or player:GetAttribute("SkyBody") == true
	end
end

-- (2026-12-31) the sky view (Features.SkyView) looks at the body from outside, whatever the mode
local function outside()
	return thirdPerson or player:GetAttribute("SkyBody") == true
end
local function showBody(character)
	for _, d in ipairs(character:GetDescendants()) do
		if hides(d) then
			d.LocalTransparencyModifier = if outside() then 0 else 1
		end
		showHose(d)
	end
end

local function applyMode()
	if thirdPerson then
		player.CameraMinZoomDistance = THIRD_PERSON_ZOOM.min
		player.CameraMaxZoomDistance = THIRD_PERSON_ZOOM.max
		player.CameraMode = Enum.CameraMode.Classic
		local camera = workspace.CurrentCamera
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if camera and root then
			-- Start behind the character instead of at the eyes.
			camera.CFrame = CFrame.lookAt(root.Position - root.CFrame.LookVector * THIRD_PERSON_ZOOM.start + Vector3.new(0, 4, 0), root.Position)
		end
	else
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		player.CameraMinZoomDistance = firstZoom.min
		player.CameraMaxZoomDistance = firstZoom.max
	end
	dot.Visible = not outside()
	if player.Character then
		showBody(player.Character)
	end
end

local function onCharacter(character)
	applyMode()
	character.DescendantAdded:Connect(function(d)
		if hides(d) then
			d.LocalTransparencyModifier = if outside() then 0 else 1
		end
		showHose(d)
	end)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= Enum.KeyCode.C or player:GetAttribute("ThirdPersonOnly") == true then
		return
	end
	player:SetAttribute("ThirdPerson", not thirdPerson)
end)

-- (2026-12-27, owner: "lock the jetpack to 3rd person only") While the LocalPlayer attribute ThirdPersonOnly is set
-- (JetpackFlight, as long as the jetpack is worn) no key, button or setting can switch to first person.
player:GetAttributeChangedSignal("ThirdPerson"):Connect(function()
	if player:GetAttribute("ThirdPersonOnly") == true and player:GetAttribute("ThirdPerson") ~= true then
		player:SetAttribute("ThirdPerson", true)
		return
	end
	if (player:GetAttribute("ThirdPerson") == true) == thirdPerson then
		return -- put back by the lock: the view did not change
	end
	thirdPerson = player:GetAttribute("ThirdPerson") == true
	applyMode()
end)

player:GetAttributeChangedSignal("SkyBody"):Connect(function()
	dot.Visible = not outside()
	if player.Character then
		showBody(player.Character)
	end
end)

applyMode()
if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)
