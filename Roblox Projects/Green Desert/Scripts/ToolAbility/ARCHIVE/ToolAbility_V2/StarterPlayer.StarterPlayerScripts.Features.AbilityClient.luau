-- AbilityClient (2027-01-01): the second ability of the Terraformer (Hydro Beam, hold and let go) and of the Dual Water Guns
-- (Water Dash, press), on this player's screen: keys and buttons, how the player moves while it happens, the meter and the small
-- card that says what the key does and when it is ready. It also draws every player's ability when the server says so.
--   Q · right mouse button in first person · L2 on a gamepad · the round BEAM / DASH button on touch screens
-- The server (ServerScriptService.ToolAbility.AbilityServer) decides whether it happens, what it costs and what turns green.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then return end -- lobby servers (pre-lobby) run none of this
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ability = Shared:WaitForChild("ToolAbility")
local A = require(Ability:WaitForChild("AbilityConfig"))
local Link = require(Ability:WaitForChild("AbilityLink"))
local ToolAnim = require(Ability:WaitForChild("ToolAnim"))
local BeamFx = require(Ability:WaitForChild("BeamFx"))
local DashFx = require(Ability:WaitForChild("DashFx"))
local ToolStats = require(Shared.Water.ToolStats)
local WaterConfig = require(Shared.Water.Config)
local StormSlow = require(Shared:WaitForChild("World"):WaitForChild("StormSlow"))
local Look = require(Shared:WaitForChild("UILook"))
local events = ReplicatedStorage:WaitForChild("WaterEvents")
local ask, fx = events:WaitForChild("Ability"), events:WaitForChild("AbilityFx")
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local B, D = A.Beam, A.Dash
local FLAT = Vector3.new(1, 0, 1)
task.spawn(A.preload)

-- ---------- what is in the hand ----------
local function mine()
	local character = me.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local tool = character and character:FindFirstChildOfClass("Tool")
	local ability = tool and A.abilityOf(tool:GetAttribute("WaterTool"))
	if not ability or not humanoid or not root or humanoid.Health <= 0 or root.Anchored or humanoid.SeatPart then
		return nil
	end
	return ability, tool, humanoid, root
end
local function feetOf(humanoid, root)
	return root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
end
local function waiting(tool) -- seconds until it can be used again
	return (tool:GetAttribute("ReadyAt") or 0) - workspace:GetServerTimeNow()
end
local function price(amount)
	return math.ceil(amount * (WaterConfig.Economy.weather().water or 1))
end
local function flat(v)
	v *= FLAT
	return if v.Magnitude > 0.01 then v.Unit else nil
end

-- ---------- moving the player: one push over the ground, and which way the body faces ----------
local function hold(root, humanoid)
	local at = Instance.new("Attachment")
	at.Name = "AbilityHold"
	at.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0, push.RelativeTo = at, Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis, push.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	push.MaxForce = root.AssemblyMass * 3000
	push.PlaneVelocity = Vector2.zero
	push.Parent = root
	local face = Instance.new("AlignOrientation")
	face.Mode, face.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, at
	face.Responsiveness, face.MaxTorque = 40, root.AssemblyMass * 4000
	face.CFrame = root.CFrame.Rotation
	face.Parent = root
	local turned = humanoid.AutoRotate
	humanoid.AutoRotate = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	local h = {}
	function h.push(v)
		push.PlaneVelocity = Vector2.new(v.X, v.Z)
	end
	function h.face(way)
		face.CFrame = CFrame.lookAt(Vector3.zero, way)
	end
	function h.done()
		at:Destroy()
		push:Destroy()
		face:Destroy()
		if humanoid.Parent then
			humanoid.AutoRotate = turned
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
	end
	return h
end

-- ---------- the Hydro Beam ----------
local charge = nil -- { tool, humanoid, root, hold, started, look, sent, fired }

local function aimWay(root)
	local aim = if Link.aim then Link.aim() else root.Position + workspace.CurrentCamera.CFrame.LookVector * 60
	return aim, flat(aim - root.Position) or flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
