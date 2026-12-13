--[[
Stroke (vector) font, in the style of the character generators of old
radar consoles. Glyphs are polylines on a 4x6 grid (0,0 = top left);
text is always drawn in upper case.

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
]]

local utf8 = require("utf8")

local vfont = {}

local O = { 1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6, 0, 5, 0, 1, 1, 0 }
local P = { 0, 6, 0, 0, 3, 0, 4, 1, 4, 2, 3, 3, 0, 3 }

local G = {
	A = { { 0, 6, 0, 2, 2, 0, 4, 2, 4, 6 }, { 0, 4, 4, 4 } },
	B = { { 0, 6, 0, 0, 3, 0, 4, 1, 4, 2, 3, 3, 0, 3 }, { 3, 3, 4, 4, 4, 5, 3, 6, 0, 6 } },
	C = { { 4, 1, 3, 0, 1, 0, 0, 1, 0, 5, 1, 6, 3, 6, 4, 5 } },
	D = { { 0, 0, 0, 6, 3, 6, 4, 5, 4, 1, 3, 0, 0, 0 } },
	E = { { 4, 0, 0, 0, 0, 6, 4, 6 }, { 0, 3, 3, 3 } },
	F = { { 4, 0, 0, 0, 0, 6 }, { 0, 3, 3, 3 } },
	G = { { 4, 1, 3, 0, 1, 0, 0, 1, 0, 5, 1, 6, 3, 6, 4, 5, 4, 3, 2, 3 } },
	H = { { 0, 0, 0, 6 }, { 4, 0, 4, 6 }, { 0, 3, 4, 3 } },
	I = { { 1, 0, 3, 0 }, { 2, 0, 2, 6 }, { 1, 6, 3, 6 } },
	J = { { 4, 0, 4, 5, 3, 6, 1, 6, 0, 5 } },
	K = { { 0, 0, 0, 6 }, { 4, 0, 0, 4 }, { 1, 3, 4, 6 } },
	L = { { 0, 0, 0, 6, 4, 6 } },
	M = { { 0, 6, 0, 0, 2, 3, 4, 0, 4, 6 } },
	N = { { 0, 6, 0, 0, 4, 6, 4, 0 } },
	O = { O },
	P = { P },
	Q = { O, { 2, 4, 4, 6 } },
	R = { P, { 2, 3, 4, 6 } },
	S = { { 4, 1, 3, 0, 1, 0, 0, 1, 0, 2, 1, 3, 3, 3, 4, 4, 4, 5, 3, 6, 1, 6, 0, 5 } },
	T = { { 0, 0, 4, 0 }, { 2, 0, 2, 6 } },
	U = { { 0, 0, 0, 5, 1, 6, 3, 6, 4, 5, 4, 0 } },
	V = { { 0, 0, 2, 6, 4, 0 } },
	W = { { 0, 0, 1, 6, 2, 3, 3, 6, 4, 0 } },
	X = { { 0, 0, 4, 6 }, { 4, 0, 0, 6 } },
	Y = { { 0, 0, 2, 3, 4, 0 }, { 2, 3, 2, 6 } },
	Z = { { 0, 0, 4, 0, 0, 6, 4, 6 } },
	["0"] = { O, { 4, 1, 0, 5 } },
	["1"] = { { 1, 1, 2, 0, 2, 6 }, { 1, 6, 3, 6 } },
	["2"] = { { 0, 1, 1, 0, 3, 0, 4, 1, 4, 2, 0, 6, 4, 6 } },
	["3"] = { { 0, 1, 1, 0, 3, 0, 4, 1, 4, 2, 3, 3, 1, 3 }, { 3, 3, 4, 4, 4, 5, 3, 6, 1, 6, 0, 5 } },
	["4"] = { { 3, 6, 3, 0, 0, 4, 4, 4 } },
	["5"] = { { 4, 0, 0, 0, 0, 3, 3, 3, 4, 4, 4, 5, 3, 6, 1, 6, 0, 5 } },
	["6"] = { { 3, 0, 1, 0, 0, 1, 0, 5, 1, 6, 3, 6, 4, 5, 4, 4, 3, 3, 0, 3 } },
	["7"] = { { 0, 0, 4, 0, 1, 6 } },
	["8"] = { { 1, 0, 3, 0, 4, 1, 4, 2, 3, 3, 1, 3, 0, 2, 0, 1, 1, 0 },
		{ 1, 3, 0, 4, 0, 5, 1, 6, 3, 6, 4, 5, 4, 4, 3, 3 } },
	["9"] = { { 4, 3, 1, 3, 0, 2, 0, 1, 1, 0, 3, 0, 4, 1, 4, 5, 3, 6, 1, 6 } },
	["."] = { { 2, 5.4, 2, 6 } },
	[","] = { { 2, 5, 1.2, 7 } },
	[":"] = { { 2, 1.4, 2, 2 }, { 2, 4.4, 2, 5 } },
	[";"] = { { 2, 1.4, 2, 2 }, { 2, 4.4, 1.2, 6.4 } },
	["!"] = { { 2, 0, 2, 4 }, { 2, 5.4, 2, 6 } },
	["?"] = { { 0, 1, 1, 0, 3, 0, 4, 1, 4, 2, 2, 3.5, 2, 4.2 }, { 2, 5.4, 2, 6 } },
	["'"] = { { 2, 0, 2, 1.6 } },
	['"'] = { { 1, 0, 1, 1.6 }, { 3, 0, 3, 1.6 } },
	["-"] = { { 0.5, 3, 3.5, 3 } },
	["+"] = { { 0.5, 3, 3.5, 3 }, { 2, 1.5, 2, 4.5 } },
	["/"] = { { 0, 6, 4, 0 } },
	["("] = { { 3, 0, 1.5, 1.5, 1.5, 4.5, 3, 6 } },
	[")"] = { { 1, 0, 2.5, 1.5, 2.5, 4.5, 1, 6 } },
	["["] = { { 3, 0, 1, 0, 1, 6, 3, 6 } },
	["]"] = { { 1, 0, 3, 0, 3, 6, 1, 6 } },
	["%"] = { { 0, 6, 4, 0 }, { 0, 0, 1, 0, 1, 1, 0, 1, 0, 0 }, { 3, 5, 4, 5, 4, 6, 3, 6, 3, 5 } },
	["="] = { { 0.5, 2, 3.5, 2 }, { 0.5, 4, 3.5, 4 } },
	[">"] = { { 1, 1, 3, 3, 1, 5 } },
	["<"] = { { 3, 1, 1, 3, 3, 5 } },
	["*"] = { { 2, 1, 2, 5 }, { 0.5, 2, 3.5, 4 }, { 0.5, 4, 3.5, 2 } },
	["#"] = { { 1, 0, 1, 6 }, { 3, 0, 3, 6 }, { 0, 2, 4, 2 }, { 0, 4, 4, 4 } },
	["_"] = { { 0, 6, 4, 6 } },
	["&"] = { { 4, 6, 0.5, 2, 0.5, 1, 1.5, 0, 2.5, 1, 2.5, 2, 0, 4.5, 0, 5.5, 1, 6, 2.5, 6, 4, 4 } },
	-- arrows with a closed head, so they do not read as a 1
	["↑"] = { { 0, 3, 2, 0, 4, 3, 0, 3 }, { 2, 3, 2, 6 } },
	["↓"] = { { 0, 3, 2, 6, 4, 3, 0, 3 }, { 2, 3, 2, 0 } },
	["→"] = { { 0, 3, 4, 3 }, { 2.5, 1.5, 4, 3, 2.5, 4.5 } },
	-- PlayStation button symbols, 5x5 so they stand apart from X, O and A
	["✕"] = { { -0.5, 0.5, 4.5, 5.5 }, { 4.5, 0.5, -0.5, 5.5 } },
	["○"] = { { 4.5, 3, 4.17, 4.25, 3.25, 5.17, 2, 5.5, 0.75, 5.17, -0.17, 4.25, -0.5, 3, -0.17, 1.75, 0.75, 0.83, 2, 0.5, 3.25, 0.83, 4.17, 1.75, 4.5, 3 } },
	["□"] = { { -0.5, 0.5, 4.5, 0.5, 4.5, 5.5, -0.5, 5.5, -0.5, 0.5 } },
	["△"] = { { 2, 0.3, 4.6, 5.5, -0.6, 5.5, 2, 0.3 } },
}

