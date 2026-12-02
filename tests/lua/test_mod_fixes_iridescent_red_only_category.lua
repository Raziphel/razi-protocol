---@diagnostic disable: missing-fields, need-check-nil, inject-field
-- Ordinary recipes that Iridescent Industry left with "voidcrafting-red" alone get "crafting" back; its own s6x
-- recipes and recipes with other categories stay as they are.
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

local fix = require("prototypes.fixes.IridescentIndustry.red_only_category")

local function world(installed)
	logs = {}
	rawset(_G, "mods", installed and {IridescentIndustry = "1.1.10"} or {})
	rawset(_G, "data", {raw = {recipe = {
		["optical-fiber"] = {categories = {"voidcrafting-red"}},
		["iron-plate"] = {categories = {"smelting", "voidcrafting-red"}},
		["s6xvc-advanced-circuit-coh"] = {categories = {"voidcrafting-red"}},
		["glass"] = {},
	}}})
	return data.raw.recipe
end

local recipes = world(false)
fix.data_final_fixes()
check(#recipes["optical-fiber"].categories == 1 and #logs == 0, "Without Iridescent Industry nothing changes")

recipes = world(true)
fix.data_final_fixes()
local fiber = recipes["optical-fiber"].categories
check(#fiber == 2 and fiber[1] == "crafting" and fiber[2] == "voidcrafting-red",
	"optical-fiber is crafted as before and still in the red voidworks")
check(#recipes["iron-plate"].categories == 2 and recipes["iron-plate"].categories[1] == "smelting",
	"A recipe that kept its own category stays as it is")
check(#recipes["s6xvc-advanced-circuit-coh"].categories == 1, "Iridescent Industry's own recipes stay red only")
check(recipes["glass"].categories == nil, "A recipe without categories is not touched")
check(#logs == 1, "One log line per changed recipe")

local before = #logs
fix.data_final_fixes()
check(#logs == before, "A second run changes nothing")

print("red_only_category: ok")
