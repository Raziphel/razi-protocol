---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local fix = require("prototypes.balance.Crystalline-Library.uranium_hexafluoride")

local function item(name, amount, extra)
	local entry = {type = "item", name = name, amount = amount}
	for key, value in pairs(extra or {}) do
		entry[key] = value
	end
	return entry
end

local function fluid(name, amount, extra)
	local entry = {type = "fluid", name = name, amount = amount}
	for key, value in pairs(extra or {}) do
		entry[key] = value
	end
	return entry
end

local function recipes()
	return {
		["uranium-fluorination"] = {
			allow_productivity = true,
			ingredients = {item("uranium-ore", 10), fluid("fluorine", 60)},
			results = {fluid("uranium-hexafluoride", 60)},
		},
		["uranium-hexafluoride-centrifuging"] = {
			allow_productivity = true,
			ingredients = {fluid("uranium-hexafluoride", 10)},
			results = {
				item("uranium-235", 1, {shared_probability = {min = 0, max = 0.007}}),
				item("uranium-238", 1, {shared_probability = {min = 0.007, max = 1}}),
			},
		},
		["ei-seperate-uranium"] = {
			energy_required = 8,
			ingredients = {fluid("uranium-hexafluoride", 10)},
			results = {
				item("uranium-235", 1, {shared_probability = {min = 0, max = 0.007}, always_fresh = true}),
				item("uranium-238", 1, {shared_probability = {min = 0.007, max = 1}, always_fresh = true}),
			},
		},
	}
end

local raw = support.install(recipes())
fix.data_final_fixes()
check(raw.recipe["uranium-fluorination"].maximum_productivity == 0.1,
	"Uranium fluorination is capped at 10% productivity")
check(raw.recipe["uranium-hexafluoride-centrifuging"].maximum_productivity == 0.1,
	"Uranium hexafluoride centrifuging is capped at 10% productivity")
check(raw.recipe["ei-seperate-uranium"].maximum_productivity == 0.1,
	"ESI uranium separation is capped even without allow_productivity")
check(#support.logs == 3, "Each uranium productivity cap is logged once")
fix.data_final_fixes()
check(#support.logs == 3, "The uranium hexafluoride caps are idempotent")

local function unchanged(name, mutate, message)
	local fixture = recipes()
	fixture = {[name] = fixture[name]}
	mutate(fixture[name])
	local expected = fixture[name].maximum_productivity
	local result = support.install(fixture).recipe[name]
	fix.data_final_fixes()
	check(result.maximum_productivity == expected, message)
	check(#support.logs == 0, message .. " and stays silent")
end

unchanged("uranium-fluorination", function(recipe)
	recipe.ingredients[1].amount = 9
end, "A different uranium fluorination amount is left alone")
unchanged("uranium-hexafluoride-centrifuging", function(recipe)
	recipe.results[#recipe.results + 1] = item("stone", 1)
end, "A centrifuging recipe with an extra result is left alone")
unchanged("uranium-hexafluoride-centrifuging", function(recipe)
	recipe.results[1].shared_probability.max = 0.008
end, "A different uranium isotope probability is left alone")
unchanged("uranium-hexafluoride-centrifuging", function(recipe)
	recipe.allow_productivity = false
end, "Uranium hexafluoride centrifuging without productivity is left alone")
unchanged("uranium-fluorination", function(recipe)
	recipe.maximum_productivity = 0.2
end, "An existing productivity cap is preserved")
unchanged("ei-seperate-uranium", function(recipe)
	recipe.results[1].shared_probability.max = 0.008
end, "A different ESI uranium separation form is left alone")
unchanged("ei-seperate-uranium", function(recipe)
	recipe.maximum_productivity = 0.2
end, "An existing ESI uranium separation cap is preserved")
support.install({})
fix.data_final_fixes()
check(#support.logs == 0, "Missing uranium hexafluoride recipes are left alone")

print("test_uf6_caps: ok")
