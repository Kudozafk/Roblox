-- StaffEffects: flies the Verdant Oasis Seal's orbs on this screen, for every player, and answers each stage with
-- StaffVFX and StaffSFX. What to draw comes from the server (WaterEvents.Seal):
--   ("start", UserId)   ("cancel", UserId)   ("cast", UserId, cast)
--   cast = { origin, center, look, targets, radius, power, sentAt }
-- StaffPath turns that into the same flight the server times its impacts with. Nothing here changes the world.
if require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameMode")).isLobby() then
	return
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local eyeOf = require(game:GetService("ReplicatedStorage").Shared:WaitForChild("SkyView"):WaitForChild("Eye")) -- (2026-12-31) the camera, or the player in the sky view
local RunService = game:GetService("RunService")

local Staff = ReplicatedStorage.Shared:WaitForChild("Staff")
local StaffConfig = require(Staff:WaitForChild("StaffConfig"))
local StaffAnim = require(Staff:WaitForChild("StaffAnim"))
local StaffPath = require(Staff:WaitForChild("StaffPath"))
local StaffSFX = require(Staff:WaitForChild("StaffSFX"))
local StaffVFX = require(Staff:WaitForChild("StaffVFX"))
local StaffCharge = require(Staff:WaitForChild("StaffCharge"))
local S = StaffConfig.Spell

local player = Players.LocalPlayer
local sealEvent = ReplicatedStorage:WaitForChild("WaterEvents"):WaitForChild("Seal")
local charging = {} -- [UserId] = another player's charge { look, rise, hold }
local casts = {} -- the spells in the air

local function near(position)
	return (eyeOf() - position).Magnitude < StaffConfig.DRAW_RANGE
end
local function staffOf(userId)
	local who = Players:GetPlayerByUserId(userId)
	local character = who and who.Character
	for _, child in (character and character:GetChildren() or {}) do
		if child:IsA("Tool") and child:GetAttribute("WaterTool") == StaffConfig.ToolId then
			return child
		end
	end
	return nil
end

local function stopCharge(userId, released)
	local c = charging[userId]
	charging[userId] = nil
	if c then
		c.over = true
		StaffSFX.stop(c.rise, 0.12)
		StaffSFX.stop(c.hold, 0.15)
		if c.look then
			c.look:stop(released)
		end
	end
end

-- another player's charge, timed from when the server heard of it
local function startCharge(userId)
	stopCharge(userId, false)
	local tool = staffOf(userId)
	local muzzle = tool and tool:FindFirstChild("Muzzle")
	StaffAnim.play(userId, "Charging")
	if not muzzle or not near(muzzle.Position) then
		return
	end
	local c = { look = StaffVFX.charge(tool, false), rise = StaffSFX.on(muzzle, "ChargeRise") }
	charging[userId] = c
	c.rise.TimePosition = S.minimumChargeTime
	local started = os.clock() - S.minimumChargeTime
	task.spawn(function()
		while charging[userId] == c and not c.over do
			local held = os.clock() - started
			if c.look then
				c.look:set(held / S.chargeTime)
			end
			if held >= S.chargeTime and not c.full and muzzle.Parent then
				c.full = true
				if c.look then
					c.look:full()
				end
				StaffSFX.on(muzzle, "FullCharge")
				c.hold = StaffSFX.loop(muzzle, "ChargeHold", 0.3)
			end
			if held > S.maxHold + 2 or not muzzle.Parent then
				stopCharge(userId, false)
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

local function startCast(userId, cast)
	stopCharge(userId, true)
	if userId ~= player.UserId then
		StaffAnim.play(userId, "Casting")
	end
	if not near(cast.center) then
		return
	end
	local plan = StaffPath.plan(cast)
	-- how late the news is: skip that much of the start, a little at most, so the orbs still land with the green
	local late = math.clamp(workspace:GetServerTimeNow() - (cast.sentAt or 0), 0, 0.25)
	local spell = { plan = plan, cast = cast, userId = userId, started = os.clock() - late, orbs = {}, left = #plan.orbs }
	table.insert(casts, spell)
	local tool = staffOf(userId)
	local muzzle = tool and tool:FindFirstChild("Muzzle")
	StaffSFX.at(if muzzle then muzzle.Position else cast.origin, "Cast")
	task.delay(S.castDelay + #plan.orbs * S.launchInterval + 0.35, function()
		if muzzle and muzzle.Parent then
			StaffSFX.on(muzzle, "Recovery")
		end
	end)
end

RunService:BindToRenderStep("StaffOrbs", Enum.RenderPriority.Camera.Value + 4, function(dt)
	for index = #casts, 1, -1 do
		local spell = casts[index]
		local t = os.clock() - spell.started
		for i, orb in spell.plan.orbs do
			local live = spell.orbs[i]
			if live == nil and t >= orb.launch then
				-- it leaves the staff's own orb, wherever that is on this screen at this moment
				local tool = staffOf(spell.userId)
				local muzzle = tool and tool:FindFirstChild("Muzzle")
				local from = if muzzle then muzzle.Position else spell.cast.origin
				live = { origin = from, orb = StaffVFX.orb(from) }
				spell.orbs[i] = live
				StaffVFX.launch(from)
				StaffSFX.at(from, "Launch", 1, 0.94 + i * 0.035)
			end
			if live and live.orb then
				local position, stage, u = StaffPath.at(spell.plan, orb, live.origin, t)
				if stage ~= live.stage then
					live.stage = stage
					if stage == "Hover" and i == 1 then
						spell.hum = StaffSFX.loop(live.orb.part, "Hover", 0.25)
					elseif stage == "Fall" then
						if spell.hum then
							StaffSFX.stop(spell.hum, 0.4)
							spell.hum = nil
						end
						StaffSFX.at(orb.from:Lerp(orb.target, 0.5), "Fall")
					end
				end
				if stage == "Done" then
					live.orb:free()
					live.orb = nil
					spell.left -= 1
					local ground = StaffVFX.ground(orb.target)
					StaffVFX.impact(ground, spell.cast.radius)
					StaffVFX.growth(ground, spell.cast.radius, S.waveSeconds)
					StaffSFX.at(orb.target, "Impact")
					StaffSFX.at(orb.target, "SealAwaken")
					StaffSFX.at(orb.target, "LeafBurst")
					task.delay(0.22, StaffSFX.at, orb.target, "Growth")
				else
					live.orb:move(position, stage, u, dt)
				end
			end
		end
		if spell.left <= 0 then
			StaffSFX.stop(spell.hum, 0.2)
			table.remove(casts, index)
		end
	end
end)

sealEvent.OnClientEvent:Connect(function(kind, who, cast)
	if type(who) ~= "number" then
		return
	end
	StaffVFX.reduced = player:GetAttribute("ReducedEffects") == true
	local own = who == player.UserId
	if kind == "start" then
		if not own then
			startCharge(who)
		end
	elseif kind == "cancel" then
		if own then
			StaffCharge.refused()
		else
			stopCharge(who, false)
			StaffAnim.play(who, "Recovery")
		end
	elseif kind == "cast" and type(cast) == "table" and typeof(cast.center) == "Vector3" and type(cast.targets) == "table" and #cast.targets > 0 then
		startCast(who, cast)
	end
end)

Players.PlayerRemoving:Connect(function(who)
	stopCharge(who.UserId, false)
	StaffAnim.forget(who.UserId)
end)
