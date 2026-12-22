local loops = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Skewer's ske_californium_251 has productivity off, which does not stop the base productivity of a machine. A craft of
-- ske_hec_251 at +50 % (centrifuge-mk2) costs 2.67 californium-251, and its reprocessing returns 16 tiny clumps, which
-- pack into 2.8 at +75 % (planetaris-bioassembler)
-- (skewer_shattered_planet/prototypes/recipes.lua:3535-3554, 4678-4706, 4728-4751).
function loops.data_final_fixes()
	local recipe = (data.raw.recipe or {})["ske_californium_251"]
	if recipe and recipe.allow_productivity ~= true and recipe.maximum_productivity == nil
		and recipe_matches.matches(recipe, { { type = "item", name = "ske_californium_251_tiny", amount = 10 } },
			{ { type = "item", name = "ske_californium_251", amount = 1 } }) then
		recipe.maximum_productivity = 0
		log("razi-protocol: ske_californium_251 takes no productivity")
	end
end

-- ske_hec_251_oxide turns a cell into an oxide cell that decays or burns into the same ske_hec_251_decayed, so its
-- productivity multiplies a round: 4 californium-251 make a cell, and its reprocessing returns 16 tiny clumps, which
-- pack into 1.6 without productivity. At +90 % on ske_hec_251 and +60 % on the oxide a round returns more
-- californium-251 than it takes. kr-oxygen is Skewer's oxygen under its K2SO name
-- (skewer_shattered_planet/prototypes/recipes.lua:4678-4751, 5624-5652).
function loops.strict_data_final_fixes()
	local recipe = (data.raw.recipe or {})["ske_hec_251_oxide"]
	if recipe and recipe.allow_productivity == true and recipe.maximum_productivity == nil
		and recipe_matches.matches(recipe, { { type = "item", name = "ske_hec_251", amount = 1 },
			{ type = "fluid", name = "kr-oxygen", amount = 400 } },
			{ { type = "item", name = "ske_hec_251_oxide", amount = 1 } }) then
		recipe.maximum_productivity = 0
		log("razi-protocol: ske_hec_251_oxide takes no productivity")
	end
end

return loops
