local sulfur_from_acid = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Shchierbin makes 100 sulfur dioxide from 1 sulfur; chemistry-plant base productivity adds 50%, enough to feed
-- sulfurous-oxidation back into acid on Closed (shchierbin/prototypes/recipe.lua:258-281).
function sulfur_from_acid.sulfur_dioxide_data_final_fixes()
	local recipe = (data.raw.recipe or {})["sulfur-dioxide-from-sulfur"]
	if recipe and recipe.allow_productivity ~= true and recipe.maximum_productivity == nil
		and recipe_matches.matches(recipe, { { type = "item", name = "sulfur", amount = 1 } },
			{ { type = "fluid", name = "sulfur-dioxide", amount = 100 } }) then
		recipe.maximum_productivity = 0
		log("razi-protocol: sulfur-dioxide-from-sulfur takes no productivity")
	end
end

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

	-- Corrundum's hydrogen sulfide combustion uses a +50 % electrochemical plant despite disallowing recipe productivity
	-- (corrundum/prototypes/recipe.lua:590-622).
	local hydrogen_sulfide_combustion = recipes["hydrogen-sulfide-combustion"]
	if hydrogen_sulfide_combustion and hydrogen_sulfide_combustion.allow_productivity == false
		and hydrogen_sulfide_combustion.maximum_productivity == 1
		and recipe_matches.matches(hydrogen_sulfide_combustion,
			{ { type = "fluid", name = "hydrogen-sulfide", amount = 100 } },
			{ { type = "fluid", name = "sulfur-dioxide", amount = 200 },
				{ type = "fluid", name = "water", amount = 200 } }) then
		hydrogen_sulfide_combustion.maximum_productivity = 0
		log("razi-protocol: hydrogen-sulfide-combustion takes no productivity")
	end
end

function sulfur_from_acid.strict_data_final_fixes()
	local acid = data.raw.recipe and data.raw.recipe["sulfur-from-acid"]
	local ingredients = acid and acid.ingredients
	local results = acid and acid.results
	if acid and ingredients and results
		and recipe_matches.matches(acid, { { type = "fluid", name = "sulfuric-acid", amount = 400 } },
			{ { type = "item", name = "sulfur", amount = 1 } })
		and acid.allow_productivity == false and acid.maximum_productivity == 0 then
		ingredients[1].amount = 750
		log("razi-protocol: sulfur-from-acid now takes 750 acid per sulfur")
	end
end

return sulfur_from_acid
