-- Level script: montreal
-- Pass: land 6 planes. Fail: > 1 planes lost or crashed.
return {
	ispassed = function(g)
		if g.landed >= 6 then return "yes" end
		if g.lost + g.dead > 1 then return "no" end
	end,
}
