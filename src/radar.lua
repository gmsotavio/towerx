--[[
Towerx radar display, drawn like the scope of an air traffic control
console: a line-drawn video map with the sector boundary, range rings,
data blocks and plain text areas (system data, aircraft list, general
information, messages). How it looks depends on the theme (src/themes):
the default, "arts", is an old console with monochrome green phosphor, a
rotating sweep that paints primary returns which slowly fade and the
stroke font in src/vfont.lua.

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

The game uses a virtual 1000x780 sector. The scope fills the whole
window: the sector is scaled to the window height (or width, on tall
windows) and centred; the space around it shows the rest of the scope
and the text areas.
]]

local util = require("src.util")
local vfont = require("src.vfont")

local radar = {}

local SW, SH = 1000, 780      -- sector size (game coordinates)
local lg = love.graphics

-- Themes, in the order T cycles through them.
radar.themes = { "arts", "ppi", "modern" }
local T = require("src.themes.arts")
local font = vfont

-- The theme's main colour (the phosphor, or the tracks on a raster
-- display).
function radar.themeColor()
	return T.track or T.fg
end

function radar.setTheme(name)
	local known = false
	for _, t in ipairs(radar.themes) do known = known or t == name end
	if not known then return false end
	local theme = require("src.themes." .. name)
	T = theme
	font = theme.font == "raster" and require("src.rfont") or vfont
	radar.theme = name
	return true
end
radar.theme = "arts"

-- Intensity levels
local MAP, RING, DIM, NORMAL, BRIGHT = 0.24, 0.11, 0.42, 0.75, 1.0

local TEXT = 7                -- size of most text
local LIST_W = 125            -- width of the aircraft list

local TAU = math.pi * 2

-- Sets the drawing colour: the theme's foreground (or color) at
-- intensity a.
local function ink(a, color)
	local c = color or T.fg
	lg.setColor(c[1], c[2], c[3], a)
end

local measuring = false -- true while panels are measured: say draws nothing

local function say(str, x, y, size, a, color)
	if measuring then return end
	ink(a or NORMAL, color)
	font.print(str, x, y, size or TEXT)
end

local function sayRight(str, x, y, size, a, color)
	say(str, x - font.width(str, size or TEXT), y, size, a, color)
end

local function blink(hz)
	return math.floor(love.timer.getTime() * (hz or 2) * 2) % 2 == 0
end

-- Heading in degrees, three digits ("HLD" for a plane standing still).
local function heading(game, p)
	local d = game.HEADING_DEGREES[p.heading]
	return d and string.format("%03d", d) or "HLD"
end

-- Speed in tens of knots, two digits (speed factor 1.2 = 120 kt = "12").
local function tens(speed)
	return string.format("%02d", math.floor(speed * 10 + 0.5))
end

local function hundreds(ft)
	return string.format("%03d", math.floor(ft / 100 + 0.5))
end

-- View ---------------------------------------------------------------------
-- Sector drawing: s pixels per unit; W, H: window size in units; gx, gy:
-- sector origin. Text areas: ts pixels per unit; TW, TH, tgx, tgy alike.
-- Usually s == ts; a round scope shrinks the sector to fit it in the tube,
-- and k = ts / s keeps symbols and labels at their usual size.

local view = { s = 1, W = SW, H = SH, gx = 0, gy = 0, ts = 1, k = 1, cur = 1, px = 1 }

-- Sets the scale of the current transform: line widths are in pixels,
-- like the beam of a vector display.
local function setScale(scale)
	view.cur = scale
	vfont.stroke = 1.1 * view.px / scale
	if font.setScale then font.setScale(scale) end
end

local function updateView()
	local w, h = lg.getDimensions()
	view.ts = (w / h >= SW / SH) and h / SH or w / SW
	view.s = view.ts
	if T.round then
		-- the tube's radius fits in the window; the whole sector fits in it
		view.R = math.min(w, h) / 2 - 22 * view.ts
		view.s = view.R / 640
	end
	view.k = view.ts / view.s
	view.W, view.H = w / view.s, h / view.s
	view.gx = (view.W - SW) / 2
	view.gy = (view.H - SH) / 2
	view.TW, view.TH = w / view.ts, h / view.ts
	view.tgx, view.tgy = (view.TW - SW) / 2, (view.TH - SH) / 2
	-- wide windows have room for the text columns beside the sector
	view.wide = view.tgx >= 70
	-- Lines are a pixel wide, like a vector display's beam, up to 1080p;
	-- on bigger screens they grow in whole steps (2 px on 4K, 3 px on 5K)
	-- so they keep their weight and stay sharp. px is in window units:
	-- with the system's display scaling on, they already grow with it.
	local pixels = math.min(lg.getPixelWidth() * SH / SW, lg.getPixelHeight())
	view.px = math.max(1, math.floor(pixels / 1080 + 0.5)) / lg.getDPIScale()
	setScale(view.s)
