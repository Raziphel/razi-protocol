local solid_fuel_liquefaction = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Secretas' recipe returns 120 heavy oil after 50 is returned as catalyst, leaving 70 extra from 5 solid fuel
-- (secretas/prototypes/recipe.lua:358-384). Arig cracks 40 heavy oil into 30 light oil and 20 petroleum gas
-- (planetaris-arig/prototypes/recipe.lua:402), so at 75 the round there still paid at the base productivity: 100 solid
-- fuel -> 112.5. At 70 it returns 90.
local ingredients = {
	{ type = "item", name = "solid-fuel", amount = 5 },
	{ type = "fluid", name = "heavy-oil", amount = 50 },
	{ type = "fluid", name = "steam", amount = 250 },
}

function solid_fuel_liquefaction.data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["solid-fuel-liquefaction"]
	local results = recipe and recipe.results
	if recipe and results and recipe_matches.matches(recipe, ingredients,
		{ { type = "fluid", name = "heavy-oil", amount = 120 } }) then
		results[1].amount = 70
		recipe.maximum_productivity = 0
		log("razi-protocol: solid-fuel-liquefaction returns 70 heavy oil and takes no productivity")
	end
end

function solid_fuel_liquefaction.strict_data_final_fixes()
	local recipe = data.raw.recipe and data.raw.recipe["solid-fuel-liquefaction"]
	local results = recipe and recipe.results
	if recipe and results and recipe.maximum_productivity == 0 and recipe.allow_productivity == true
		and recipe_matches.matches(recipe, ingredients, { { type = "fluid", name = "heavy-oil", amount = 70 } }) then
		results[1].amount = 60
		log("razi-protocol: strict solid-fuel-liquefaction returns 60 heavy oil")
	end
end

return solid_fuel_liquefaction
