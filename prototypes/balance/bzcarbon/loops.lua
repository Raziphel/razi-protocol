local loops = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- BZ Carbon's space-age synthetic diamond recipe returns a quarter of its graphite in processing
-- (bzcarbon/carbon-recipe.lua:189-216).
local ingredients = { { type = "item", name = "graphite", amount = 20 } }
local results = { { type = "item", name = "diamond", amount = 1 } }

function loops.data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["synthetic-diamond"]
	if recipe and recipe.allow_productivity == true and recipe.maximum_productivity == nil
		and recipe_matches.matches(recipe, ingredients, results) then
		recipe.maximum_productivity = 0
		log("razi-protocol: synthetic-diamond takes no productivity")
	end
end

return loops