end

-- third person: while it charges and roars the camera looks over the right shoulder, so the barrel and the beam are in view
local SHOULDER = Vector3.new(3.4, 1.1, 0)
local function lean(humanoid, on)
	if me:GetAttribute("ThirdPerson") == true or not on then
		TweenService:Create(humanoid, TweenInfo.new(if on then 0.7 else 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CameraOffset = if on then SHOULDER else Vector3.zero }):Play()
	end
end

local terrain = RaycastParams.new()
terrain.FilterType = Enum.RaycastFilterType.Include
terrain.FilterDescendantsInstances = { workspace.Terrain }
local function mix(pair, k)
	return pair[1] + (pair[2] - pair[1]) * k
end
-- the same way along the ground as the server's (AbilityServer.release), for the rings on the ground
local function preview()
	local c = charge
	if not c or c.sent then
		return nil
	end
	local now = os.clock()
	if c.list and now - c.listAt < 1 / 20 then
		return c.list
	end
	local share = math.clamp((now - c.started) / B.ChargeTime, 0, 1)
	local k = math.clamp((share - B.MinCharge) / (1 - B.MinCharge), 0, 1)
	local water = c.tool:GetAttribute("Water") or 0
	while k > 0 and price(mix(B.Water, k)) > water do
		k = math.max(k - 0.05, 0)
	end
	local range, radius = mix(B.Range, k), mix(B.Radius, k) * ToolStats.power(me, B.ToolId)
	local feet = feetOf(c.humanoid, c.root)
	local list, last, s = {}, feet, 5
	while s < range do
		local hit = workspace:Raycast(Vector3.new(feet.X, last.Y + 22, feet.Z) + c.look * s, Vector3.new(0, -140, 0), terrain)
		if not hit or hit.Position.Y - last.Y > B.Spacing * 1.5 then
			break
		end
		last = hit.Position
		table.insert(list, { pos = last, r = radius, more = 2 }) -- (more: a line of water, Monetization.STRIP)
		s += B.Spacing
	end
	if #list > 0 then
		list[#list].r = radius * B.EndRadius
	end
	c.list, c.listAt = if #list > 0 then list else nil, now
	return c.list
end

local meter, meterFill, meterEdge
local function showMeter(k)
	if not meter then
		meter = Instance.new("ScreenGui")
		meter.Name, meter.ResetOnSpawn, meter.IgnoreGuiInset, meter.DisplayOrder = "BeamMeter", false, true, 40
		local frame = Instance.new("Frame")
		frame.AnchorPoint, frame.Position, frame.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.64), UDim2.new(0.2, 40, 0, 16)
		frame.BackgroundColor3, frame.BackgroundTransparency, frame.BorderSizePixel = Color3.fromRGB(6, 22, 48), 0.25, 0
		frame.Parent = meter
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0.5, 0)
		meterEdge = Instance.new("UIStroke")
		meterEdge.Color, meterEdge.Thickness = Color3.fromRGB(214, 160, 60), 2
		meterEdge.Parent = frame
		-- what the shortest beam needs
		local mark = Instance.new("Frame")
		mark.AnchorPoint, mark.Position, mark.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(B.MinCharge, 0.5), UDim2.new(0, 2, 1, -4)
		mark.BackgroundColor3, mark.BackgroundTransparency, mark.BorderSizePixel, mark.ZIndex = Color3.new(1, 1, 1), 0.35, 0, 3
		mark.Parent = frame
		meterFill = Instance.new("Frame")
		meterFill.AnchorPoint, meterFill.Position = Vector2.new(0, 0.5), UDim2.new(0, 3, 0.5, 0)
		meterFill.BackgroundColor3, meterFill.BorderSizePixel = Color3.new(1, 1, 1), 0
		meterFill.Parent = frame
		Instance.new("UICorner", meterFill).CornerRadius = UDim.new(0.5, 0)
		local paint = Instance.new("UIGradient")
		paint.Color, paint.Rotation = ColorSequence.new(A.Colors.blue, A.Colors.bright), -90
		paint.Parent = meterFill
	end
	meter.Parent = if k then playerGui else nil
	if k then
		meterFill.Size = UDim2.new(k, -6 * k, 1, -6)
		meterEdge.Color = if k >= 1 and os.clock() % 0.2 < 0.1 then Color3.new(1, 1, 1) else Color3.fromRGB(214, 160, 60)
	end
