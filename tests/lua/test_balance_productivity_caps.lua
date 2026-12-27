---@diagnostic disable: missing-fields
-- Productivity caps on six recipes and the matter of uranium 238 (prototypes/balance/common/productivity_caps.lua), on a mocked data.raw.
-- Run from the mod root with the library bootstrap:
--   LUA_INIT=@tests/lua/razi_lib_bootstrap.lua RAZI_LIB_PATH=<RaziLib> lua5.2 tests/lua/test_balance_productivity_caps.lua
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local fix = require("prototypes.balance.common.productivity_caps")

local function fixture(cap)
	return {
		["nutrients-spoiling"] = { maximum_productivity = cap },
		["linox-recipe_rapid-distillation"] = { maximum_productivity = cap },
		["gel-polymerization"] = { maximum_productivity = cap },
		["slime-weed-processing"] = { maximum_productivity = cap },
		["advanced-circuit-from-silicon"] = { maximum_productivity = cap },
		["kr-sand"] = {
			ingredients = { { type = "item", name = "stone", amount = 3 } },
			results = { { type = "item", name = "kr-sand", amount_min = 7, amount_max = 8 } },
			allow_productivity = true,
			maximum_productivity = cap,
		},
		["kr-glass"] = {
			categories = { "smelting" },
			ingredients = { { type = "item", name = "kr-sand", amount = 16 } },
			results = { { type = "item", name = "kr-glass", amount = 8 } },
			allow_productivity = true,
			maximum_productivity = cap,
		},
		["kr-uranium-238-to-matter"] = { results = {
			{ type = "fluid", name = "kr-matter", amount = 47.1, ignored_by_productivity = 47.1, ignored_by_stats = 47.1 } } },
	}
end

local function run()
	fix.uranium_data_final_fixes()
	fix.data_final_fixes()
end

local raw = support.install(fixture())
run()
local recipes = raw.recipe
check(recipes["nutrients-spoiling"].maximum_productivity == 0 and recipes["gel-polymerization"].maximum_productivity == 0,
	"Spoiling and gel take no productivity")
check(recipes["linox-recipe_rapid-distillation"].maximum_productivity == 0.5, "Rapid distillation takes at most +50 %")
check(recipes["slime-weed-processing"].maximum_productivity == 2, "Slime weed takes at most +200 %")
check(recipes["advanced-circuit-from-silicon"].maximum_productivity == 1, "Advanced circuits from silicon take at most +100 %")
check(recipes["kr-sand"].maximum_productivity == 0.5, "K2 sand takes at most +50 %")
check(recipes["kr-glass"].maximum_productivity == 2, "K2 glass takes at most +200 %")
local matter = recipes["kr-uranium-238-to-matter"].results[1]
check(matter.amount == 20 and matter.ignored_by_productivity == 20 and matter.ignored_by_stats == 20,
	"Uranium 238 sells for 20 matter, the marks follow")
check(support.logged("nutrients-spoiling takes at most +0 % productivity") == 1
	and support.logged("linox-recipe_rapid-distillation takes at most +50 % productivity") == 1
	and support.logged("slime-weed-processing takes at most +200 % productivity") == 1
	and support.logged("advanced-circuit-from-silicon takes at most +100 % productivity") == 1
	and support.logged("kr-sand takes at most +50 % productivity") == 1
	and support.logged("kr-glass takes at most +200 % productivity") == 1
	and support.logged("kr-uranium-238-to-matter gives 20 matter, not 47.1") == 1 and #support.logs == 8
	and support.logs[1]:find("^razi%-protocol: "), "One line for each change")

-- The matter of uranium 238 is closed from the closed level on, the caps are strict.
support.gate(loops, function()
	return { ["kr-uranium-238-to-matter"] = fixture()["kr-uranium-238-to-matter"] }
end, function(data_raw)
	return data_raw.recipe["kr-uranium-238-to-matter"].results[1].amount == 20
end)

-- A cap the author set stays, whatever it is.
raw = support.install(fixture(1))
run()
recipes = raw.recipe
for name, recipe in pairs(recipes) do
	check(name == "kr-uranium-238-to-matter" or recipe.maximum_productivity == 1, name .. " keeps the cap of the author")
end
check(support.logged("takes at most") == 0, "An author's cap is silent")

-- Matter that is not 47.1 stays; marks that differ stay.
raw = support.install({ ["kr-uranium-238-to-matter"] = { results = {
	{ type = "fluid", name = "kr-matter", amount = 30 }, { type = "fluid", name = "other", amount = 47.1 } } } })
run()
recipes = raw.recipe
check(recipes["kr-uranium-238-to-matter"].results[1].amount == 30 and recipes["kr-uranium-238-to-matter"].results[2].amount == 47.1
	and #support.logs == 0, "Another amount, or another product, is left alone")
raw = support.install({ ["kr-uranium-238-to-matter"] = { results = {
	{ type = "fluid", name = "kr-matter", amount = 47.1, ignored_by_productivity = 10 } } } })
run()
recipes = raw.recipe
check(recipes["kr-uranium-238-to-matter"].results[1].amount == 20 and recipes["kr-uranium-238-to-matter"].results[1].ignored_by_productivity == 10,
	"A mark of another value stays")

support.install({})
run()
check(#support.logs == 0, "No recipes, no change")

local changed_sand = fixture()["kr-sand"]
changed_sand.results[1].amount_max = 9
raw = support.install({ ["kr-sand"] = changed_sand })
run()
check(raw.recipe["kr-sand"].maximum_productivity == nil, "A changed K2 sand recipe keeps its cap")

local changed_glass = support.copy(fixture()["kr-glass"])
changed_glass.ingredients[1].amount = 15
raw = support.install({ ["kr-glass"] = changed_glass })
run()
check(raw.recipe["kr-glass"].maximum_productivity == nil, "A changed K2 glass recipe keeps its cap")
changed_glass = support.copy(fixture()["kr-glass"])
changed_glass.allow_productivity = false
raw = support.install({ ["kr-glass"] = changed_glass })
run()
check(raw.recipe["kr-glass"].maximum_productivity == nil, "K2 glass without productivity stays uncapped")

support.gate(loops, function()
	local capped = fixture()
	capped["kr-uranium-238-to-matter"] = nil
	return capped
end, function(data_raw)
	return data_raw.recipe["nutrients-spoiling"].maximum_productivity == 0
		and data_raw.recipe["kr-sand"].maximum_productivity == 0.5
		and data_raw.recipe["kr-glass"].maximum_productivity == 2
end, "strict")

print("test_balance_productivity_caps: ok")
