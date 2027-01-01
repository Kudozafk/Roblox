-- AbilityLink (2027-01-01): what this player's own screen scripts tell each other about the guns' second ability.
--   aim()      where the player points (Features.WaterClient puts its aimPoint here)
--   busy       true while the beam is charged or roars: WaterClient sends no normal shots and hides its rings
--   patches    while the beam charges: a function giving the spots it would water, { pos, r }, so the rings show them
return { aim = nil, busy = false, patches = nil }
