---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local fix = require("prototypes.balance.crushing-industry.crushed_coal")

local function item(name, amount, properties)
	local value = {type = "item", name = name, amount = amount}
	for key, property in pairs(properties or {}) do
		value[key] = property
	end
	return value
end

local function fixture(options)
	options = options or {}
	local results = {
		item("crushed-coal", options.output_amount or 1, {
			extra_count_fraction = options.extra_count_fraction == nil and 0.5 or options.extra_count_fraction,
		}),
		item("coal", 1, {
			independent_probability = options.coal_probability == nil and 0.05 or options.coal_probability,
			ignored_by_productivity = 1,
			ignored_by_stats = 0,
			show_details_in_recipe_tooltip = false,
		}),
	}
	if options.with_stone then
		results[#results + 1] = item("stone", 1, {
			independent_probability = 0.02,
			ignored_by_productivity = 1,
			ignored_by_stats = 0,
			show_details_in_recipe_tooltip = false,
		})
	end
	if options.extra_result then
		results[#results + 1] = item("stone", 1)
	end
	if options.without_byproduct then
		results[2] = nil
	end
	return {
		categories = {"basic-crushing"},
		allow_productivity = options.allow_productivity == nil or options.allow_productivity,
		maximum_productivity = options.maximum_productivity,
		ingredients = {item(options.input_name or "coal", options.input_amount or 1)},
		results = results,
	}
end

local function apply(options)
	local raw = support.install({["crushed-coal"] = fixture(options)})
	fix.data_final_fixes()
	return raw.recipe["crushed-coal"]
end

local recipe = apply()
check(recipe.maximum_productivity == 0.15, "The Crushing Industry coal recipe takes at most 15% productivity")
check(#support.logs == 1 and support.logs[1]:find("crushed%-coal maximum_productivity = 0.15"),
	"The Crushing Industry coal cap is logged")
fix.data_final_fixes()
check(#support.logs == 1, "The Crushing Industry coal cap is idempotent")

recipe = apply({with_stone = true})
check(recipe.maximum_productivity == 0.15, "The Crushing Industry coal recipe is capped with its stone byproduct")

local function unchanged(options, label)
	local expected = options.maximum_productivity
	local unchanged_recipe = apply(options)
	check(unchanged_recipe.maximum_productivity == expected, label)
	check(#support.logs == 0, label .. " and stays silent")
end

unchanged({without_byproduct = true}, "A Crushing Industry coal recipe without its coal byproduct is left alone")
unchanged({input_name = "stone"}, "A different Crushing Industry coal input is left alone")
unchanged({input_amount = 2}, "A different Crushing Industry coal input amount is left alone")
unchanged({output_amount = 2}, "A different Crushing Industry coal output amount is left alone")
unchanged({extra_count_fraction = 0.4}, "A different Crushing Industry coal fraction is left alone")
unchanged({coal_probability = 0.1}, "A different Crushing Industry coal byproduct probability is left alone")
unchanged({extra_result = true}, "A Crushing Industry coal recipe with an extra result is left alone")
unchanged({allow_productivity = false}, "A Crushing Industry coal recipe without productivity is left alone")
unchanged({maximum_productivity = 0.1}, "An existing Crushing Industry coal cap is preserved")

print("test_crushed_coal_caps: ok")
