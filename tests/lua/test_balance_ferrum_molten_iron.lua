---@diagnostic disable: missing-fields
-- Molten iron from catalyzed plates takes no productivity.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["ferrum-molten-iron"] = {
			ingredients = { { type = "item", name = "ferrum-catalyzed-iron-plate", amount = 10 }, { type = "fluid", name = "heavy-oil", amount = 40 } },
			results = { { type = "fluid", name = "molten-iron", amount = 30 }, { type = "item", name = "carbon", amount = 5 } },
			allow_productivity = false,
		},
	}
end

support.gate(loops, fixture, function(raw)
	local recipe = raw.recipe["ferrum-molten-iron"]
	return recipe.maximum_productivity == 0 and recipe.results[1].amount == 30 and recipe.results[2].amount == 5
end)

-- A recipe the author opened to productivity stays.
support.level("normal", "closed")
local recipes = fixture()
recipes["ferrum-molten-iron"].allow_productivity = true
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["ferrum-molten-iron"].maximum_productivity == nil, "An opened recipe is left alone")

print("test_balance_ferrum_molten_iron: ok")
