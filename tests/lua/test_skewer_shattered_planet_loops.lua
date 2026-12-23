---@diagnostic disable: missing-fields
-- ske_californium_251 takes no productivity, and on strict loops ske_hec_251_oxide takes none either
-- (prototypes/balance/skewer_shattered_planet/loops.lua), on a mocked data.raw. Run from the mod root with the library
-- bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_skewer_shattered_planet_loops.lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")
local fix = require("prototypes.balance.skewer_shattered_planet.loops")

local function fixture()
	return {
		ske_californium_251 = {
			allow_productivity = false,
			ingredients = { { type = "item", name = "ske_californium_251_tiny", amount = 10 } },
			results = { { type = "item", name = "ske_californium_251", amount = 1 } },
		},
	}
end

local raw = support.install(fixture())
fix.data_final_fixes()
check(raw.recipe.ske_californium_251.maximum_productivity == 0, "packing californium 251 takes no productivity")
check(#support.logs == 1 and support.logged("razi-protocol: ske_californium_251 takes no productivity") == 1,
	"the change is logged once")

local after = support.copy(raw.recipe)
fix.data_final_fixes()
check(support.same(raw.recipe, after) and #support.logs == 1, "a second run changes and logs nothing")

local unset = fixture()
unset.ske_californium_251.allow_productivity = nil
raw = support.install(unset)
fix.data_final_fixes()
check(raw.recipe.ske_californium_251.maximum_productivity == 0, "a recipe without allow_productivity is closed too")

---@type table<string, fun(recipe: table)>
local changes = {
	["productivity turned on"] = function(recipe) recipe.allow_productivity = true end,
	["a productivity cap"] = function(recipe) recipe.maximum_productivity = 1 end,
	["another clump cost"] = function(recipe) recipe.ingredients[1].amount = 11 end,
	["another clump"] = function(recipe) recipe.ingredients[1].name = "ske_californium_252_tiny" end,
	["a second ingredient"] = function(recipe)
		recipe.ingredients[2] = { type = "item", name = "iron-plate", amount = 1 }
	end,
	["another yield"] = function(recipe) recipe.results[1].amount = 2 end,
	["another product"] = function(recipe) recipe.results[1].name = "ske_californium_252" end,
	["a fluid product"] = function(recipe) recipe.results[1].type = "fluid" end,
	["a second product"] = function(recipe)
		recipe.results[2] = { type = "item", name = "iron-plate", amount = 1 }
	end,
}
for label, change in pairs(changes) do
	local changed = fixture()
	change(changed.ske_californium_251)
	raw = support.install(changed)
	local before = support.copy(raw.recipe)
	fix.data_final_fixes()
	check(support.same(raw.recipe, before) and #support.logs == 0, "a packing recipe with " .. label .. " stays")
end

support.install({})
fix.data_final_fixes()
check(#support.logs == 0, "No recipe, no change")

local bare = support.install({})
bare.recipe = nil
fix.data_final_fixes()
check(#support.logs == 0, "No recipe table, no change")

support.gate(loops, fixture, function(data_raw)
	return data_raw.recipe.ske_californium_251.maximum_productivity == 0
end)

local function oxide_fixture()
	return {
		ske_hec_251_oxide = {
			allow_productivity = true,
			ingredients = {
				{ type = "item", name = "ske_hec_251", amount = 1 },
				{ type = "fluid", name = "kr-oxygen", amount = 400 },
			},
			results = { { type = "item", name = "ske_hec_251_oxide", amount = 1 } },
		},
	}
end

raw = support.install(oxide_fixture())
fix.strict_data_final_fixes()
check(raw.recipe.ske_hec_251_oxide.maximum_productivity == 0, "oxidizing HEC-251 takes no productivity")
check(#support.logs == 1 and support.logged("razi-protocol: ske_hec_251_oxide takes no productivity") == 1,
	"the oxide change is logged once")

after = support.copy(raw.recipe)
fix.strict_data_final_fixes()
check(support.same(raw.recipe, after) and #support.logs == 1, "a second oxide run changes and logs nothing")

---@type table<string, fun(recipe: table)>
local oxide_changes = {
	["productivity not set"] = function(recipe) recipe.allow_productivity = nil end,
	["productivity turned off"] = function(recipe) recipe.allow_productivity = false end,
	["a productivity cap"] = function(recipe) recipe.maximum_productivity = 1 end,
	["another cell cost"] = function(recipe) recipe.ingredients[1].amount = 2 end,
	["another cell"] = function(recipe) recipe.ingredients[1].name = "ske_hec_249" end,
	["a fluid cell"] = function(recipe) recipe.ingredients[1].type = "fluid" end,
	["another oxygen"] = function(recipe) recipe.ingredients[2].name = "oxygen" end,
	["another oxygen amount"] = function(recipe) recipe.ingredients[2].amount = 500 end,
	["oxygen as an item"] = function(recipe) recipe.ingredients[2].type = "item" end,
	["a third ingredient"] = function(recipe)
		recipe.ingredients[3] = { type = "item", name = "iron-plate", amount = 1 }
	end,
	["another yield"] = function(recipe) recipe.results[1].amount = 2 end,
	["another product"] = function(recipe) recipe.results[1].name = "ske_hec_249_oxide" end,
	["a fluid product"] = function(recipe) recipe.results[1].type = "fluid" end,
	["a second product"] = function(recipe)
		recipe.results[2] = { type = "item", name = "iron-plate", amount = 1 }
	end,
}
for label, change in pairs(oxide_changes) do
	local changed = oxide_fixture()
	change(changed.ske_hec_251_oxide)
	raw = support.install(changed)
	local before = support.copy(raw.recipe)
	fix.strict_data_final_fixes()
	check(support.same(raw.recipe, before) and #support.logs == 0, "an oxide recipe with " .. label .. " stays")
end

support.install({})
fix.strict_data_final_fixes()
check(#support.logs == 0, "No oxide recipe, no change")

bare = support.install({})
bare.recipe = nil
fix.strict_data_final_fixes()
check(#support.logs == 0, "No recipe table, no oxide change")

local function both_fixture()
	local recipes = fixture()
	recipes.ske_hec_251_oxide = oxide_fixture().ske_hec_251_oxide
	return recipes
end

raw = support.install(both_fixture())
fix.strict_data_final_fixes()
check(support.same(raw.recipe.ske_californium_251, fixture().ske_californium_251),
	"the strict fix leaves packing californium 251 alone")

raw = support.install(both_fixture())
fix.data_final_fixes()
check(support.same(raw.recipe.ske_hec_251_oxide, oxide_fixture().ske_hec_251_oxide),
	"the closed fix leaves oxidizing HEC-251 alone")

support.gate(loops, oxide_fixture, function(data_raw)
	return data_raw.recipe.ske_hec_251_oxide.maximum_productivity == 0
end, "strict")

print("test_skewer_shattered_planet_loops: ok")
