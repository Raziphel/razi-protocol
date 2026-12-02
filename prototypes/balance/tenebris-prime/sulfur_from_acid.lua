local sulfur_from_acid = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Corrundum makes 125 sulfuric acid from one sulfur (corrundum/prototypes/recipe.lua:443-470, 554-575),
-- while Tenebris returns two sulfur per 100 acid (tenebris-prime/prototypes/recipe.lua:275-296).
function sulfur_from_acid.data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["sulfur-from-acid"]
	local ingredients = recipe and recipe.ingredients
	local results = recipe and recipe.results
	if recipe and ingredients and results
		and recipe_matches.matches(recipe, { { type = "fluid", name = "sulfuric-acid", amount = 100 } },
		{ { type = "item", name = "sulfur", amount = 2 } }) then
		ingredients[1].amount = 200
		results[1].amount = 1
		recipe.maximum_productivity = 0
		log("razi-protocol: sulfur-from-acid now takes 200 acid per sulfur and no productivity")
	end
end

return sulfur_from_acid
