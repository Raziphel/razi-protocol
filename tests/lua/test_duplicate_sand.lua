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

local fix = require("prototypes.fixes.crushing-industry.duplicate_sand")

local function sand_recipe(amount, probability)
	return {
		enabled = false,
		main_product = "kr-sand",
		ingredients = {{type = "item", name = "stone", amount = 1}},
		results = {
			{type = "item", name = "kr-sand", amount = amount or 2},
			{type = "item", name = "stone", amount = 1, independent_probability = probability or 0.05,
				ignored_by_stats = 0, ignored_by_productivity = 1, show_details_in_recipe_tooltip = false},
		},
	}
end

local function world(retired, with_target)
	logs = {}
	local recipes = {sand = retired}
	if with_target ~= false then
		recipes["kr-sand"] = {ingredients = {{type = "item", name = "stone", amount = 3}},
			results = {{type = "item", name = "kr-sand", amount = 7}}}
	end
	local raw = {recipe = recipes, technology = {[
		"kr-stone-processing"] = {effects = {
			{type = "unlock-recipe", recipe = "sand"},
			{type = "unlock-recipe", recipe = "kr-sand"},
		}},
	}}
	rawset(_G, "data", {raw = raw})
	return raw
end

local raw = world(sand_recipe())
fix.data_final_fixes()
check(raw.recipe.sand.enabled == false and raw.recipe.sand.hidden and raw.recipe.sand.hidden_in_factoriopedia,
	"The matching Crushing Industry recipe should be replaced and hidden")
check(#raw.technology["kr-stone-processing"].effects == 1
	and raw.technology["kr-stone-processing"].effects[1].recipe == "kr-sand", "The old unlock should be removed")
check(#logs == 1 and logs[1]:find("replaced recipe sand with kr-sand", 1, true), "The replacement should be logged")

-- A changed amount or byproduct probability is left alone.
raw = world(sand_recipe(3))
local before = raw.recipe.sand
fix.data_final_fixes()
check(raw.recipe.sand == before and not before.hidden and #logs == 0, "A different output amount should not be changed")
raw = world(sand_recipe(2, 0.1))
before = raw.recipe.sand
fix.data_final_fixes()
check(raw.recipe.sand == before and not before.hidden and #logs == 0, "A different byproduct probability should not be changed")

-- Without K2's replacement recipe, the source recipe stays visible.
raw = world(sand_recipe(), false)
before = raw.recipe.sand
fix.data_final_fixes()
check(raw.recipe.sand == before and not before.hidden and #logs == 0, "No replacement recipe means no change")

print("test_duplicate_sand: ok")
