---@diagnostic disable: missing-fields, inject-field
-- The compat pack must not replace the hand-crafting category of K2 recipes when it adds mechanics.
package.path = "./?.lua;./?/init.lua;" .. package.path

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local logs = {}
rawset(_G, "log", function(message)
	logs[#logs + 1] = message
end)

local fix = require("prototypes.fixes.paracelsin-krastorio-compatibility-plus.mechanics_only_category")

local function world(installed)
	logs = {}
	rawset(_G, "mods", installed and { ["paracelsin-krastorio-compatibility-plus"] = "1.2.1" } or {})
	rawset(_G, "data", {raw = {recipe = {
		["kr-empty-dt-fuel-cell"] = {categories = {"mechanics"}},
		["kr-matter-stabilizer"] = {categories = {"mechanics"}},
		["kr-teleportation-gps-module"] = {categories = {"mechanics"}},
		["kr-inserter-parts"] = {categories = {"crafting", "mechanics"}},
	}}})
	return data.raw.recipe
end

local recipes = world(false)
fix.data_final_fixes()
check(#recipes["kr-empty-dt-fuel-cell"].categories == 1 and #logs == 0,
	"without the compatibility mod nothing changes")

recipes = world(true)
fix.data_final_fixes()
local fuel_cell = assert(recipes["kr-empty-dt-fuel-cell"].categories,
	"the empty D-T fuel cell stays hand-craftable and keeps mechanics")
check(#fuel_cell == 2 and fuel_cell[1] == "crafting" and fuel_cell[2] == "mechanics",
	"the empty D-T fuel cell stays hand-craftable and keeps mechanics")
for _, name in ipairs({"kr-matter-stabilizer", "kr-teleportation-gps-module"}) do
	local categories = assert(recipes[name].categories, name .. " is unchanged")
	check(#categories == 1 and categories[1] == "mechanics",
		name .. " is unchanged")
end
check(#recipes["kr-inserter-parts"].categories == 2, "a recipe with an existing category is unchanged")
check(#logs == 1 and logs[1]:find("^razi%-protocol: "), "the prototype change is logged")

fix.data_final_fixes()
check(#recipes["kr-empty-dt-fuel-cell"].categories == 2 and #logs == 1,
	"a second run changes nothing")

print("test_mod_fixes_paracelsin_categories: ok")
