---@diagnostic disable: missing-fields
-- The Rubia pipe recipe is hidden only when it matches the ordinary pipe recipe.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local fix = require("prototypes.balance.rubia.compat_pipe")

---@param name string
---@param amount number
---@return table
local function ingredient(name, amount)
	return {type = "item", name = name, amount = amount}
end

---@param name string
---@param ingredients table
---@return table
local function recipe(name, ingredients)
	return {
		type = "recipe",
		name = name,
		enabled = false,
		ingredients = ingredients,
		results = {ingredient("pipe", 1)},
	}
end

local raw = support.install({
	pipe = recipe("pipe", {ingredient("iron-plate", 1)}),
	["rubia-compat-pipe"] = recipe("rubia-compat-pipe", {ingredient("iron-plate", 1)}),
}, {
	["rubia-progression-stage1"] = {effects = {{type = "unlock-recipe", recipe = "rubia-compat-pipe"}}},
})
fix.data_final_fixes()
check(raw.recipe["rubia-compat-pipe"].hidden == true and raw.recipe["rubia-compat-pipe"].enabled == false,
	"A Rubia pipe with the same iron input is hidden")
check(raw.technology["rubia-progression-stage1"].hidden == true
	and #raw.technology["rubia-progression-stage1"].effects == 0,
	"The Rubia technology is hidden when it unlocks nothing else")
check(support.logged("recipe rubia-compat-pipe hidden") == 1 and #support.logs == 2,
	"The hidden recipe and emptied technology are logged")

raw = support.install({
	pipe = recipe("pipe", {ingredient("lead-plate", 1)}),
	["rubia-compat-pipe"] = recipe("rubia-compat-pipe", {ingredient("iron-plate", 1)}),
})
fix.data_final_fixes()
check(raw.recipe["rubia-compat-pipe"].hidden == nil
	and support.logged("rubia-compat-pipe kept: pipe needs other ingredients") == 1,
	"A Rubia pipe stays when BZ Lead changes the ordinary input")

raw = support.install({["rubia-compat-pipe"] = recipe("rubia-compat-pipe", {ingredient("iron-plate", 1)})})
fix.data_final_fixes()
check(raw.recipe["rubia-compat-pipe"].hidden == nil
	and support.logged("rubia-compat-pipe kept: pipe recipe missing") == 1,
	"A missing ordinary pipe recipe is logged and ignored")

raw = support.install({pipe = recipe("pipe", {ingredient("iron-plate", 1)})})
fix.data_final_fixes()
check(raw.recipe.pipe.hidden == nil
	and support.logged("rubia-compat-pipe kept: recipe missing") == 1,
	"A missing Rubia recipe is logged and ignored")

raw = support.install({
	pipe = {hidden = true, ingredients = {ingredient("iron-plate", 1)}},
	["rubia-compat-pipe"] = recipe("rubia-compat-pipe", {ingredient("iron-plate", 1)}),
})
fix.data_final_fixes()
check(raw.recipe["rubia-compat-pipe"].hidden == nil
	and support.logged("rubia-compat-pipe kept: pipe is hidden") == 1,
	"A hidden ordinary pipe does not hide the Rubia recipe")

print("test_balance_rubia_compat_pipe: ok")
