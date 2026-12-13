-- Level script: tutorial
-- Pass: land 1 planes. Fail: > 0 planes lost or crashed.
return {
	ispassed = function(g)
		if g.landed >= 1 then return "yes" end
		if g.lost + g.dead > 0 then return "no" end
	end,
}
