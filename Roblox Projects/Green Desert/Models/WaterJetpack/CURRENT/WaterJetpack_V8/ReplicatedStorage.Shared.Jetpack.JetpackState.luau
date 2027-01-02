-- JetpackState: what this screen's own jetpack is doing, written only by Features.JetpackFlight (the one flight
-- controller) and read by JetpackVisuals and JetpackHud, so the player's own jets answer the keys at once instead of
-- waiting for the server.
-- state: UNEQUIPPED, GROUNDED, ACTIVATING, TAKING_OFF, HOVERING, FLYING_FORWARD, STRAFING, ASCENDING, DESCENDING, TURNING,
-- LOW_WATER, EMERGENCY_DESCENT, LANDING, REFILLING
return {
	state = "UNEQUIPPED",
	flying = false,
	boost = false,
	since = 0, -- os.clock() of the takeoff
	landed = 0, -- os.clock() of the last landing
	velocity = Vector3.zero,
	height = 0,
	touch = { up = false, down = false, boost = false }, -- the touch buttons (JetpackHud)
}