end

local function endBeam()
	local c = charge
	charge = nil
	Link.busy, Link.patches = false, nil
	showMeter(nil)
	if c then
		c.hold.done()
		lean(c.humanoid, false)
	end
end
local function dropBeam(tell)
	local c = charge
	if not c or c.fired then
		return
	end
	endBeam()
	BeamFx.cancel(me)
	ToolAnim.stop(me.UserId, "BeamCharge", "BeamFull")
	if tell then
		ask:FireServer("cancel", c.tool)
	end
end

local function beginBeam(tool, humanoid, root)
	if charge or humanoid.FloorMaterial == Enum.Material.Air then
		return
	end
	ask:FireServer("charge", tool)
	if (tool:GetAttribute("Water") or 0) < price(B.Water[1]) then
		return -- the server answers with the "out of water" notice
	end
	local _, look = aimWay(root)
	local c = { tool = tool, humanoid = humanoid, root = root, look = look, started = os.clock(), hold = hold(root, humanoid) }
	charge = c
	Link.busy, Link.patches = true, preview
	lean(humanoid, true)
	ToolAnim.play(me.UserId, "BeamCharge")
	BeamFx.charge(me)
	task.spawn(function()
		while charge == c do
			local now = os.clock()
			local ability, held, _, body = mine()
			if (ability ~= B or held ~= tool or body ~= root) then
				if c.fired then
					endBeam()
				else
					dropBeam(true)
				end
				return
			end
			if c.fired then
				-- the blast pushes the player back over the sand, less and less
				local t = now - c.fired
				if t > B.FireTime + 0.1 then
					endBeam()
					return
				end
				c.hold.push(-c.look * B.Recoil * math.exp(-t * 4.5))
				c.hold.face(c.look)
			elseif c.sent then
				c.hold.push(Vector3.zero)
				if now - c.sent > 1.5 then -- no answer
					dropBeam(false)
					return
				end
			else
				local held_ = now - c.started
				local _, want = aimWay(root)
				c.look = flat(c.look:Lerp(want, math.min(RunService.Heartbeat:Wait() * 12, 1))) or want
				if charge ~= c or c.sent then
					continue -- it ended or was let go in that moment
				end
				c.hold.face(c.look)
				c.hold.push(if held_ < 0.34 then -c.look * 8 else Vector3.zero) -- the step back
				showMeter(math.clamp(held_ / B.ChargeTime, 0, 1))
				if held_ > B.MaxHold then
					c.release()
				end
				continue
			end
			RunService.Heartbeat:Wait()
		end
	end)
	function c.release()
		if charge ~= c or c.sent then
			return
		end
		showMeter(nil)
		if (os.clock() - c.started) / B.ChargeTime < B.MinCharge then
			dropBeam(true)
			return
		end
		c.sent = os.clock()
		Link.patches = nil
		ask:FireServer("release", tool, root.Position + c.look * 40, feetOf(humanoid, root))
	end
end

