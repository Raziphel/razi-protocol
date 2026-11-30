-- Names of the Space Age Shattered Planet and the Balack technology that opens it under Skewer Shattered Planet
-- (prototypes/fixes/skewer_shattered_planet/shattered_approach_names.lua) on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_shattered_approach_names.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logged = 0
rawset(_G, "log", function(_) logged = logged + 1 end)

local module_name = "prototypes.fixes.skewer_shattered_planet.shattered_approach_names"

local function setup(mod_list)
	local raw = {
		["space-location"] = {
			["shattered-planet"] = {type = "space-location", name = "shattered-planet"},
		},
		technology = {
			["bm-planet-discovery-shattered-planet"] = {type = "technology", name = "bm-planet-discovery-shattered-planet"},
		},
	}
	rawset(_G, "mods", mod_list)
	rawset(_G, "data", {raw = raw})
	package.loaded[module_name] = nil
	logged = 0
	return raw, require(module_name)
end

local skewer = {skewer_shattered_planet = "1.0.42", ["biological-machines-planet-balack"] = "1.1.4"}

-- With Skewer both get the names of the approach.
local raw, compat = setup(skewer)
compat.data_final_fixes()
local location = raw["space-location"]["shattered-planet"]
local technology = raw.technology["bm-planet-discovery-shattered-planet"]
-- The approach names are Russian only; other languages keep the names of Skewer, Balack and Space Age.
local function falls_back(name, key, fallback)
	return name[1] == "?" and name[2][1] == key and name[3][1] == fallback
end
check(falls_back(location.localised_name, "space-location-name.razi-shattered-approach",
	"space-location-name.shattered-planet"), "the location is the approach, with its own name as the fallback")
check(falls_back(technology.localised_name, "technology-name.razi-shattered-approach-discovery",
	"technology-name.bm-planet-discovery-shattered-planet"),
	"the Balack technology opens the approach, with its own name as the fallback")
check(logged == 2, "every change is logged")

-- A second pass changes nothing.
logged = 0
compat.data_final_fixes()
check(logged == 0, "the second pass is idempotent")

-- A name another mod set stays.
raw, compat = setup(skewer)
raw["space-location"]["shattered-planet"].localised_name = {"space-location-name.other"}
compat.data_final_fixes()
check(raw["space-location"]["shattered-planet"].localised_name[1] == "space-location-name.other", "a set name stays")
check(logged == 1, "only the technology changes")

-- Without Skewer nothing happens.
raw, compat = setup({["biological-machines-planet-balack"] = "1.1.4"})
compat.data_final_fixes()
check(raw["space-location"]["shattered-planet"].localised_name == nil
	and raw.technology["bm-planet-discovery-shattered-planet"].localised_name == nil and logged == 0,
	"no change without Skewer")

-- Without Balack, or without any of the prototypes, it does not crash.
raw, compat = setup(skewer)
raw.technology = nil
compat.data_final_fixes()
check(raw["space-location"]["shattered-planet"].localised_name ~= nil and logged == 1, "the location alone is renamed")
rawset(_G, "data", {raw = {}})
package.loaded[module_name] = nil
require(module_name).data_final_fixes()

-- The keys are in Russian only: an English key would win over the fallback in every other language.
local file = assert(io.open("locale/ru/skewer_shattered_planet.cfg", "r"))
local russian = file:read("*a")
file:close()
check(russian:find("\nrazi-shattered-approach=", 1, true), "ru names the approach")
check(russian:find("\nrazi-shattered-approach-discovery=", 1, true), "ru names its discovery")
check(io.open("locale/en/skewer_shattered_planet.cfg", "r") == nil, "en has no file of the approach names")
file = assert(io.open("locale/en/distinct-names.cfg", "r"))
local english = file:read("*a")
file:close()
check(not english:find("razi-shattered-approach", 1, true), "en has no approach keys")

-- The entrypoint runs it.
file = assert(io.open("data-final-fixes.lua", "r"))
local source = file:read("*a")
file:close()
check(source:find('require("' .. module_name .. '").data_final_fixes()', 1, true), "data-final-fixes.lua calls the names")

print("shattered_approach_names: ok")
