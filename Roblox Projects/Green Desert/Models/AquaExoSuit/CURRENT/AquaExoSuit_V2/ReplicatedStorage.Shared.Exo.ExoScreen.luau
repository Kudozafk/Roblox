-- ExoScreen (2027-01-01): what happens to the wearer's own picture: shakes, kicks of the lens, a darkened sky, and impact frames (two or
-- three drawn frames, black and white, in the moment something hits). Nothing of this with the setting ReducedEffects but a soft shake.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.Exo.ExoConfig)

local Screen = { kick = 0, pace = 1 }
local player = Players.LocalPlayer
local trauma, clock = 0, math.random() * 100
local grade, gui, inks
local dark, darkGoal = 0, 0
local lastImpact, lastFull = 0, 0

local function calm()
	return player:GetAttribute("ReducedEffects") == true
end

local function ready()
	if grade then
		return
	end
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ExoImpact"
	grade.Enabled = false
	grade.Parent = Lighting
	gui = Instance.new("ScreenGui")
	gui.Name = "ExoImpact"
	gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = true, false, 90, false
	gui.Parent = player:WaitForChild("PlayerGui")
	inks = {}
	for _, name in { "Ink1", "Ink2", "InkStar" } do
		local ink = Instance.new("ImageLabel")
		ink.Name = name
		ink.BackgroundTransparency = 1
		ink.Image = Config.Textures[name]
		ink.AnchorPoint = Vector2.new(0.5, 0.5)
		ink.Visible = false
		ink.Parent = gui
		inks[name] = ink
	end
end
task.defer(ready) -- the pictures are there before they are needed

-- a shake, 0 to 1. at: where it happened (weaker with the distance)
function Screen.shake(amount, at)
	if at then
		amount *= math.clamp(1.15 - (workspace.CurrentCamera.CFrame.Position - at).Magnitude / 170, 0, 1)
	end
	if calm() then
		amount *= 0.25
	end
	trauma = math.min(1, math.max(trauma, amount) + amount * 0.25)
end
-- the lens jumps wide and settles
function Screen.punch(degrees)
	if not calm() then
		Screen.kick = math.max(Screen.kick, degrees)
	end
end
-- a trembling that lasts as long as it is called every frame (the beam). Never through shake(): that one adds up.
local rumble = 0
function Screen.rumble(amount)
	rumble = math.max(rumble, if calm() then 0 else amount)
end
-- the light around goes dim while the beam runs or a bomb grows, 0 to 1: the very look of the Terraformer's beam (ToolAbility.BeamFx)
local hush, hushGoal = 0, 0
function Screen.hush(amount)
	hushGoal = if calm() then amount * 0.5 else amount
end
function Screen.darken(amount)
	darkGoal = if calm() then 0 else amount
end

