local sulfur_from_acid = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Close the sulfur loop that Corrundum's sulfur-combustion and sulfurous-oxidation recipes leave open
-- (corrundum/prototypes/recipe.lua:443-470, 554-575; tenebris-prime/prototypes/recipe.lua:275-296).
function sulfur_from_acid.data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["sulfur-from-acid"]
	local ingredients = recipe and recipe.ingredients
	local results = recipe and recipe.results
	if recipe and ingredients and results
		and recipe_matches.matches(recipe, { { type = "fluid", name = "sulfuric-acid", amount = 100 } },
		{ { type = "item", name = "sulfur", amount = 2 } })
		and recipe.allow_productivity == false and recipe.maximum_productivity == nil then
		ingredients[1].amount = 200
		results[1].amount = 1
		recipe.maximum_productivity = 0
		log("razi-protocol: sulfur-from-acid now takes 200 acid per sulfur and no productivity")
	end
end

function sulfur_from_acid.close_acid_loop_data_final_fixes()
	local recipes = data.raw.recipe or {}
	local acid = recipes["sulfur-from-acid"]
	local acid_ingredients = acid and acid.ingredients
	local acid_results = acid and acid.results
	local combustion = recipes["sulfur-combustion"]
	if acid and acid_ingredients and acid_results
		and recipe_matches.matches(acid, { { type = "fluid", name = "sulfuric-acid", amount = 200 } },
		{ { type = "item", name = "sulfur", amount = 1 } })
		and acid.allow_productivity == false and acid.maximum_productivity == 0
		and recipe_matches.matches(combustion, { { type = "item", name = "sulfur", amount = 1 } },
			{ { type = "fluid", name = "sulfur-dioxide", amount = 50 } })
		and combustion.allow_productivity == true and combustion.allow_quality == false
		and combustion.maximum_productivity == nil then
		acid_ingredients[1].amount = 400
		log("razi-protocol: sulfur-from-acid now takes 400 acid per sulfur")
		combustion.maximum_productivity = 0
		log("razi-protocol: sulfur-combustion takes no productivity")
	end
end

return sulfur_from_acid
