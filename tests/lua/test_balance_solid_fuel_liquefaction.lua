---@diagnostic disable: missing-fields
-- Secretas' liquefaction stays available but gives no productivity on closed resource loops.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["solid-fuel-liquefaction"] = {
			ingredients = {
				{ type = "item", name = "solid-fuel", amount = 5 },
				{ type = "fluid", name = "heavy-oil", amount = 50, ignored_by_stats = 50 },
				{ type = "fluid", name = "steam", amount = 250 },
			},
			results = {
				{ type = "fluid", name = "heavy-oil", amount = 120, ignored_by_stats = 50, ignored_by_productivity = 50 },
			},
			allow_productivity = true,
		},
	}
end

support.gate(loops, fixture, function(raw)
	local recipe = raw.recipe["solid-fuel-liquefaction"]
	return recipe.results[1].amount == 75 and recipe.maximum_productivity == 0
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["solid-fuel-liquefaction"].results[1].amount = 119
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["solid-fuel-liquefaction"].results[1].amount == 119
	and raw.recipe["solid-fuel-liquefaction"].maximum_productivity == nil,
	"A changed Secretas output leaves its recipe alone")

print("test_balance_solid_fuel_liquefaction: ok")
