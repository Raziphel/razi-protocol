local molten_iron = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Ferrum's molten iron gives 30 molten iron and 5 carbon for 10 catalyzed plates and 40 heavy oil. A machine with +50 %
-- makes 7.5 carbon, which pays for the oil through coal and its liquefaction, and the iron comes on top. The recipe
-- has allow_productivity = false, which does not stop the base productivity of a machine
-- (planet-ferrum/prototypes/branch.lua:130-152).
function molten_iron.data_final_fixes()
	local recipe = (data.raw.recipe or {})["ferrum-molten-iron"]
	if recipe and recipe.allow_productivity ~= true and recipe.maximum_productivity == nil and recipe_matches.matches(recipe,
		{ { type = "item", name = "ferrum-catalyzed-iron-plate", amount = 10 }, { type = "fluid", name = "heavy-oil", amount = 40 } },
		{ { type = "fluid", name = "molten-iron", amount = 30 }, { type = "item", name = "carbon", amount = 5 } }) then
		recipe.maximum_productivity = 0
		log("razi-protocol: ferrum-molten-iron takes no productivity")
	end
end

return molten_iron
