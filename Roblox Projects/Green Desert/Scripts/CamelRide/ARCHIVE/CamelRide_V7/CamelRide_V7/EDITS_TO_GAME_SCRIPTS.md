# CamelRide_V7: edits to shared scripts

The full files are not saved here: in Studio they also hold work that the owner has not approved yet.

## ReplicatedStorage.Shared.Kits.Items.Hotbar
New function; `present()` skips every tool it is true for:
```lua
-- (2026-12-27, owner: "remove camel skin item") the camel's own water is not an item: it never takes a slot or a bag square
local function rideOnly(tool)
	local def = waterDef(tool)
	return def ~= nil and def.rideOnly == true
end
```

## ServerScriptService.Water.Tools (`Tools.give`)
```lua
	if not def or def.item or def.rideOnly then -- (2026-12-27) the camel's water only exists on the camel (CamelReserve)
		return false
	end
```

## ServerScriptService.Water.PlayerData (`apply`)
The loop over saved tools does `continue` for a tool whose def has `rideOnly`, so an old `Owns_CamelWater` is dropped.
