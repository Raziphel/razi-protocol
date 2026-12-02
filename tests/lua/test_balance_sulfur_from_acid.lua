---@diagnostic disable: missing-fields
-- Tenebris' sulfur-from-acid loop closes only while the source recipe still has its audited inputs and output.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["sulfur-from-acid"] = {
			ingredients = { { type = "fluid", name = "sulfuric-acid", amount = 100 } },
			results = { { type = "item", name = "sulfur", amount = 2 } },
			allow_productivity = false,
		},
	}
end

support.gate(loops, fixture, function(raw)
	local recipe = raw.recipe["sulfur-from-acid"]
	return recipe.ingredients[1].amount == 200 and recipe.results[1].amount == 1
		and recipe.maximum_productivity == 0
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["sulfur-from-acid"].results[1].amount = 3
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["sulfur-from-acid"].ingredients[1].amount == 100
	and raw.recipe["sulfur-from-acid"].results[1].amount == 3
	and raw.recipe["sulfur-from-acid"].maximum_productivity == nil,
	"A changed sulfur output leaves Tenebris' recipe alone")

print("test_balance_sulfur_from_acid: ok")
