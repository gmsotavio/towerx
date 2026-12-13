-- Level script: notresponding
-- Plane 1 can't be controlled; hit it with one of the rockets.
return {
	ispassed = function(g)
		local p = g.planes
		local total = g.lost + g.dead + g.landed
		if g.dead >= 2 then
			if p[1].state == "dead" then return "yes" end
		elseif total > 1 then
			if p[1].state == "nop" then return "no" end
			if p[1].state == "dead" and p[2].state == "nop" and p[3].state == "nop" then
				return "no"
			end
		elseif total == 1 then
			return "no"
		end
	end,
}
