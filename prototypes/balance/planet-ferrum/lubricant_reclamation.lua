local lubricant_reclamation = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- 10 heavy oil make 15 lubricant in an electrochemical plant (+50 %), and Ferrum's reclamation returned 90 heavy oil
-- of 100 lubricant, 135 in the same plant: 100 heavy oil -> 202.5. At 60 without productivity a round returns 90.
-- The missing allow_productivity does not stop the base productivity of a machine
-- (planet-ferrum/prototypes/rare-earth.lua:173-197).
function lubricant_reclamation.data_final_fixes()
	local recipe = (data.raw.recipe or {})["ferrum-lubricant-reclamation"]
	if recipe and recipe.maximum_productivity == nil and recipe_matches.matches(recipe,
		{ { type = "fluid", name = "lubricant", amount = 100 }, { type = "fluid", name = "water", amount = 50 } },
		{ { type = "fluid", name = "sulfuric-acid", amount = 10 }, { type = "fluid", name = "heavy-oil", amount = 90 } }) then
		for _, result in ipairs(recipe.results or {}) do
			if result.name == "heavy-oil" then
				result.amount = 60
			end
		end
		recipe.maximum_productivity = 0
		log("razi-protocol: ferrum-lubricant-reclamation returns 60 heavy oil and takes no productivity")
	end
end

return lubricant_reclamation
