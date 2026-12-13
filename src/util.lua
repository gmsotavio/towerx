--[[
Shared helpers: distances, flight names, score
Copyright (C) 2010  Julian Wienand

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
]]

local util = {}

function util.distance(x1, y1, x2, y2)
	local dx, dy = x1 - x2, y1 - y2
	return math.sqrt(dx * dx + dy * dy)
end

-- Two altitudes are "similar" when they differ by less than 200ft.
function util.altcheck(a1, a2)
	local diff = math.floor(a1) - math.floor(a2)
	return diff < 200 and diff > -200
end

local airlines = {
	"AA", "LH", "AC", "AI", "BA", "BL", "AB", "CZ", "EK", "EN", "FA", "GW",
	"AF", "IR", "JA", "KA", "KQ", "LD", "MY", "NZ", "N7", "OS", "LH", "QR",
	"RQ", "SK", "SQ", "TK", "UA", "VN", "X3", "YT", "QQ", "ZT",
}

-- Random flight number like "LH1234".
function util.flightname()
	return airlines[love.math.random(#airlines)] .. tostring(love.math.random(1000, 9999))
end

-- Score: landed planes earn points, failed ones cost points, plus a time bonus.
function util.score(done, failed, ptime)
	return done * 100 - failed * 150 + (300 - ptime * 0.1)
end

return util
