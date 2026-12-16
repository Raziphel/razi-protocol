---@diagnostic disable: missing-fields
-- The stone-to-lava recipes close at `closed` only while their source inputs and outputs still match.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		ske_stone = {
			ingredients = {
				{ type = "fluid", name = "water", amount = 25 },
				{ type = "fluid", name = "lava", amount = 5 },
			},
			results = { { type = "item", name = "stone", amount = 50 } },
			allow_productivity = true,
		},
		["lava-from-stone"] = {
			ingredients = { { type = "item", name = "stone", amount = 1 } },
			results = { { type = "fluid", name = "lava", amount = 10 } },
			allow_productivity = true,
		},
		["linox-recipe_stone-extraction"] = {
			ingredients = {
				{ type = "fluid", name = "lava", amount = 500 },
				{ type = "item", name = "calcite", amount = 1 },
			},
			results = { { type = "item", name = "stone", amount = 50 } },
			allow_productivity = true,
		},
	}
end

local rows = {
	{ preset = "easy", saved = "closed", lava = 5 },
	{ preset = "custom", saved = "open", lava = 5 },
	{ preset = "normal", saved = "open", lava = 5 },
	{ preset = "normal", saved = "closed", lava = 500, cap = 0 },
	{ preset = "hard", saved = "closed", lava = 500, cap = 0, quality = false },
	{ preset = "nightmare", saved = "closed", lava = 500, cap = 0, quality = false },
	{ preset = "custom", saved = "closed", lava = 500, cap = 0 },
	{ preset = "custom", saved = "strict", lava = 500, cap = 0, quality = false },
	{ preset = "easy", saved = "strict", lava = 500, cap = 0, quality = false },
}
for _, row in ipairs(rows) do
	support.level(row.preset, row.saved)
	local raw = support.install(fixture())
	loops.data_final_fixes()
	local recipe = raw.recipe.ske_stone
	check(recipe.ingredients[2].amount == row.lava and recipe.maximum_productivity == row.cap
		and recipe.allow_quality == row.quality,
		row.preset .. " with " .. row.saved .. ": wrong lava amount, productivity cap, or quality setting")
end

support.level("hard", "closed")
local recipes = fixture()
recipes.ske_stone.results[1].amount = 49
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe.ske_stone.ingredients[2].amount == 5 and raw.recipe.ske_stone.maximum_productivity == nil,
	"A changed Skewer output leaves its recipe alone")
check(raw.recipe["lava-from-stone"].maximum_productivity == 0
	and raw.recipe["linox-recipe_stone-extraction"].maximum_productivity == 0,
	"Unchanged Athos and Linox recipes are still capped")

support.level("normal", "closed")
recipes = fixture()
recipes.ske_stone.ingredients = {
	{ type = "fluid", name = "lava", amount = 5 },
	{ type = "fluid", name = "water", amount = 25 },
}
raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe.ske_stone.ingredients[1].name == "lava" and raw.recipe.ske_stone.ingredients[1].amount == 500
	and raw.recipe.ske_stone.ingredients[2].name == "water" and raw.recipe.ske_stone.ingredients[2].amount == 25,
	"Skewer's lava amount is found by name when ingredient order changes")

print("test_balance_lava_from_stone: ok")