end

-- Sets the line width in pixels (scaled for big screens).
local function lw(px)
	lg.setLineWidth(px * view.px / view.cur)
end

-- Converts window coordinates to game coordinates.
function radar.toVirtual(x, y)
	updateView()
	return x / view.s - view.gx, y / view.s - view.gy
end

-- Video map: the level image reduced to its outlines -----------------------

local BLUR = [[
	extern vec2 texel;
	vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
		float s = 0.0;
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				vec3 p = Texel(tex, uv + vec2(float(x), float(y)) * texel).rgb;
				s += dot(p, vec3(0.299, 0.587, 0.114));
			}
		}
		s /= 9.0;
		return vec4(s, s, s, 1.0);
	}
]]

-- Sobel edges of the blurred image, thinned to one pixel of the screen
-- (only the ridge of the gradient is kept), so outlines stay hairlines at
-- any window size.
local EDGE = [[
	extern vec2 texel; // one pixel of the source image
	extern vec2 px;    // one pixel of the output
	float L(Image t, vec2 uv) { return Texel(t, uv).r; }
	vec2 grad(Image t, vec2 uv) {
		vec2 d = texel;
		float tl = L(t, uv + vec2(-d.x, -d.y)), tt = L(t, uv + vec2(0.0, -d.y)), tr = L(t, uv + vec2(d.x, -d.y));
		float l = L(t, uv + vec2(-d.x, 0.0)), r = L(t, uv + vec2(d.x, 0.0));
		float bl = L(t, uv + vec2(-d.x, d.y)), b = L(t, uv + vec2(0.0, d.y)), br = L(t, uv + vec2(d.x, d.y));
		return vec2(-tl - 2.0 * l - bl + tr + 2.0 * r + br, -tl - 2.0 * tt - tr + bl + 2.0 * b + br);
	}
	vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
		vec2 g = grad(tex, uv);
		float m = length(g);
		if (m < 0.001) return vec4(0.0);
		vec2 n = g / m * px;
		float m1 = length(grad(tex, uv + n));
		float m2 = length(grad(tex, uv - n));
		if (m < m1 || m < m2) return vec4(0.0);
		return vec4(1.0, 1.0, 1.0, smoothstep(0.25, 0.45, m));
	}
]]

-- Compiled on first use: --list and --help run without a window.
local blurShader, edgeShader

-- Text drawn into some level images (in image pixels). It is left out of
-- the video map; text: shown instead with the scope's font.
local MAP_TEXT = {
	["simpleairport.png"] = { { 500, 35, 490, 95 } }, -- the keys, already in GI
	["dummy.png"] = { { 20, 230, 760, 145, text = { "NO MORE LEVELS HAVE", "BEEN CREATED YET" } } },
}

-- Rendered at the window's resolution, so it is redone on resize.
local videomaps = {}

local function videomap(img, name)
	local vm = videomaps[img]
	if vm and vm.s == view.s then return vm.canvas end
	if vm then vm.canvas:release() end
	if not blurShader then blurShader, edgeShader = lg.newShader(BLUR), lg.newShader(EDGE) end
	local iw, ih = img:getDimensions()
	local blur = lg.newCanvas(SW, SH)
	local out = lg.newCanvas(math.ceil(SW * view.s), math.ceil(SH * view.s))
	lg.push("all")
	lg.origin()
	lg.setScissor()
	lg.setCanvas(blur)
	lg.clear(0, 0, 0, 1)
	lg.setShader(blurShader)
	blurShader:send("texel", { 1 / iw, 1 / ih })
	lg.setColor(1, 1, 1)
	lg.draw(img, 0, 0, 0, SW / iw, SH / ih)
	lg.setCanvas(out)
	lg.clear(0, 0, 0, 0)
	lg.setShader(edgeShader)
	edgeShader:send("texel", { 1 / SW, 1 / SH })
	edgeShader:send("px", { 1 / out:getPixelWidth(), 1 / out:getPixelHeight() })
	lg.draw(blur, 0, 0, 0, view.s, view.s)
	lg.setShader()
	lg.setBlendMode("replace")
	lg.setColor(0, 0, 0, 0)
	for _, r in ipairs(MAP_TEXT[name] or {}) do
		local sx, sy = SW / iw * view.s, SH / ih * view.s
		lg.rectangle("fill", r[1] * sx, r[2] * sy, r[3] * sx, r[4] * sy)
	end
	lg.pop()
	blur:release()
	videomaps[img] = { canvas = out, s = view.s }
	return out
end