-- ---------- the Water Dash ----------
local dashing = 0
local function dash(tool, humanoid, root)
	if os.clock() < dashing then
		return
	end
	dashing = os.clock() + D.Time + 0.25
	local camera = workspace.CurrentCamera
	local way = flat(humanoid.MoveDirection) or flat(camera.CFrame.LookVector) or flat(root.CFrame.LookVector)
	ask:FireServer("dash", tool, way)
	if (tool:GetAttribute("Water") or 0) < D.MinWater or not way then
		return -- the server answers with the "out of water" notice
	end
	ToolAnim.play(me.UserId, "Dash")
	BeamFx.nudge(0.75)
	local h = hold(root, humanoid)
	local far = D.Distance * StormSlow.share(me, root.Position)
	local from = root.Position
	h.push(way * far / D.Time)
	if me:GetAttribute("ThirdPerson") == true then
		h.face(way)
	end
	-- until it has gone the whole way (or something stands in it)
	local ends = os.clock() + D.Time * 1.7
	while os.clock() < ends and root.Parent and humanoid.Health > 0 and tool.Parent == me.Character and ((root.Position - from) * FLAT):Dot(way) < far - 0.5 do
		RunService.Heartbeat:Wait()
	end
	h.done()
	if root.Parent then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = flat(v) and flat(v) * math.min((v * FLAT).Magnitude, humanoid.WalkSpeed) + Vector3.new(0, math.min(v.Y, 6), 0) or v
	end
end

-- ---------- keys and buttons ----------
local function press()
	local ability, tool, humanoid, root = mine()
	if not ability or me:GetAttribute("SkyStage") ~= nil or waiting(tool) > 0 then
		return
	end
	if ability == B then
		beginBeam(tool, humanoid, root)
	elseif not charge then
		task.spawn(dash, tool, humanoid, root)
	end
end
local function lift()
	if charge and charge.release then
		charge.release()
	end
end
local function isKey(input)
	return input.KeyCode == A.Key or input.KeyCode == A.Pad
		or (input.UserInputType == Enum.UserInputType.MouseButton2 and me:GetAttribute("ThirdPerson") ~= true)
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and isKey(input) then
		press()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if isKey(input) then
		lift()
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	dropBeam(true)
end)

-- ---------- what the server says, for every player ----------
fx.OnClientEvent:Connect(function(what, userId, data)
	local player = Players:GetPlayerByUserId(userId)
	local own = player == me
	if not player then
		return
	end
	if what == "charge" then
		if not own then
			ToolAnim.play(userId, "BeamCharge")
			BeamFx.charge(player)
		end
	elseif what == "cancel" then
		if own then
			dropBeam(false)
		else
			BeamFx.cancel(player)
			ToolAnim.stop(userId, "BeamCharge", "BeamFull")
		end
	elseif what == "beam" then
		ToolAnim.play(userId, "BeamFire")
		BeamFx.fire(player, data)
		if own and charge then
			charge.fired, charge.look = os.clock() + B.FireDelay, data.look
		end
	elseif what == "dash" then
		if not own then
			ToolAnim.play(userId, "Dash")
		end
		DashFx.dash(player, data)
	end
end)

-- ---------- the card beside the water card: what the key does, and when it is ready ----------
local rgb = Color3.fromRGB
local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in props do
		inst[key] = value
	end
	inst.Parent = parent
	return inst
end
local function words(parent, props)
	props.BackgroundTransparency, props.FontFace, props.TextColor3 = 1, Look.font, props.TextColor3 or Look.text
	local label = new("TextLabel", props, parent)
	new("UIStroke", { Color = Look.stroke, Thickness = 1.6 }, label)
	return label
