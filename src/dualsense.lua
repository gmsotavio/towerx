--[[
DualSense (PlayStation 5 controller) extras that LÖVE does not expose:
adaptive trigger effects and the light bar (which the PlayStation 4
controller also has). They go straight to
SDL, which LÖVE runs on, through LuaJIT's FFI. Everything is optional:
without the FFI, without these SDL functions (SDL older than 2.0.16) or
with another controller, the calls do nothing.

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
]]

local ds = {}

local SDL_CONTROLLER_TYPE_PS4, SDL_CONTROLLER_TYPE_PS5 = 4, 7
local EFFECT_SIZE = 47        -- size of SDL's DualSense effects report
local RIGHT_TRIGGER, LEFT_TRIGGER = 10, 21 -- offsets of the trigger effects in it

local ffi, sdl

-- Finds SDL's controller functions, in LÖVE's own process first.
local function init()
	if sdl ~= nil then return sdl end
	sdl = false
	local ok
	ok, ffi = pcall(require, "ffi")
	if not ok then return sdl end
	ok = pcall(ffi.cdef, [[
		typedef struct _SDL_GameController SDL_GameController;
		SDL_GameController *SDL_GameControllerFromInstanceID(int32_t joyid);
		int SDL_GameControllerGetType(SDL_GameController *gamecontroller);
		int SDL_GameControllerSendEffect(SDL_GameController *gamecontroller, const void *data, int size);
		int SDL_GameControllerSetLED(SDL_GameController *gamecontroller, uint8_t red, uint8_t green, uint8_t blue);
	]])
	if not ok then return sdl end
	for _, name in ipairs({ false, "SDL2", "libSDL2-2.0.so.0", "SDL2.dll" }) do
		local found, lib = pcall(function()
			local l = name and ffi.load(name) or ffi.C
			for _, fn in ipairs({ "SDL_GameControllerSendEffect", "SDL_GameControllerSetLED", "SDL_GameControllerGetType" }) do
				assert(l[fn])
			end
			return l
		end)
		if found then
			sdl = lib
			break
		end
	end
	return sdl
end

-- Replaces SDL (for tests).
function ds.setBackend(backend)
	sdl = backend
	ffi = ffi or require("ffi")
end

-- The SDL game controller behind a LÖVE joystick, if it is a DualSense
-- (or, with ps4, also a DualShock 4).
local function controller(joystick, ps4)
	local lib = init()
	if not lib then return nil end
	local _, instance = joystick:getID()
	if not instance then return nil end
	-- LÖVE counts instance ids from 1, SDL from 0.
	local gc = lib.SDL_GameControllerFromInstanceID(instance - 1)
	if gc == nil then return nil end
	local t = lib.SDL_GameControllerGetType(gc)
	if t == SDL_CONTROLLER_TYPE_PS5 or (ps4 and t == SDL_CONTROLLER_TYPE_PS4) then return gc end
	return nil
end

function ds.isDualSense(joystick)
	return controller(joystick) ~= nil
end

-- Trigger effects (the controller's own simple modes).
ds.OFF = { 0x05 }

-- Constant resistance over the whole pull; force 0..255.
function ds.resistance(force)
	return { 0x01, 0, force }
end

-- Vibration while the trigger is pulled past start (0..255).
function ds.vibration(frequency, strength, start)
	return { 0x06, frequency, strength, start }
end

local sent = setmetatable({}, { __mode = "k" }) -- joystick -> what was last sent

-- Sets the effects of the left and right triggers. Only sends them when
-- they change.
function ds.setTriggers(joystick, left, right)
	local key = table.concat(left, ",") .. "|" .. table.concat(right, ",")
	local s = sent[joystick] or {}
	sent[joystick] = s
	if s.triggers == key then return end
	local gc = controller(joystick)
	if not gc then return end
	local report = ffi.new("uint8_t[?]", EFFECT_SIZE)
	report[0] = 0x04 + 0x08 -- change the right and the left trigger effects
	for i = 1, 11 do
		report[RIGHT_TRIGGER + i - 1] = right[i] or 0
		report[LEFT_TRIGGER + i - 1] = left[i] or 0
	end
	sdl.SDL_GameControllerSendEffect(gc, report, EFFECT_SIZE)
	s.triggers = key
end

-- Sets the colour of the light bar (0..1 each). Only sends it when it
-- changes.
function ds.setLight(joystick, r, g, b)
	local R, G, B = math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)
	local key = R .. "," .. G .. "," .. B
	local s = sent[joystick] or {}
	sent[joystick] = s
	if s.light == key then return end
	local gc = controller(joystick, true)
	if not gc then return end
	sdl.SDL_GameControllerSetLED(gc, R, G, B)
	s.light = key
end

-- Puts a controller back the way the game found it: free triggers and
-- the usual blue light.
function ds.reset(joystick)
	ds.setTriggers(joystick, ds.OFF, ds.OFF)
	ds.setLight(joystick, 0, 0, 0.25)
end

return ds
