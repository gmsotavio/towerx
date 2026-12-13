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
designed for) at a fixed rate of `tact` ticks per second, like the original
game. Drawing lives in src/radar.lua: it interpolates between ticks so
planes move smoothly, and scales to any window size.
]]

local ini = require("src.ini")
local util = require("src.util")
local radar = require("src.radar")
local dualsense = require("src.dualsense")
local sfx = require("src.sfx")

local Game = {}
Game.__index = Game

local VW, VH = 1000, 780

-- Heading numbers: 1 N, 2 E, 3 S, 4 W, 5 NE, 6 SE, 7 SW, 8 NW (0 = stand still)
Game.HEADINGS = {
	[1] = { 0, -1 }, [2] = { 1, 0 }, [3] = { 0, 1 }, [4] = { -1, 0 },
	[5] = { 1, -1 }, [6] = { 1, 1 }, [7] = { -1, 1 }, [8] = { -1, -1 },
}
-- Magnetic headings in degrees, as a controller says them (north is 360).
Game.HEADING_DEGREES = { 360, 90, 180, 270, 45, 135, 225, 315 }
local HEADINGS = Game.HEADINGS

local HEADING_KEYS = {
	up = 1, right = 2, down = 3, left = 4,
	w = 5, d = 6, s = 7, a = 8,
}

local SPEED_KEYS = {
	["1"] = 0.8, ["2"] = 0.9, ["3"] = 1.0, ["4"] = 1.1, ["5"] = 1.2,
	["6"] = 1.3, ["7"] = 1.4, ["8"] = 1.5, ["9"] = 1.6,
}
local SPEEDS = { 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6 }

-- Gamepad: heading from the d-pad (two arrows for a diagonal) or the left
-- stick, pointing where the plane should fly.
local DPAD = { dpup = { 0, -1 }, dpdown = { 0, 1 }, dpleft = { -1, 0 }, dpright = { 1, 0 } }
local DIRECTION = { -- [dx][dy] -> heading
	[-1] = { [-1] = 8, [0] = 4, [1] = 7 },
	[0] = { [-1] = 1, [1] = 3 },
	[1] = { [-1] = 5, [0] = 2, [1] = 6 },
}
local STICK_SECTORS = { 2, 6, 3, 7, 4, 8, 1, 5 } -- 45° sectors clockwise from east
local STICK_ON, STICK_OFF = 0.6, 0.3            -- stick deflection thresholds
-- Triggers are pressure sensitive: past TRIGGER_ON the altitude steps
-- once, then keeps stepping faster the harder the trigger is pulled.
local TRIGGER_ON, TRIGGER_OFF = 0.15, 0.08
local TRIGGER_SLOW, TRIGGER_FAST = 0.45, 0.06   -- s between steps, light to full pull
local PAD_DELAY, PAD_REPEAT = 0.4, 0.12         -- s: altitude buttons auto-repeat

-- Gamepad rumble: { left (low frequency) motor, right (high frequency)
-- motor, seconds } for each event.
local RUMBLE = {
	dead = { 1.0, 1.0, 0.45 },     -- crash or collision: a hard jolt
	lost = { 0.25, 0.0, 0.15 },    -- a plane leaves the sector
	landed = { 0.0, 0.35, 0.10 },  -- touchdown: a short soft tap
	passed = { 0.2, 0.5, 0.30 },
	failed = { 0.7, 0.2, 0.60 },
	alarm = { 0.3, 0.3, 0.12 },    -- pulse while planes are in conflict
}
local ALARM_PULSE = 0.6 -- s between rumble pulses during a conflict

-- DualSense adaptive triggers (R2 climbs, L2 descends)
local TRIGGER_FEEL = dualsense.resistance(40)       -- a plane can take commands
local TRIGGER_FLOOR = dualsense.resistance(220)     -- L2 near the ground or an obstacle
local TRIGGER_CONFLICT = dualsense.vibration(20, 63, 40)
local FLOOR_MARGIN = 300 -- ft above the ground or an obstacle where L2 stiffens

-- Light bar colours
local LIGHT_STCA = { 1.0, 0.75, 0.0 }
local LIGHT_ALERT = { 1.0, 0.0, 0.0 }
local LIGHT_ALERT_DIM = { 0.25, 0.0, 0.0 }

