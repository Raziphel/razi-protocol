local loops = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- BZ Carbon's space-age synthetic diamond recipe returns a quarter of its graphite in processing
-- (bzcarbon/carbon-recipe.lua:189-216).
local ingredients = { { type = "item", name = "graphite", amount = 20 } }
local results = { { type = "item", name = "diamond", amount = 1 } }
-- BZ Carbon's kr-matter-to-flake-graphite recipe converts 5 matter into 10 flake graphite (bzcarbon/carbon-matter.lua:38-51).
-- Ten flakes enrich into 27 graphite, which can be converted to diamonds and back into about 5.3 matter by Krastorio 2,
-- so charging 6 matter closes the loop.
local matter_ingredients = { { type = "fluid", name = "kr-matter", amount = 5 } }
local flake_graphite_results = { { type = "item", name = "flake-graphite", amount = 10 } }

local function matches_flake_graphite_matter(recipe)
	if not recipe_matches.matches(recipe, matter_ingredients, flake_graphite_results) then
		return false
	end

	local ingredient = recipe.ingredients[1]
	local result = recipe.results[1]
	return ingredient.ignored_by_productivity == nil and ingredient.ignored_by_stats == nil
		and result.ignored_by_productivity == 10 and result.ignored_by_stats == 10
end

function loops.data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["synthetic-diamond"]
	if recipe and recipe.allow_productivity == true and recipe.maximum_productivity == nil
		and recipe_matches.matches(recipe, ingredients, results) then
		recipe.maximum_productivity = 0
		log("razi-protocol: synthetic-diamond takes no productivity")
	end

	local flake_graphite = data.raw.recipe and data.raw.recipe["kr-matter-to-flake-graphite"]
	local matter_ingredient = flake_graphite and flake_graphite.ingredients and flake_graphite.ingredients[1]
	if matter_ingredient and matches_flake_graphite_matter(flake_graphite) then
		matter_ingredient.amount = 6
		log("razi-protocol: kr-matter-to-flake-graphite costs 6 matter")
	end
end

function loops.strict_data_final_fixes()
	-- Planetaris Arig compresses 20 graphite into one diamond (planetaris-arig/compat/bzcarbon.lua:45-86),
	-- while Athos returns carbon from diamond, so this recipe's +300% opens the loop.
	local recipe = (data.raw.recipe or {})["planetaris-compression-bz-diamond"]
	if recipe and recipe.allow_productivity == true and recipe.maximum_productivity == nil then
		recipe.maximum_productivity = 0
		log("razi-protocol: planetaris-compression-bz-diamond takes no productivity")
	end
end

return loops
