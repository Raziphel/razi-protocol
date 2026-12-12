---@diagnostic disable: missing-fields
-- BZ Zirconium sorting must fit the single input slot of a recycler without changing expected output per second.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")
local sorting = require("prototypes.compatibility.bzzirconium.sorting_single_input")

local function fixture()
	return {
		["sort-stone-zircon"] = {
			energy_required = 1,
			ingredients = { { type = "item", name = "stone", amount = 2 } },
			results = {
				{ type = "item", name = "zircon", amount = 1 },
				{ type = "item", name = "stone", amount = 1, independent_probability = 0.5 },
			},
		},
		["sort-zircon-stone"] = {
			energy_required = 1,
			ingredients = { { type = "item", name = "zircon", amount = 2 } },
			results = {
				{ type = "item", name = "stone", amount = 1 },
				{ type = "item", name = "zircon", amount = 1, independent_probability = 0.5 },
			},
		},
	}
end

local function check_single_input_recipe(recipe, ingredient, primary, secondary)
	check(recipe.ingredients[1].name == ingredient and recipe.ingredients[1].amount == 1,
		ingredient .. " sorting takes one input item")
	check(recipe.results[1].name == primary and recipe.results[1].amount == 1
		and recipe.results[1].independent_probability == 0.5,
		primary .. " is produced with a 0.5 independent probability")
	check(recipe.results[2].name == secondary and recipe.results[2].amount == 1
		and recipe.results[2].independent_probability == 0.25,
		secondary .. " is produced with a 0.25 independent probability")
	check(recipe.energy_required == 0.5, ingredient .. " sorting runs in half a second")
end

support.level("normal", "closed")
local raw = support.install(fixture())
loops.data_final_fixes()
sorting.data_final_fixes()

check_single_input_recipe(raw.recipe["sort-stone-zircon"], "stone", "zircon", "stone")
check_single_input_recipe(raw.recipe["sort-zircon-stone"], "zircon", "stone", "zircon")
check(raw.recipe["sort-stone-zircon"].maximum_productivity == 0
	and raw.recipe["sort-zircon-stone"].maximum_productivity == 0,
	"The single-input fix preserves the productivity caps from resource_loops")
check(raw.recipe["sort-stone-zircon"].results[2].ignored_by_productivity == 1
	and raw.recipe["sort-zircon-stone"].results[2].ignored_by_productivity == 1,
	"The single-input fix preserves the catalyst markers from resource_loops")
check(support.logged("sort-stone-zircon now uses one input item") == 1
	and support.logged("sort-zircon-stone now uses one input item") == 1,
	"Each changed recipe is logged")

support.level("easy", "open")
local changed = fixture()
changed["sort-stone-zircon"].ingredients[1].amount = 3
raw = support.install(changed)
local before = support.copy(raw.recipe["sort-stone-zircon"])
loops.data_final_fixes()
sorting.data_final_fixes()
check(support.same(raw.recipe["sort-stone-zircon"], before),
	"A changed foreign recipe stays untouched")
check_single_input_recipe(raw.recipe["sort-zircon-stone"], "zircon", "stone", "zircon")
check(raw.recipe["sort-zircon-stone"].maximum_productivity == nil,
	"Sorting is corrected even when resource loops are open")

print("test_bzzirconium_sorting: ok")