local ALT_STEP = 100     -- feet per +/- press or wheel notch
local STCA_TIME = 10     -- s: how far ahead conflicts are predicted
local RADIO_MERGE = 1.5  -- s: repeated clearances for one plane share a line
local READBACK_DELAY = { 0.5, 1.1 } -- s: a pilot answers this long after the last call
local SELECT_RADIUS = 60 -- how close a click must be to a plane
local TRAIL_LENGTH = 5   -- old positions kept per plane

-- Sounds, loaded once.
local sounds

local PAN = 0.8 -- how far to the side the sounds of the sector edges go

local function loadSounds()
	if sounds then return sounds end
	local snd = function(p) return love.audio.newSource(p, "static") end
	-- sounds placed left or right must be mono
	local mono = function(p) return love.audio.newSource(sfx.mono(love.sound.newSoundData(p)), "static") end
	love.audio.setDistanceModel("none") -- placing a sound pans it, without making it quieter
	sounds = {
		explosion = mono("sound/explosion.wav"),
		lost = mono("sound/lost.wav"),
		failed = snd("sound/failed.wav"),
		passed = snd("sound/passed.wav"),
		land = mono("sound/land.wav"),
		start = snd("sound/start2.wav"),
		alarm = snd("sound/alert.wav"),
		transmit = sfx.transmit(),
		readback = sfx.readback(),
		stca = sfx.stca(),
	}
	sounds.alarm:setLooping(true)
	return sounds
end

local mapCache = {}

local function mapImage(name)
	if not mapCache[name] then
		mapCache[name] = love.graphics.newImage("levels/" .. name)
	end
	return mapCache[name]
end

local function num(v, default)
	return tonumber(v) or default
end

---------------------------------------------------------------------------
-- Construction
---------------------------------------------------------------------------

