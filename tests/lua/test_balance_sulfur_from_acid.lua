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
		["sulfur-combustion"] = {
			ingredients = { { type = "item", name = "sulfur", amount = 1 } },
			results = { { type = "fluid", name = "sulfur-dioxide", amount = 50 } },
			allow_productivity = true,
			allow_quality = false,
		},
		["hydrogen-sulfide-combustion"] = {
			ingredients = { { type = "fluid", name = "hydrogen-sulfide", amount = 100 } },
			results = {
				{ type = "fluid", name = "sulfur-dioxide", amount = 200 },
				{ type = "fluid", name = "water", amount = 200 },
			},
			allow_productivity = false,
			maximum_productivity = 1,
		},
	}
end

support.gate(loops, fixture, function(raw)
	local recipe = raw.recipe["sulfur-from-acid"]
	local combustion = raw.recipe["sulfur-combustion"]
	local hydrogen_sulfide_combustion = raw.recipe["hydrogen-sulfide-combustion"]
	local acid_amount = recipe.ingredients[1].amount
	return (acid_amount == 400 or acid_amount == 750) and recipe.results[1].amount == 1
		and recipe.maximum_productivity == 0 and combustion.maximum_productivity == 0
		and hydrogen_sulfide_combustion.maximum_productivity == 0
end)

support.level("normal", "strict")
local recipes = fixture()
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["sulfur-from-acid"].ingredients[1].amount == 750
	and raw.recipe["sulfur-from-acid"].maximum_productivity == 0
	and raw.recipe["hydrogen-sulfide-combustion"].maximum_productivity == 0,
	"Strict makes Tenebris sulfur take 750 acid after closing both sulfur loops")

support.level("normal", "closed")
recipes = fixture()
recipes["hydrogen-sulfide-combustion"].results[2].amount = 199
raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["hydrogen-sulfide-combustion"].maximum_productivity == 1
	and raw.recipe["hydrogen-sulfide-combustion"].results[2].amount == 199,
	"A changed hydrogen sulfide combustion recipe keeps its source productivity cap")

support.level("normal", "closed")
recipes = fixture()
raw = support.install(recipes)
loops.data_final_fixes()
raw.recipe["sulfur-from-acid"].ingredients[1].amount = 401
support.level("normal", "strict")
loops.data_final_fixes()
check(raw.recipe["sulfur-from-acid"].ingredients[1].amount == 401,
	"A changed closed Tenebris recipe keeps its acid amount on Strict")

support.level("normal", "closed")
recipes = fixture()
recipes["sulfur-from-acid"].results[1].amount = 3
raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["sulfur-from-acid"].ingredients[1].amount == 100
	and raw.recipe["sulfur-from-acid"].results[1].amount == 3
	and raw.recipe["sulfur-from-acid"].maximum_productivity == nil
	and raw.recipe["sulfur-combustion"].maximum_productivity == nil,
	"A changed sulfur output leaves Tenebris' recipe alone")

support.level("normal", "closed")
recipes = fixture()
recipes["sulfur-combustion"].results[1].amount = 49
raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["sulfur-from-acid"].ingredients[1].amount == 200
	and raw.recipe["sulfur-from-acid"].maximum_productivity == 0
	and raw.recipe["sulfur-combustion"].results[1].amount == 49
	and raw.recipe["sulfur-combustion"].maximum_productivity == nil,
	"A changed Corrundum output leaves both recipes at the previous Razi balance")

local sulfur = require("prototypes.balance.tenebris-prime.sulfur_from_acid")

raw = support.install({["sulfur-dioxide-from-sulfur"] = {
	ingredients = {{type = "item", name = "sulfur", amount = 1}},
	results = {{type = "fluid", name = "sulfur-dioxide", amount = 100}},
	allow_productivity = false,
	maximum_productivity = 1,
}})
before = support.copy(raw)
sulfur.sulfur_dioxide_data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"A sulfur dioxide recipe with an existing productivity cap stays unchanged")

recipes = fixture()
recipes["sulfur-from-acid"].allow_productivity = true
raw = support.install(recipes)
local before = support.copy(raw)
sulfur.data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"A source acid recipe that allows productivity stays unchanged")

---@param acid_amount integer
local function changed_fixture(acid_amount)
	local changed = fixture()
	local acid = changed["sulfur-from-acid"]
	acid.ingredients[1].amount = acid_amount
	acid.results[1].amount = 1
	acid.maximum_productivity = 0
	return changed
end

for _, name in ipairs({ "sulfur-from-acid", "sulfur-combustion" }) do
	recipes = changed_fixture(200)
	recipes[name].allow_productivity = name == "sulfur-from-acid"
	recipes["hydrogen-sulfide-combustion"] = nil
	raw = support.install(recipes)
	before = support.copy(raw)
	sulfur.close_acid_loop_data_final_fixes()
	check(support.same(raw, before) and #support.logs == 0,
		"The acid loop stays as it is with another productivity permission on " .. name)
end

recipes = fixture()
recipes["hydrogen-sulfide-combustion"].allow_productivity = true
raw = support.install(recipes)
before = support.copy(raw)
sulfur.close_acid_loop_data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"A hydrogen sulfide combustion that allows productivity keeps its cap")

recipes = changed_fixture(400)
recipes["sulfur-from-acid"].allow_productivity = true
raw = support.install(recipes)
before = support.copy(raw)
sulfur.strict_data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"Strict keeps the acid amount of a recipe that allows productivity")

print("test_balance_sulfur_from_acid: ok")