-- Phosphor: sweep afterglow and primary returns, fading slowly -------------

local phosphor, fadeAcc = nil, 0
local lastAngle
local painted = setmetatable({}, { __mode = "k" }) -- plane -> {x, y} of its last return

-- On a float canvas the phosphor fades in proportion to its colour, so it
-- keeps its hue; the amount comes from a shader, as vertex colours only
-- have 8 bits. On 8 bit canvases all channels fade alike, in steps big
-- enough not to round off.
local float, fadeStep, fadeShader = false, 3 / 255, nil

local function ensurePhosphor()
	local w, h = lg.getDimensions()
	if not phosphor or phosphor:getWidth() ~= w or phosphor:getHeight() ~= h then
		float = lg.getCanvasFormats()["rgba16f"] and true or false
		fadeStep = float and 0.25 / 255 or 3 / 255
		if float and not fadeShader then
			fadeShader = lg.newShader([[
				extern vec3 amount;
				vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) { return vec4(amount, 1.0); }
			]])
		end
		phosphor = lg.newCanvas(w, h, { format = float and "rgba16f" or "normal" })
		phosphor:renderTo(function() lg.clear(0, 0, 0, 0) end)
	end
end

-- The radar antenna sits at the airport: the middle of the runways.
local function radarSite(game)
	local sx, sy, n = 0, 0, 0
	for _, pt in ipairs(game.points) do
		if pt.tag == "l" then sx, sy, n = sx + pt.x, sy + pt.y, n + 1 end
	end
	if n == 0 then return SW / 2, SH / 2 end
	return sx / n, sy / n
end

local function planePos(game, p)
	local a = game.alpha
	local px, py = p.px or p.x, p.py or p.y
	return px + (p.x - px) * a, py + (p.y - py) * a
end

local function sectorTransform()
	lg.scale(view.s)
	lg.translate(view.gx, view.gy)
	setScale(view.s)
end

local function updatePhosphor(game)
	ensurePhosphor()
	local dt = love.timer.getDelta()
	local sw = T.sweep
	local angle = (love.timer.getTime() / sw.period * TAU) % TAU
	local prev = lastAngle or angle
	lastAngle = angle
	local swept = (angle - prev) % TAU
	local cx, cy = radarSite(game)

	lg.push("all")
	lg.setCanvas(phosphor)
	lg.origin()
	lg.setScissor()

	-- fade everything a little
	fadeAcc = fadeAcc + dt / sw.decay
	if fadeAcc >= fadeStep then
		lg.setBlendMode("subtract")
		lg.setColor(fadeAcc, fadeAcc, fadeAcc, 1)
		if float then
			local c = T.fg
			local m = fadeAcc / math.max(c[1], c[2], c[3])
			lg.setShader(fadeShader)
			fadeShader:send("amount", { c[1] * m, c[2] * m, c[3] * m })
		end
		lg.rectangle("fill", 0, 0, lg.getDimensions())
		lg.setShader()
		fadeAcc = 0
	end

	lg.setBlendMode("lighten", "premultiplied")
	sectorTransform()

	-- sweep afterglow: the sector swept since the last frame
	if swept > 0 and swept < 1 then
		local n = math.max(1, math.ceil(swept / math.rad(1)))
		local g, c = sw.glow, T.fg
		lg.setColor(c[1] * g, c[2] * g, c[3] * g, 1)
		for k = 0, n - 1 do
			local a1, a2 = prev + swept * k / n, prev + swept * (k + 1) / n
			lg.polygon("fill", cx, cy,
				cx + math.cos(a1) * 2500, cy + math.sin(a1) * 2500,
				cx + math.cos(a2) * 2500, cy + math.sin(a2) * 2500)
		end
	end

	-- primary returns: painted when the sweep passes over a plane
	local blip = sw.blip or { width = 3, length = 4 }
	lw(blip.width)
	local c = T.fg
	lg.setColor(c[1] * 0.9, c[2] * 0.9, c[3] * 0.9, 1)
	for _, p in ipairs(game.planes) do
		if p.state ~= "dead" then
			local x, y = planePos(game, p)
			local b = math.atan2(y - cy, x - cx) % TAU
			if (b - prev) % TAU <= swept then
				local r = util.distance(x, y, cx, cy)
				local nx, ny = 0, 1
				if r > 0.01 then nx, ny = -(y - cy) / r, (x - cx) / r end
				local l = blip.length * view.k
				lg.line(x - nx * l, y - ny * l, x + nx * l, y + ny * l)
				painted[p] = { x, y }
			end
		end
	end
	lg.pop()
end

-- Video map, rings, boundary and fixes (sector coordinates) ----------------