function Game.new(app, level)
	local self = setmetatable({}, Game)
	loadSounds()
	self.app = app
	self.level = level
	self.starttime = love.timer.getTime()

	local cfg = ini.load("levels/" .. level .. ".cfg")
	assert(cfg, "level not found: " .. level)
	self.cfg = cfg
	local get = function(s, k, d) return ini.get(cfg, s, k, d) end

	-- texts
	self.title = get("level", "name", level)
	self.unlocks = get("level", "unlocks", level)
	self.description = get("level", "description", "")
	self.messages = {}
	for i = 1, 4 do
		local m = get("messages", "l" .. i, "")
		if m ~= "" then self.messages[#self.messages + 1] = m end
	end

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
	self.maps, self.mapNames = {}, {}
	for _, name in ipairs(ini.list(get("game", "map"))) do
		self.maps[#self.maps + 1] = mapImage(name)
		self.mapNames[#self.mapNames + 1] = name
	end
	self.mapframe = 1

	-- mission state
	self.planes = {}
	self.sel = 1
	self.dead, self.lost, self.landed = 0, 0, 0
	self.stime = 0
	self.mission = ""      -- "", "passed" or "failed"
	self.started = false   -- false while the briefing is shown
	self.paused = true
	self.alarm = false
	self.score = 0
	self.trail = {}
	self.console = {}
	self.acc = 0
	self.alpha = 1         -- interpolation between the last two ticks
	self.padHold = nil     -- held gamepad altitude button: { dir, next repeat }
	self.triggers = {}     -- pulled triggers: axis -> { dir, value, next step }
	self.pulse = 0         -- time to the next conflict rumble pulse
	self.readbacks = {}    -- planes about to read a clearance back: plane -> time

	-- level script
	local scriptPath = "levels/" .. get("mission", "script", "scripts/dummy") .. ".lua"
	local chunk = assert(love.filesystem.load(scriptPath))
	self.script = chunk()

	self:createPlanes(num(get("game", "nplanes"), 0))
	return self
end

function Game:enter()
	love.window.setTitle("Towerx - " .. self.title)
	self.app.applyVolume()
	love.keyboard.setKeyRepeat(true)
	print("[Game loaded in " .. string.format("%.3f", love.timer.getTime() - self.starttime) .. " seconds.]")
	self:log("Game started")
end

local function newPlane(t)
	return {
		num = t.num or util.flightname(),
		x = t.x or 0, y = t.y or 0,
		heading = t.heading or 1,
		state = "nop", tag = t.tag or "none",
		speed = t.speed or 1.2, speedTarget = t.speedTarget or t.speed or 1.2,
		alt = t.alt, altTarget = t.altTarget or t.alt,
		nearest = nil, nearestDist = 0,
	}
end

function Game:createPlanes(n)
	local g100 = math.floor(self.ground / 100)
	for _ = 1, n do
		local alt = love.math.random(g100 + 3, g100 + 18) * 100
		self.planes[#self.planes + 1] = newPlane({
			heading = love.math.random(1, 8),
			x = love.math.random(50, VW - 50),
			y = love.math.random(50, VH - 30),
			speed = love.math.random(8, 17) / 10,
			alt = alt,
		})
	end

	-- special planes defined by the level override the first random ones
	local get = function(k) return ini.list(ini.get(self.cfg, "splanes", k, "")) end
	local xs, ys, dirs, nums = get("planex"), get("planey"), get("planedir"), get("planenum")
	local tags, speeds, alts = get("planetag"), get("planespeed"), get("planealt")
	for i = 1, #xs do
		local p = self.planes[i] or newPlane({ alt = self.ground + 600, speed = 1 })
		self.planes[i] = p
		p.x, p.y = num(xs[i], p.x), num(ys[i], p.y)
		p.heading = num(dirs[i], p.heading)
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
-- Like the original game it then climbs to ground+600ft at speed 1.2.
function Game:addPlane(t)
	local p = newPlane(t)
	p.alt = t.alt or self.ground + 600
	p.altTarget = t.altTarget or self.ground + 600
	p.speedTarget = t.speedTarget or 1.2
	self.planes[#self.planes + 1] = p
	self:log((p.num) .. " started")
end

function Game:selected()
	return self.planes[self.sel]
end

function Game:keyDown(...)
	return love.keyboard.isDown(...)
end

-- Removes a plane from play. counter: "landed", "lost" or "dead".
function Game:killPlane(p, counter, sound, message)
	p.state = "dead"
	p.fate = ({ landed = "landed", lost = "lost", dead = "crashed" })[counter]
	self[counter] = self[counter] + 1
	self:rumble(counter)
	if sound then self:play(sound, p.x) end
	if message then self:log(p.num .. " " .. message) end
end

function Game:log(text, kind)
	table.insert(self.console, 1, { text = text, time = love.timer.getTime(), kind = kind })
	self.console[8] = nil
	print(string.format("%.2f: %s", love.timer.getTime() - self.starttime, text))
end

-- A radio transmission to a plane, in standard phraseology. A new one of
-- the same kind for the same plane soon after replaces the last line (when
-- the altitude is stepped several times, only the final clearance shows).
-- Each new call clicks the microphone, and the pilot answers with two
-- clicks a moment after the last one (a plane without radio contact stays
-- silent).
function Game:radio(p, kind, text)
	text = p.num .. " " .. text
	local now = love.timer.getTime()
	local last = self.console[1]
	local key = p.num .. "/" .. kind
	if last and last.kind == key and now - last.time < RADIO_MERGE then
		last.text, last.time = text, now
	else
		self:log(text, key)
		self:play("transmit")
	end
	if kind ~= "noreply" then
		self.readbacks[p] = now + READBACK_DELAY[1] + math.random() * (READBACK_DELAY[2] - READBACK_DELAY[1])
	end
end

-- Plays the readbacks that are due, one pilot at a time.
function Game:updateReadbacks()
	local now = love.timer.getTime()
	if self.paused then
		self.readbacks = {}
		return
	end
	if sounds.readback:isPlaying() then return end
	for p, t in pairs(self.readbacks) do
		if now >= t then
			self.readbacks[p] = nil
			if p.state ~= "dead" then
				self:play("readback")
				return
			end
		end
	end
end

-- Plays a sound; with x (a place in the sector), from that side.
function Game:play(name, x)
	local s = sounds[name]
	s:stop()
	if s:getChannelCount() == 1 then
		local pan = x and math.max(-1, math.min(1, x / VW * 2 - 1)) * PAN or 0
		s:setPosition(pan, 0, -math.sqrt(1 - pan * pan))
	end
	s:play()
end

Game.distance = function(_, a, b) return util.distance(a.x, a.y, b.x, b.y) end
Game.width, Game.height = VW, VH

---------------------------------------------------------------------------
-- Logic
---------------------------------------------------------------------------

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
					p.fate, q.fate = "crashed", "crashed"
					self.dead = self.dead + 2
					self:play("explosion", (p.x + q.x) / 2)
					self:rumble("dead")
					self:log(p.num .. " collided with " .. q.num)
				end
			else
				p.nearest = nil
				p.state = "nop"
			end

			if p.state ~= "dead" and p.alt <= self.ground then
				self:killPlane(p, "dead", "explosion", "crashed into ground")
			end
		end
	end
end

-- Short term conflict alert: follows every pair of planes along their
-- current headings for STCA_TIME seconds (altitudes moving towards their
-- targets) and marks those that will come into conflict. Pairs already in
-- conflict are left to the conflict alert.
function Game:predictConflicts()
	local planes, step = self.planes, self:tickStep()
	local horizon, sample = STCA_TIME * self.tact, math.max(1, math.floor(self.tact / 2))
	local function at(p, t)
		local h = HEADINGS[p.heading] or { 0, 0 }
		local d = math.max(-5 * t, math.min(5 * t, p.altTarget - p.alt))
		return p.x + h[1] * step * p.speed * t, p.y + h[2] * step * p.speed * t, p.alt + d
	end
	local old = {}
	for i, p in ipairs(planes) do old[i], p.stca = p.stca, nil end
	for i, p in ipairs(planes) do
		if p.state == "nop" then
			for j = i + 1, #planes do
				local q = planes[j]
				if q.state == "nop" then
					for t = sample, horizon, sample do
						local px, py, pa = at(p, t)
						local qx, qy, qa = at(q, t)
						if util.distance(px, py, qx, qy) < self.warndis and util.altcheck(pa, qa) then
							p.stca, q.stca = p.stca or j, q.stca or i
							if old[i] ~= j and old[j] ~= i then
								self:log("STCA " .. p.num .. " " .. q.num)
								self:play("stca", (p.x + q.x) / 2)
							end
							break
						end
					end
				end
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
						break
					elseif pt.tag == "d" and math.floor(p.alt) <= pt.alt then
						self:killPlane(p, "dead", "explosion", "crashed into something")
						break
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
		sounds.alarm:stop()
		self.alarm = false
	elseif danger and not self.alarm then
		sounds.alarm:play()
		self.alarm = true
	end
end

function Game:endMission(result)
	self.mission = result
	self:rumble(result)
	self.paused = true
	self.alarm = false
	sounds.alarm:stop()
	sounds.readback:stop()
	if result == "passed" then
		for _, s in ipairs({ "explosion", "lost", "land" }) do sounds[s]:stop() end
		self.score = util.score(self.landed, self.dead + self.lost, self.stime)
		self.best = self.app.bestScore(self.level)
		self.newBest = self.app.recordScore(self.level, self.score)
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

-- Distance a plane with speed factor 1 moves in one tick.
function Game:tickStep()
	return self.speed * 0.5 * math.floor(self.calcinterval / 2)
end

function Game:movePlanes()
	local step = self:tickStep()
	for _, p in ipairs(self.planes) do
		local h = HEADINGS[p.heading]
		if p.state ~= "dead" and h then
			p.x = p.x + h[1] * step * p.speed
			p.y = p.y + h[2] * step * p.speed
		end
	end
end

-- Keeps old positions of every plane to draw a trail.
function Game:logPoints()
	if self.linterval <= 0 and not self.paused then
		local snap = {}
		for i, p in ipairs(self.planes) do snap[i] = { p.x, p.y } end
		table.insert(self.trail, 1, snap)
		self.trail[TRAIL_LENGTH + 1] = nil
		self.linterval = math.floor(self.tact / 2)
	end
end

function Game:tick()
	-- remember positions for interpolation
	for _, p in ipairs(self.planes) do p.px, p.py = p.x, p.y end

	if self.gecalced == self.calcinterval then self.gecalced = 0 end
	self.gecalced = self.gecalced + 1

	if not self.paused then
		self.stime = self.stime + 1
		self:adjust()
		self:checkCollision()
		self:predictConflicts()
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
	self.mapframe = self.mapframe % math.max(#self.maps, 1) + 1

	self.score = util.score(self.landed, self.dead + self.lost, self.stime)
end

function Game:update(dt)
	local step = 1 / self.tact
	self.acc = math.min(self.acc + dt, 0.5)
	while self.acc >= step do
		self.acc = self.acc - step
		self:tick()
	end
	self.alpha = self.paused and 1 or self.acc / step

	-- conflict alarm: the gamepad pulses along with it
	if self.alarm and not self.paused then
		self.pulse = self.pulse - dt
		if self.pulse <= 0 then
			self:rumble("alarm")
			self.pulse = ALARM_PULSE
		end
	else
		self.pulse = 0
	end

	local now = love.timer.getTime()
	for _, t in pairs(self.triggers) do
		if now >= t.next then
			self:changeAltitude(t.dir)
			t.next = now + self:triggerInterval(t.value)
		end
	end

	self:updatePads()
	self:updateReadbacks()

	local hold = self.padHold
	if hold and love.timer.getTime() >= hold.next then
		self:changeAltitude(hold.dir)
		hold.next = hold.next + PAD_REPEAT
	end
end

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------

-- The selected plane, if it can take commands.
function Game:controllable()
	local p = self:selected()
	if p and p.state ~= "dead" and p.tag ~= "dummy" then return p end
end

-- The selected plane, if it can take commands. A plane without radio
-- contact is called anyway, but does not answer.
function Game:commandable()
	local p = self:controllable()
	if p then return p end
	p = self:selected()
	if p and p.state ~= "dead" then self:radio(p, "noreply", "NO REPLY") end
end

function Game:setHeading(h)
	local p = self:commandable()
	if not p or p.heading == h then return end
	local new, old = Game.HEADING_DEGREES[h], Game.HEADING_DEGREES[p.heading]
	local text = string.format("HEADING %03d", new)
	if old then
		text = (((new - old) % 360 <= 180) and "TURN RIGHT " or "TURN LEFT ") .. text
	else
		text = "FLY " .. text
	end
	p.heading = h
	self:radio(p, "heading", text)
end

function Game:setSpeed(v)
	local p = self:commandable()
	if not p or p.speedTarget == v then return end
	p.speedTarget = v
	local knots = math.floor(v * 100 + 0.5)
	if math.abs(v - p.speed) < 0.01 then
		self:radio(p, "speed", string.format("MAINTAIN %d KNOTS", knots))
	else
		self:radio(p, "speed", string.format("%s SPEED %d KNOTS", v > p.speed and "INCREASE" or "REDUCE", knots))
	end
end

function Game:changeAltitude(dir)
	local p = self:commandable()
	if not p then return end
	local t = p.altTarget
	if dir > 0 then
		p.altTarget = math.floor(t / ALT_STEP) * ALT_STEP + ALT_STEP
	else
		p.altTarget = math.ceil(t / ALT_STEP) * ALT_STEP - ALT_STEP
	end
	local verb = p.altTarget > p.alt and "CLIMB" or p.altTarget < p.alt and "DESCEND" or nil
	local text = (verb and verb .. " AND " or "") .. string.format("MAINTAIN %d FT", p.altTarget)
	self:radio(p, "altitude", text)
end

-- Moves the assigned speed one step up or down.
function Game:stepSpeed(dir)
	local p = self:controllable()
	if not p then self:commandable() return end
	local v
	for _, s in ipairs(SPEEDS) do
		if dir > 0 and s > p.speedTarget + 0.001 and not v then v = s end
		if dir < 0 and s < p.speedTarget - 0.001 then v = s end
	end
	if v then self:setSpeed(v) end
end

-- Restarts the level, or goes to the next one once it is passed.
function Game:restart()
	sounds.alarm:stop()
	if self.mission == "passed" and self.app.levelExists(self.unlocks) then
		self.app.playLevel(self.unlocks)
	else
		self.app.playLevel(self.level)
	end
end

-- Selects the next (or previous) plane still flying.
function Game:cycleSelection(dir)
	local n = #self.planes
	for k = 1, n do
		local i = (self.sel - 1 + dir * k) % n + 1
		if self.planes[i].state ~= "dead" then
			self.sel = i
			return
		end
	end
end

function Game:togglePause()
	if self.mission ~= "" then return end
	self:play("start")
	self.paused = not self.paused
	if not self.started then
		self.started = true
		self.startedAt = love.timer.getTime()
	elseif self.paused then
		sounds.alarm:stop()
		self.alarm = false
		self:log("Game paused")
	else
		self:log("Game continued")
	end
end

function Game:keypressed(key, _, isrepeat)
	if key == "=" or key == "+" or key == "kp+" then
		self:changeAltitude(1)
	elseif key == "-" or key == "kp-" then
		self:changeAltitude(-1)
	elseif key == "tab" then
		local shift = love.keyboard.isDown("lshift", "rshift")
		self:cycleSelection(shift and -1 or 1)
	elseif isrepeat then
		return -- everything below reacts once per key press
	elseif HEADING_KEYS[key] then
		self:setHeading(HEADING_KEYS[key])
	elseif SPEED_KEYS[key] or SPEED_KEYS[key:match("^kp(%d)$") or ""] then
		self:setSpeed(SPEED_KEYS[key] or SPEED_KEYS[key:sub(3)])
	elseif key == "escape" or key == "q" then
		sounds.alarm:stop()
		love.event.quit()
	elseif key == "r" then
		self:restart()
	elseif key == "space" or key == "b" then
		self:togglePause()
	elseif key == "n" or key == "m" then
		self.app.setSound(not self.app.sound)
		self:log(self.app.sound and "Sound on" or "Sound off")
	elseif key == "," or key == "." then
		local app = self.app
		app.setSound(true, app.volume + (key == "." and 1 or -1))
		self:log(string.format("Volume %d%%", app.volume * 10))
	elseif key == "t" then
		self.app.nextTheme()
		self:log("Display " .. radar.theme:upper())
	elseif key == "return" and love.keyboard.isDown("lalt", "ralt") then
		self.app.toggleFullscreen()
	elseif key == "f10" then
		self.speed = self.nspeed
	elseif key == "f12" then
		self.speed = self.speed + 0.5
	elseif key == "f11" then
		self.speed = math.max(self.speed - 0.5, self.nspeed)
	end
end

-- A left click selects the nearest flying plane close to the pointer.
function Game:mousepressed(x, y, button)
	if button ~= 1 then return end
	local mx, my = radar.toVirtual(x, y)
	local best, nearest = SELECT_RADIUS, nil
	for i, p in ipairs(self.planes) do
		if p.state ~= "dead" then
			local d = util.distance(mx, my, p.x, p.y)
			if d < best then best, nearest = d, i end
		end
	end
	if nearest then self.sel = nearest end
end

function Game:wheelmoved(_, y)
	if y > 0 then self:changeAltitude(1) elseif y < 0 then self:changeAltitude(-1) end
end

function Game:padAltitude(dir)
	self:changeAltitude(dir)
	self.padHold = { dir = dir, next = love.timer.getTime() + PAD_DELAY }
end

-- Time between altitude steps for a trigger pulled this far (0..1).
function Game:triggerInterval(value)
	local f = math.max(0, math.min(1, (value - TRIGGER_ON) / (1 - TRIGGER_ON)))
	return TRIGGER_SLOW + (TRIGGER_FAST - TRIGGER_SLOW) * f
end

function Game:gamepadpressed(joystick, button)
	if DPAD[button] then
		local dx, dy = 0, 0
		for b, d in pairs(DPAD) do
			if joystick:isGamepadDown(b) then dx, dy = dx + d[1], dy + d[2] end
		end
		local h = DIRECTION[dx] and DIRECTION[dx][dy]
		if h then self:setHeading(h) end
	elseif button == "a" then
		self:padAltitude(1)
	elseif button == "b" then
		self:padAltitude(-1)
	elseif button == "y" then
		self:stepSpeed(1)
	elseif button == "x" then
		self:stepSpeed(-1)
	elseif button == "rightshoulder" then
		self:cycleSelection(1)
	elseif button == "leftshoulder" then
		self:cycleSelection(-1)
	elseif button == "start" then
		self:togglePause()
	elseif button == "back" then
		self:restart()
	end
end

function Game:gamepadreleased(_, button)
	if (button == "a" or button == "b") and self.padHold then self.padHold = nil end
end

function Game:gamepadaxis(joystick, axis, value)
	if axis == "leftx" or axis == "lefty" then
		local x, y = joystick:getGamepadAxis("leftx"), joystick:getGamepadAxis("lefty")
		local m = math.sqrt(x * x + y * y)
		if m < STICK_OFF then
			self.stick = nil
		elseif m > STICK_ON then
			local a = math.atan2(y, x) % (2 * math.pi)
			local h = STICK_SECTORS[math.floor((a + math.pi / 8) / (math.pi / 4)) % 8 + 1]
			if h ~= self.stick then
				self.stick = h
				self:setHeading(h)
			end
		end
	elseif axis == "triggerright" or axis == "triggerleft" then
		local t = self.triggers[axis]
		if t then
			if value < TRIGGER_OFF then self.triggers[axis] = nil else t.value = value end
		elseif value > TRIGGER_ON then
			local dir = axis == "triggerright" and 1 or -1
			self:changeAltitude(dir)
			self.triggers[axis] = { dir = dir, value = value,
				next = love.timer.getTime() + math.max(self:triggerInterval(value), PAD_DELAY) }
		end
	end
end

-- The lowest safe altitude under a plane: the ground, or an obstacle it
-- is over or close to.
function Game:floorUnder(p)
	local floor = self.ground
	for _, pt in ipairs(self.points) do
		if pt.tag == "d" and util.distance(p.x, p.y, pt.x, pt.y) <= pt.dis + 60 then
			floor = math.max(floor, pt.alt)
		end
	end
	return floor
end

-- Trigger effects on DualSense controllers, following the game: free
-- when there is nothing to command, a light feel otherwise, L2 stiff
-- close to the floor, both vibrating while the selected plane is in
-- conflict.
function Game:updatePads()
	if not love.joystick then return end
	local left, right = dualsense.OFF, dualsense.OFF
	local p = self:controllable()
	if p and not self.paused then
		if p.state == "danger" then
			left, right = TRIGGER_CONFLICT, TRIGGER_CONFLICT
		else
			right = TRIGGER_FEEL
			left = (p.altTarget - self:floorUnder(p) <= FLOOR_MARGIN) and TRIGGER_FLOOR or TRIGGER_FEEL
		end
	end
	local light = self:lightColor()
	for _, j in ipairs(love.joystick.getJoysticks()) do
		if j:isGamepad() then
			dualsense.setTriggers(j, left, right)
			dualsense.setLight(j, light[1], light[2], light[3])
		end
	end
end

-- Light bar: the theme's colour, yellow on a short term conflict alert,
-- flashing red during a conflict, steady red when the level failed,
-- dimmed while paused.
function Game:lightColor()
	if self.mission == "failed" then return LIGHT_ALERT end
	if not self.paused then
		local stca = false
		for _, p in ipairs(self.planes) do
			if p.state == "danger" then
				return math.floor(love.timer.getTime() * 4) % 2 == 0 and LIGHT_ALERT or LIGHT_ALERT_DIM
			end
			stca = stca or p.stca ~= nil
		end
		if stca then return LIGHT_STCA end
	end
	local c = radar.themeColor()
	local k = self.paused and self.mission == "" and 0.2 or 0.7
	return { c[1] * k, c[2] * k, c[3] * k }
end

-- Shakes every connected gamepad that can vibrate.
function Game:rumble(event)
	local r = RUMBLE[event]
	if not r or not love.joystick then return end
	for _, j in ipairs(love.joystick.getJoysticks()) do
		if j:isGamepad() and j:isVibrationSupported() then j:setVibration(r[1], r[2], r[3]) end
	end
end

function Game:quit()
	sounds.alarm:stop()
	if love.joystick then
		for _, j in ipairs(love.joystick.getJoysticks()) do
			if j:isGamepad() then dualsense.reset(j) end
		end
	end
end

function Game:draw()
	radar.draw(self)
end

return Game
