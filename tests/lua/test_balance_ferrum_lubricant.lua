---@diagnostic disable: missing-fields
-- Ferrum's lubricant reclamation returns less oil than the lubricant took.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["ferrum-lubricant-reclamation"] = {
			ingredients = { { type = "fluid", name = "lubricant", amount = 100 }, { type = "fluid", name = "water", amount = 50 } },
			results = { { type = "fluid", name = "sulfuric-acid", amount = 10 }, { type = "fluid", name = "heavy-oil", amount = 90 } },
		},
	}
end

support.gate(loops, fixture, function(raw)
	local recipe = raw.recipe["ferrum-lubricant-reclamation"]
	return recipe.maximum_productivity == 0 and recipe.results[1].amount == 10 and recipe.results[2].amount == 60
end)

-- Another amount of oil: the author changed the recipe, it stays.
support.level("normal", "closed")
local recipes = fixture()
recipes["ferrum-lubricant-reclamation"].results[2].amount = 50
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["ferrum-lubricant-reclamation"].results[2].amount == 50
	and raw.recipe["ferrum-lubricant-reclamation"].maximum_productivity == nil, "A changed reclamation is left alone")

print("test_balance_ferrum_lubricant: ok")
