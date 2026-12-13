-- Level script: departure
-- Planes leave the airport. The first letter of each flight tells the
-- direction it must leave the sector (N, E, S...).
local SPAWN = { [50] = "E-7638", [125] = "N-6363", [200] = "S-2233" }

-- Exit test for each of the four planes, in order of appearance.
local EXITS = {
	function(p, g) return p.y < 10 end,             -- N-1628 north
	function(p, g) return p.x > g.width - 10 end,   -- E-7638 east
	function(p, g) return p.y < 10 end,             -- N-6363 north
	function(p, g) return p.y > g.height - 20 end,  -- S-2233 south
}

return {
	update = function(g)
		local name = SPAWN[g.stime]
		if name then
			g:addPlane({ num = name, heading = 3, x = 138, y = 444, speed = 1.3, alt = 1300 })
		end
		for i, exit in ipairs(EXITS) do
			local p = g.planes[i]
			if p and p.state ~= "dead" and exit(p, g) then
				g:killPlane(p, "landed", "land", "left the sector")
			end
		end
	end,
	ispassed = function(g)
		if g.landed >= 4 then return "yes" end
		if g.lost + g.dead > 0 then return "no" end
	end,
}
