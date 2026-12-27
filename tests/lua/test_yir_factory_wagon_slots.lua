---@diagnostic disable: missing-fields, need-check-nil, inject-field
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then error(message, 2) end
end

local logs = {}
rawset(_G, "log", function(line) logs[#logs + 1] = line end)
local fix = require("prototypes.fixes.yi_railway.factory_wagon_slots")

local function make_world(count, recipe_categories, machine_categories)
	local ingredients = {}
	for index = 1, 7 do ingredients[index] = {type = "item", name = "ingredient-" .. index, amount = 1} end
	local machine = {name = "yir_factory_wagon", ingredient_count = count, crafting_categories = machine_categories or {"yir_rc_wsw"}}
	local recipe = {name = "yir_4acw_purple", categories = recipe_categories or {"yir_rc_wsw"}, ingredients = ingredients}
	local raw = {recipe = {yir_4acw_purple = recipe}, ["assembling-machine"] = {yir_factory_wagon = machine}}
	rawset(_G, "data", {raw = raw})
	return machine, recipe
end

local machine, recipe = make_world(6)
fix.data_final_fixes()
check(machine.ingredient_count == 7, "The factory wagon workshop accepts all seven recipe ingredients")
check(#recipe.ingredients == 7, "The wagon recipe stays unchanged")
check(logs[1] == "razi-protocol: yir_factory_wagon ingredient count 6 -> 7 for yir_4acw_purple",
	"The machine adjustment is logged")
fix.data_final_fixes()
check(#logs == 1, "An already-correct ingredient limit does not log again")

machine = make_world(8)
fix.data_final_fixes()
check(machine.ingredient_count == 8 and #logs == 1, "A higher ingredient limit is preserved")
machine = make_world(6, {"other-category"})
fix.data_final_fixes()
check(machine.ingredient_count == 6 and #logs == 1, "A recipe outside the machine category is ignored")
rawset(_G, "data", {raw = {recipe = {}, ["assembling-machine"] = {}}})
fix.data_final_fixes()
check(#logs == 1, "Missing machine or recipe prototypes are ignored")
print("PASS test_yir_factory_wagon_slots")
