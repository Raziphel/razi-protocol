local lava_from_stone = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Skewer's surface condition is commented out and its recipe spends 5 lava for 50 stone; Athos returns 10 lava per
-- stone (skewer_shattered_planet/prototypes/recipes.lua:631-650, PlanetAthos/prototypes/stone-melting.lua:5-17).
-- Linox also extracts 50 stone from 500 lava and calcite (linox/prototypes/recipe/stone-extraction.lua:6-19).
local ske_ingredients = {
	{ type = "fluid", name = "water", amount = 25 },
	{ type = "fluid", name = "lava", amount = 5 },
}
local stone_result = { { type = "item", name = "stone", amount = 50 } }

local function cap(recipe, name)
	if recipe.maximum_productivity ~= 0 then
		recipe.maximum_productivity = 0
		log("razi-protocol: " .. name .. " takes no productivity")
	end
end

function lava_from_stone.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local ske_stone = recipes.ske_stone
	local ingredients = ske_stone and ske_stone.ingredients
	local lava
	for _, ingredient in ipairs(ingredients or {}) do
		if (ingredient.type or "item") == "fluid" and ingredient.name == "lava" then
			lava = ingredient
			break
		end
	end
	if ske_stone and ingredients and lava
		and recipe_matches.matches(ske_stone, ske_ingredients, stone_result) then
		lava.amount = 500
		cap(ske_stone, "ske_stone")
		log("razi-protocol: ske_stone takes 500 lava for 50 stone")
	end

	local athos = recipes["lava-from-stone"]
	if recipe_matches.matches(athos, { { type = "item", name = "stone", amount = 1 } },
		{ { type = "fluid", name = "lava", amount = 10 } }) then
		cap(athos, "lava-from-stone")
	end

	local linox = recipes["linox-recipe_stone-extraction"]
	if recipe_matches.matches(linox, {
		{ type = "fluid", name = "lava", amount = 500 },
		{ type = "item", name = "calcite", amount = 1 },
	}, stone_result) then
		cap(linox, "linox-recipe_stone-extraction")
	end
end

function lava_from_stone.strict_data_final_fixes()
	local recipes = data.raw.recipe or {}
	local ske_stone = recipes.ske_stone
	if recipe_matches.matches(ske_stone, {
		{ type = "fluid", name = "water", amount = 25 },
		{ type = "fluid", name = "lava", amount = 500 },
	}, stone_result) and ske_stone.maximum_productivity == 0 and ske_stone.allow_quality == nil then
		ske_stone.allow_quality = false
		log("razi-protocol: ske_stone does not accept quality")
	end
end

return lava_from_stone
