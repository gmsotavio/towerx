--[[
Towerx game: the heart of the game and more
Copyright (C) 2010  Julian Wienand

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

All game logic runs in a virtual 1000x780 space (the size the levels were
designed for) at a fixed rate of `tact` ticks per second; drawing is scaled
to the configured window resolution.
]]

local ini = require("src.ini")
local util = require("src.util")

local Game = {}
Game.__index = Game

local VW, VH = 1000, 780

-- Heading numbers: 1 N, 2 E, 3 S, 4 W, 5 NE, 6 SE, 7 SW, 8 NW (0 = stand still)
local HEADINGS = {
	[1] = { 0, -1 }, [2] = { 1, 0 }, [3] = { 0, 1 }, [4] = { -1, 0 },
	[5] = { 1, -1 }, [6] = { 1, 1 }, [7] = { -1, 1 }, [8] = { -1, -1 },
}

local HEADING_KEYS = {
	{ "up", 1 }, { "right", 2 }, { "down", 3 }, { "left", 4 },
	{ "w", 5 }, { "d", 6 }, { "s", 7 }, { "a", 8 },
}

local SPEED_KEYS = {
	{ "1", 0.8 }, { "2", 0.9 }, { "3", 1.0 }, { "4", 1.1 }, { "5", 1.2 },
	{ "6", 1.3 }, { "7", 1.4 }, { "8", 1.5 }, { "9", 1.6 },
}

-- Shared resources, loaded once.
local res

local function loadResources()
	if res then return res end
	local img = love.graphics.newImage
	local snd = function(p) return love.audio.newSource(p, "static") end
	res = {
		posgreen = img("images/posgreen.png"),
		posred = img("images/posred.png"),
		posorange = img("images/posorange.png"),
		point = img("images/point.png"),
		dead = img("images/dead.png"),
		bar = img("images/barbottom.png"),
		passed = img("images/passed.png"),
		failed = img("images/failed.png"),
		maps = {},
		sound = {
			explosion = snd("sound/explosion.wav"),
			lost = snd("sound/lost.wav"),
			failed = snd("sound/failed.wav"),
			passed = snd("sound/passed.wav"),
			land = snd("sound/land.wav"),
			start = snd("sound/start2.wav"),
			alarm = snd("sound/alert.wav"),
		},
	}
	res.sound.alarm:setLooping(true)
	return res
end

local function mapImage(name)
	if not res.maps[name] then
		res.maps[name] = love.graphics.newImage("levels/" .. name)
	end
	return res.maps[name]
end

local function num(v, default)
	return tonumber(v) or default
end

---------------------------------------------------------------------------
-- Construction
---------------------------------------------------------------------------

