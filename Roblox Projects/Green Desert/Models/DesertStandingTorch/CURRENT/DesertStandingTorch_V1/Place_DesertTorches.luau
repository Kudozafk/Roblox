-- Rebuilds Workspace.Map.Landmarks.DesertTorches from the live positions (run in Studio's command bar, Edit mode).
-- Needs ServerStorage.TorchKit.DesertTorch (the .rbxm beside this file).
-- { spot, x, y (where sand meets the stake), z, turn in radians }
local SPOTS = {
	{ "MainTent", 2.056, 8.058, 43.303, 0.9599 },
	{ "MainTent", 21.557, 8.081, 15.452, 1.3099 },
	{ "TreasureTent", -27.284, 7.840, 89.308, 2.6779 },
	{ "TreasureTent", -40.516, 8.161, 82.692, 2.3279 },
	{ "BridgeStart", 64.600, 8.102, 78.200, -2.5282 },
	{ "BridgeStart", 85.200, 8.042, 48.700, -1.8282 },
	{ "BridgeEnd", 280.800, 6.000, 229.600, 1.3134 },
	{ "BridgeEnd", 301.500, 6.000, 200.100, 0.9634 },
	{ "OasisBack", -34.000, 7.721, -46.000, 0.2380 },
	{ "OasisBack", -62.000, 7.455, -22.000, 1.3927 },
	{ "OasisBack", -74.000, 7.793, 44.000, 1.4991 },
	{ "OasisBack", -76.000, 7.877, 8.000, 1.4322 },
	{ "OasisBack", 0.000, 7.377, -52.000, 0.1380 },
	{ "OasisBack", 34.000, 7.937, -46.000, 0.0012 },
	{ "OasisBack", 66.000, 7.902, -30.000, -1.1919 },
	{ "OasisBack", 94.000, 7.956, -2.000, -1.3146 },
}
local CollectionService = game:GetService("CollectionService")
local template = game:GetService("ServerStorage").TorchKit.DesertTorch
local landmarks = workspace.Map.Landmarks
assert(not landmarks:FindFirstChild("DesertTorches"), "Landmarks.DesertTorches already exists; move it away first")
local folder = Instance.new("Folder")
folder.Name = "DesertTorches"
for _, s in SPOTS do
	local torch = template:Clone()
	torch.Name = "Torch_" .. s[1]
	torch:PivotTo(CFrame.new(s[2], s[3], s[4]) * CFrame.Angles(0, s[5], 0))
	torch:SetAttribute("Spot", s[1])
	CollectionService:AddTag(torch, "DesertTorch")
	torch.Parent = folder
end
folder.Parent = landmarks
