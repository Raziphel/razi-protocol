---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Maraxsis's hidden transfer equipment must fit both K2SO submarine grids.
-- Run from the mod root with the library bootstrap: tests/run.sh
package.path = "./?.lua;./?/init.lua;" .. package.path

---@param condition boolean
---@param message string
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message) logs[#logs + 1] = message end)
rawset(_G, "mods", {maraxsis = "1.43.2"})
local fix = require("prototypes.fixes.maraxsis.submarine_toolbelt")
local equipment = {categories = {"armor"}}
local diesel = {equipment_categories = {"kr-vehicle", "armor", "kr-vehicle-diesel"}}
local nuclear = {equipment_categories = {"kr-vehicle", "kr-vehicle-motor", "kr-vehicle-roboport"}}
rawset(_G, "data", {raw = {
	["inventory-bonus-equipment"] = { ["maraxsis-toolbelt-equipment"] = equipment },
	["equipment-grid"] = {
		["maraxsis-diesel-submarine-equipment-grid"] = diesel,
		["maraxsis-nuclear-submarine-equipment-grid"] = nuclear,
	},
}})

fix.data_final_fixes()
---@type any
local categories = equipment.categories
check(#categories == 5 and categories[1] == "armor"
	and categories[2] == "kr-vehicle" and categories[3] == "kr-vehicle-diesel"
	and categories[4] == "kr-vehicle-motor" and categories[5] == "kr-vehicle-roboport",
	"The toolbelt should accept categories from both submarine grids without duplicates")
check(#diesel.equipment_categories == 3 and #nuclear.equipment_categories == 3,
	"The grids should not be changed")
check(#logs == 4, "Every added category should be logged")
fix.data_final_fixes()
check(#categories == 5 and #logs == 4, "A repeated run should not add duplicates or log again")

rawset(_G, "data", {raw = { ["inventory-bonus-equipment"] = {}, ["equipment-grid"] = {} }})
fix.data_final_fixes()
check(#logs == 4, "A missing equipment prototype should be left alone")

print("test_mod_fixes_maraxsis_submarine_toolbelt: ok")
