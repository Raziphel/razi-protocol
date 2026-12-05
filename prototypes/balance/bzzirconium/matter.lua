local matter = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- BZ Zirconium's 10-zircon conversion yields 6 matter (bzzirconium/zircon-matter.lua:5-16).
-- Sorting one zircon from 1.5 stone recovers 0.525 matter at 0.35 matter per stone, so 0.5 stays below that route.
local zircon_ingredients = { { type = "item", name = "zircon", amount = 10 } }
local matter_results = { { type = "fluid", name = "kr-matter", amount = 6 } }

local function matches(recipe)
	if recipe == nil or recipe.allow_productivity ~= nil or recipe.maximum_productivity ~= nil
		or not recipe_matches.matches(recipe, zircon_ingredients, matter_results) then
		return false
	end
	local result = recipe.results[1]
	return result.ignored_by_productivity == 6 and result.ignored_by_stats == 6
end

function matter.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local recipe = recipes["kr-zircon-to-matter"]
	local result = recipe and recipe.results and recipe.results[1]
	if result and matches(recipe) then
		result.amount = 5
		result.ignored_by_productivity = 5
		result.ignored_by_stats = 5
		log("razi-protocol: kr-zircon-to-matter gives 5 matter")
	end
end

return matter