function Game.new(app, level)
	local self = setmetatable({}, Game)
	loadResources()
	self.app = app
	app.sound = true -- like the original: every level started with sound on
	self.level = level
	self.starttime = love.timer.getTime()

	local cfg = ini.load("levels/" .. level .. ".cfg")
	assert(cfg, "level not found: " .. level)
	self.cfg = cfg
	local get = function(s, k, d) return ini.get(cfg, s, k, d) end

	-- texts
	self.title = get("level", "name", level)
	self.unlocks = get("level", "unlocks", level)
	self.info = {
		get("level", "description", ""),
		get("messages", "l1", ""), get("messages", "l2", ""),
		get("messages", "l3", ""), get("messages", "l4", ""),
	}

	-- environment
	self.nspeed = math.floor(num(get("game", "speed"), 0.5) * 5) -- normal speed
	self.speed = self.nspeed
	self.tact = math.max(num(get("game", "tact"), 13), 1)
	self.warndis = num(get("game", "warndis"), 60)
	self.ground = num(get("map", "ground"), 0)
	self.calcinterval = math.floor(self.tact / 5)
	self.gecalced = 0
	self.linterval = math.floor(self.tact / 8)

	-- special points (runways and obstacles)
	self.points = {}
	local px, py = ini.list(get("map", "pxco")), ini.list(get("map", "pyco"))
	local ptag, pdir = ini.list(get("map", "ptag")), ini.list(get("map", "pdir"))
	local pdis, palt = ini.list(get("map", "pdis")), ini.list(get("map", "palt"))
	for i = 1, #px do
		self.points[i] = {
			x = num(px[i], 0), y = num(py[i], 0), tag = ptag[i] or "l",
			dir = num(pdir[i], 0), dis = num(pdis[i], 5), alt = num(palt[i], 0),
		}
	end

	-- map animation frames
	self.maps = {}
	for _, name in ipairs(ini.list(get("game", "map"))) do
		self.maps[#self.maps + 1] = mapImage(name)
	end
	self.mapframe = 1

	-- mission state
	self.planes = {}
	self.sel = 1
	self.dead, self.lost, self.landed = 0, 0, 0
	self.stime = 0
	self.mission = ""      -- "", "passed" or "failed"
	self.paused = true
	self.alarm = false
	self.score = 0
	self.trail = { {}, {}, {} }
	self.console = {}
	self.cscroll = 15
	self.introColor = 255
	self.introWait = 40
	self.glow1, self.glow1up = 125, true
	self.glow2, self.glow2up = 125, true
	self.acc = 0
	self.stall = 0
	self.events = {}

	-- level script
	local scriptPath = "levels/" .. get("mission", "script", "scripts/dummy") .. ".lua"
	local chunk = assert(love.filesystem.load(scriptPath))
	self.script = chunk()

	self:createPlanes(num(get("game", "nplanes"), 0))
	return self
end

function Game:enter()
	local c = self.app.config.config
	local w, h = num(c.resx, VW), num(c.resy, VH)
	love.window.setMode(w, h, { fullscreen = c.fullscreen == "1", resizable = false })
	love.window.setTitle("Towerx")
	love.audio.setVolume(self.app.sound and 1 or 0)
	print("[Game loaded in " .. string.format("%.3f", love.timer.getTime() - self.starttime) .. " seconds.]")
	self:log("Game started")
end

function Game:createPlanes(n)
	local g100 = math.floor(self.ground / 100)
	for _ = 1, n do
		local sp = love.math.random(8, 17) / 10
		local alt = love.math.random(g100 + 3, g100 + 18) * 100
		self.planes[#self.planes + 1] = {
			num = util.flightname(),
			heading = love.math.random(1, 8),
			x = love.math.random(50, VW - 50),
			y = love.math.random(50, VH - 30),
			state = "nop", tag = "none",
			speed = sp, speedTarget = sp,
			alt = alt, altTarget = alt,
			nearest = nil, nearestDist = 0,
		}
	end

	-- special planes defined by the level override the first random ones
	local get = function(k) return ini.list(ini.get(self.cfg, "splanes", k, "")) end
	local xs, ys, dirs, nums = get("planex"), get("planey"), get("planedir"), get("planenum")
	local tags, speeds, alts = get("planetag"), get("planespeed"), get("planealt")
	for i = 1, #xs do
		local p = self.planes[i]
		if not p then
			p = { state = "nop", nearestDist = 0, speed = 1, speedTarget = 1,
				alt = self.ground + 600, altTarget = self.ground + 600, num = util.flightname() }
			self.planes[i] = p
		end
		p.x, p.y = num(xs[i], p.x or 0), num(ys[i], p.y or 0)
		p.heading = num(dirs[i], p.heading or 0)
		p.num = nums[i] or p.num
		p.tag = tags[i] or "none"
		p.speed = num(speeds[i], p.speed)
		p.speedTarget = p.speed
		p.alt = num(alts[i], p.alt)
		p.altTarget = p.alt
	end
end

---------------------------------------------------------------------------
-- API for level scripts
---------------------------------------------------------------------------

-- Adds a plane during the game. Fields: num, x, y, heading, speed, alt, tag.
function Game:addPlane(t)
	self.planes[#self.planes + 1] = {
		num = t.num or util.flightname(),
		x = t.x or 0, y = t.y or 0,
		heading = t.heading or 1,
		state = "nop", tag = t.tag or "none",
		speed = t.speed or 1.2, speedTarget = t.speedTarget or 1.2,
		alt = t.alt or self.ground + 600, altTarget = t.altTarget or self.ground + 600,
		nearestDist = 0,
	}
	self:log("Plane started.")
end

function Game:selected()
	return self.planes[self.sel]
end

function Game:keyDown(...)
	return love.keyboard.isDown(...)
end

Game.distance = function(_, a, b) return util.distance(a.x, a.y, b.x, b.y) end
Game.width, Game.height = VW, VH

---------------------------------------------------------------------------
-- Logic
---------------------------------------------------------------------------

function Game:log(text)
	table.insert(self.console, 1, text)
	self.console[8] = nil
	self.cscroll = 15
	print(string.format("%.2f: %s", love.timer.getTime() - self.starttime, text))
end

function Game:play(name)
	local s = res.sound[name]
	s:stop()
	s:play()
end

function Game:killPlane(p, counter, sound, message)
	p.state = "dead"
	self[counter] = self[counter] + 1
	self:play(sound)
	self:log(p.num .. " " .. message)
end

-- Altitude and speed move slowly towards their targets.
function Game:adjust()
	for _, p in ipairs(self.planes) do
		local a, t = math.floor(p.alt), math.floor(p.altTarget)
		if a < t then p.alt = a + 5 elseif a > t then p.alt = a - 5 end
		if p.speed < p.speedTarget then p.speed = p.speed + 0.015
		elseif p.speed > p.speedTarget then p.speed = p.speed - 0.015 end
	end
end

function Game:checkCollision()
	local planes = self.planes
	for i, p in ipairs(planes) do
		if p.state ~= "dead" then
			local nearest, best = nil, math.huge
			for j, q in ipairs(planes) do
				if j ~= i and q.state ~= "dead" then
					local d = util.distance(p.x, p.y, q.x, q.y)
					if d < best then best, nearest = d, j end
				end
			end

			if nearest then
				local q = planes[nearest]
				p.nearest, p.nearestDist = nearest, best
				local similar = util.altcheck(p.alt, q.alt)
				p.state = (best < self.warndis and similar) and "danger" or "nop"
				if best < 8 and similar then
					p.state, q.state = "dead", "dead"
					self.dead = self.dead + 2
					self:play("explosion")
					self:log(p.num .. " collided with " .. q.num)
				end
			else
				-- only plane flying: compared with the first plane (maybe itself)
				local q = planes[1]
				p.nearestDist = 10000
				if not (util.distance(p.x, p.y, q.x, q.y) < self.warndis and util.altcheck(p.alt, q.alt)) then
					p.state = "nop"
				end
			end

			if p.state ~= "dead" and p.alt <= self.ground then
				self:killPlane(p, "dead", "explosion", "crashed into ground")
			end
		end
	end
end

function Game:checkLost()
	for _, p in ipairs(self.planes) do
		if p.state ~= "dead" and (p.x < -60 or p.x > VW + 50 or p.y < -20 or p.y > VH + 20) then
			self:killPlane(p, "lost", "lost", "got lost")
		end
	end
end

function Game:checkPoints()
	for _, p in ipairs(self.planes) do
		if p.state ~= "dead" then
			for _, pt in ipairs(self.points) do
				local d = util.distance(math.floor(p.x), math.floor(p.y), pt.x, pt.y)
				if d <= pt.dis then
					if pt.tag == "l" and util.altcheck(p.alt, pt.alt) and p.heading == pt.dir then
						self:killPlane(p, "landed", "land", "reached its destination")
					elseif pt.tag == "d" and math.floor(p.alt) <= pt.alt then
						self:killPlane(p, "dead", "explosion", "crashed into something")
					end
				end
			end
		end
	end
end

function Game:checkAlarm()
	local danger = false
	for _, p in ipairs(self.planes) do
		if p.state == "danger" then danger = true break end
	end
	if not danger and self.alarm then
		res.sound.alarm:stop()
		self.alarm = false
		self:log("Alarm OFF")
	elseif danger and not self.alarm then
		res.sound.alarm:play()
		self.alarm = true
		self:log("Alarm ON")
	end
end

function Game:endMission(result)
	self.mission = result
	self.paused = true
	self.alarm = false
	res.sound.alarm:stop()
	if self.msoundp then return end
	self.msoundp = true
	if result == "passed" then
		for _, s in ipairs({ "explosion", "lost", "land" }) do res.sound[s]:stop() end
		self:log("Level passed")
		self:play("passed")
	else
		self:log("Level failed")
		self:play("failed")
	end
end

function Game:checkMission()
	if self.script.update then self.script.update(self) end
	local r = self.script.ispassed and self.script.ispassed(self)
	if r == "yes" then
		self:endMission("passed")
	elseif r == "no" then
		self:endMission("failed")
	end
end

function Game:movePlanes()
	local step = self.speed * 0.5 * math.floor(self.calcinterval / 2)
	for _, p in ipairs(self.planes) do
		local h = HEADINGS[p.heading]
		if p.state ~= "dead" and h then
			p.x = p.x + h[1] * step * p.speed
			p.y = p.y + h[2] * step * p.speed
		end
	end
end

-- Keeps three old positions of every plane to draw a trail.
function Game:logPoints()
	if self.linterval <= 0 and not self.paused then
		local snap = {}
		for i, p in ipairs(self.planes) do snap[i] = { p.x, p.y } end
		table.insert(self.trail, 1, snap)
		self.trail[4] = nil
		self.linterval = math.floor(self.tact / 2)
	end
end

function Game:animate()
	if self.glow1up then
		self.glow1 = self.glow1 + 12
		if self.glow1 > 225 then self.glow1up = false end
	else
		self.glow1 = self.glow1 - 12
		if self.glow1 < 125 then self.glow1up = true end
	end
	if self.glow2up then
		self.glow2 = self.glow2 + 30
		if self.glow2 > 240 then self.glow2up = false end
	else
		self.glow2 = self.glow2 - 30
		if self.glow2 < 125 then self.glow2up = true end
	end

	self.mapframe = self.mapframe % math.max(#self.maps, 1) + 1
	if self.cscroll > 0 then self.cscroll = self.cscroll - 4 end
	if not self.paused then
		self.introWait = self.introWait - 2
		self.introColor = math.max(self.introColor - 10, 0)
	end
end

-- Plane commands work while the key is held, like the original game.
-- Returns true when a key was handled (the original handled one key per
-- frame).
function Game:planeCommand(p)
	local down = love.keyboard.isDown
	for _, k in ipairs(HEADING_KEYS) do
		if down(k[1]) then p.heading = k[2] return true end
	end
	for _, k in ipairs(SPEED_KEYS) do
		if down(k[1]) then p.speedTarget = k[2] return true end
	end
	if down("+") then
		p.altTarget = math.floor(p.altTarget) + 50
		return true
	elseif down("-") then
		p.altTarget = math.floor(p.altTarget) - 50
		return true
	end
	return false
end

-- Like the original game, these keys act on every tick while held; B and
-- N also make the game wait 0.1s each time (the original slept).
function Game:systemKeys()
	local down = love.keyboard.isDown
	if down("b") then
		self.stall = 0.1
		self:play("start")
		self.paused = not self.paused
		if self.paused then
			res.sound.alarm:stop()
			self:log("Game paused")
		else
			self:log("Game continued")
		end
	elseif down("f10") then
		self.speed = self.nspeed
	elseif down("f12") then
		self.speed = self.speed + 0.5
	elseif down("f11") then
		self.speed = math.max(self.speed - 0.5, self.nspeed)
	elseif down("n") then
		self.stall = 0.1
		self.app.sound = not self.app.sound
		love.audio.setVolume(self.app.sound and 1 or 0)
		self:log(self.app.sound and "Sound on" or "Sound off")
	end
end

function Game:handleControls()
	local p = self:selected()
	if not p or p.tag == "dummy" then return end
	if self:planeCommand(p) then return end
	self:systemKeys()
end

function Game:tick()
	if self.gecalced == self.calcinterval then self.gecalced = 0 end
	self.gecalced = self.gecalced + 1

	-- like the original game: after the end of a level the game is paused
	-- again at the start of every tick
	if self.mission ~= "" then
		self.paused = true
		res.sound.alarm:stop()
	end

	self:handleControls()
	if table.remove(self.events, 1) == "motion" then
		self:selectAt(love.mouse.getPosition())
	end

	if not self.paused then
		self.stime = self.stime + 1
		self:adjust()
		self:checkCollision()
		self:checkLost()
		self:checkPoints()
		self:checkAlarm()
		self:checkMission()
	end

	if self.gecalced == self.calcinterval and not self.paused then
		self.linterval = self.linterval - 1
	end
	if not self.paused then self:movePlanes() end
	self:logPoints()
	self:animate()

	self.score = util.score(self.landed, self.dead + self.lost, self.stime)
end

function Game:update(dt)
	if self.stall > 0 then -- the original game slept here
		self.stall = self.stall - dt
		return
	end
	local step = 1 / self.tact
	self.acc = math.min(self.acc + dt, 0.5)
	while self.acc >= step do
		self.acc = self.acc - step
		self:tick()
		if self.stall > 0 then self.acc = 0 break end
	end
end

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------

function Game:leave()
	res.sound.alarm:stop()
	self.app.openMenu()
end

function Game:keypressed(key)
	if key ~= "r" then
		local p = self:selected()
		if p and p.tag == "dummy" then return end
	end
	if key == "escape" or key == "q" then
		self:leave()
	elseif key == "r" then
		res.sound.alarm:stop()
		if self.mission == "passed" and love.filesystem.getInfo("levels/" .. self.unlocks .. ".cfg") then
			self.app.playLevel(self.unlocks)
		else
			self.app.playLevel(self.level)
		end
	end
end

function Game:toVirtual(x, y)
	local w, h = love.graphics.getDimensions()
	return x * VW / w, y * VH / h
end

-- Like the original game, which handled a single event per frame with
-- pygame.event.poll(): mouse moves are queued and one is handled per
-- tick, with the pointer position of that moment.
function Game:mousemoved()
	self.events[#self.events + 1] = "motion"
end

-- The plane nearest to the mouse pointer gets selected.
function Game:selectAt(x, y)
	local mx, my = self:toVirtual(x, y)
	local best, nearest = 1000, 1
	for i, p in ipairs(self.planes) do
		if p.state ~= "dead" then
			local d = util.distance(mx, my, p.x, p.y)
			if d < best then best, nearest = d, i end
		end
	end
	self.sel = nearest
end

function Game:quit()
	res.sound.alarm:stop()
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------

local lg = love.graphics

local function color(r, g, b)
	lg.setColor(r / 255, g / 255, b / 255)
end

function Game:drawPlanes()
	local sel = self:selected()
	local mono = 16
	for i, p in ipairs(self.planes) do
		local x, y = p.x, p.y
		local label, labelColor, info, infoColor
		if p.state == "danger" then
			labelColor, infoColor = { 255, 50, 50 }, { 255, 50, 50 }
			info = "DIS " .. math.floor(p.nearestDist)
			lg.setColor(1, 1, 1)
			lg.draw(res.posred, x - 7, y - 3)
			local q = p.nearest and self.planes[p.nearest]
			if q then
				color(150, 150, 150)
				lg.line(x, y, q.x, q.y)
			end
			local h = HEADINGS[p.heading]
			if h then
				local len = math.floor(self.warndis * 1.5)
				color(220, 0, 0)
				lg.line(x, y, x + h[1] * len, y + h[2] * len)
			end
			color(self.glow2, 0, 0)
			lg.setLineWidth(i == self.sel and 2 or 1)
			lg.circle("line", x, y, self.warndis)
			lg.setLineWidth(1)
			if i == self.sel then
				labelColor = { 255, self.glow1, self.glow1 }
				infoColor = labelColor
			end
		elseif p.state == "nop" then
			labelColor, infoColor = { 0, 255, 0 }, { 0, 255, 0 }
			local alt, target = math.floor(p.alt), math.floor(p.altTarget)
			info = "ALT " .. alt .. (alt ~= target and ("->" .. target) or "")
			lg.setColor(1, 1, 1)
			lg.draw(res.posgreen, x - 7, y - 3)
			if i == self.sel then
				color(0, self.glow1, 0)
				lg.setLineWidth(2)
				lg.circle("line", x, y, self.warndis)
				lg.setLineWidth(1)
				labelColor = { self.glow1, 255, self.glow1 }
				infoColor = labelColor
			elseif sel and util.altcheck(p.alt, sel.alt) then
				color(0, 200, 0)
				lg.circle("line", x, y, self.warndis)
			end
		else -- dead
			labelColor = { 125, 125, 125 }
			lg.setColor(1, 1, 1)
			lg.draw(res.dead, x - 7, y - 3)
		end

		label = p.num
		util.text(label, mono, labelColor[1], labelColor[2], labelColor[3], x, y)
		if info then
			util.text(info, mono, infoColor[1], infoColor[2], infoColor[3], x, y + 15)
		end
	end
end

function Game:drawTrail()
	lg.setColor(1, 1, 1)
	for _, snap in ipairs(self.trail) do
		for i, pos in ipairs(snap) do
			local p = self.planes[i]
			if p and p.state ~= "dead" then
				lg.draw(res.point, math.floor(pos[1]), math.floor(pos[2]))
			end
		end
	end
end

function Game:drawHud()
	if self.introWait >= 0 then return end
	lg.setColor(1, 1, 1)
	if self.mission == "passed" then lg.draw(res.passed, 0, 0) end
	if self.mission == "failed" then lg.draw(res.failed, 0, 0) end

	local bw, bh = res.bar:getDimensions()
	lg.draw(res.bar, 0, VH - 20, 0, VW / bw, 30 / bh)
	lg.draw(res.bar, 0, 0, 0, VW / bw, 50 / bh)

	if self.mission == "" then
		if self.speed == self.nspeed then
			util.text(self.app.version, 13, 180, 180, 180, VW - 40, VH - 21)
		else
			util.text("Speed +" .. (self.speed - self.nspeed), 13, 255, 20, 20, VW - 90, VH - 21)
		end
	end
	util.text(self.app.sound and "Sound: on" or "Sound: off", 14, 255, 255, 255, 10, VH - 17)
	util.text("Score: " .. math.floor(self.score), 14, 255, 255, 255, VW / 2 - 20, VH - 17)
	util.text(self.title, 20, 255, 255, 255, 10, 5)
	util.text(string.format("lost: %d // failed: %d // completed: %d // Ground at %dft",
		self.lost, self.dead, self.landed, self.ground), 16, 255, 255, 255, 10, 25)
end

function Game:drawInfoBox()
	if not self.paused then return end
	local title, tc = "Game Paused", { 200, 200, 255 }
	local lines = self.info
	if self.introWait > 0 then title = "Press B to start!" end
	if self.mission == "passed" then
		title, tc, lines = "Level Passed", { 50, 255, 50 }, { "Press R to continue." }
	elseif self.mission == "failed" then
		title, tc, lines = "Level Failed", { 255, 0, 0 }, { "Press R to try again." }
	end
	util.text(title, 20, tc[1], tc[2], tc[3], 10, 50)
	for i, line in ipairs(lines) do
		if i == 1 then
			util.text(line, 16, 220, 220, 255, 10, 70)
		else
			util.text(line, 16, 255, 255, 255, 10, 70 + (i - 1) * 15)
		end
	end
end

function Game:drawConsole()
	if self.introWait >= 0 then return end
	local shades = { 255, 220, 190, 160, 130, 100, 70 }
	for i, line in ipairs(self.console) do
		if i > 7 then break end
		local c = shades[i]
		util.text(line, 14, c, c, c, 10, VH - 50 - (i - 1) * 15 + self.cscroll)
	end
end

function Game:drawIntro()
	if self.introWait > 0 then
		local c = self.introColor
		util.text(self.title, 60, c, c, c, 20, VH - 100)
	end
end

function Game:draw()
	local w, h = lg.getDimensions()
	lg.clear(0, 0, 0)
	lg.push()
	lg.scale(w / VW, h / VH)

	lg.setColor(1, 1, 1)
	local map = self.maps[self.mapframe]
	if map then
		local mw, mh = map:getDimensions()
		lg.draw(map, 0, 0, 0, VW / mw, VH / mh)
	end

	self:drawPlanes()
	self:drawTrail()
	self:drawHud()
	self:drawInfoBox()
	self:drawConsole()
	self:drawIntro()

	lg.pop()
	lg.setColor(1, 1, 1)
end

return Game
