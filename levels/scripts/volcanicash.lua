-- Level script: volcanicash
-- Volcanic ash makes every plane lose altitude.
return {
	update = function(g)
		for _, p in ipairs(g.planes) do p.alt = math.floor(p.alt) - 7 end
	end,
	ispassed = function(g)
		if g.landed >= 4 then
			if g.planes[1].state == "dead" then return "yes" end
		elseif g.lost + g.dead > 0 then
			return "no"
		end
	end,
}
