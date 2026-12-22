---@diagnostic disable: missing-fields
-- ske_californium_251 takes no productivity (prototypes/balance/skewer_shattered_planet/loops.lua), on a mocked
-- data.raw. Run from the mod root with the library bootstrap:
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

print("test_skewer_shattered_planet_loops: ok")
