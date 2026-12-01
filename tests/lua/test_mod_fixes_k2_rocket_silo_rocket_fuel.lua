---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The rocket silo is researched after rocket fuel while its rocket part needs the fuel.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(line)
	logs[#logs + 1] = line
end)

local fix = require("prototypes.fixes.Krastorio2.rocket_silo_rocket_fuel")

local function count(list, value)
	local found = 0
	for _, entry in ipairs(list or {}) do
		if entry == value then
			found = found + 1
		end
	end
	return found
end

-- After Krastorio 2: the silo no longer requires rocket fuel.
local function world(fuel_prerequisites, silo_prerequisites, ingredients)
	logs = {}
	local technologies = {
		["processing-unit"] = {prerequisites = {}},
		["kr-fuel"] = {prerequisites = {}},
		["rocket-fuel"] = {prerequisites = fuel_prerequisites or {"kr-fuel"}},
		["rocket-silo"] = {prerequisites = silo_prerequisites or {"processing-unit"}},
	}
	rawset(_G, "data", {raw = {
		technology = technologies,
		recipe = {["rocket-part"] = {ingredients = ingredients or {
			{type = "item", name = "rocket-fuel", amount = 1},
			{type = "item", name = "incomplete-rocket-part", amount = 1},
		}}},
	}})
	return technologies
end

local technologies = world()
fix.data_final_fixes()
check(count(technologies["rocket-silo"].prerequisites, "rocket-fuel") == 1, "the silo requires rocket fuel")
check(count(technologies["rocket-silo"].prerequisites, "processing-unit") == 1, "the old prerequisite stays")
check(#logs == 1, "the change is logged")

fix.data_final_fixes()
check(count(technologies["rocket-silo"].prerequisites, "rocket-fuel") == 1, "added once")

-- Already required through another prerequisite: nothing changes.
technologies = world(nil, {"processing-unit"})
technologies["processing-unit"].prerequisites = {"rocket-fuel"}
fix.data_final_fixes()
check(count(technologies["rocket-silo"].prerequisites, "rocket-fuel") == 0, "already required")
check(#logs == 0, "nothing is logged")

-- A rocket part without fuel needs nothing.
technologies = world(nil, nil, {{type = "item", name = "incomplete-rocket-part", amount = 1}})
fix.data_final_fixes()
check(count(technologies["rocket-silo"].prerequisites, "rocket-fuel") == 0, "rocket part without fuel")

-- Rocket fuel after the silo would make a cycle: nothing changes.
technologies = world({"rocket-silo"})
fix.data_final_fixes()
check(count(technologies["rocket-silo"].prerequisites, "rocket-fuel") == 0, "no cycle")

-- Without the technologies nothing fails.
rawset(_G, "data", {raw = {technology = {}, recipe = {}}})
fix.data_final_fixes()

print("ok")