local function dashLine(x1, y1, x2, y2, dash, gap)
	local len = util.distance(x1, y1, x2, y2)
	if len < 0.01 then return end
	local dx, dy = (x2 - x1) / len, (y2 - y1) / len
	local pos = 0
	while pos < len do
		local e = math.min(pos + dash, len)
		lg.line(x1 + dx * pos, y1 + dy * pos, x1 + dx * e, y1 + dy * e)
		pos = e + gap
	end
end

local function dashCircle(x, y, r, segments)
	local step = TAU / segments
	for i = 0, segments - 1, 2 do
		local a1, a2 = i * step, (i + 1) * step
		lg.line(x + math.cos(a1) * r, y + math.sin(a1) * r, x + math.cos(a2) * r, y + math.sin(a2) * r)
	end
end

local function drawScope(game)
	-- video map (first frame only: a video map does not blink)
	local img, name = game.maps[1], game.mapNames[1]
	if img then
		ink(T.mapLevel or MAP, T.map)
		lg.draw(videomap(img, name), 0, 0, 0, 1 / view.s, 1 / view.s)
		local iw, ih = img:getDimensions()
		for _, r in ipairs(MAP_TEXT[name] or {}) do
			for k, l in ipairs(r.text or {}) do
				say(l, r[1] * SW / iw, r[2] * SH / ih + (k - 1) * 30, 20, DIM)
			end
		end
	end

	-- sector boundary: planes beyond it are lost
	ink(DIM * 0.8, T.boundary)
	lw(1)
	local x1, y1, x2, y2 = -60, -20, SW + 50, SH + 20
	if T.solidBoundary then
		lg.rectangle("line", x1, y1, x2 - x1, y2 - y1)
	else
		dashLine(x1, y1, x2, y1, 10, 6)
		dashLine(x2, y1, x2, y2, 10, 6)
		dashLine(x2, y2, x1, y2, 10, 6)
		dashLine(x1, y2, x1, y1, 10, 6)
	end

	-- range rings and bearing ticks around the radar site (a round tube
	-- has its azimuth scale on the bezel instead)
	local cx, cy = radarSite(game)
	ink(T.ringLevel or RING, T.ring)
	for r = 100, 1500, 100 do lg.circle("line", cx, cy, r, 160) end
	for deg = 0, T.round and -1 or 350, 10 do
		local a = math.rad(deg - 90)
		local r1 = deg % 30 == 0 and 288 or 294
		lg.line(cx + math.cos(a) * r1, cy + math.sin(a) * r1, cx + math.cos(a) * 300, cy + math.sin(a) * 300)
	end

	-- the sweep line itself (its afterglow is in the phosphor layer)
	if T.sweep and lastAngle then
		ink(0.30)
		lg.line(cx, cy, cx + math.cos(lastAngle) * 2500, cy + math.sin(lastAngle) * 2500)
	end
end

local function drawFixes(game)
	lw(1)
	for _, pt in ipairs(game.points) do
		if pt.tag == "l" then
			-- runway end with the final approach course: dashed line on
			-- the side planes must come from, a tick every "mile"
			local h = game.HEADINGS[pt.dir]
			ink(DIM)
			lg.circle("line", pt.x, pt.y, math.max(pt.dis, 3), 16)
			if h then
				local len = math.sqrt(h[1] * h[1] + h[2] * h[2])
				local dx, dy = -h[1] / len, -h[2] / len
				local nx, ny = -dy, dx
				dashLine(pt.x + dx * 6, pt.y + dy * 6, pt.x + dx * 120, pt.y + dy * 120, 6, 5)
				for m = 30, 120, 30 do
					local mx, my = pt.x + dx * m, pt.y + dy * m
					lg.line(mx - nx * 4, my - ny * 4, mx + nx * 4, my + ny * 4)
				end
			end
			local k = view.k
			say(hundreds(pt.alt), pt.x + 7 * k, pt.y + 5 * k, 6 * k, DIM)
		elseif pt.tag == "d" then
			-- minimum altitude area: planes at or below it crash here
			ink(DIM)
			dashCircle(pt.x, pt.y, pt.dis, 24)
			local label, size = hundreds(pt.alt), 7 * view.k
			say(label, pt.x - font.width(label, size) / 2, pt.y - size / 2, size, DIM)
		end
	end
end

-- Targets (sector coordinates) ---------------------------------------------

local function dataBlockPlace(x, y, w, h)
	local k = view.k
	local left, top = -view.gx + 6 * k, -view.gy + 6 * k
	local right = view.wide and (SW + 44) or (view.W - view.gx - 6 * k)
	local bottom = view.H - view.gy - 50 * k
	local bx, by = x + 16 * k, y - 24 * k
	if by < top + 70 * k then by = y + 12 * k end
	if bx + w > right then bx = x - 16 * k - w end
	if bx < left then bx = left end
	if by + h > bottom then by = bottom - h end
	return bx, by
