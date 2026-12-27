---@diagnostic disable: missing-fields
-- BZ Silicon cuts the yield of its Krastorio 2 silica recipe from 3 to 1 together with its stone recipe.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local silica_yield = require("prototypes.fixes.bzsilicon.silica_yield")

local function item(name, amount)
	return { type = "item", name = name, amount = amount }
end

local function fixture()
	return {
		silica = { ingredients = { item("kr-quartz", 1) }, results = { item("silica", 1) } },
		["silica-recycling"] = {
			ingredients = { item("silica", 1) },
			results = { { type = "item", name = "kr-quartz", amount = 0, extra_count_fraction = 0.25 } },
		},
	}
end

local raw = support.install(fixture())
silica_yield.data_final_fixes()
check(raw.recipe.silica.results[1].amount == 3, "One quartz gives three silica")
check(raw.recipe["silica-recycling"].results[1].extra_count_fraction * 3 == 0.25,
	"Three recycled silica return a quarter of the quartz they are made of")
check(#support.logs == 2, "Both changes are logged")

silica_yield.data_final_fixes()
check(raw.recipe.silica.results[1].amount == 3 and #support.logs == 2, "The second pass changes nothing")

local function untouched(change, message)
	local recipes = fixture()
	change(recipes)
	local installed = support.install(recipes)
	local before = support.copy(installed.recipe)
	silica_yield.data_final_fixes()
	check(support.same(installed.recipe, before) and #support.logs == 0, message)
end

untouched(function(recipes) recipes.silica.ingredients = { item("kr-sand", 1) } end,
	"The stone recipe keeps the yield BZ gives it")
untouched(function(recipes) recipes.silica.results[1].amount = 3 end, "An uncut recipe stays")
untouched(function(recipes) recipes.silica = nil end, "Nothing happens without BZ Silicon")

local other_return = fixture()
other_return["silica-recycling"].results[1].name = "kr-sand"
raw = support.install(other_return)
silica_yield.data_final_fixes()
check(raw.recipe["silica-recycling"].results[1].extra_count_fraction == 0.25, "Recycling into another item stays")

local own_recycling = fixture()
own_recycling["silica-recycling"].results = { item("silica", 1) }
raw = support.install(own_recycling)
silica_yield.data_final_fixes()
check(raw.recipe.silica.results[1].amount == 3 and raw.recipe["silica-recycling"].results[1].name == "silica",
	"A recycling recipe of another form stays")

print("test_bzsilicon_silica_yield: ok")
