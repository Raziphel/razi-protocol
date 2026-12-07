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
		["kr-empty-antimatter-fuel-cell"] = {categories = {"mechanics"}},
		["kr-matter-stabilizer"] = {categories = {"mechanics"}},
		["kr-teleportation-gps-module"] = {categories = {"mechanics"}},
		["kr-inserter-parts"] = {categories = {"mechanics", "crafting"}},
	}}})
	return data.raw.recipe
end

local recipes = world(false)
fix.data_final_fixes()
for _, name in ipairs({"kr-empty-dt-fuel-cell", "kr-empty-antimatter-fuel-cell", "kr-matter-stabilizer",
	"kr-teleportation-gps-module"}) do
	local categories = assert(recipes[name] and recipes[name].categories, name .. " has categories")
	check(#categories == 1 and categories[1] == "mechanics" and #logs == 0,
		"without the compatibility mod " .. name .. " is unchanged")
end

recipes = world(true)
fix.data_final_fixes()
for _, name in ipairs({"kr-empty-dt-fuel-cell", "kr-empty-antimatter-fuel-cell", "kr-matter-stabilizer",
	"kr-teleportation-gps-module"}) do
	local categories = assert(recipes[name].categories, name .. " keeps its mechanics category")
	check(#categories == 2 and categories[1] == "crafting" and categories[2] == "mechanics",
		name .. " is craftable by hand and in the mechanics plant")
end
local inserter_parts_categories = assert(recipes["kr-inserter-parts"] and recipes["kr-inserter-parts"].categories,
	"Krastorio 2 inserter parts have categories")
check(#inserter_parts_categories == 2 and inserter_parts_categories[1] == "mechanics"
	and inserter_parts_categories[2] == "crafting", "an existing hand-crafting category is unchanged")
check(#logs == 4, "each repaired prototype is logged")
for _, line in ipairs(logs) do
	check(line:find("^razi%-protocol: "), "the prototype change is logged")
end

fix.data_final_fixes()
check(#recipes["kr-empty-dt-fuel-cell"].categories == 2 and #logs == 4,
	"a second run changes nothing")

recipes = world(true)
recipes["kr-empty-antimatter-fuel-cell"] = nil
fix.data_final_fixes()
check(#logs == 3, "a missing recipe is skipped")

print("test_mod_fixes_paracelsin_categories: ok")
