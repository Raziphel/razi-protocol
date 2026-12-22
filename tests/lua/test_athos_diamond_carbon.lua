---@diagnostic disable: missing-fields
-- Athos's diamond recipes close the carbon loop only while a BZ graphite-to-diamond route is present.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture(route)
	local recipes = {
		["carbon-from-diamond"] = {
			ingredients = { { type = "item", name = "diamond", amount = 1 } },
			results = { { type = "item", name = "carbon", amount = 20 } },
		},
		["carbon-from-diamond-inefficient"] = {
			ingredients = { { type = "item", name = "diamond", amount = 1 } },
			results = {
				{ type = "item", name = "carbon", amount = 5 },
				{ type = "item", name = "diamond", amount = 1, independent_probability = 0.6, ignored_by_productivity = 1 },
			},
		},
	}
	if route == "arig" then
		recipes["planetaris-compression-bz-diamond"] = {}
	elseif route == "bzcarbon" then
		recipes["synthetic-diamond"] = {}
	elseif route == "nexus" then
		recipes.diamond = { ingredients = {
			{ type = "fluid", name = "high-energetic-photonen-fluid", amount = 2000 },
			{ type = "item", name = "graphite", amount = 10 },
		} }
	end
	return recipes
end

local function closed(raw)
	local carbon = raw.recipe["carbon-from-diamond"]
	local inefficient = raw.recipe["carbon-from-diamond-inefficient"]
	return carbon.results[1].amount == 5 and inefficient.results[1].amount == 2
		and inefficient.results[2].independent_probability == 0.5
		and inefficient.results[2].ignored_by_productivity == 1
end

support.gate(loops, function() return fixture("arig") end, closed)

support.level("normal", "closed")
local recipes = fixture("bzcarbon")
local raw = support.install(recipes)
loops.data_final_fixes()
check(closed(raw), "The synthetic-diamond route also activates the Athos carbon balance")

recipes = fixture("nexus")
raw = support.install(recipes)
loops.data_final_fixes()
check(closed(raw), "The Nexus graphite-to-diamond route also activates the Athos carbon balance")

recipes = fixture()
raw = support.install(recipes)
local before = support.copy(raw)
loops.data_final_fixes()
check(support.same(raw, before), "Without either BZ diamond recipe, Athos recipes stay unchanged")

recipes = fixture("nexus")
recipes.diamond.ingredients[2].name = "carbon"
raw = support.install(recipes)
before = support.copy(raw)
loops.data_final_fixes()
check(support.same(raw, before), "A Nexus diamond recipe that does not use graphite leaves Athos unchanged")

recipes = fixture("arig")
recipes["carbon-from-diamond"].results[1].amount = 10
raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["carbon-from-diamond"].results[1].amount == 10,
	"A carbon-from-diamond recipe with a different yield stays unchanged")

recipes = fixture("arig")
recipes["carbon-from-diamond-inefficient"].results[2].independent_probability = 0.7
raw = support.install(recipes)
loops.data_final_fixes()
local inefficient = raw.recipe["carbon-from-diamond-inefficient"]
check(inefficient.results[1].amount == 5 and inefficient.results[2].independent_probability == 0.7,
	"An inefficient recipe with a different diamond probability stays unchanged")

local diamond_carbon = require("prototypes.balance.PlanetAthos.diamond_carbon")
recipes = fixture("arig")
recipes["carbon-from-diamond"].allow_productivity = false
recipes["carbon-from-diamond-inefficient"].allow_productivity = true
recipes["carbon-from-diamond-inefficient"].maximum_productivity = 1
raw = support.install(recipes)
before = support.copy(raw)
diamond_carbon.strict_data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"Strict leaves a recipe without productivity and a recipe with its own cap")

print("test_athos_diamond_carbon: ok")
