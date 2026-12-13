-- Shared logic for the Heathrow ground levels: planes taxi at 800ft
-- (altitude doesn't matter) and crash when they leave the white taxiways.
-- Keys: 0 holds position, X speeds up the selected plane.
local mask

local function onTaxiway(x, y)
	mask = mask or love.image.newImageData("levels/scripts/data/heathrow.png")
	x, y = math.floor(x), math.floor(y)
	if x < 0 or y < 0 or x >= mask:getWidth() or y >= mask:getHeight() then
		return true -- off the map: the plane gets lost instead
	end
	local r, g, b = mask:getPixel(x, y)
	local limit = 245 / 255
	return r >= limit and g >= limit and b >= limit
end

return function(g)
	for _, p in ipairs(g.planes) do
		if p.state ~= "dead" then
			p.alt = 800
			if not onTaxiway(p.x, p.y) then
				p.state = "dead"
				g.dead = g.dead + 1
				g:log(p.num .. " left the taxiway")
			end
		end
	end

	local sel = g:selected()
	if sel then
		if g:keyDown("0", "kp0") then
			sel.speed = 0
		elseif g:keyDown("x") then
			sel.speed = 3
		end
	end
end
