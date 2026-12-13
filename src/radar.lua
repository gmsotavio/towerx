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
radar.themes = { "arts" }
local T = require("src.themes.arts")
local font = vfont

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

local function say(str, x, y, size, a, color)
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
-- s: pixels per unit; W, H: window size in units; gx, gy: sector origin.

local view = { s = 1, W = SW, H = SH, gx = 0, gy = 0 }

local function updateView()
	local w, h = lg.getDimensions()
	if w / h >= SW / SH then view.s = h / SH else view.s = w / SW end
	view.W, view.H = w / view.s, h / view.s
	view.gx = (view.W - SW) / 2
	view.gy = (view.H - SH) / 2
	-- wide windows have room for the text columns beside the sector
	view.wide = view.gx >= 70
	-- Lines are a pixel wide, like a vector display's beam, up to 1080p;
	-- on bigger screens they grow in whole steps (2 px on 4K, 3 px on 5K)
	-- so they keep their weight and stay sharp. px is in window units:
	-- with the system's display scaling on, they already grow with it.
	local pixels = math.min(lg.getPixelWidth() * SH / SW, lg.getPixelHeight())
	view.px = math.max(1, math.floor(pixels / 1080 + 0.5)) / lg.getDPIScale()
	vfont.stroke = 1.1 * view.px / view.s
	if font.setScale then font.setScale(view.s) end
end

-- Sets the line width in pixels (scaled for big screens; the drawing is
-- scaled by view.s).
local function lw(px)
	lg.setLineWidth(px * view.px / view.s)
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

local function ensurePhosphor()
	local w, h = lg.getDimensions()
	if not phosphor or phosphor:getWidth() ~= w or phosphor:getHeight() ~= h then
		phosphor = lg.newCanvas(w, h)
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

	-- fade everything a little (in steps big enough for 8 bit canvases)
	fadeAcc = fadeAcc + dt / sw.decay
	if fadeAcc >= 3 / 255 then
		lg.setBlendMode("subtract")
		lg.setColor(fadeAcc, fadeAcc, fadeAcc, 1)
		lg.rectangle("fill", 0, 0, lg.getDimensions())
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
	lw(3)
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
				lg.line(x - nx * 4, y - ny * 4, x + nx * 4, y + ny * 4)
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
		ink(MAP)
		lg.draw(videomap(img, name), 0, 0, 0, 1 / view.s, 1 / view.s)
		local iw, ih = img:getDimensions()
		for _, r in ipairs(MAP_TEXT[name] or {}) do
			for k, l in ipairs(r.text or {}) do
				say(l, r[1] * SW / iw, r[2] * SH / ih + (k - 1) * 30, 20, DIM)
			end
		end
	end

	-- sector boundary: planes beyond it are lost
	ink(DIM * 0.8)
	lw(1)
	local x1, y1, x2, y2 = -60, -20, SW + 50, SH + 20
	dashLine(x1, y1, x2, y1, 10, 6)
	dashLine(x2, y1, x2, y2, 10, 6)
	dashLine(x2, y2, x1, y2, 10, 6)
	dashLine(x1, y2, x1, y1, 10, 6)

	-- range rings and bearing ticks around the radar site
	local cx, cy = radarSite(game)
	ink(RING)
	for r = 100, 1500, 100 do lg.circle("line", cx, cy, r, 160) end
	for deg = 0, 350, 10 do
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
			say(hundreds(pt.alt), pt.x + 7, pt.y + 5, 6, DIM)
		elseif pt.tag == "d" then
			-- minimum altitude area: planes at or below it crash here
			ink(DIM)
			dashCircle(pt.x, pt.y, pt.dis, 24)
			local label = hundreds(pt.alt)
			say(label, pt.x - font.width(label, 7) / 2, pt.y - 3, 7, DIM)
		end
	end
end

-- Targets (sector coordinates) ---------------------------------------------

local function dataBlockPlace(x, y, w, h)
	local left, top = -view.gx + 6, -view.gy + 6
	local right = view.wide and (SW + 44) or (view.W - view.gx - 6)
	local bottom = view.H - view.gy - 50
	local bx, by = x + 16, y - 24
	if by < top + 70 then by = y + 12 end
	if bx + w > right then bx = x - 16 - w end
	if bx < left then bx = left end
	if by + h > bottom then by = bottom - h end
	return bx, by
end

