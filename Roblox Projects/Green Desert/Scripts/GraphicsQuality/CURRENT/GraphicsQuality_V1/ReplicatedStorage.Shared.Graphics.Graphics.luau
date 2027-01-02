-- Graphics (2027-01-01): the one place a screen asks for its graphics quality (client). Player attributes, so any script can read
-- or follow them: Graphics = what the player chose ("Auto", "Performance", "Balanced", "Ultra"; saved by ServerScriptService.GraphicsStore),
-- GraphicsTier = what runs now, GraphicsAdvice = what this device seems good for.
--   Graphics.get("Stones") -> this tier's value (GraphicsConfig.Features); Graphics.changed(fn) -> fn(tier) now and after each change
local Players = game:GetService("Players")
local Config = require(script.Parent:WaitForChild("GraphicsConfig"))
local player = Players.LocalPlayer

local Graphics = { Config = Config }

function Graphics.tier()
	local tier = player:GetAttribute("GraphicsTier")
	return if table.find(Config.Tiers, tier) then tier else "Performance"
end

function Graphics.get(feature)
	local values = Config.Features[feature]
	return values and values[table.find(Config.Tiers, Graphics.tier())]
end

function Graphics.choice()
	local choice = player:GetAttribute("Graphics")
	return if table.find(Config.Choices, choice) then choice else Config.Default
end

function Graphics.choose(choice)
	if table.find(Config.Choices, choice) then
		player:SetAttribute("Graphics", choice)
	end
end

function Graphics.changed(fn)
	task.spawn(fn, Graphics.tier())
	return player:GetAttributeChangedSignal("GraphicsTier"):Connect(function()
		fn(Graphics.tier())
	end)
end

return Graphics
