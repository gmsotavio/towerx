--[[
Raster font for the modern console theme: LÖVE's built-in sans serif
font, rendered at the screen's pixel size so it stays sharp, with each
character centred in a fixed cell. It has the same metrics as the stroke
font (src/vfont.lua), so columns and layouts line up the same; the arrows
and button symbols the built-in font lacks are drawn with the stroke font.

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
]]

local utf8 = require("utf8")
local vfont = require("src.vfont")

local rfont = {}

local CAP = 0.73     -- cap height of the built-in font, in ems
local scale = 1      -- pixels per unit of the current transform
local fonts = {}

local STROKE = {
	["↑"] = true, ["↓"] = true, ["→"] = true,
	["✕"] = true, ["○"] = true, ["□"] = true, ["△"] = true,
}

local function fontFor(px)
	px = math.max(6, math.floor(px + 0.5))
	if not fonts[px] then fonts[px] = love.graphics.newFont(px, "normal") end
	return fonts[px]
end

function rfont.setScale(s)
	scale = s
end

rfont.width = vfont.width
rfont.lineHeight = vfont.lineHeight
rfont.wrap = vfont.wrap

-- Draws text with its top left corner at x, y. size is the cap height.
function rfont.print(str, x, y, size)
	local lg = love.graphics
	local px = size * scale
	local font = fontFor(px / CAP)
	local prev = lg.getFont()
	lg.setFont(font)
	local top = font:getBaseline() - px -- from the top of the line to the cap height, in pixels
	local cell = size              -- one character per `size` units (6 grid units)
	local glyphBox = size * 4 / 6  -- the glyph area of a cell
	local cx = x
	for _, c in utf8.codes(str:upper()) do
		local ch = utf8.char(c)
		if STROKE[ch] then
			vfont.print(ch, cx, y, size)
		elseif ch ~= " " then
			local w = font:getWidth(ch) / scale
			lg.print(ch, cx + (glyphBox - w) / 2, y - top / scale, 0, 1 / scale)
		end
		cx = cx + cell
	end
	lg.setFont(prev)
end

return rfont
