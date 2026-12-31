-- CamelSignals: the camel's animation events on this screen. Features.CamelAnimator fires them at the moments marked in
-- the Blender actions; Features.CamelEffects answers with CamelVFX and CamelSFX. Visual only: the server decides water,
-- cooldown, aim and what turns green (ServerScriptService.Water.Use, ServerScriptService.Camel.CamelReserve).
--   Footstep(state, position, strength)      DrinkContact(state, position)     DrinkTick(state, share filled)
--   DrinkEnd(state)                          RefillComplete(state)             StoreWater(state)
--   ChargeStart(state, seconds)              WaterRelease(state, spray)        GroundImpact(state, spray)
--   RestoreArea(position, cells, radius)     AbilityComplete(state)            Empty()
--   Spray(spray): sent by ToolEffects when the server accepted a helping of water; the animator turns it into the events above
--   StreamStart(state, stream), StreamEnd(state)   the held stream (2026-12-28; WaterRelease is not sent any more)
--   Hold(on): sent by WaterClient on the rider's own screen while the button is down
local CamelSignals = {}
local handlers = {}
function CamelSignals.on(name, fn)
	handlers[name] = handlers[name] or {}
	table.insert(handlers[name], fn)
end
function CamelSignals.fire(name, ...)
	for _, fn in handlers[name] or {} do
		task.spawn(fn, ...)
	end
end
return CamelSignals