-- the frames: how long, the picture's grade, which ink, its colour, and the suit's own fill
local FRAMES = {
	{ 0.034, { b = -0.32, c = 0.9, s = -1, t = Color3.fromRGB(150, 205, 255) }, "Ink1", Color3.new(1, 1, 1), Color3.new(1, 1, 1) },
	{ 0.042, { b = 0.42, c = 0.95, s = -1, t = Color3.fromRGB(235, 250, 255) }, "Ink2", Color3.new(0, 0.02, 0.06), Color3.new(0, 0.01, 0.04) },
	{ 0.034, { b = 0.02, c = 0.55, s = -0.35, t = Color3.fromRGB(110, 220, 255) }, "InkStar", Color3.new(1, 1, 1), nil },
}
-- body: the suit (it turns into a silhouette and holds still for the moment). Bright and dark must not take turns too fast for anyone's
-- eyes: all three frames at most every 2.5 seconds, in between a hit shows only the last one.
function Screen.impact(at, body, count)
	ready()
	local now = os.clock()
	if calm() or now - lastImpact < 0.4 then
		return
	end
	lastImpact = now
	local first = 1
	if now - lastFull < 2.5 then
		first = 3
	else
		lastFull = now
	end
	task.spawn(function()
		local camera = workspace.CurrentCamera
		if body then
			body.hold = now + 0.11 / Screen.pace
		end
		for i = first, count or #FRAMES do
			local frame = FRAMES[i]
			local place, seen = camera:WorldToViewportPoint(at)
			local view = camera.ViewportSize
			local look = frame[2]
			grade.Brightness, grade.Contrast, grade.Saturation, grade.TintColor = look.b, look.c, look.s, look.t
			grade.Enabled = true
			for name, ink in inks do
				ink.Visible = name == frame[3]
			end
			local ink = inks[frame[3]]
			local size = math.max(view.X, view.Y) * (if frame[3] == "InkStar" then 1.1 else 2.3)
			ink.Size = UDim2.fromOffset(size, size)
			ink.Position = if seen and place.Z > 0 then UDim2.fromOffset(place.X, place.Y) else UDim2.fromScale(0.5, 0.5)
			ink.Rotation = math.random(0, 359)
			ink.ImageColor3 = frame[4]
			ink.ImageTransparency = if frame[3] == "InkStar" then 0.3 else 0
			gui.Enabled = true
			if body then
				body:fill(frame[5])
			end
			local ends = os.clock() + frame[1] / Screen.pace
			repeat
				RunService.RenderStepped:Wait()
			until os.clock() >= ends
		end
		if body then
			body:fill(nil)
		end
		gui.Enabled = false
		grade.Enabled = false
	end)
end

-- once a frame: returns how far the camera is thrown this frame
function Screen.step(dt)
	clock += dt
	trauma = math.max(0, trauma - dt * 1.55)
	Screen.kick *= math.exp(-dt * 5.5)
	dark += (darkGoal - dark) * math.min(1, dt * 7)
	if dark > 0.004 then
		ready()
		if not Screen.night then
			Screen.night = Instance.new("ColorCorrectionEffect")
			Screen.night.Name = "ExoDark"
			Screen.night.Parent = Lighting
		end
		Screen.night.Enabled = true
		Screen.night.Brightness, Screen.night.Contrast, Screen.night.Saturation = -0.24 * dark, 0.34 * dark, 0.18 * dark
		Screen.night.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(150, 200, 255), dark)
	elseif Screen.night then
		Screen.night.Enabled = false
	end
	hush += (hushGoal - hush) * (1 - math.exp(-dt * (if hushGoal > hush then 7 else 4)))
	if hush > 0.004 then
		if not Screen.dim then
			Screen.dim = Instance.new("ColorCorrectionEffect")
			Screen.dim.Name = "ExoHush"
			Screen.dim.Parent = Lighting
		end
		Screen.dim.Enabled = true
		Screen.dim.Brightness, Screen.dim.Contrast, Screen.dim.Saturation = -0.05 * hush, 0.14 * hush, 0.08 * hush
		Screen.dim.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(96, 122, 186), hush * 0.85)
	elseif Screen.dim then
		Screen.dim.Enabled = false
	end
	local steady = rumble
	rumble = 0
	if trauma <= 0.001 and steady <= 0 then
		return CFrame.identity
	end
	local k = trauma * trauma
	local function wave(seed, speed)
		return math.noise(clock * speed, seed, 0.5) * 2
	end
	return CFrame.new(wave(6, 15) * steady * 0.05, wave(7, 16) * steady * 0.05, 0) * CFrame.Angles(wave(8, 14) * steady * 0.0022, wave(9, 13) * steady * 0.0022, 0) * CFrame.new(wave(1, 17) * k * 1.1, wave(2, 19) * k * 0.9, 0) * CFrame.Angles(wave(3, 16) * k * 0.075, wave(4, 15) * k * 0.075, wave(5, 13) * k * 0.11)
end
function Screen.rest()
	trauma, Screen.kick, darkGoal, hushGoal = 0, 0, 0, 0
	hush, dark = 0, 0
	for _, look in { Screen.dim, Screen.night } do
		look.Enabled = false
	end
end

return Screen
