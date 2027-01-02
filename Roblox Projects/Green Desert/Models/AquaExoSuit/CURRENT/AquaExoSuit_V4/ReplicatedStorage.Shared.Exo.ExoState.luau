-- ExoState (2027-01-01): what this player's own suit is doing on this screen, shared by ExoFlight (writes), ExoClient, ExoHud and the camera.
return {
	worn = false, -- the suit is on
	tool = nil,
	ready = false, -- the suit-up is over
	flying = false, boost = false, hard = false, locked = false,
	velocity = Vector3.zero, height = 0, speed = 0,
	beam = nil, -- "charge" | "fire" | nil
	beamSince = 0,
	aim = Vector3.zero, -- where the middle of the screen points
	look = Vector3.new(0, 0, -1),
	yaw = 0, lean = 0,
	free = false, -- the mouse is free: a menu is open
	touch = { up = false, down = false, boost = false, beam = false, bomb = false, roll = false },
	bodies = {}, -- [player] = ExoBody
	bombStage = nil, bombSince = 0, bombShare = 0, bombFull = false, -- "press" | "charge" | "throw" | nil, and how full it is
	bombAt = -10, rollAt = -10,
	show = nil, -- the suit-up's camera (ExoClient)
}
