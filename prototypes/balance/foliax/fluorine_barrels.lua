local fluorine_barrels = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Foliax' fill and drain recipes share advanced-crafting and each return one barrel with 50 fluorine, but the fill
-- also costs rubber (foliax/prototypes/recipe.lua:36-92). The assembler has +10 % base productivity
-- (foliax/prototypes/entity.lua:1209), which still applies when allow_productivity is false.
local filled_ingredients = {
	{ type = "item", name = "barrel", amount = 1 },
	{ type = "item", name = "rubber", amount = 1 },
	{ type = "fluid", name = "fluorine", amount = 50 },
}
local filled_results = { { type = "item", name = "foliax-fluorine-barrel", amount = 1 } }
local empty_ingredients = { { type = "item", name = "foliax-fluorine-barrel", amount = 1 } }
local empty_results = {
	{ type = "fluid", name = "fluorine", amount = 50 },
	{ type = "item", name = "barrel", amount = 1 },
}

local function cap(recipe, name)
	if recipe.maximum_productivity ~= 0 then
		recipe.maximum_productivity = 0
		log("razi-protocol: " .. name .. " takes no productivity")
	end
end

function fluorine_barrels.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local filled = recipes["foliax-fluorine-barrel"]
	local empty = recipes["foliax-empty-fluorine-barrel"]
	if recipe_matches.matches(filled, filled_ingredients, filled_results)
		and recipe_matches.matches(empty, empty_ingredients, empty_results) then
		cap(filled, "foliax-fluorine-barrel")
		cap(empty, "foliax-empty-fluorine-barrel")
	end
end

return fluorine_barrels
