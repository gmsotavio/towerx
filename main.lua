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
  love .              continue with the last level played (tutorial at first)
  love . <level>      play a level (e.g. love . tutorial)
  love . --list       list the levels in campaign order
  love . --help       show this help
]]

local ini = require("src.ini")
local Game = require("src.game")

local app = {
	version = "0.2.0",
	config = nil,   -- towerx.conf contents
	state = nil,    -- the running game
	sound = true,   -- sound on/off, kept between levels
}

function app.saveConfig()
	ini.save("towerx.conf", app.config)
end

function app.setState(state)
	app.state = state
	if state.enter then state:enter() end
end

local function levelExists(name)
	return love.filesystem.getInfo("levels/" .. name .. ".cfg") ~= nil
end
app.levelExists = levelExists

-- Starts a level and remembers it, so the next start continues there.
function app.playLevel(name)
	print("Level to load: ", name)
	app.config.config.level = name
	app.saveConfig()
	app.setState(Game.new(app, name))
end

-- Levels in campaign order (following "unlocks" from the tutorial), then
-- any level outside the campaign.
local function campaign()
	local list, seen = {}, {}
	local name = "tutorial"
	while name and levelExists(name) and not seen[name] do
		seen[name] = true
		local cfg = ini.load("levels/" .. name .. ".cfg")
		list[#list + 1] = { id = name, cfg = cfg }
		name = ini.get(cfg, "level", "unlocks")
	end
	local others = {}
	for _, file in ipairs(love.filesystem.getDirectoryItems("levels")) do
		local id = file:match("^(.+)%.cfg$")
		if id and not seen[id] then others[#others + 1] = id end
	end
	table.sort(others)
	for _, id in ipairs(others) do
		list[#list + 1] = { id = id, cfg = ini.load("levels/" .. id .. ".cfg") }
	end
	return list
end

local function printLevels()
	print("Levels:")
	for _, l in ipairs(campaign()) do
		print(string.format("  %-16s %-20s %s", l.id, ini.get(l.cfg, "level", "name", ""),
			ini.get(l.cfg, "level", "description", "")))
	end
end

local function printHelp()
	print([[
Usage:
  love .              continue with the last level played (tutorial at first)
  love . <level>      play a level (e.g. love . tutorial)
  love . --list       list the levels in campaign order
  love . --help       show this help

Keys are listed in the "keys" file.]])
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

	local arg1 = args and args[1]
	if arg1 == "--list" or arg1 == "-l" then
		printLevels()
		love.event.quit()
		return
	elseif arg1 == "--help" or arg1 == "-h" then
		printHelp()
		love.event.quit()
		return
	end

	local level = (arg1 and arg1 ~= "") and arg1 or c.level
	if not levelExists(level) then
		if arg1 then
			print("Unknown level: " .. level)
			printLevels()
			love.event.quit(1)
			return
		end
		level = "tutorial"
	end
	app.playLevel(level)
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
