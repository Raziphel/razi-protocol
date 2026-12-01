-- With Noxys Swimming and the Heavy Trucks autopilot, the swimming water and the autopilot's trucks share the
-- razi-swim-water layer (prototypes/compatibility/heavy-trucks-autopilot/), on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_heavy_trucks_swim_water.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(value, message)
	if not value then
		error(message, 2)
	end
end

local LAYER = "razi-swim-water"
local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)

local function fresh(installed)
	logs = {}
	local raw = {
		["collision-layer"] = {},
		["mod-data"] = {["heavy-trucks-autopilot"] = {data = {vehicles = {["heavy-truck"] = {}, ["truck-helper"] = {}, ["no-mask-truck"] = {}}}}},
		car = {
			car = {name = "car", collision_mask = {layers = {player = true, car = true, train = true, is_object = true}}},
			["indep-boat"] = {name = "indep-boat", collision_mask = {layers = {ground_tile = true, car = true, train = true, is_object = true}}},
			["heavy-truck"] = {name = "heavy-truck", collision_mask = {layers = {player = true, car = true, train = true, is_object = true}}},
			["truck-helper"] = {name = "truck-helper", collision_mask = {layers = {}}},
			["no-mask-truck"] = {name = "no-mask-truck"}
		},
		tile = {
			water = {name = "water", collision_mask = {layers = {water_tile = true, item = true, resource = true}}},
			["water-green"] = {name = "water-green", collision_mask = {layers = {water_tile = true, item = true}}},
			deepwater = {name = "deepwater", collision_mask = {layers = {water_tile = true, player = true}}},
			["water-shallow"] = {name = "water-shallow", collision_mask = {layers = {water_tile = true, floor = true}}},
			["grass-1"] = {name = "grass-1", collision_mask = {layers = {ground_tile = true}}}
		}
	}
	rawset(_G, "data", {raw = raw, extend = function(_, list)
		for _, prototype in ipairs(list) do
			raw[prototype.type] = raw[prototype.type] or {}
			raw[prototype.type][prototype.name] = prototype
		end
	end})
	rawset(_G, "mods", installed and {["Noxys_Swimming-Updated"] = "0.6.0", ["heavy-trucks-autopilot"] = "1.1.3"} or {})
	return raw
end

local function has(prototype)
	return prototype.collision_mask ~= nil and prototype.collision_mask.layers[LAYER] == true
end

local swim_water = require("prototypes.compatibility.heavy-trucks-autopilot.swim_water")

local raw = fresh(true)
swim_water.data_final_fixes()
check(raw["collision-layer"][LAYER], "the layer is not defined")
check(has(raw.tile.water) and has(raw.tile["water-green"]), "the swimming water did not get the layer")
check(not has(raw.tile.deepwater), "deep water without swimming got the layer")
check(not has(raw.tile["water-shallow"]), "vanilla shallow water got the layer")
check(has(raw.car["heavy-truck"]), "the autopilot truck did not get the layer")
check(has(raw.car["no-mask-truck"]) and raw.car["no-mask-truck"].collision_mask.layers.player,
	"a truck with the default mask did not get the layer on top of the car defaults")
check(not has(raw.car["truck-helper"]), "a helper without collisions got the layer")
check(not has(raw.car.car) and not has(raw.car["indep-boat"]), "a vehicle the autopilot does not drive got the layer")
check(#logs == 1, "expected one log line, got " .. #logs)

swim_water.data_final_fixes()
check(#logs == 1, "the second run changed something")

raw = fresh(false)
swim_water.data_final_fixes()
check(not raw["collision-layer"][LAYER] and not has(raw.tile.water) and not has(raw.car["heavy-truck"]) and #logs == 0,
	"changed prototypes without both mods")

print("ok")
