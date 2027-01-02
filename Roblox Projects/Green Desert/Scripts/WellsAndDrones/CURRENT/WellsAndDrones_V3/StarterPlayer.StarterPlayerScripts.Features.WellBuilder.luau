-- WellBuilder (client, 2026-12-27): building a bought well (Shared.Helpers.HelperConfig). While a bought well waits, a
-- "Build well" button shows above the hotbar (key V). It opens the ghost: the well stands where you look, green where it
-- may be built and red where not (with the reason). "Build here" asks the server (HelperEvents.Build), which checks again.
-- A built well can never be moved, so the panel says so before the last tap.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Helpers = require(ReplicatedStorage.Shared:WaitForChild("Helpers"):WaitForChild("HelperConfig"))
local Theme = require(ReplicatedStorage.Shared:WaitForChild("Kits"):WaitForChild("Items"):WaitForChild("HotbarTheme"))
local remote = ReplicatedStorage:WaitForChild("HelperEvents"):WaitForChild("Build")
local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Models"):WaitForChild("DesertWell")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local W = Helpers.Well
local C = Theme.Colors
local new = Theme.new
local GOOD, BAD = Color3.fromRGB(96, 220, 90), Color3.fromRGB(230, 70, 50)

-- ---------- the look ----------
local gui = new("ScreenGui", { Name = "WellBuilder", ResetOnSpawn = false, DisplayOrder = 3, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, Enabled = false }, playerGui)
local dock = new("Frame", { Name = "Dock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(560, 150) }, gui)
local dockScale = new("UIScale", {}, dock)
local function fit()
	local view = workspace.CurrentCamera.ViewportSize
	local s = math.clamp(math.min(view.Y / 900, view.X / 700), 0.62, 1.25)
	dockScale.Scale = s
	dock.Position = UDim2.new(0.5, 0, 1, -math.floor(math.clamp(view.Y * 0.16, 84, 170)))
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local function leafy(name, w, h, x, y, label, tint)
	local b = new("TextButton", { Name = name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, x, 1, y), Size = UDim2.fromOffset(w, h) }, dock)
	local back = Theme.panel(b, { ImageColor3 = tint or C.white })
	Theme.fitPanel(back, 0.34)
	local scale = new("UIScale", {}, b)
	Theme.press(b, scale, function()
		return 1
	end)
	local text = Theme.text(b, { Name = "Label", Text = label, TextSize = 26, Size = UDim2.fromScale(1, 1), ZIndex = 3 })
	return b, text
end
local start, startText = leafy("Start", 270, 58, 0, 0, "")
local build, buildText = leafy("Build", 230, 58, -122, 0, "Build here")
local cancel = leafy("Cancel", 210, 58, 122, 0, if UserInputService.KeyboardEnabled then "[X] Not now" else "Not now", Color3.fromRGB(190, 190, 190))
local note = Theme.text(dock, { Name = "Note", Text = "", TextSize = 22, TextWrapped = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -70), Size = UDim2.fromOffset(540, 56), TextYAlignment = Enum.TextYAlignment.Bottom })

-- ---------- the ghost ----------
local ghost, glow, spot, building = nil, nil, nil, false
local function stop()
	building, spot = false, nil
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
end

-- the HUD's notices show in the same place: they move up while the button is there
local noticesAt = nil
local function lift(on)
	local hud = playerGui:FindFirstChild("GameHUD")
	local notices = hud and hud:FindFirstChild("Toasts", true)
	if notices then
		noticesAt = noticesAt or notices.Position
		notices.Position = noticesAt - UDim2.fromOffset(0, if on then 90 else 0)
	end
end

local function refresh()
	local waiting = Helpers.waiting(player)
	if waiting < 1 and building then
		stop()
	end
	gui.Enabled = waiting > 0 and player:GetAttribute("OnTitle") ~= true
	lift(gui.Enabled)
	start.Visible = not building
	build.Visible, cancel.Visible = building, building
	local keyed = UserInputService.KeyboardEnabled
	startText.Text = (if waiting > 1 then `Build wells ({waiting})` else "Build well") .. (if keyed then "  [V]" else "")
	buildText.Text = if keyed then "Build here  [V]" else "Build here"
	if not building then
		note.Text = ""
	end
end

local function begin()
	if building or Helpers.waiting(player) < 1 then
		return
	end
	building = true
	ghost = template:Clone()
	ghost.Name = "WellGhost"
	for _, part in ghost:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
			part.Transparency = math.max(part.Transparency, 0.35)
		end
	end
	glow = new("Highlight", { FillTransparency = 0.55, OutlineTransparency = 0.1, DepthMode = Enum.HighlightDepthMode.Occluded }, ghost)
	ghost.Parent = workspace
	refresh()
