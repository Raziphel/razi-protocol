---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The E.A.R.S. variants of machines take the crafting categories their machines got after the copy.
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

local fix = require("prototypes.fixes.planet-rabbasca.ears_crafting_categories")

local machines = {
	["electrochemical-plant"] = { name = "electrochemical-plant", crafting_categories = { "electrochemistry",
		"oil-processing", "kr-advanced-chemistry" } },
	["harene-infused-electrochemical-plant"] = { name = "harene-infused-electrochemical-plant",
		factoriopedia_alternative = "electrochemical-plant", crafting_categories = { "electrochemistry", "ears-own" } },
	-- a machine of another mod that only shares the prefix
	["harene-infused-orphan"] = { name = "harene-infused-orphan", crafting_categories = { "x" } },
	orphan = { name = "orphan", crafting_categories = { "y" } },
}
local furnaces = {
	["kr-advanced-furnace"] = { name = "kr-advanced-furnace", crafting_categories = { "smelting" } },
	["harene-infused-kr-advanced-furnace"] = { name = "harene-infused-kr-advanced-furnace",
		factoriopedia_alternative = "kr-advanced-furnace", crafting_categories = { "smelting" } },
}
rawset(_G, "data", { raw = { ["assembling-machine"] = machines, furnace = furnaces } })

fix.data_final_fixes()
check(table.concat(machines["harene-infused-electrochemical-plant"].crafting_categories, ",")
	== "electrochemistry,ears-own,oil-processing,kr-advanced-chemistry",
	"the variant takes the missing categories and keeps its own")
check(table.concat(machines["harene-infused-orphan"].crafting_categories, ",") == "x",
	"a machine that is not a copy stays")
check(table.concat(furnaces["harene-infused-kr-advanced-furnace"].crafting_categories, ",") == "smelting",
	"an up-to-date variant stays")
check(#logs == 1 and logs[1] == "razi-protocol: harene-infused-electrochemical-plant takes the crafting categories "
	.. "oil-processing, kr-advanced-chemistry of electrochemical-plant", "the change is logged")

fix.data_final_fixes()
check(#machines["harene-infused-electrochemical-plant"].crafting_categories == 4 and #logs == 1,
	"a second pass changes nothing")

print("test_mod_fixes_rabbasca_ears_crafting_categories: ok")
