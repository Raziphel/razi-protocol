---@diagnostic disable: lowercase-global
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function make_world(raw, no_mod)
	local logs = {}
	rawset(_G, "data", {raw = raw})
	rawset(_G, "mods", no_mod and {} or {yi_railway = "1.4.0"})
	rawset(_G, "log", function(message) logs[#logs + 1] = message end)
	package.loaded["prototypes.compatibility.yi_railway.surface_conditions"] = nil
	require("prototypes.compatibility.yi_railway.surface_conditions").data_final_fixes()
	return logs
end

local function find_condition(conditions, property)
	for _, condition in pairs(conditions or {}) do
		if condition.property == property then
			return condition
		end
	end
end

local function contains(logs, message)
	for _, line in ipairs(logs) do
		if line == message then
			return true
		end
	end
	return false
end

-- Gravity mode adds the vanilla limit without removing other conditions or touching vanilla and unrelated trains.
local raw = {
	["surface-property"] = {gravity = {}},
	locomotive = {
		locomotive = {surface_conditions = {{property = "gravity", min = 1}}},
		yir_loco_fut_red = {surface_conditions = {{property = "rubia-wind-speed", max = 100}}},
		yir_loco_del_KR = {surface_conditions = {{property = "gravity", min = 0.5}}},
		["yellow-express"] = {},
	},
	["cargo-wagon"] = {
		["cargo-wagon"] = {surface_conditions = {{property = "gravity", min = 1}}},
		["bioluminescent-y_wagon_hopper_yellow"] = {surface_conditions = {{property = "pressure", min = 3000, max = 3000}}},
		z_yira_4a_cw_energy = {},
		["bioluminescent-z_yira_4a_cw_eb1"] = {},
	},
	["fluid-wagon"] = {
		["fluid-wagon"] = {surface_conditions = {{property = "gravity", min = 1}}},
		y_wagon_tank_fm1 = {},
	},
}
local logs = make_world(raw)

local locomotive_gravity = find_condition(raw.locomotive.yir_loco_fut_red.surface_conditions, "gravity")
check(locomotive_gravity and locomotive_gravity.min == 1, "YIR locomotive gets the gravity minimum")
check(raw.locomotive.yir_loco_fut_red.surface_conditions[1].property == "rubia-wind-speed",
	"the locomotive keeps its existing surface condition")
local cargo_pressure = find_condition(raw["cargo-wagon"]["bioluminescent-y_wagon_hopper_yellow"].surface_conditions, "pressure")
local cargo_gravity = find_condition(raw["cargo-wagon"]["bioluminescent-y_wagon_hopper_yellow"].surface_conditions, "gravity")
check(cargo_pressure and cargo_pressure.min == 3000 and cargo_pressure.max == 3000 and cargo_gravity and cargo_gravity.min == 1,
	"the Tenebris cargo copy keeps pressure and gains gravity")
check(#raw["fluid-wagon"].y_wagon_tank_fm1.surface_conditions == 1
	and raw["fluid-wagon"].y_wagon_tank_fm1.surface_conditions[1].property == "gravity"
	and raw["fluid-wagon"].y_wagon_tank_fm1.surface_conditions[1].min == 1,
	"a fluid wagon without conditions gets only gravity")
check(raw.locomotive["yellow-express"].surface_conditions == nil, "an unrelated train is unchanged")
check(#raw.locomotive.locomotive.surface_conditions == 1, "the vanilla locomotive is unchanged")
check(raw.locomotive.yir_loco_del_KR.surface_conditions[1].min == 0.5,
	"an existing gravity condition is unchanged")
check(contains(logs, "razi-protocol: yi_railway: yir_loco_del_KR already has a gravity condition, left as is"),
	"an existing gravity condition is logged")
for train_type, count in pairs({locomotive = 1, ["cargo-wagon"] = 3, ["fluid-wagon"] = 1}) do
	check(contains(logs, "razi-protocol: yi_railway: " .. train_type .. ": gravity >= 1 for " .. count .. " prototypes"),
		train_type .. " change count is logged")
end
for _, name in ipairs({"z_yira_4a_cw_energy", "bioluminescent-z_yira_4a_cw_eb1"}) do
	local wagon = raw["cargo-wagon"][name] --[[@as table]]
	local gravity = find_condition(wagon.surface_conditions, "gravity")
	check(gravity and gravity.min == 1, "the YIR addon wagon " .. name .. " gets the gravity minimum")
end

-- With nuclear-steps the vanilla trains have no gravity condition and no tile rule of their own: the mod sets
-- surface_conditions = {} on every train and puts forbid_space_train on the rails only
-- (nuclear-steps_0.4.6/data-updates/rail-network-in-space.lua:31-64). Rubia and razi then add conditions of their own.
raw = {
	["surface-property"] = {gravity = {}},
	locomotive = {
		locomotive = {surface_conditions = {
			{property = "cerys-ambient-radiation", max = 50}, {property = "rubia-wind-speed", max = 100},
		}},
		y_loco_desw = {surface_conditions = {{property = "rubia-wind-speed", max = 100}}},
		["bioluminescent-y_loco_desw"] = {surface_conditions = {{property = "pressure", min = 3000, max = 3000}}},
	},
	["cargo-wagon"] = {
		["cargo-wagon"] = {surface_conditions = {}},
		y_wagon_coal = {},
	},
	["straight-rail"] = {
		["straight-rail"] = {surface_conditions = {}, tile_buildability_rules = {{
			area = {{-0.4, -0.4}, {0.4, 0.4}}, colliding_tiles = {layers = {forbid_space_train = true}},
		}}},
	},
}
logs = make_world(raw)
check(find_condition(raw.locomotive.y_loco_desw.surface_conditions, "gravity") == nil
	and #raw.locomotive.y_loco_desw.surface_conditions == 1,
	"with nuclear-steps the YIR locomotive keeps its conditions and gets no gravity minimum")
check(find_condition(raw.locomotive["bioluminescent-y_loco_desw"].surface_conditions, "gravity") == nil,
	"with nuclear-steps the Tenebris copy gets no gravity minimum")
check(raw["cargo-wagon"].y_wagon_coal.surface_conditions == nil
	and raw["cargo-wagon"].y_wagon_coal.tile_buildability_rules == nil,
	"with nuclear-steps the YIR wagon is unchanged")
check(contains(logs, "razi-protocol: yi_railway: locomotive: no gravity condition, like the vanilla one"),
	"the nuclear-steps case is logged")

-- The rule follows each vanilla prototype independently.
raw = {
	["surface-property"] = {gravity = {}},
	locomotive = {
		locomotive = {surface_conditions = {}},
		yir_loco_fut_red = {},
	},
	["fluid-wagon"] = {
		["fluid-wagon"] = {surface_conditions = {{property = "gravity", min = 1}}},
		y_wagon_tank_fm1 = {},
	},
}
make_world(raw)
check(raw.locomotive.yir_loco_fut_red.surface_conditions == nil,
	"a locomotive follows its vanilla prototype without gravity")
check(find_condition(raw["fluid-wagon"].y_wagon_tank_fm1.surface_conditions, "gravity").min == 1,
	"a fluid wagon follows its gravity vanilla prototype")

-- Without YIR or without the gravity property, the gravity-mode pass is silent and leaves prototypes alone.
raw = {
	["surface-property"] = {gravity = {}},
	locomotive = {locomotive = {}, yir_loco_fut_red = {}},
}
logs = make_world(raw, true)
check(raw.locomotive.yir_loco_fut_red.surface_conditions == nil and #logs == 0,
	"the pass is inert without YIR")
raw = {
	["surface-property"] = {},
	locomotive = {locomotive = {}, yir_loco_fut_red = {}},
}
logs = make_world(raw)
check(raw.locomotive.yir_loco_fut_red.surface_conditions == nil and #logs == 0,
	"gravity mode is inert when the gravity property is absent")

print("test_yir_surfaces: ok")
