-- Level script: deadengine
-- The first plane (LH1287) keeps losing altitude. Land all five planes.
return {
	update = function(g)
		local p = g.planes[1]
		if p then p.alt = p.alt - 5.1 end
	end,
	ispassed = function(g)
		if g.landed >= 5 then
			if g.planes[1].state == "dead" then return "yes" end
		elseif g.lost + g.dead > 0 then
			return "no"
		end
	end,
}
