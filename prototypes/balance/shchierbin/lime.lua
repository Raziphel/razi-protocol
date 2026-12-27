local lime = {}
local recipe_matches = require("prototypes.balance.common.recipe_matches")

-- Quicklime and water make slaked lime, slaked lime makes calcium and the water back, and calcium spoils to quicklime.
-- With +50 % of the electrochemical plant on both recipes 100 quicklime return as 225. Both have
-- allow_productivity = false, which does not stop the base productivity of a machine (shchierbin/prototypes/recipe.lua:27).
local recipes = {
	["slaked-lime"] = {
		ingredients = { { type = "item", name = "quicklime", amount = 1 }, { type = "fluid", name = "water", amount = 10 } },
		results = { { type = "item", name = "slaked-lime", amount = 1 } },
	},
	["calcium"] = {
		ingredients = { { type = "item", name = "slaked-lime", amount = 1 } },
		results = { { type = "item", name = "calcium", amount = 1 }, { type = "fluid", name = "water", amount = 10 } },
	},
}

function lime.data_final_fixes()
	for _, name in ipairs({ "slaked-lime", "calcium" }) do
		local recipe = (data.raw.recipe or {})[name]
		if recipe and recipe.allow_productivity ~= true and recipe.maximum_productivity == nil
			and recipe_matches.matches(recipe, recipes[name].ingredients, recipes[name].results) then
			recipe.maximum_productivity = 0
			log("razi-protocol: " .. name .. " takes no productivity")
		end
	end
end

return lime