end

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Include
aimParams.IgnoreWater = false
local function aim(root)
	local camera = workspace.CurrentCamera
	local ray
	if UserInputService.MouseEnabled and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		local at = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(at.X, at.Y)
	else
		ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	end
	aimParams.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, aimParams)
	local here = Vector3.new(root.Position.X, 0, root.Position.Z)
	local to = if hit then Vector3.new(hit.Position.X, 0, hit.Position.Z) - here else Vector3.new(ray.Direction.X, 0, ray.Direction.Z) * 100
	if to.Magnitude < 0.1 then
		to = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	return here + to.Unit * math.clamp(to.Magnitude, 11, W.Reach)
end

local since, shownAt = 0, nil
RunService.RenderStepped:Connect(function(dt)
	if not building or not ghost then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		stop()
		refresh()
		return
	end
	since += dt
	if since >= 0.08 then
		since = 0
		local at = aim(root)
		local ignore = {}
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(ignore, p.Character)
			end
		end
		local free, reason = Helpers.canBuild(at.X, at.Z, root.Position.Y, ignore)
		local ground = free
		if not ground then
			local hit = Helpers.ground(at.X, at.Z, root.Position.Y)
			ground = if hit then hit.Position else Vector3.new(at.X, root.Position.Y - 3, at.Z)
		end
		local yaw = math.atan2(root.Position.X - at.X, root.Position.Z - at.Z)
		spot = if free then { x = at.X, z = at.Z, yaw = yaw } else nil
		shownAt = CFrame.new(ground) * CFrame.Angles(0, yaw, 0)
		glow.FillColor = if free then GOOD else BAD
		glow.OutlineColor = if free then C.leaf else BAD
		note.Text = if free then "Your well stays here forever. It can't be moved." else reason
		note.TextColor3 = if free then C.pale else Color3.fromRGB(255, 170, 150)
		buildText.TextTransparency = if free then 0 else 0.5
	end
	if shownAt then
		ghost:PivotTo(ghost:GetPivot():Lerp(shownAt, 1 - math.exp(-dt * 18)))
	end
end)

local function confirm()
	if building and spot then
		remote:FireServer(spot.x, spot.z, spot.yaw)
	elseif building then
		Theme.sound("Lift")
	end
end

-- ---------- sand and spray when it is built ----------
local function puff(at)
	local holder = new("Part", { Name = "WellPuff", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(11, 1, 11), Position = at + Vector3.new(0, 1, 0) }, workspace)
	local function burst(color, count, up)
		local e = new("ParticleEmitter", {
			Texture = "rbxassetid://116843137502693", Color = ColorSequence.new(color), Rate = 0, Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(up * 0.5, up),
			SpreadAngle = Vector2.new(70, 70), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Drag = 2.5, Acceleration = Vector3.new(0, -6, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		}, holder)
		e:Emit(count)
	end
	burst(Color3.fromRGB(226, 192, 142), 34, 12)
	burst(Color3.fromRGB(190, 235, 250), 14, 20)
	task.delay(2.5, holder.Destroy, holder)
end

remote.OnClientEvent:Connect(function(kind, what)
	if kind == "built" then
		stop()
		refresh()
		Theme.sound("Drop")
		if typeof(what) == "Vector3" then
			puff(what)
		end
	elseif kind == "no" and building then
		note.Text = tostring(what)
		note.TextColor3 = Color3.fromRGB(255, 170, 150)
		since = -1 -- keep the server's reason on screen for a second
	end
end)

-- ---------- starting and stopping ----------
start.MouseButton1Click:Connect(begin)
build.MouseButton1Click:Connect(confirm)
cancel.MouseButton1Click:Connect(function()
	stop()
	refresh()
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and building and input.KeyCode == Enum.KeyCode.X then
		stop() -- (2027-01-01) the mouse is locked in first person
		refresh()
		return
	end
	if processed or input.KeyCode ~= W.Key or not gui.Enabled then
		return
	end
	if building then
		confirm()
	else
		begin()
	end
end)
task.spawn(function()
	local events = playerGui:WaitForChild("UIEvents", 60)
	if events then
		new("BindableEvent", { Name = "BuildWell" }, events).Event:Connect(begin)
	end
end)
player.AttributeChanged:Connect(function(name)
	if name == "Count_DesertWell" or name == "WellSpots" or name == "OnTitle" then
		refresh()
	end
end)
player.CharacterRemoving:Connect(function()
	stop()
	refresh()
end)
refresh()
