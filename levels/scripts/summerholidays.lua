-- Level script: summerholidays
-- Pass: land 7 planes. Fail: > 3 planes lost or crashed.
return {
	ispassed = function(g)
		if g.landed >= 7 then return "yes" end
		if g.lost + g.dead > 3 then return "no" end
	end,
}
