-- Level script: heathrow
-- Taxi the planes to the north runway and let them take off.
local groundcontrol = love.filesystem.load("levels/scripts/groundcontrol.lua")()

return {
	update = groundcontrol,
	ispassed = function(g)
		if g.landed >= 4 then return "yes" end
		if g.lost + g.dead > 0 then return "no" end
	end,
}
