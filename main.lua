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
  love . --theme <t>  display theme: arts, ppi or modern (kept for next time)
  love . --help       show this help
]]

local ini = require("src.ini")
local Game = require("src.game")
local radar = require("src.radar")

local app = {
	version = "0.2.0",
	config = nil,   -- towerx.conf contents
	state = nil,    -- the running game
	sound = true,   -- sound on/off (towerx.conf: sound = 1 or 0)
	volume = 10,    -- 0 to 10 (towerx.conf: volume)
}

function app.saveConfig()
	ini.save("towerx.conf", app.config)
end

-- Applies the window settings from towerx.conf.
function app.applyWindow()
	local c = app.config.config
	local w, h = tonumber(c.width) or 1280, tonumber(c.height) or 720
	love.window.setMode(w, h, {
		fullscreen = c.fullscreen == "1", fullscreentype = "desktop",
		resizable = true, highdpi = true, minwidth = 640, minheight = 500,
	})
end

-- Best score of a level ([scores] in towerx.conf), or nil.
function app.bestScore(level)
	return tonumber(ini.get(app.config, "scores", level))
end

-- Records a score; returns true when it beats the best one.
function app.recordScore(level, score)
	score = math.floor(score)
	local best = app.bestScore(level)
	if best and score <= best then return false end
	if not app.config.scores then
		app.config.scores = {}
		local order = app.config._order
		order[#order + 1] = "scores"
	end
	app.config.scores[level] = tostring(score)
	app.saveConfig()
	return true
end

-- Switches the display theme and remembers it.
function app.setTheme(name)
	if not radar.setTheme(name) then return false end
	app.config.config.theme = name
	app.saveConfig()
	return true
end

-- Switches to the next theme.
function app.nextTheme()
	local list = radar.themes
	for i, t in ipairs(list) do
		if t == radar.theme then return app.setTheme(list[i % #list + 1]) end
	end
	return app.setTheme(list[1])
end

-- Applies the volume and mute settings.
function app.applyVolume()
	love.audio.setVolume(app.sound and app.volume / 10 or 0)
end

-- Turns the sound on or off, or (with volume) sets the volume, which also
-- turns the sound on; both are remembered.
function app.setSound(on, volume)
	app.sound = on
	if volume then app.volume = math.max(0, math.min(10, volume)) end
	app.config.config.sound = on and "1" or "0"
	app.config.config.volume = tostring(app.volume)
	app.applyVolume()
	app.saveConfig()
end

function app.toggleFullscreen()
	local c = app.config.config
	c.fullscreen = c.fullscreen == "1" and "0" or "1"
	love.window.setFullscreen(c.fullscreen == "1", "desktop")
	app.saveConfig()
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
  love . --theme <t>  display theme: ]] .. table.concat(radar.themes, ", ") .. [[ (kept for next time)
  love . --help       show this help

Keys are listed in the "keys" file.]])
end

function love.load(args)
	love.graphics.setDefaultFilter("linear", "linear")
	love.graphics.setBackgroundColor(0.01, 0.02, 0.02)
	print("")
	print("TOWERX ATC GAME")

	app.config = ini.load("towerx.conf") or ini.parse("[config]\n")
	local c = app.config.config
	c.fullscreen = c.fullscreen or "0"
	c.width = c.width or "1280"
	c.height = c.height or "720"
	c.resx, c.resy = nil, nil -- old 4:3 size settings, replaced by width/height
	c.level = c.level or "tutorial"
	app.sound = c.sound ~= "0"
	app.volume = math.max(0, math.min(10, math.floor(tonumber(c.volume) or 10)))
	c.version = nil -- older saves stored it; the version lives in main.lua now
	print("You're using Version ", app.version)

	-- options; what is left is the level name
	local rest, theme = {}, nil
	local i = 1
	while args and args[i] do
		local a = args[i]
		if a == "--theme" or a == "-t" then
			theme, i = args[i + 1], i + 1
		elseif a:match("^%-%-theme=") then
			theme = a:sub(9)
		else
			rest[#rest + 1] = a
		end
		i = i + 1
	end
	if theme and not radar.setTheme(theme) then
		print("Unknown theme: " .. tostring(theme) .. " (themes: " .. table.concat(radar.themes, ", ") .. ")")
		love.event.quit(1)
		return
	end
	if not theme then radar.setTheme(c.theme or "arts") end
	if theme then c.theme = theme end

	local arg1 = rest[1]
	if arg1 == "--list" or arg1 == "-l" then
		printLevels()
		love.event.quit()
		return
	elseif arg1 == "--help" or arg1 == "-h" then
		printHelp()
		love.event.quit()
		return
	end

	app.applyWindow()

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

function love.mousepressed(x, y, button)
	if app.state and app.state.mousepressed then app.state:mousepressed(x, y, button) end
end

function love.wheelmoved(x, y)
	if app.state and app.state.wheelmoved then app.state:wheelmoved(x, y) end
end

-- Game controllers (anything SDL knows as a gamepad: Xbox, PlayStation...)
function love.gamepadpressed(joystick, button)
	if app.state and app.state.gamepadpressed then app.state:gamepadpressed(joystick, button) end
end

function love.gamepadreleased(joystick, button)
	if app.state and app.state.gamepadreleased then app.state:gamepadreleased(joystick, button) end
end

function love.gamepadaxis(joystick, axis, value)
	if app.state and app.state.gamepadaxis then app.state:gamepadaxis(joystick, axis, value) end
end

-- Remember the window size for the next start.
function love.resize(w, h)
	local c = app.config and app.config.config
	if not c or love.window.getFullscreen() then return end
	c.width, c.height = tostring(math.floor(w)), tostring(math.floor(h))
	app.saveConfig()
end

function love.quit()
	if app.state and app.state.quit then app.state:quit() end
	print("[End]")
	return false
end
