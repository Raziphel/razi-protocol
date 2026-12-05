-- Runtime: the start area of the selected level (mod-data "razi-starting-area") is written into each planet surface
-- that still has the default start area (scripts/world/start_area.lua), on a mocked game.
-- Run from the mod root:
--   lua5.2 tests/lua/test_start_area.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function near(a, b)
	return type(a) == "number" and math.abs(a - b) < 1e-9
end

local function deepcopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, entry in pairs(value) do
		copy[key] = deepcopy(entry)
	end
	return copy
end

local logged = {}
rawset(_G, "log", function(message) logged[#logged + 1] = message end)
rawset(_G, "defines", {events = {on_surface_created = 7}})

-- A surface whose map_gen_settings is a property: reads give a copy, a write is counted.
local function surface(name, starting_area, kind)
	local settings = {starting_area = starting_area, seed = 42}
	local state = {writes = 0}
	local object = {name = name, valid = true}
	if kind == "planet" then
		object.planet = {name = name}
	elseif kind == "platform" then
		object.platform = {name = name}
	end
	setmetatable(object, {
		__index = function(_, key)
			if key == "map_gen_settings" then
				return deepcopy(settings)
			elseif key == "writes" then
				return state.writes
			elseif key == "settings" then
				return settings
			end
		end,
		__newindex = function(_, key, value)
			check(key == "map_gen_settings", "unexpected write of " .. tostring(key))
			state.writes = state.writes + 1
			settings = value
		end
	})
	return object
end

local function world(start_area, surfaces)
	local by_index = {}
	local by_name = {}
	for index, entry in ipairs(surfaces) do
		by_index[index] = entry
		by_name[entry.name] = entry
	end
	local mod_data = {}
	if start_area then
		mod_data["razi-starting-area"] = {data = {starting_area = start_area}}
	end
	rawset(_G, "prototypes", {mod_data = mod_data})
	rawset(_G, "game", {
		surfaces = by_name,
		get_surface = function(index) return by_index[index] end
	})
	package.loaded["scripts.world.start_area"] = nil
	return require("scripts.world.start_area")
end

-- on_init: planet surfaces with the default start area get the level's value; other surfaces are left alone.
do
	local nauvis = surface("nauvis", 1, "planet")
	local chosen = surface("vulcanus", 2, "planet")
	local platform = surface("platform-1", 1, "platform")
	local service = surface("aai-signals", 1)
	local start_area = world(1.15, {nauvis, chosen, platform, service})
	local changed = start_area.apply()
	check(#changed == 1 and changed[1] == "nauvis", "only Nauvis changes: " .. table.concat(changed, ","))
	check(near(nauvis.settings.starting_area, 1.15), "Nauvis gets the start area of Hard")
	check(nauvis.settings.seed == 42, "the other generation settings are kept")
	check(chosen.writes == 0 and chosen.settings.starting_area == 2, "a chosen start area is kept")
	check(platform.writes == 0, "a space platform is not written")
	check(service.writes == 0, "a surface without a planet is not written")
	check(#start_area.apply() == 0 and nauvis.writes == 1, "a second run writes nothing")
	check(logged[#logged]:find("nauvis", 1, true), "the change is logged")
end

-- A planet surface made later gets the start area when it is created.
do
	local nauvis = surface("nauvis", 1, "planet")
	local gleba = surface("gleba", 1, "planet")
	local start_area = world(2.55, {nauvis, gleba})
	start_area.on_surface_created({surface_index = 2})
	check(near(gleba.settings.starting_area, 2.55), "a new planet surface gets the start area of Easy")
	check(nauvis.writes == 0, "only the created surface is written")
	start_area.on_surface_created({surface_index = 9})
end

-- No mod-data (Normal, Custom, or Razi's preset is not the default): nothing is written.
do
	local nauvis = surface("nauvis", 1, "planet")
	local start_area = world(nil, {nauvis})
	check(#start_area.apply() == 0 and nauvis.writes == 0, "no mod-data writes nothing")
	start_area.on_surface_created({surface_index = 1})
	check(nauvis.writes == 0, "no mod-data writes nothing for a created surface")
end

-- The lifecycle registers both handlers.
do
	local file = assert(io.open("scripts/events/lifecycle.lua", "r"))
	local source = file:read("*a")
	file:close()
	check(source:find("events:on_init(start_area.apply)", 1, true), "on_init applies the start area")
	check(source:find("events:on_event(defines.events.on_surface_created, start_area.on_surface_created)", 1, true),
		"on_surface_created applies the start area")
end

print("start_area: ok")
