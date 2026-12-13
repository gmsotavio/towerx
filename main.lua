--[[
Towerx - ATC game (LÖVE port)
Copyright (C) 2010  Julian Wienand

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>

Usage:
  love .            -> level manager
  love . <level>    -> play a single level (e.g. love . tutorial)
]]

local ini = require("src.ini")
local Menu = require("src.menu")
local Game = require("src.game")

local app = {
	version = "0.2.0",
	config = nil,   -- towerx.conf contents
	state = nil,    -- current screen (menu or game)
	single = false, -- started with a level argument: quit instead of returning to the menu
	sound = true,   -- sound on/off, kept between levels
}

function app.saveConfig()
	ini.save("towerx.conf", app.config)
end

function app.setState(state)
	app.state = state
	if state.enter then state:enter() end
end

function app.openMenu()
	if app.single then
		love.event.quit()
		return
	end
	app.setState(Menu.new(app))
end

function app.playLevel(name)
	print("Level to load: ", name)
	app.setState(Game.new(app, name))
end

function love.load(args)
	love.graphics.setDefaultFilter("linear", "linear")
	print("")
	print("TOWERX ATC GAME")

	app.config = ini.load("towerx.conf") or ini.parse("[config]\n")
	local c = app.config.config
	c.fullscreen = c.fullscreen or "0"
	c.resx = c.resx or "1000"
	c.resy = c.resy or "780"
	c.level = c.level or "tutorial"
	c.version = nil -- older saves stored it; the version lives in main.lua now
	print("You're using Version ", app.version)

	local level = args and args[1]
	if level and level ~= "" then
		if not love.filesystem.getInfo("levels/" .. level .. ".cfg") then
			print("Unknown level: " .. level)
			love.event.quit(1)
			return
		end
		app.single = true
		app.playLevel(level)
	else
		app.openMenu()
	end
end

function love.update(dt)
	if app.state and app.state.update then app.state:update(dt) end
end

function love.draw()
	if app.state and app.state.draw then app.state:draw() end
end

function love.keypressed(key, scancode, isrepeat)
	if app.state and app.state.keypressed then app.state:keypressed(key, scancode, isrepeat) end
end

function love.mousemoved(x, y)
	if app.state and app.state.mousemoved then app.state:mousemoved(x, y) end
end

function love.quit()
	if app.state and app.state.quit then app.state:quit() end
	print("[End]")
	return false
end
