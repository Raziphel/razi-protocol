---@diagnostic disable: missing-fields
-- BZ Zirconium's reciprocal stone and zircon sorting recipes lose productivity on closed resource loops.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["sort-stone-zircon"] = {
			ingredients = { { type = "item", name = "stone", amount = 2 } },
			results = {
				{ type = "item", name = "zircon", amount = 1 },
				{ type = "item", name = "stone", amount = 1, independent_probability = 0.5 },
			},
		},
		["sort-zircon-stone"] = {
			ingredients = { { type = "item", name = "zircon", amount = 2 } },
			results = {
				{ type = "item", name = "stone", amount = 1 },
				{ type = "item", name = "zircon", amount = 1, independent_probability = 0.5 },
			},
		},
	}
end

support.gate(loops, fixture, function(raw)
	return raw.recipe["sort-stone-zircon"].maximum_productivity == 0
		and raw.recipe["sort-zircon-stone"].maximum_productivity == 0
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["sort-stone-zircon"].results[2].independent_probability = 0.4
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["sort-stone-zircon"].maximum_productivity == nil
	and raw.recipe["sort-zircon-stone"].maximum_productivity == 0,
	"A changed zircon sorting recipe stays untouched while the matching partner is capped")

print("test_bzzirconium_loops: ok")
