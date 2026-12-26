local loops = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Both recipes form BZ Silicon's sand, silica, matter, and sand loop; 0.35 matter keeps the closed-level return below one
-- (bzsilicon/prototypes/silica-recipe.lua:136-144; bzsilicon/recipes/silica-matter.lua:3-15).
-- Krastorio 2 rewrites the sand ingredient in the final prototype.
local silica_ingredient_options = {
	{ { type = "item", name = "sand", amount = 1 } },
	{ { type = "item", name = "kr-sand", amount = 1 } },
}
local silica_results = { { type = "item", name = "silica", amount = 5 } }
local matter_ingredients = { { type = "item", name = "silica", amount = 20 } }
local matter_results = { { type = "fluid", name = "kr-matter", amount = 0.65 } }

-- Sand, quartz, silica, matter and sand again: 1.17 matter returns 0.315 * (1 + quartz bonus) * (1 + silica bonus) matter
-- with 3 silica from a quartz, above one with productivity modules in both recipes. Without a silica bonus the loop needs
-- +271 % on kr-quartz. At closed the direct recipe opens earlier: +205 % with 0.64 matter from 10 quartz
-- (Krastorio2-spaced-out/prototypes/updates/generate-matter-recipes.lua:27).
local quartz_ingredients = { { type = "item", name = "kr-quartz", amount = 1 } }
local quartz_silica_results = { { type = "item", name = "silica", amount = 3 } }

local function matches_silica_recipe(recipe)
	for _, ingredients in ipairs(silica_ingredient_options) do
		if recipe_matches.matches(recipe, ingredients, silica_results) then
			return true
		end
	end
	return false
end

local function matches_matter_recipe(recipe)
	if not recipe_matches.matches(recipe, matter_ingredients, matter_results) then
		return false
	end
	local result = recipe.results[1]
	return result.ignored_by_productivity == 0.65 and result.ignored_by_stats == 0.65
end

function loops.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local silica = recipes["silica-from-sand-maraxsis"]
	local matter = recipes["kr-silica-to-matter"]
	local matter_products = matter and matter.results
	if silica and silica.allow_productivity == true and silica.maximum_productivity == nil
		and matches_silica_recipe(silica)
		and matter and matter_products and matter.allow_productivity == true and matter.maximum_productivity == nil
		and matches_matter_recipe(matter) then
		silica.maximum_productivity = 0
		log("razi-protocol: silica-from-sand-maraxsis takes no productivity")
		matter_products[1].amount = 0.35
		matter_products[1].ignored_by_productivity = 0.35
		matter_products[1].ignored_by_stats = 0.35
		log("razi-protocol: kr-silica-to-matter gives 0.35 matter")
	end
	local quartz_silica = recipes["silica"]
	if quartz_silica and quartz_silica.allow_productivity == true and quartz_silica.maximum_productivity == nil and matter
		and recipe_matches.matches(quartz_silica, quartz_ingredients, quartz_silica_results) then
		quartz_silica.maximum_productivity = 0
		log("razi-protocol: silica takes no productivity")
	end
end

return loops
