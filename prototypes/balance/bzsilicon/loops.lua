local loops = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Both recipes form BZ Silicon's sand, silica, matter, and sand loop
-- (bzsilicon/prototypes/silica-recipe.lua:136-144; bzsilicon/recipes/silica-matter.lua:3-15).
local silica_ingredients = { { type = "item", name = "sand", amount = 1 } }
local silica_results = { { type = "item", name = "silica", amount = 5 } }
local matter_ingredients = { { type = "item", name = "silica", amount = 20 } }
local matter_results = { { type = "fluid", name = "kr-matter", amount = 0.65 } }

function loops.data_final_fixes()
	local recipes = data.raw.recipe or {}
	local silica = recipes["silica-from-sand-maraxsis"]
	local matter = recipes["kr-silica-to-matter"]
	local matter_products = matter and matter.results
	if silica and silica.allow_productivity == true and silica.maximum_productivity == nil
		and recipe_matches.matches(silica, silica_ingredients, silica_results)
		and matter and matter_products and matter.allow_productivity == true and matter.maximum_productivity == nil
		and recipe_matches.matches(matter, matter_ingredients, matter_results) then
		silica.maximum_productivity = 0
		log("razi-protocol: silica-from-sand-maraxsis takes no productivity")
		matter_products[1].amount = 0.45
		log("razi-protocol: kr-silica-to-matter gives 0.45 matter")
	end
end

return loops
