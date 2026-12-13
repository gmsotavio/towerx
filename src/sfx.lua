--[[
Sound effects made in code instead of sound files: microphone clicks
for the radio calls and the pilots' answers, the short term conflict
alert, and a mono mixdown for sounds placed left or right.

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
]]

local sfx = {}

local RATE = 22050

-- Builds a mono sound of the given length from f(t) (-1..1).
local function make(duration, f)
	local n = math.floor(duration * RATE)
	local data = love.sound.newSoundData(n, RATE, 16, 1)
	for i = 0, n - 1 do
		data:setSample(i, math.max(-1, math.min(1, f(i / RATE))))
	end
	return data
end

-- A microphone click: a sharp tick over a soft thump, both gone in a
-- few hundredths of a second.
local function click(t, pitch)
	if t < 0 then return 0 end
	local tick = math.sin(2 * math.pi * pitch * t) * math.exp(-t / 0.0015)
	local thump = math.sin(2 * math.pi * 140 * t) * math.exp(-t / 0.008)
	return tick * 0.5 + thump * 0.35
end

-- The controller keying the microphone to give a clearance.
function sfx.transmit()
	return love.audio.newSource(make(0.05, function(t) return click(t, 1800) end), "static")
end

-- A pilot acknowledging the clearance with two clicks of the microphone.
function sfx.readback()
	return love.audio.newSource(make(0.17, function(t)
		return click(t, 1500) + click(t - 0.11, 1400)
	end), "static")
end

-- The short term conflict alert: two short beeps, softer and higher
-- than the conflict alarm, so they tell apart.
function sfx.stca()
	local beep, gap, f = 0.07, 0.06, 1250
	return love.audio.newSource(make(2 * beep + gap, function(t)
		local u = t < beep and t or t - beep - gap
		if u < 0 or u > beep then return 0 end
		local edge = math.min(1, u / 0.005, (beep - u) / 0.005)
		local w = 2 * math.pi * f * u
		return (math.sin(w) + math.sin(3 * w) / 4) * 0.35 * edge
	end), "static")
end

-- A mono copy of a sound (stereo ones are mixed down).
function sfx.mono(data)
	if data:getChannelCount() == 1 then return data end
	local n = data:getSampleCount()
	local out = love.sound.newSoundData(n, data:getSampleRate(), data:getBitDepth(), 1)
	for i = 0, n - 1 do
		out:setSample(i, (data:getSample(i, 1) + data:getSample(i, 2)) / 2)
	end
	return out
end

return sfx
