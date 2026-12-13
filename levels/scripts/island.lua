-- Level script: island
-- Pass: land 4 planes. Fail: >= 2 planes lost or crashed.
return {
	ispassed = function(g)
		if g.landed >= 4 then return "yes" end
		if g.lost + g.dead >= 2 then return "no" end
	end,
}
