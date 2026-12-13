-- Level script: lago
-- Pass: land 6 planes. Fail: > 0 planes lost or crashed.
return {
	ispassed = function(g)
		if g.landed >= 6 then return "yes" end
		if g.lost + g.dead > 0 then return "no" end
	end,
}