local function drawTarget(game, i, p)
	local x, y = planePos(game, p)
	local selected = i == game.sel

	if p.state == "dead" then
		if p.fate ~= "crashed" then return end
		say("X", x - 2, y - 3, 6, DIM)
		return
	end

	local conflict = p.state == "danger"
	local a = (selected or conflict or p.stca) and BRIGHT or NORMAL
	local h = game.HEADINGS[p.heading]
	lw(1)

	-- velocity vector: where the plane will be in 4 seconds
	if h then
		ink(a * 0.7)
		local dist = game:tickStep() * p.speed * game.tact * 4
		local len = math.sqrt(h[1] * h[1] + h[2] * h[2])
		lg.line(x, y, x + h[1] / len * dist, y + h[2] / len * dist)
	end

	-- separation ring ("J-ring")
	if conflict then
		ink(BRIGHT)
		lg.circle("line", x, y, game.warndis, 48)
	elseif selected then
		ink(DIM)
		dashCircle(x, y, game.warndis, 36)
	end

	-- position symbol, European style: square = secondary radar track,
	-- cross = primary return only (no radio contact)
	ink(a)
	lw(1.3)
	if p.tag == "dummy" then
		lg.line(x - 4, y, x + 4, y)
		lg.line(x, y - 4, x, y + 4)
	else
		lg.rectangle("line", x - 3, y - 3, 6, 6)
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
	if p.tag == "dummy" then lines[#lines + 1] = "NORDO" end

	local size = TEXT
	local lh = font.lineHeight(size)
	local w = 0
	for _, l in ipairs(lines) do w = math.max(w, font.width(l, size)) end
	local hgt = #lines * lh - (lh - size)
	local bx, by = dataBlockPlace(x, y, w, hgt)

	-- leader line
	ink(a * 0.7)
	local ax = bx > x and bx - 2 or bx + w + 2
	local ay = by + size / 2
	lg.line(x + (ax > x and 4 or -4), y + (ay > y and 3 or -3), ax, ay)

	if conflict and not blink(2) then return end -- conflict alert: block blinks
	for k, l in ipairs(lines) do
		say(l, bx, by + (k - 1) * lh, size, a)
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
	say("ACFT", x, y, TEXT, DIM)
	y = y + lh
	for i, p in ipairs(game.planes) do
		if p.state ~= "dead" then
			local mark = (i == game.sel) and ">" or " "
			local line = string.format("%s%-7s %s %s", mark, p.num:sub(1, 7), hundreds(p.alt), tens(p.speed))
			if p.state == "danger" then line = line .. " CA" elseif p.stca then line = line .. " ST" end
			say(line, x, y, TEXT, (i == game.sel or p.state == "danger" or p.stca) and BRIGHT or NORMAL)
			y = y + lh
			if y > view.H - 80 then break end
		end
	end
end

local HELP = {
	"SPACE START/PAUSE   R     RESTART",
	"CLICK SELECT ACFT   TAB   NEXT ACFT",
	"ARROW HEADING       WASD  DIAGONAL",
	"+/-   ALTITUDE      1-9   SPEED",
	"N     AUDIO         ESC   QUIT",
}

local PAD_HELP = {
	"PAD   STICK/DPAD HEADING   A/B RT/LT ALTITUDE",
	"      Y/X SPEED   LB/RB ACFT   START PAUSE",
}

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

	say("GI", x, y, TEXT, DIM)
	y = y + lh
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
		if love.joystick and love.joystick.getJoystickCount() > 0 then
			y = y + lh * 0.4
			for _, l in ipairs(PAD_HELP) do
				say(l, x, y, TEXT, DIM)
				y = y + lh
			end
		end
	end
	y = y + lh * 0.4
	if game.mission ~= "" or blink(1) then say(prompt, x, y, TEXT, BRIGHT) end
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
		local line = string.format("%s HDG %s ALT %d", p.num,
			heading(game, p), math.floor(p.alt))
		if math.floor(p.altTarget) ~= math.floor(p.alt) then
			line = line .. "→" .. math.floor(p.altTarget)
		end
		line = line .. string.format(" SPD %.1f", p.speed)
		if tens(p.speedTarget) ~= tens(p.speed) then
			line = line .. string.format("→%.1f", p.speedTarget)
		end
		if p.tag == "dummy" then line = line .. " NORDO" end
		local right = view.wide and (view.gx + SW - 10) or (view.W - 12)
		sayRight(line, right, y, TEXT, NORMAL)
	end
end

local function drawTextAreas(game)
	local margin = 12
	local y = drawSystemData(game, margin, margin)
	drawAircraftList(game, view.W - margin - LIST_W, margin)
	-- general information and messages: inside the sector on wide
	-- windows, so the boundary line does not run through them
	local inner = view.wide and math.max(margin, view.gx + 10) or margin
	drawGeneralInfo(game, inner, view.wide and view.gy + 50 or y + 14, 380)
	drawPreview(game, inner, view.H - margin - TEXT)
end

-- Entry point --------------------------------------------------------------

function radar.draw(game)
	updateView()
	lg.clear(T.background)
	lg.setLineStyle("smooth")
	lg.setScissor()

	if T.sweep then updatePhosphor(game) end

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

	lg.push()
	lg.scale(view.s)
	drawTextAreas(game)
	lg.pop()

	lg.setColor(1, 1, 1)
	lg.setLineWidth(1)
end

return radar
