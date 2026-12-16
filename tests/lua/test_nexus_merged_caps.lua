---@diagnostic disable: missing-fields
-- Nexus graphite and platinum loops are closed on Strict, including recipes with no allow_productivity field.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		diamond = {
			ingredients = {
				{ type = "fluid", name = "high-energetic-photonen-fluid", amount = 2000 },
				{ type = "item", name = "graphite", amount = 10 },
			},
			results = { { type = "item", name = "diamond", amount = 1 } },
			allow_productivity = true,
		},
		["molten-platin"] = {
			ingredients = {
				{ type = "item", name = "platinum-ore", amount = 20 },
				{ type = "item", name = "calcite", amount = 1 },
			},
			results = { { type = "fluid", name = "molten-platin", amount = 50 } },
			-- Nexus leaves allow_productivity unset; machine base productivity still applies.
		},
		["platin-plate"] = {
			ingredients = { { type = "fluid", name = "molten-platin", amount = 10 } },
			results = { { type = "item", name = "platinum-plate", amount = 1 } },
			allow_productivity = true,
		},
		["diamond-recycling"] = {
			ingredients = { { type = "item", name = "diamond", amount = 1 } },
			results = { { type = "item", name = "graphite", amount = 2, extra_count_fraction = 0.5 } },
		},
	}
end

local function capped(raw)
	local recipes = raw.recipe
	return recipes.diamond.ingredients[2].amount == 20 and recipes.diamond.maximum_productivity == 0
		and recipes["molten-platin"].maximum_productivity == 0.9
		and recipes["platin-plate"].maximum_productivity == 0.9
		and #recipes["diamond-recycling"].results == 1
		and recipes["diamond-recycling"].results[1].type == "item"
		and recipes["diamond-recycling"].results[1].name == "diamond"
		and recipes["diamond-recycling"].results[1].amount == 1
		and recipes["diamond-recycling"].results[1].independent_probability == 0.25
		and recipes["diamond-recycling"].results[1].extra_count_fraction == nil
end

support.gate(loops, fixture, capped, "strict")

support.level("hard", "strict")
local recipes = fixture()
recipes.diamond.ingredients[2].amount = 9
recipes["molten-platin"].maximum_productivity = 0.5
recipes["platin-plate"].ingredients[1].amount = 11
recipes["diamond-recycling"].results[1].amount = 3
local raw = support.install(recipes)
local before = support.copy(raw)
loops.data_final_fixes()
check(support.same(raw, before), "A changed form, an existing cap, or disabled productivity is left untouched")

support.level("hard", "strict")
recipes = fixture()
recipes["molten-platin"].allow_productivity = false
recipes["platin-plate"].allow_productivity = nil
raw = support.install(recipes)
loops.data_final_fixes()
check(capped(raw), "Matching recipes are capped without checking allow_productivity")

check(support.logged("diamond maximum_productivity = 0") == 1, "the diamond cap should be logged")
check(support.logged("molten-platin maximum_productivity = 0.9") == 1, "the molten platinum cap should be logged")
check(support.logged("platin-plate maximum_productivity = 0.9") == 1, "the platinum plate cap should be logged")

support.level("hard", "strict")
recipes = fixture()
recipes["diamond-recycling"].results[1].amount = 3
raw = support.install(recipes)
local recycling_before = support.copy(raw.recipe["diamond-recycling"])
loops.data_final_fixes()
check(support.same(raw.recipe["diamond-recycling"], recycling_before),
	"A diamond-recycling recipe with another result form stays unchanged")

print("test_nexus_merged_caps: ok")
