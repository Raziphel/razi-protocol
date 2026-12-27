---@diagnostic disable: missing-fields
-- Slaked lime and calcium take no productivity: calcium spoils back to quicklime.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["slaked-lime"] = {
			ingredients = { { type = "item", name = "quicklime", amount = 1 }, { type = "fluid", name = "water", amount = 10 } },
			results = { { type = "item", name = "slaked-lime", amount = 1 } },
			allow_productivity = false,
		},
		["calcium"] = {
			ingredients = { { type = "item", name = "slaked-lime", amount = 1 } },
			results = { { type = "item", name = "calcium", amount = 1 }, { type = "fluid", name = "water", amount = 10 } },
			allow_productivity = false,
		},
	}
end

support.gate(loops, fixture, function(raw)
	return raw.recipe["slaked-lime"].maximum_productivity == 0 and raw.recipe["calcium"].maximum_productivity == 0
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["calcium"].results[1].amount = 2
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["calcium"].maximum_productivity == nil and raw.recipe["slaked-lime"].maximum_productivity == 0,
	"A changed calcium recipe is left alone")

print("test_balance_lime: ok")
