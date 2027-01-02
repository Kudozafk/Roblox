-- StaffCharge: the charge input on this player's own screen. Features.WaterClient hands it every press of the staff:
--   begin(tool, aim, feet)   the button went down (aim() = the spot pointed at, feet() = where the player stands)
--   finish(tool, released)   it came up (true) or the hold was cut off (false). Returns true when it was a charged cast,
--                            false when it was only a tap: then WaterClient does the quick cast
--   casting(def)             true while the spell plays: the pale aim rings are hidden so they don't cover its seals
--   patches(feet, look)      while charging: where the orbs will land, so the aim rings show the real spots
-- The server times the charge itself (ServerScriptService.Staff.StaffServer); the meter here is only a picture of it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local StaffConfig = require(script.Parent.StaffConfig)
local StaffAnim = require(script.Parent.StaffAnim)
local StaffPath = require(script.Parent.StaffPath)
local StaffSFX = require(script.Parent.StaffSFX)
local StaffVFX = require(script.Parent.StaffVFX)
local WaterConfig = require(ReplicatedStorage.Shared.Water.Config)
local ToolStats = require(ReplicatedStorage.Shared.Water.ToolStats)

local player = Players.LocalPlayer
local S, C = StaffConfig.Spell, StaffConfig.Colors
local StaffCharge = {}
local current = nil -- { tool, look, started, full, rise, hold }
local pressed = nil -- the press being timed: { tool }
local quiet = 0 -- until then the spell is playing: the aim rings stay out of its way

local function remote()
	return ReplicatedStorage.WaterEvents:FindFirstChild("StaffCharge")
end

-- ---------- the charge meter: a thin green bar in a gold frame under the crosshair ----------
local meter, fill, shine
local function showMeter(on)
	if on and not meter then
		meter = Instance.new("ScreenGui")
		meter.Name = "StaffChargeMeter"
		meter.ResetOnSpawn = false
		meter.IgnoreGuiInset = true
		meter.DisplayOrder = 40
		local frame = Instance.new("Frame")
		frame.Name = "Meter"
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(0.5, 0.62)
		frame.Size = UDim2.new(0.2, 40, 0, 16)
		frame.BackgroundColor3 = Color3.fromRGB(12, 34, 16)
		frame.BackgroundTransparency = 0.25
		frame.BorderSizePixel = 0
		frame.Parent = meter
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0.5, 0)
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness = C.gold, 2
		edge.Parent = frame
		fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.AnchorPoint = Vector2.new(0, 0.5)
		fill.Position = UDim2.new(0, 3, 0.5, 0)
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
		fill.BorderSizePixel = 0
		fill.Parent = frame
		Instance.new("UICorner", fill).CornerRadius = UDim.new(0.5, 0)
		local paint = Instance.new("UIGradient")
		paint.Color = ColorSequence.new(C.glow, C.bright)
		paint.Rotation = -90
		paint.Parent = fill
		shine = Instance.new("UIStroke")
		shine.Color, shine.Thickness, shine.Transparency = C.white, 2, 1
		shine.Parent = fill
	end
	if meter then
		meter.Parent = if on then player:FindFirstChildOfClass("PlayerGui") else nil
	end
end

local function clear(released)
	local now = current
	current = nil
	showMeter(false)
	if not now then
		return
	end
	StaffSFX.stop(now.rise, 0.12)
	StaffSFX.stop(now.hold, 0.15)
	if now.look then
		now.look:stop(released)
	end
	if not released then
		StaffAnim.play(player.UserId, "Recovery")
		local muzzle = now.tool:FindFirstChild("Muzzle")
		if muzzle then
			StaffSFX.on(muzzle, "Cancel")
		end
	end
end

function StaffCharge.begin(tool, aim, feet)
	local id = tool:GetAttribute("WaterTool")
	local def = WaterConfig.Tools[id]
	local press = { tool = tool }
	pressed = press
	StaffCharge.aim, StaffCharge.feet = aim, feet
	task.delay(S.minimumChargeTime, function()
		-- (2027-01-02) held while the last spell still cools down: the charge starts by itself the moment it is over
		while pressed == press and (tool:GetAttribute("ReadyAt") or 0) + 0.05 > workspace:GetServerTimeNow() do
			RunService.Heartbeat:Wait()
		end
		if pressed ~= press or tool.Parent ~= player.Character or (tool:GetAttribute("Water") or 0) < def.cost then
			return
		end
		remote():FireServer("start", tool)
		local muzzle = tool:FindFirstChild("Muzzle")
		local charge = { tool = tool, started = os.clock() - S.minimumChargeTime, full = false }
		current = charge
		StaffVFX.reduced = player:GetAttribute("ReducedEffects") == true
		charge.look = StaffVFX.charge(tool, player:GetAttribute("ThirdPerson") ~= true)
		StaffAnim.play(player.UserId, "Charging")
		if muzzle then
			charge.rise = StaffSFX.on(muzzle, "ChargeRise")
			charge.rise.TimePosition = S.minimumChargeTime
		end
		showMeter(true)
		while current == charge do
			if tool.Parent ~= player.Character or not tool.Parent then
				StaffCharge.finish(tool, false)
				break
			end
			local held = os.clock() - charge.started
			local k = math.clamp(held / S.chargeTime, 0, 1)
			charge.k = k
			if charge.look then
				charge.look:set(k)
			end
			if fill then
				fill.Size = UDim2.new(k, -6 * k, 1, -6)
				shine.Transparency = if charge.full then 0.35 + 0.35 * math.sin(held * 12) else 1
			end
			if k >= 1 and not charge.full then
				charge.full = true
				if charge.look then
					charge.look:full()
				end
				if muzzle then
					StaffSFX.on(muzzle, "FullCharge")
					StaffSFX.on(muzzle, "LeafBurst")
					charge.hold = StaffSFX.loop(muzzle, "ChargeHold", 0.3)
				end
			end
			if held > S.maxHold then
				StaffCharge.finish(tool, false)
				break
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

function StaffCharge.finish(tool, released)
	local wasPress = pressed and pressed.tool == tool
	pressed = nil
	if not current or current.tool ~= tool then
		return not (released and wasPress) -- a tap: not ours
	end
	if released then
		quiet = os.clock() + 5 -- the last seal has faded by then
		remote():FireServer("release", tool, StaffCharge.aim(), StaffCharge.feet())
		StaffAnim.play(player.UserId, "Casting")
	else
		remote():FireServer("cancel", tool)
	end
	clear(released)
	return true
end

-- the server said no (no water, still cooling down)
function StaffCharge.refused()
	pressed = nil
	if current then
		clear(false)
	end
end

-- true while the last spell is still coming down : WaterClient hides its aim rings, unless the button is pressed again
function StaffCharge.casting(def)
	return def.charged ~= nil and not pressed and not current and os.clock() < quiet
end

-- the landing spots of the orbs, for the aim rings (the server works them out the same way)
function StaffCharge.patches(def, spot, look)
	if not current then
		return nil
	end
	local k = current.k or 0
	local radius = StaffPath.radius(k) * ToolStats.power(player, StaffConfig.ToolId)
	local list = {}
	for i, p in StaffPath.spots(spot, look, StaffPath.count(k)) do
		list[i] = { pos = p, r = radius }
	end
	return list
end

return StaffCharge
