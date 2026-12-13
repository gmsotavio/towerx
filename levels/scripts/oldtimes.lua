-- Level script: oldtimes
-- The old plane (first one) follows the modern plane once it gets close.
return {
	update = function(g)
		local old, guide = g.planes[1], g.planes[2]
		if not (old and guide) then return end
		local d = g:distance(old, guide)
		if d < 80 then
			local a, b = math.floor(old.alt), math.floor(guide.alt)
			if b > a then old.alt = a + 7 elseif b < a then old.alt = a - 7 end
		end
		if d < 70 then old.heading = guide.heading end
	end,
	ispassed = function(g)
		if g.landed >= 2 then return "yes" end
		if g.lost + g.dead > 0 then return "no" end
	end,
}
