---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local resource_loops = require("prototypes.balance.resource_loops")
local fix = require("prototypes.balance.common.gold_motor_loops")

local function fixture(changed)
	return {
		["crushed-gold-smelting"] = {
			allow_productivity = true,
			maximum_productivity = changed and 0.5 or nil,
		},
		["foliax-perpectual-motor"] = { allow_productivity = true },
		["voidstone-brick-from-crushed-voidstone"] = { allow_productivity = true },
		unrelated = { allow_productivity = true },
	}
end

local function install(changed)
	local raw = support.install(fixture(changed))
	rawset(_G, "mods", {})
	return raw
end

local raw = install(false)
fix.data_final_fixes()
local recipes = raw.recipe

for _, name in ipairs({
	"crushed-gold-smelting",
	"foliax-perpectual-motor",
	"voidstone-brick-from-crushed-voidstone",
}) do
	check(recipes[name].allow_productivity == false and recipes[name].maximum_productivity == 0,
		name .. " takes no productivity")
end
check(recipes.unrelated.allow_productivity == true and recipes.unrelated.maximum_productivity == nil,
	"other recipes stay unchanged")
check(#support.logs == 3, "each changed recipe is logged")

fix.data_final_fixes()
check(#support.logs == 3, "a second pass makes no further changes")

raw = install(true)
fix.data_final_fixes()
check(raw.recipe["crushed-gold-smelting"].allow_productivity == true
	and raw.recipe["crushed-gold-smelting"].maximum_productivity == 0.5,
	"a recipe with a changed productivity cap is left alone")
check(raw.recipe["foliax-perpectual-motor"].allow_productivity == false
	and raw.recipe["foliax-perpectual-motor"].maximum_productivity == 0
	and #support.logs == 2,
	"the motor and voidstone loops still close when the gold recipe has a cap")
check(raw.recipe["voidstone-brick-from-crushed-voidstone"].allow_productivity == false
	and raw.recipe["voidstone-brick-from-crushed-voidstone"].maximum_productivity == 0,
	"the voidstone brick loop is closed even when the gold recipe already has a cap")

support.level("normal", "open")
raw = install(false)
local before = support.copy(raw)
resource_loops.data_final_fixes()
check(support.same(raw, before) and #support.logs == 0,
	"the gold, motor, and voidstone loops stay open on the open level")

support.level("normal", "closed")
raw = install(false)
resource_loops.data_final_fixes()
check(raw.recipe["crushed-gold-smelting"].maximum_productivity == 0
	and raw.recipe["foliax-perpectual-motor"].maximum_productivity == 0
	and raw.recipe["voidstone-brick-from-crushed-voidstone"].maximum_productivity == 0,
	"the gold, motor, and voidstone loops close on the closed level")

print("test_gold_motor_loops: ok")
