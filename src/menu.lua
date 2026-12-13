--[[
Towerx level manager
Copyright (C) 2010  Julian Wienand

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
]]

local ini = require("src.ini")
local util = require("src.util")

local Menu = {}
Menu.__index = Menu

local WIDTH, HEIGHT = 430, 430
local TICK = 1 / 30

-- Level history survives switching between menu and game.
local history = { [0] = "tutorial" }
local hpos = 1

function Menu.new(app)
	local self = setmetatable({}, Menu)
	self.app = app
	self.level = app.config.config.level
	self.lmove = 10 -- slide-out-left animation (next level)
	self.rmove = 10 -- slide-out-right animation (previous level)
	self.acc = 0
	self.stall = 0
	self.background = love.graphics.newImage("images/menubg.jpg")
	self.top = love.graphics.newImage("images/top.png")
	self:loadLevelInfo()
	return self
end

function Menu:enter()
	love.window.setMode(WIDTH, HEIGHT, { fullscreen = false, resizable = false })
	love.window.setTitle("Towerx")
end

function Menu:loadLevelInfo()
	self.cfg = ini.load("levels/" .. self.level .. ".cfg") or ini.parse("")
end

function Menu:info(section, key)
	return ini.get(self.cfg, section, key, "?")
end

function Menu:saveLevel()
	self.app.config.config.level = self.level
	self.app.saveConfig()
end

function Menu:keypressed(key)
	if key == "escape" then
		self:saveLevel()
		love.event.quit()
	elseif key == "space" then
		self:saveLevel()
		self.app.playLevel(self.level)
	end
end

function Menu:quit()
	self:saveLevel()
end

-- Next level animation: name slides out to the left, new one enters from the right.
function Menu:stepLeft()
	if self.lmove < 10 and self.lmove >= -300 then self.lmove = self.lmove - 30 end
	if self.lmove < -300 then
		self.lmove = 500
		local nextLevel = ini.get(self.cfg, "level", "unlocks", self.level)
		if love.filesystem.getInfo("levels/" .. nextLevel .. ".cfg") then
			self.level = nextLevel
			hpos = hpos + 1
			history[hpos] = self.level
			self:loadLevelInfo()
		end
	end
	if self.lmove > 40 then self.lmove = self.lmove - 30 end
end

-- Previous level animation: name slides out to the right, old one enters from the left.
function Menu:stepRight()
	if self.rmove > 10 and self.rmove <= 500 then self.rmove = self.rmove + 30 end
	if self.rmove > 500 then
		self.rmove = -300
		hpos = math.max(hpos - 1, 0)
		self.level = history[hpos] or "tutorial"
		self:loadLevelInfo()
	end
	if self.rmove < -20 then self.rmove = self.rmove + 30 end
end

function Menu:update(dt)
	if self.stall > 0 then -- the original manager slept here
		self.stall = self.stall - dt
		return
	end
	self.acc = math.min(self.acc + dt, 0.25)
	while self.acc >= TICK do
		self.acc = self.acc - TICK
		-- like the original: the arrow keys are read on every frame while
		-- held, and each read waits 0.2s
		if love.keyboard.isDown("right") then
			self.lmove = 9
			self.stall = 0.2
		elseif love.keyboard.isDown("left") then
			self.rmove = 11
			self.stall = 0.2
		end
		self:stepLeft()
		self:stepRight()
		if self.stall > 0 then self.acc = 0 break end
	end
end

function Menu:draw()
	love.graphics.clear(1, 1, 1)
	love.graphics.setColor(1, 1, 1)
	love.graphics.draw(self.background, 0, 0)
	love.graphics.draw(self.top, -1, -1)

	util.text("Towerx", 70, 255, 255, 255, 10, 10)
	util.text("Use arrow  keys to select level.", 20, 10, 10, 10, 10, 100)
	util.text(self:info("level", "name"), 40, 0, 0, 255, self.lmove + self.rmove - 10, 130)
	util.text(self:info("level", "description"), 12, 10, 10, 255, 10, 185)
	util.text("Ground at: " .. self:info("map", "ground") .. "ft", 15, 10, 10, 255, 10, 220)
	util.text("Planes at beginning: " .. self:info("game", "nplanes"), 15, 10, 10, 255, 10, 240)
	util.text("Next level: " .. self:info("level", "unlocks"), 15, 10, 10, 255, 10, 280)
	util.text("Previous level: " .. (history[hpos - 1] or "tutorial"), 15, 10, 10, 255, 10, 300)
	util.text("Then hit SPACE to start! (or ESC to quit)", 18, 30, 30, 30, 10, 370)
	util.text("Towerx - Version " .. self.app.version .. " - developed by Julian Wienand",
		12, 100, 100, 100, 10, 415)
end

return Menu
