-- Level script: thequeen
-- Get the queen's plane (second plane) to take off without any crash.
local groundcontrol = love.filesystem.load("levels/scripts/groundcontrol.lua")()

return {
	update = groundcontrol,
	ispassed = function(g)
		if g.landed > 0 and g.planes[2].state == "dead" then return "yes" end
		if g.dead > 0 then return "no" end
	end,
}