end
local CYAN, DULL = rgb(120, 220, 255), rgb(168, 176, 184)
local gui = new("ScreenGui", { Name = "AbilityHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local card = new("Frame", { Name = "Card", BackgroundColor3 = Look.panel, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(206, 50) }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, card)
new("UIStroke", { Color = Look.edge, Thickness = 3 }, card)
local scale = new("UIScale", {}, card)
local keyBox = new("Frame", { Name = "Key", BackgroundColor3 = Look.track, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(36, 36) }, card)
new("UICorner", { CornerRadius = UDim.new(0, 7) }, keyBox)
local keyText = words(keyBox, { Text = "Q", TextSize = 24, TextColor3 = CYAN, Size = UDim2.fromScale(1, 1) })
local nameText = words(card, { Name = "Title", Text = "", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(54, 4), Size = UDim2.new(1, -60, 0, 24) })
local hintText = words(card, { Name = "Hint", Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(54, 26), Size = UDim2.new(1, -60, 0, 18), TextColor3 = CYAN })
local track = new("Frame", { Name = "Rest", BackgroundColor3 = Look.track, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 54, 1, -9), Size = UDim2.new(1, -66, 0, 8), Visible = false }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
local trackFill = new("Frame", { BackgroundColor3 = CYAN, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, track)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, trackFill)

local pad = new("TextButton", { Name = "Pad", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = rgb(36, 132, 255), BackgroundTransparency = 0.3, Visible = false }, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, pad)
local padEdge = new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pad)
local padText = words(pad, { Text = "", TextSize = 20, Size = UDim2.fromScale(1, 1) })
local finger
pad.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		finger = input
		press()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == finger then
		finger = nil
		lift()
	end
end)

local water
local function place()
	if not water or not water.Parent then
		local hud = playerGui:FindFirstChild("GameUI", true)
		water = (hud and hud:FindFirstChild("WaterCard", true)) or playerGui:FindFirstChild("WaterCard", true)
	end
	local view = workspace.CurrentCamera.ViewportSize
	if water and water.AbsoluteSize.X > 0 then
		local at, size = water.AbsolutePosition - gui.AbsolutePosition, water.AbsoluteSize
		local s = math.clamp(size.Y / 108, 0.55, 1.3)
		scale.Scale = s
		card.Position = UDim2.fromOffset(math.clamp(at.X + size.X + 26 * s, 8, math.max(view.X - 206 * s - 8, 8)), at.Y + size.Y)
	else
		card.Position = UDim2.new(0, 20, 1, -140)
	end
	local tablet = math.min(view.X, view.Y) > 500
	pad.Position = if tablet then UDim2.new(1, -338, 1, -180) else UDim2.new(1, -252, 1, -132)
end

local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if clock < 0.05 then
		return
	end
	clock = 0
	local ability, tool = mine()
	local title = playerGui:FindFirstChild("TitleScreen")
	local shown = ability ~= nil and me:GetAttribute("SkyStage") == nil and not (title and title:IsA("ScreenGui") and title.Enabled)
	gui.Enabled = shown
	if not shown then
		return
	end
	place()
	local touch = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or me:GetAttribute("ForceMobileHud") == true
	local pads = UserInputService.GamepadEnabled and UserInputService:GetLastInputType().Name:match("^Gamepad") ~= nil
	local left = waiting(tool)
	local dry = (tool:GetAttribute("Water") or 0) < (if ability == B then price(B.Water[1]) else D.MinWater)
	card.Visible, pad.Visible = not touch, touch
	nameText.Text = ability.Name
	keyText.Text = if pads then "L2" else "Q"
	track.Visible = left > 0
	hintText.Visible = left <= 0
	trackFill.Size = UDim2.fromScale(1 - math.clamp(left / math.max(tool:GetAttribute("ReadyFor") or 1, 0.1), 0, 1), 1)
	hintText.Text = if dry then "Needs water" elseif ability == B then (if charge and not charge.sent then "Let go to fire!" else "Hold, then let go") else "Dash and spray"
	local ready = left <= 0 and not dry
	hintText.TextColor3 = if dry then rgb(255, 176, 70) else CYAN
	keyText.TextColor3 = if ready then CYAN else DULL
	nameText.TextColor3 = if ready then Look.text else DULL
	keyBox.BackgroundColor3 = if charge then rgb(28, 132, 214) else Look.track
	padText.Text = if left > 0 then tostring(math.ceil(left)) else ability.Touch
	pad.BackgroundColor3 = if ready then rgb(36, 132, 255) else rgb(70, 78, 88)
	pad.BackgroundTransparency = if finger then 0.05 else 0.3
	padEdge.Transparency = if ready then 0.1 else 0.5
end)
