---@diagnostic disable: missing-fields
-- The ESI plate recipe is hidden only while it exactly duplicates the gold crushing recipe.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local fix = require("prototypes.balance.exotic-space-industries-razi.gold_crushing_duplicate")

---@param name string
---@param amount number
---@return table
local function item(name, amount)
	return {type = "item", name = name, amount = amount}
end

---@param name string
---@param category string
---@param input string
---@param input_amount number
---@param output string
---@param output_amount number
---@return table
local function recipe(name, category, input, input_amount, output, output_amount)
	return {
		type = "recipe",
		name = name,
		categories = {category},
		enabled = false,
		ingredients = {item(input, input_amount)},
		results = {item(output, output_amount)},
	}
end

local raw = support.install({
	["ei-crushed-gold"] = recipe("ei-crushed-gold", "ei-crushing", "ei-gold-ingot", 1, "ei-crushed-gold", 2),
	["ei-crushed-gold-plate"] = recipe("ei-crushed-gold-plate", "ei-crushing", "ei-gold-ingot", 1,
		"ei-crushed-gold", 2),
}, {
	["ei-gold"] = {effects = {
		{type = "unlock-recipe", recipe = "ei-crushed-gold-plate"},
		{type = "unlock-recipe", recipe = "ei-crushed-gold"},
	}},
})
fix.data_final_fixes()
check(raw.recipe["ei-crushed-gold-plate"].hidden == true
	and raw.recipe["ei-crushed-gold-plate"].enabled == false,
	"The duplicate ESI gold recipe is hidden")
check(#raw.technology["ei-gold"].effects == 1
	and raw.technology["ei-gold"].effects[1].recipe == "ei-crushed-gold",
	"Only the duplicate recipe unlock is removed")
check(support.logged("recipe ei-crushed-gold-plate hidden") == 1 and #support.logs == 1,
	"The recipe hide is logged")

raw = support.install({
	["ei-crushed-gold-plate"] = recipe("ei-crushed-gold-plate", "ei-crushing", "ei-gold-ingot", 1,
		"ei-crushed-gold", 2),
})
fix.data_final_fixes()
check(raw.recipe["ei-crushed-gold-plate"].hidden == nil
	and support.logged("ei-crushed-gold is missing") == 1,
	"A missing original recipe is logged and ignored")

raw = support.install({
	["ei-crushed-gold"] = recipe("ei-crushed-gold", "ei-crushing", "ei-gold-ingot", 1, "ei-crushed-gold", 2),
})
fix.data_final_fixes()
check(raw.recipe["ei-crushed-gold"] ~= nil and support.logged("ei-crushed-gold-plate kept: recipe missing") == 1,
	"A missing duplicate recipe is logged and ignored")

raw = support.install({
	["ei-crushed-gold"] = recipe("ei-crushed-gold", "ei-crushing", "ei-gold-ingot", 1, "ei-crushed-gold", 2),
	["ei-crushed-gold-plate"] = recipe("ei-crushed-gold-plate", "other-category", "ei-gold-ingot", 1,
		"ei-crushed-gold", 2),
})
fix.data_final_fixes()
check(raw.recipe["ei-crushed-gold-plate"].hidden == nil
	and support.logged("ei-crushed-gold-plate kept: ei-crushed-gold-plate differs") == 1,
	"A different category keeps the duplicate visible")

raw = support.install({
	["ei-crushed-gold"] = recipe("ei-crushed-gold", "ei-crushing", "ei-gold-ingot", 1, "ei-crushed-gold", 2),
	["ei-crushed-gold-plate"] = recipe("ei-crushed-gold-plate", "ei-crushing", "ei-gold-ingot", 2,
		"ei-crushed-gold", 2),
})
fix.data_final_fixes()
check(raw.recipe["ei-crushed-gold-plate"].hidden == nil
	and support.logged("ei-crushed-gold-plate kept: ei-crushed-gold-plate differs") == 1,
	"A different input amount keeps the duplicate visible")

raw = support.install({
	["ei-crushed-gold"] = recipe("ei-crushed-gold", "ei-crushing", "ei-gold-ingot", 1, "ei-crushed-gold", 2),
	["ei-crushed-gold-plate"] = recipe("ei-crushed-gold-plate", "ei-crushing", "ei-gold-ingot", 1,
		"ei-crushed-gold", 3),
})
fix.data_final_fixes()
check(raw.recipe["ei-crushed-gold-plate"].hidden == nil
	and support.logged("ei-crushed-gold-plate kept: ei-crushed-gold-plate differs") == 1,
	"A different output amount keeps the duplicate visible")

raw = support.install({
	["ei-crushed-gold"] = {hidden = true, ingredients = {item("ei-gold-ingot", 1)},
		categories = {"ei-crushing"}, results = {item("ei-crushed-gold", 2)}},
	["ei-crushed-gold-plate"] = recipe("ei-crushed-gold-plate", "ei-crushing", "ei-gold-ingot", 1,
		"ei-crushed-gold", 2),
})
fix.data_final_fixes()
check(raw.recipe["ei-crushed-gold-plate"].hidden == nil
	and support.logged("ei-crushed-gold is hidden") == 1,
	"A hidden original recipe does not hide its duplicate")

print("test_balance_gold_crushing_duplicate: ok")
