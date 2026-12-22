---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")
local sulfur_fix = require("prototypes.balance.tenebris-prime.sulfur_from_acid")

local function fixture()
	return {
		["low-density-structure-nanotubes"] = { allow_productivity = true },
		["planetaris-carbon"] = { allow_productivity = true },
		["sulfur-dioxide-from-sulfur"] = {
			allow_productivity = false,
			ingredients = { { type = "item", name = "sulfur", amount = 1 } },
			results = { { type = "fluid", name = "sulfur-dioxide", amount = 100 } },
		},
		["carbon-from-diamond"] = {
			allow_productivity = true,
			ingredients = { { type = "item", name = "diamond", amount = 1 } },
			results = { { type = "item", name = "carbon", amount = 20 } },
		},
		["carbon-from-diamond-inefficient"] = {
			allow_productivity = true,
			ingredients = { { type = "item", name = "diamond", amount = 1 } },
			results = {
				{ type = "item", name = "carbon", amount = 5 },
				{ type = "item", name = "diamond", amount = 1, independent_probability = 0.6,
					ignored_by_productivity = 1 },
			},
		},
		["planetaris-compression-bz-diamond"] = { allow_productivity = true },
	}
end

support.level("easy", "closed")
local raw = support.install(fixture())
local before = support.copy(raw.recipe)
loops.data_final_fixes()
check(support.same(raw.recipe, before) and #support.logs == 0, "Open leaves the audited loops unchanged")

support.level("normal", "closed")
raw = support.install(fixture())
loops.data_final_fixes()
check(raw.recipe["sulfur-dioxide-from-sulfur"].maximum_productivity == 0,
	"Closed removes the sulfur recipe's base productivity")
check(raw.recipe["low-density-structure-nanotubes"].maximum_productivity == nil
	and raw.recipe["planetaris-carbon"].maximum_productivity == nil,
	"Closed leaves strict productivity caps unchanged")
check(raw.recipe["carbon-from-diamond"].results[1].amount == 5
	and raw.recipe["carbon-from-diamond"].maximum_productivity == nil,
	"Closed applies the existing carbon return without adding a strict cap")

support.level("hard", "closed")
raw = support.install(fixture())
loops.data_final_fixes()
for _, name in ipairs({ "low-density-structure-nanotubes", "planetaris-carbon" }) do
	check(raw.recipe[name].maximum_productivity == 1, name .. " stops at 100% productivity on Strict")
end
for _, name in ipairs({ "carbon-from-diamond", "carbon-from-diamond-inefficient",
	"planetaris-compression-bz-diamond" }) do
	check(raw.recipe[name].maximum_productivity == 0, name .. " takes no productivity on Strict")
end
check(raw.recipe["carbon-from-diamond-inefficient"].results[1].amount == 2
	and raw.recipe["carbon-from-diamond-inefficient"].results[2].independent_probability == 0.5,
	"Strict retains the earlier balance adjustment to the inefficient diamond route")
check(support.logged("sulfur-dioxide-from-sulfur takes no productivity") == 1
	and support.logged("low-density-structure-nanotubes takes at most +100 % productivity") == 1
	and support.logged("planetaris-carbon takes at most +100 % productivity") == 1,
	"each sulfur and productivity cap change is logged")

local changed = fixture()
changed["sulfur-dioxide-from-sulfur"].results[1].amount = 101
raw = support.install(changed)
sulfur_fix.sulfur_dioxide_data_final_fixes()
check(raw.recipe["sulfur-dioxide-from-sulfur"].maximum_productivity == nil and #support.logs == 0,
	"a changed sulfur dioxide recipe stays untouched")

changed = fixture()
changed["sulfur-dioxide-from-sulfur"].allow_productivity = true
raw = support.install(changed)
sulfur_fix.sulfur_dioxide_data_final_fixes()
check(raw.recipe["sulfur-dioxide-from-sulfur"].maximum_productivity == nil and #support.logs == 0,
	"a sulfur dioxide recipe that allows productivity stays untouched")

local stabilizer_recipes = {
	productivity_allowed = {
		allow_productivity = true,
		ingredients = { { type = "item", name = "kr-charged-matter-stabilizer", amount = 1 } },
		results = { { type = "item", name = "kr-matter-stabilizer", amount = 1, independent_probability = 0.99 } },
	},
	productivity_default = {
		ingredients = { { type = "item", name = "kr-charged-matter-stabilizer", amount = 1 } },
		results = { { type = "item", name = "kr-matter-stabilizer", amount = 1, independent_probability = 0.99 } },
	},
	["kr-singularity-research-data"] = {
		ingredients = { { type = "item", name = "kr-charged-matter-stabilizer", amount = 1 } },
		results = { { type = "item", name = "kr-matter-stabilizer", amount = 1, independent_probability = 0.9,
			ignored_by_productivity = 1 } },
	},
	wrong_amount = {
		ingredients = { { type = "item", name = "kr-charged-matter-stabilizer", amount = 2 } },
		results = { { type = "item", name = "kr-matter-stabilizer", amount = 2 } },
	},
	no_charged_stabilizer = {
		ingredients = { { type = "item", name = "iron-plate", amount = 1 } },
		results = { { type = "item", name = "kr-matter-stabilizer", amount = 1 } },
	},
}

support.level("easy", "closed")
raw = support.install(support.copy(stabilizer_recipes))
local stabilizers_before = support.copy(raw.recipe)
loops.data_final_fixes()
check(support.same(raw.recipe, stabilizers_before), "Open leaves charged matter stabilizers unchanged")

support.level("normal", "closed")
raw = support.install(support.copy(stabilizer_recipes))
loops.data_final_fixes()
for _, name in ipairs({ "productivity_allowed", "productivity_default" }) do
	local product = raw.recipe[name].results[1]
	check(product.ignored_by_productivity == 1 and product.ignored_by_stats == 1,
		name .. " excludes the returned matter stabilizer from productivity and stats")
end
check(raw.recipe["kr-singularity-research-data"].results[1].independent_probability == 0.9
	and raw.recipe["kr-singularity-research-data"].results[1].ignored_by_productivity == 1
	and raw.recipe["kr-singularity-research-data"].results[1].ignored_by_stats == nil,
	"the already marked singularity research stabilizer stays unchanged")
check(raw.recipe.wrong_amount.results[1].ignored_by_productivity == nil
	and raw.recipe.no_charged_stabilizer.results[1].ignored_by_productivity == nil,
	"other stabilizer amounts and recipes without a charged stabilizer stay unchanged")
check(support.logged("matter stabilizers kept out of productivity in 2 recipes") == 1,
	"the changed matter stabilizer recipe count is logged")

print("test_loops_caps_and_catalysts: ok")