end

local function drawTarget(game, i, p)
	local x, y = planePos(game, p)
	local selected = i == game.sel

	local k = view.k
	if p.state == "dead" then
		painted[p] = nil
		if p.fate ~= "crashed" then return end
		say("X", x - 2 * k, y - 3 * k, 6 * k, DIM)
		return
	end
	if T.labels == "plaque" then return radar.drawPlaque(game, p, selected) end

	local conflict = p.state == "danger"
	local a = (selected or conflict or p.stca) and BRIGHT or NORMAL
	local h = game.HEADINGS[p.heading]
	-- colour: alerts and radio failure stand out where the theme has colours
	local col = conflict and T.alert or p.stca and T.warn or p.tag == "dummy" and T.nordo or T.track
	lw(1)

	-- history dots: the last positions of the track
	if T.history then
		for n, snap in ipairs(game.trail) do
			local pos = snap[i]
			if pos then
				ink(a * (0.7 - n * 0.11), col)
				lg.circle("fill", pos[1], pos[2], 1.6 * k, 8)
			end
		end
	end

	-- velocity vector: where the plane will be in 4 seconds
	if h then
		ink(a * 0.7, col)
		local dist = game:tickStep() * p.speed * game.tact * 4
		local len = math.sqrt(h[1] * h[1] + h[2] * h[2])
		lg.line(x, y, x + h[1] / len * dist, y + h[2] / len * dist)
	end

	-- separation ring ("J-ring")
	if conflict then
		ink(BRIGHT, T.alert)
		lg.circle("line", x, y, game.warndis, 48)
	elseif selected then
		ink(DIM, T.track)
		dashCircle(x, y, game.warndis, 36)
	end

	-- position symbol, European style: square = secondary radar track,
	-- cross = primary return only (no radio contact)
	ink(a, col)
	lw(1.3)
	if p.tag == "dummy" then
		lg.line(x - 4 * k, y, x + 4 * k, y)
		lg.line(x, y - 4 * k, x, y + 4 * k)
	else
		lg.rectangle(T.history and "fill" or "line", x - 3 * k, y - 3 * k, 6 * k, 6 * k)
	end
	lw(1)

	-- data block: callsign / altitude (hundreds of ft) and speed
	local alt, target = math.floor(p.alt), math.floor(p.altTarget)
	local line2 = hundreds(alt)
	if hundreds(target) ~= line2 then
		line2 = line2 .. (target > alt and "↑" or "↓") .. hundreds(target)
	end
	-- speed, with the assigned speed while it changes
	local spd = tens(p.speed)
	if tens(p.speedTarget) ~= spd then
		spd = spd .. (p.speedTarget > p.speed and "↑" or "↓") .. tens(p.speedTarget)
	end
	line2 = line2 .. " " .. spd .. " " .. heading(game, p)
	local lines = { p.num, line2 }
	if conflict then lines[3] = "CA" elseif p.stca then lines[3] = "STCA" end
	if p.tag == "dummy" then lines[#lines + 1] = T.nordo and "RCF" or "NORDO" end

	local size = TEXT * k
	local lh = font.lineHeight(size)
	local w = 0
	for _, l in ipairs(lines) do w = math.max(w, font.width(l, size)) end
	local hgt = #lines * lh - (lh - size)
	local bx, by = dataBlockPlace(x, y, w, hgt)

	-- leader line
	ink(a * 0.7, col)
	local ax = bx > x and bx - 2 * k or bx + w + 2 * k
	local ay = by + size / 2
	lg.line(x + (ax > x and 4 or -4) * k, y + (ay > y and 3 or -3) * k, ax, ay)

	-- the selected label is framed on a modern console
	if selected and T.panels then
		local m = 2 * k
		lg.setColor(T.panel)
		lg.rectangle("fill", bx - m, by - m, w + m * 2, hgt + m * 2)
		ink(0.8, T.track)
		lg.rectangle("line", bx - m, by - m, w + m * 2, hgt + m * 2)
	end

	if conflict and not blink(2) then return end -- conflict alert: block blinks
	for n, l in ipairs(lines) do
		say(l, bx, by + (n - 1) * lh, size, a, col)
	end
end

-- Plaque: the marker controllers of the PPI era put on the glass next to
-- a return and moved by hand. It stays where the return was last painted,
-- with the callsign and the cleared altitude written on it.
function radar.drawPlaque(game, p, selected)
	local pos = painted[p]
	if not pos then return end -- not seen by the radar yet
	if p.state == "danger" and not blink(2) then return end
	local k = view.k
	local x, y = pos[1], pos[2]
	local size = 6 * k
	local lh = font.lineHeight(size)
	local lines = { p.num, hundreds(p.altTarget) }
	local w = 0
	for _, l in ipairs(lines) do w = math.max(w, font.width(l, size)) end
	local pad = 2 * k
	local bw, bh = w + pad * 2, #lines * lh - (lh - size) + pad * 2
	local bx, by = x + 9 * k, y + 6 * k
	local c = T.plaque
	lg.setColor(0, 0, 0, 0.85)
	lg.rectangle("fill", bx, by, bw, bh)
	lw(selected and 2 or 1)
	ink(selected and 1 or 0.6, c)
	lg.rectangle("line", bx, by, bw, bh)
	lw(1)
	lg.line(x + 2 * k, y + 2 * k, bx, by)
	for i, l in ipairs(lines) do
		say(l, bx + pad, by + pad + (i - 1) * lh, size, selected and 1 or 0.75, c)
	end
end

local function drawTargets(game)
	for i, p in ipairs(game.planes) do
		if i ~= game.sel then drawTarget(game, i, p) end
	end
	local sel = game:selected()
	if sel then drawTarget(game, game.sel, sel) end
end

-- Text areas (window coordinates) ------------------------------------------

local function simClock(game)
	local s = math.floor(game.stime / game.tact)
	return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

-- System data area, top left.
local function drawSystemData(game, x, y)
	local lh = font.lineHeight(TEXT)
	say(os.date("!%H%M/%S"), x, y, 9, NORMAL)
	y = y + font.lineHeight(9) + 2
	say(game.title, x, y, TEXT, NORMAL); y = y + lh
	say("GND " .. hundreds(game.ground), x, y, TEXT, DIM); y = y + lh
	say("SIM " .. simClock(game), x, y, TEXT, DIM); y = y + lh
	say(string.format("LDG %d LOST %d", game.landed, game.lost), x, y, TEXT, DIM); y = y + lh
	say(string.format("CRASH %d", game.dead), x, y, TEXT, DIM); y = y + lh
	local flags = {}
	if game.paused and game.started and game.mission == "" then flags[#flags + 1] = "SIM PAUSED" end
	if not game.app.sound then flags[#flags + 1] = "AUDIO OFF" end
	if game.speed ~= game.nspeed then flags[#flags + 1] = string.format("RATE +%.1f", game.speed - game.nspeed) end
	for _, f in ipairs(flags) do
		say(f, x, y, TEXT, NORMAL); y = y + lh
	end
	return y
end

-- Aircraft list, top right: every aircraft still in the sector.
local function drawAircraftList(game, x, y)
	local lh = font.lineHeight(TEXT)
	if not T.panels then
		say("ACFT", x, y, TEXT, DIM)
		y = y + lh
	end
	for i, p in ipairs(game.planes) do
		if p.state ~= "dead" then
			local mark = (i == game.sel) and ">" or " "
			local line = string.format("%s%-7s %s %s", mark, p.num:sub(1, 7), hundreds(p.alt), tens(p.speed))
			if p.state == "danger" then line = line .. " CA" elseif p.stca then line = line .. " ST" end
			local col = p.state == "danger" and T.alert or p.stca and T.warn or nil
			say(line, x, y, TEXT, (i == game.sel or p.state == "danger" or p.stca) and BRIGHT or NORMAL, col)
			y = y + lh
			if y > view.TH - 80 then break end
		end
	end
	return y
end

local HELP = {
	"SPACE START/PAUSE   R     RESTART",
	"CLICK SELECT ACFT   TAB   NEXT ACFT",
	"ARROW HEADING       WASD  DIAGONAL",
	"+/-   ALTITUDE      1-9   SPEED",
	"N ,.  AUDIO/VOLUME  ESC   QUIT",
}

-- Gamepad help, with the button names of the connected controller (SDL
-- maps buttons by their labels, so Nintendo's A is the "a" button too).
local PAD_HELP = {
	xbox = {
		"STICK/DPAD HEADING  A/B   ALTITUDE",
		"RT/LT ALTITUDE      Y/X   SPEED",
		"LB/RB SELECT ACFT   START PAUSE",
	},
	playstation = {
		"STICK/DPAD HEADING  ✕/○   ALTITUDE",
		"R2/L2 ALTITUDE      △/□   SPEED",
		"L1/R1 SELECT ACFT   OPTIONS PAUSE",
	},
	nintendo = {
		"STICK/DPAD HEADING  A/B   ALTITUDE",
		"ZR/ZL ALTITUDE      Y/X   SPEED",
		"L/R   SELECT ACFT   +     PAUSE",
	},
}
local PAD_VENDORS = { [0x054C] = "playstation", [0x057E] = "nintendo" } -- USB vendor ids

-- The help lines for the first gamepad connected, if any (Xbox names for
-- every other make).
local function padHelp()
	for _, j in ipairs(love.joystick.getJoysticks()) do
		if j:isGamepad() then
			local vendor = j:getDeviceInfo()
			return PAD_HELP[PAD_VENDORS[vendor] or "xbox"]
		end
	end
end

-- General information area: briefing, pause and end of level.
local function drawGeneralInfo(game, x, y, width)
	if not game.paused then return end
	local lh = font.lineHeight(TEXT)
	local body, prompt = {}, nil
	if game.mission == "passed" then
		body = { "LEVEL PASSED", string.format("LDG %d LOST %d CRASH %d", game.landed, game.lost, game.dead),
			"SIM TIME " .. simClock(game), string.format("SCORE %d", math.floor(game.score)),
			game.newBest and (game.best and string.format("NEW BEST (WAS %d)", game.best) or "NEW BEST")
				or string.format("BEST %d", game.best or 0) }
		prompt = "R NEXT LEVEL  ESC QUIT"
	elseif game.mission == "failed" then
		body = { "LEVEL FAILED", string.format("LDG %d LOST %d CRASH %d", game.landed, game.lost, game.dead),
			"SIM TIME " .. simClock(game) }
		prompt = "R TRY AGAIN  ESC QUIT"
	else
		body = { game.description }
		for _, m in ipairs(game.messages) do body[#body + 1] = m end
		local best = game.app.bestScore(game.level)
		if best then body[#body + 1] = string.format("BEST SCORE %d", best) end
		prompt = game.started and "SPACE TO RESUME" or "SPACE TO START"
	end

	if not T.panels then
		say("GI", x, y, TEXT, DIM)
		y = y + lh
	end
	for _, para in ipairs(body) do
		for _, l in ipairs(font.wrap(para:upper(), TEXT, width)) do
			say(l, x, y, TEXT, NORMAL)
			y = y + lh
		end
		y = y + lh * 0.4
	end
	if game.mission == "" then
		y = y + lh * 0.4
		for _, l in ipairs(HELP) do
			say(l, x, y, TEXT, DIM)
			y = y + lh
		end
		local pad = love.joystick and padHelp()
		if pad then
			y = y + lh * 0.4
			for _, l in ipairs(pad) do
				say(l, x, y, TEXT, DIM)
				y = y + lh
			end
		end
	end
	y = y + lh * 0.4
	if game.mission ~= "" or blink(1) then say(prompt, x, y, TEXT, BRIGHT) end
	return y + TEXT
end

-- Readout of the selected aircraft: heading, altitude and speed.
function radar.readout(game, p)
	local line = string.format("HDG %s ALT %d", heading(game, p), math.floor(p.alt))
	if math.floor(p.altTarget) ~= math.floor(p.alt) then
		line = line .. "→" .. math.floor(p.altTarget)
	end
	line = line .. string.format(" SPD %.1f", p.speed)
	if tens(p.speedTarget) ~= tens(p.speed) then
		line = line .. string.format("→%.1f", p.speedTarget)
	end
	if p.tag == "dummy" then line = line .. (T.nordo and " RCF" or " NORDO") end
	return line
end

-- Preview area, bottom: system messages (newest last) and the readout
-- of the selected aircraft.
local function drawPreview(game, x, y)
	local lh = font.lineHeight(TEXT)
	for i, entry in ipairs(game.console) do
		if i > 4 then break end
		say(entry.text, x, y - (i - 1) * lh, TEXT, i == 1 and NORMAL or DIM)
	end

	local p = game:selected()
	if p and p.state ~= "dead" then
		local line = p.num .. " " .. radar.readout(game, p)
		local right = (view.wide and not T.round) and (view.tgx + SW - 10) or (view.TW - 12)
		sayRight(line, right, y, TEXT, NORMAL)
	end
end

-- Modern console: text areas are windows with a title bar. fn(x, y)
-- draws the contents and returns where they end; it is run once without
-- drawing to measure them.
local function panel(title, x, y, w, fn)
	local pad, bar = 5, TEXT + 6
	measuring = true
	local bottom = fn(x + pad, y + bar + pad)
	measuring = false
	if not bottom then return end
	local h = bottom - y + pad
	lg.setColor(T.panel)
	lg.rectangle("fill", x, y, w, h)
	lg.setColor(T.panelBar)
	lg.rectangle("fill", x, y, w, bar)
	lw(1)
	ink(0.5, T.boundary)
	lg.rectangle("line", x, y, w, h)
	say(title, x + pad, y + 3, TEXT, DIM)
	fn(x + pad, y + bar + pad)
	return y + h
end

local function drawPanels(game)
	local margin = 10
	local left = margin
	local y = panel("SYSTEM", left, margin, 130, function(x, y) return drawSystemData(game, x, y) end)
	panel("TRAFFIC", view.TW - margin - LIST_W - 10, margin, LIST_W + 10,
		function(x, y) return drawAircraftList(game, x, y) end)
	local inner = view.wide and math.max(margin, view.tgx + 10) or margin
	local top = view.wide and view.tgy + 40 or y + 10
	if game.paused then
		panel("INFO", inner, top, 390, function(x, y) return drawGeneralInfo(game, x, y, 380) end)
	end
	-- messages and the selected aircraft, along the bottom
	local lh = font.lineHeight(TEXT)
	local n = math.min(#game.console, 4)
	if n > 0 then
		local h = n * lh
		panel("MESSAGES", inner, view.TH - margin - h - TEXT - 16, 390, function(x, y)
			for i = n, 1, -1 do
				local e = game.console[i]
				say(e.text, x, y + (n - i) * lh, TEXT, i == 1 and NORMAL or DIM)
			end
			return y + h - (lh - TEXT)
		end)
	end
	local p = game:selected()
	if p and p.state ~= "dead" then
		local line = radar.readout(game, p)
		local w = font.width(line, TEXT) + 10
		local right = view.wide and (view.tgx + SW - 10) or (view.TW - margin)
		panel(p.num, right - w, view.TH - margin - TEXT - 16 - lh, w, function(x, y)
			say(line, x, y, TEXT, NORMAL)
			return y + TEXT
		end)
	end
end

local function drawTextAreas(game)
	if T.panels then return drawPanels(game) end
	local margin = 12
	local y = drawSystemData(game, margin, margin)
	drawAircraftList(game, view.TW - margin - LIST_W, margin)
	if T.round then
		-- beside the tube: general information in the left column
		local col = math.max(220, (view.TW - view.TH) / 2 - margin * 2)
		drawGeneralInfo(game, margin, y + 14, col)
		drawPreview(game, margin, view.TH - margin - TEXT)
		return
	end
	-- general information and messages: inside the sector on wide
	-- windows, so the boundary line does not run through them
	local inner = view.wide and math.max(margin, view.tgx + 10) or margin
	drawGeneralInfo(game, inner, view.wide and view.tgy + 50 or y + 14, 380)
	drawPreview(game, inner, view.TH - margin - TEXT)
end

-- Round tube (PPI): the glass, and the azimuth scale engraved on the bezel.
local function tubeStencil()
	local w, h = lg.getDimensions()
	lg.circle("fill", w / 2, h / 2, view.R, 256)
end

local function drawTube()
	local w, h = lg.getDimensions()
	local cx, cy, r = w / 2, h / 2, view.R
	lg.setColor(T.screen)
	lg.circle("fill", cx, cy, r, 256)
	setScale(1)
	ink(0.35)
	lw(1.5)
	lg.circle("line", cx, cy, r, 256)
	local ts = view.ts
	for deg = 0, 355, 5 do
		local a = math.rad(deg - 90)
		local len = (deg % 30 == 0 and 9 or deg % 10 == 0 and 6 or 3) * ts
		lg.line(cx + math.cos(a) * r, cy + math.sin(a) * r,
			cx + math.cos(a) * (r + len), cy + math.sin(a) * (r + len))
		if deg % 30 == 0 then
			local label = string.format("%02d", deg / 10)
			local size = 7 * ts
			local lx, ly = cx + math.cos(a) * (r + 16 * ts), cy + math.sin(a) * (r + 16 * ts)
			say(label, lx - font.width(label, size) / 2, ly - size / 2, size, 0.45)
		end
	end
end

-- Entry point --------------------------------------------------------------

function radar.draw(game)
	updateView()
	lg.clear(T.background)
	lg.setLineStyle("smooth")
	lg.setScissor()

	if T.sweep then updatePhosphor(game) end

	if T.round then
		drawTube()
		lg.stencil(tubeStencil, "replace", 1)
		lg.setStencilTest("greater", 0)
	end

	lg.push()
	sectorTransform()
	drawScope(game)
	drawFixes(game)
	lg.pop()

	-- phosphor layer (sweep afterglow and returns)
	if T.sweep then
		lg.setBlendMode("add")
		lg.setColor(1, 1, 1, 1)
		lg.draw(phosphor, 0, 0)
		lg.setBlendMode("alpha")
	end

	lg.push()
	sectorTransform()
	drawTargets(game)
	lg.pop()
	lg.setStencilTest()

	lg.push()
	lg.scale(view.ts)
	setScale(view.ts)
	drawTextAreas(game)
	lg.pop()

	lg.setColor(1, 1, 1)
	lg.setLineWidth(1)
end

return radar