local ADVANCE = 6 -- grid units per character (4 glyph + 2 spacing)
local LINE = 10   -- grid units per line

local function chars(str)
	local out = {}
	for _, c in utf8.codes(str) do out[#out + 1] = utf8.char(c) end
	return out
end

-- Width of a text in pixels for a given cap height.
function vfont.width(str, size)
	local n = utf8.len(str) or #str
	if n == 0 then return 0 end
	return (n * ADVANCE - 2) * size / 6
end

function vfont.lineHeight(size)
	return LINE * size / 6
end

-- Draws text with its top left corner at x, y. size is the cap height.
-- The current colour is used; weight is the stroke width.
function vfont.print(str, x, y, size, weight)
	local u = size / 6
	local lg = love.graphics
	lg.setLineWidth(weight or vfont.stroke or math.max(1, size / 9))
	lg.setLineJoin("bevel")
	local cx = x
	for _, ch in ipairs(chars(str:upper())) do
		local glyph = G[ch]
		if glyph then
			for _, line in ipairs(glyph) do
				local pts = {}
				for i = 1, #line, 2 do
					pts[i] = cx + line[i] * u
					pts[i + 1] = y + line[i + 1] * u
				end
				lg.line(pts)
			end
		end
		cx = cx + ADVANCE * u
	end
end

-- Splits a text into lines no wider than width pixels.
function vfont.wrap(str, size, width)
	local maxChars = math.max(1, math.floor((width / (size / 6) + 2) / ADVANCE))
	local lines, cur = {}, ""
	for word in str:gmatch("%S+") do
		if cur == "" then
			cur = word
		elseif (utf8.len(cur) + 1 + utf8.len(word)) <= maxChars then
			cur = cur .. " " .. word
		else
			lines[#lines + 1] = cur
			cur = word
		end
	end
	if cur ~= "" then lines[#lines + 1] = cur end
	return lines
end

return vfont
