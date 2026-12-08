-- The share of the desert that is green, 0 to 1, as the Workspace attribute DesertGreen. The UI's top bar reads it.
-- Starts at 0 (a bare desert); the watering work sets it as patches turn green.
if workspace:GetAttribute("DesertGreen") == nil then
	workspace:SetAttribute("DesertGreen", 0)
end
