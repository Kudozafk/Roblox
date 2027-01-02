# Edits worn gear makes to six existing scripts

Only these edits belong to WornGear_V1. The full files are not saved here: in Studio they also hold phone, HUD, tutorial and
restoration work that the owner has not approved yet (the repo's newest are WaterSystem_V16 and GameUI_V8).

## ServerScriptService.Water.Shop
`local Gear = require(ReplicatedStorage.Shared.Gear.GearConfig)` at the top, then:
```lua
-- (2026-12-27) worn gear (Shared.Gear.GearConfig): bought once; "equip" shows or hides its look, it works either way
local function buyGear(player, id)
	local def = Gear.Items[id]
	if coins(player) < def.price then
		events.Feedback:FireClient(player, "nocoins", def.price - coins(player))
		return
	end
	player:SetAttribute("Coins", coins(player) - def.price)
	player:SetAttribute("Owns_" .. id, true)
	Analytics.spend(player, def.price, "gear", id)
	events.Feedback:FireClient(player, "bought", def.display)
end
```
In `request`, the id check also accepts `Gear.Items[id]`, and after the 0.2 s limit:
```lua
	if Gear.Items[id] then
		if Gear.owns(player, id) then
			if action == "equip" then
				local name = "GearHidden_" .. id
				player:SetAttribute(name, if player:GetAttribute(name) then nil else true)
			end
		elseif action == "buy" then
			if nearMerchant(player) then
				buyGear(player, id)
			else
				events.Feedback:FireClient(player, "far")
			end
		end
		return
	end
```

## ServerScriptService.Water.PlayerData
`Gear` is required at the top. In `apply`, in the `data.owns` loop:
```lua
		elseif Gear.Items[id] then -- (2026-12-27) boots and goggles: GearServer puts them on
			player:SetAttribute("Owns_" .. id, true)
```
Saving needs no change: every `Owns_*` attribute was already saved.

## ServerScriptService.Water.Restore
```lua
-- (2026-12-27, Scout Goggle Wrap) Calls visit(x, z) with the centre of every bare land cell within radius of (x, z).
function Restore.eachBare(x, z, radius, visit)
	for _, zone in zones do
		if zone.ready then
			for column = math.max(0, math.floor((x - radius - zone.minX) / CELL)), math.min(zone.cols - 1, math.floor((x + radius - zone.minX) / CELL)) do
				local cx = zone.minX + (column + 0.5) * CELL
				for row = math.max(0, math.floor((z - radius - zone.minZ) / CELL)), math.min(zone.rows - 1, math.floor((z + radius - zone.minZ) / CELL)) do
					local key = column * KEY + row
					if zone.land[key] and not zone.restored[key] then
						local cz = zone.minZ + (row + 0.5) * CELL
						if (cx - x) ^ 2 + (cz - z) ^ 2 <= radius * radius then
							visit(cx, cz)
						end
					end
				end
			end
		end
	end
end
```

## ReplicatedStorage.Shared.ItemIcons (not saved in the repo yet)
```lua
	OasisLantern = id("88397870255923"),
	ScoutGoggles = id("116432424425373"), -- (2026-12-27) worn gear, Shared.Gear.GearConfig
	SandBoots = id("95366856327193"),
```

## StarterPlayer.StarterPlayerScripts.UI.GameUI (the merchant's book)
```lua
	-- (2026-12-27) worn gear (boots, goggles) stands among the tools, by price
	local Gear = require(ReplicatedStorage.Shared:WaitForChild("Gear"):WaitForChild("GearConfig"))
	local WARES = table.clone(TOOL_IDS)
	for gearId in Gear.Items do
		table.insert(WARES, gearId)
	end
	local function wareOf(id)
		return WaterConfig.Tools[id] or Gear.Items[id]
	end
	local function ownsWare(id)
		if Gear.Items[id] then
			return Gear.owns(player, id)
		end
		return ToolStats.owns(player, id)
	end
	table.sort(WARES, function(a, b)
		return (wareOf(a).price or 0) < (wareOf(b).price or 0)
	end)
```
The book lists `WARES` instead of `TOOL_IDS`, through `wareOf` and `ownsWare`. For gear: the stamp of an owned item reads Hide / Show
(attribute `GearHidden_<id>`), the stats line is `def.use`, and it never becomes the picked tool on the improvements page. The
refresh also runs when an attribute starting `GearHidden_` changes.

## ServerScriptService.World.Atmosphere and Features.WorldClient
Saved whole in WorldAtmosphere_V5.
