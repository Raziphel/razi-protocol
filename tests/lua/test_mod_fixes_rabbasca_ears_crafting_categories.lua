---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- The E.A.R.S. variants of machines take the crafting categories their machines have after the copy.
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
	-- planet-ferrum leaves the fabricator one category after the copy
	["ferrum-fabricator"] = { name = "ferrum-fabricator", crafting_categories = { "ferrum-fabrication" } },
	["harene-infused-ferrum-fabricator"] = { name = "harene-infused-ferrum-fabricator",
		factoriopedia_alternative = "ferrum-fabricator", crafting_categories = { "crafting", "ferrum-fabrication",
		"castra-crafting", "crafting" } },
	-- a machine of another mod that only shares the prefix
	["harene-infused-orphan"] = { name = "harene-infused-orphan", crafting_categories = { "x" } },
	orphan = { name = "orphan", crafting_categories = { "y" } },
}
local furnaces = {
	["kr-advanced-furnace"] = { name = "kr-advanced-furnace", crafting_categories = { "smelting" } },
	["harene-infused-kr-advanced-furnace"] = { name = "harene-infused-kr-advanced-furnace",
		factoriopedia_alternative = "kr-advanced-furnace", crafting_categories = { "smelting" } },
	["kr-crusher"] = { name = "kr-crusher", crafting_categories = { "smelting", "kr-crushing", "kr-crushing" } },
	["harene-infused-kr-crusher"] = { name = "harene-infused-kr-crusher", factoriopedia_alternative = "kr-crusher",
		crafting_categories = { "smelting" } },
}
local up_to_date = furnaces["harene-infused-kr-advanced-furnace"].crafting_categories
rawset(_G, "data", { raw = { ["assembling-machine"] = machines, furnace = furnaces } })

fix.data_final_fixes()
check(table.concat(machines["harene-infused-electrochemical-plant"].crafting_categories, ",")
	== "electrochemistry,oil-processing,kr-advanced-chemistry",
	"the variant takes the categories of its machine, missing ones added and others dropped")
check(machines["harene-infused-electrochemical-plant"].crafting_categories
	~= machines["electrochemical-plant"].crafting_categories, "the variant gets its own list")
check(table.concat(machines["harene-infused-ferrum-fabricator"].crafting_categories, ",") == "ferrum-fabrication",
	"the variant loses the categories its machine lost after the copy")
check(table.concat(machines["harene-infused-orphan"].crafting_categories, ",") == "x",
	"a machine that is not a copy stays")
check(furnaces["harene-infused-kr-advanced-furnace"].crafting_categories == up_to_date
	and table.concat(up_to_date, ",") == "smelting", "an up-to-date variant stays")
check(table.concat(furnaces["harene-infused-kr-crusher"].crafting_categories, ",") == "smelting,kr-crushing,kr-crushing",
	"a variant that only lacks a category takes it")
check(#logs == 4 and logs[1] == "razi-protocol: harene-infused-electrochemical-plant takes the crafting categories "
	.. "oil-processing, kr-advanced-chemistry of electrochemical-plant"
	and logs[2] == "razi-protocol: harene-infused-electrochemical-plant loses the crafting categories ears-own that "
	.. "electrochemical-plant does not have"
	and logs[3] == "razi-protocol: harene-infused-ferrum-fabricator loses the crafting categories crafting, "
	.. "castra-crafting that ferrum-fabricator does not have"
	and logs[4] == "razi-protocol: harene-infused-kr-crusher takes the crafting categories kr-crushing of kr-crusher",
	"every change is logged, and only what changed")

fix.data_final_fixes()
check(#machines["harene-infused-electrochemical-plant"].crafting_categories == 3 and #logs == 4,
	"a second pass changes nothing")

print("test_mod_fixes_rabbasca_ears_crafting_categories: ok")
