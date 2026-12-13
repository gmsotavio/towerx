--[[
Minimal INI reader/writer (replacement for Python's configparser)
Copyright (C) 2010  Julian Wienand

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.
]]

local ini = {}

local function trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Parses INI text into { section = { key = value } }.
function ini.parse(text)
	local data, order = {}, {}
	local section
	for line in (text .. "\n"):gmatch("([^\r\n]*)\r?\n") do
		local l = trim(line)
		if l == "" or l:sub(1, 1) == "#" or l:sub(1, 1) == ";" then
			-- skip
		elseif l:match("^%[.+%]$") then
			local name = trim(l:sub(2, -2))
			if not data[name] then
				data[name] = {}
				order[#order + 1] = name
			end
			section = data[name]
		elseif section then
			local key, value = l:match("^([^=:]+)[=:](.*)$")
			if key then
				section[trim(key):lower()] = trim(value)
			end
		end
	end
	return setmetatable(data, { __index = { _order = order } })
end

-- Reads a file through love.filesystem (save directory first, then game source).
function ini.load(path)
	local text = love.filesystem.read(path)
	if not text then return nil end
	return ini.parse(text)
end

function ini.serialize(data)
	local out = {}
	for _, name in ipairs(data._order) do
		out[#out + 1] = "[" .. name .. "]"
		local keys = {}
		for k in pairs(data[name]) do keys[#keys + 1] = k end
		table.sort(keys)
		for _, k in ipairs(keys) do
			out[#out + 1] = k .. " = " .. data[name][k]
		end
		out[#out + 1] = ""
	end
	return table.concat(out, "\n")
end

-- Writes into LÖVE's save directory.
function ini.save(path, data)
	return love.filesystem.write(path, ini.serialize(data))
end

-- Returns data[section][key], or default when it is missing.
function ini.get(data, section, key, default)
	local s = data and data[section]
	local v = s and s[key]
	if v == nil then return default end
	return v
end

-- Splits a comma separated list. An empty string yields an empty table.
function ini.list(value)
	local out = {}
	if value == nil or trim(value) == "" then return out end
	for item in (value .. ","):gmatch("([^,]*),") do
		out[#out + 1] = trim(item)
	end
	return out
end

return ini
