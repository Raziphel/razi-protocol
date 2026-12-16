---@diagnostic disable: missing-fields
-- The Foliax fluorine barrel pair takes no base productivity only while both source recipes match.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["foliax-fluorine-barrel"] = {
			ingredients = {
				{ type = "item", name = "barrel", amount = 1 },
				{ type = "item", name = "rubber", amount = 1 },
				{ type = "fluid", name = "fluorine", amount = 50 },
			},
			results = { { type = "item", name = "foliax-fluorine-barrel", amount = 1 } },
			allow_productivity = false,
		},
		["foliax-empty-fluorine-barrel"] = {
			ingredients = { { type = "item", name = "foliax-fluorine-barrel", amount = 1 } },
			results = {
				{ type = "fluid", name = "fluorine", amount = 50 },
				{ type = "item", name = "barrel", amount = 1 },
			},
			allow_productivity = false,
		},
	}
end

support.gate(loops, fixture, function(raw)
	return raw.recipe["foliax-fluorine-barrel"].maximum_productivity == 0
		and raw.recipe["foliax-empty-fluorine-barrel"].maximum_productivity == 0
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["foliax-fluorine-barrel"].ingredients[2].amount = 2
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["foliax-fluorine-barrel"].maximum_productivity == nil
	and raw.recipe["foliax-empty-fluorine-barrel"].maximum_productivity == nil,
	"A changed barrel recipe leaves the whole pair uncapped")

print("test_balance_foliax_fluorine_barrels: ok")
