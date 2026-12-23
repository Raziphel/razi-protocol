---@diagnostic disable: missing-fields
package.path = "./?.lua;./?/init.lua;" .. package.path

local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")
local fix = require("prototypes.balance.bztitanium.loops")

local function fixture()
	return {
		["kr-titanium-ore-to-matter"] = {
			allow_productivity = true,
			ingredients = { { type = "item", name = "titanium-ore", amount = 10 } },
			results = { {
				type = "fluid", name = "kr-matter", amount = 8,
				ignored_by_productivity = 8, ignored_by_stats = 8,
			} },
		},
		["titanium-sublimation"] = {
			allow_productivity = true,
			ingredients = { { type = "item", name = "titanium-plate", amount = 1 } },
			results = {
				{ type = "fluid", name = "vacuum", amount = 100 },
				{ type = "item", name = "stone", amount = 1 },
			},
		},
	}
end

---@param raw table
local function closed(raw)
	local matter = raw.recipe["kr-titanium-ore-to-matter"].results[1]
	return matter.amount == 6.5 and matter.ignored_by_productivity == 6.5 and matter.ignored_by_stats == 6.5
		and raw.recipe["titanium-sublimation"].results[2].ignored_by_productivity == nil
end

support.level("easy", "closed")
local raw = support.install(fixture())
local before = support.copy(raw.recipe)
loops.data_final_fixes()
check(support.same(raw.recipe, before) and #support.logs == 0, "Open leaves both titanium loops unchanged")

support.level("normal", "closed")
raw = support.install(fixture())
loops.data_final_fixes()
check(closed(raw), "Closed lowers only the titanium matter return")

support.level("hard", "closed")
raw = support.install(fixture())
loops.data_final_fixes()
local matter = raw.recipe["kr-titanium-ore-to-matter"].results[1]
local stone = raw.recipe["titanium-sublimation"].results[2]
check(matter.amount == 2.5 and matter.ignored_by_productivity == 2.5 and matter.ignored_by_stats == 2.5,
	"Strict lowers titanium matter to 2.5")
check(stone.ignored_by_productivity == 1 and stone.ignored_by_stats == 1,
	"Strict keeps sublimation stone out of productivity and stats")
check(raw.recipe["titanium-sublimation"].results[1].ignored_by_productivity == nil,
	"Strict does not mark sublimation vacuum as a catalyst")
check(support.logged("kr-titanium-ore-to-matter gives 6.5 matter") == 1
	and support.logged("kr-titanium-ore-to-matter gives 2.5 matter") == 1
	and support.logged("titanium-sublimation stone ignores productivity") == 1,
	"each titanium loop change is logged")

local changed = fixture()
changed["kr-titanium-ore-to-matter"].results[1].amount = 7
raw = support.install(changed)
local changed_before = support.copy(raw.recipe["kr-titanium-ore-to-matter"])
fix.data_final_fixes()
check(support.same(raw.recipe["kr-titanium-ore-to-matter"], changed_before) and #support.logs == 0,
	"a changed titanium matter recipe stays untouched")

---@type table<string, fun(recipe: table)>
local matter_changes = {
	["another ore cost"] = function(recipe) recipe.ingredients[1].amount = 11 end,
	["another matter yield"] = function(recipe) recipe.results[1].amount = 7 end,
	["productivity turned off"] = function(recipe) recipe.allow_productivity = false end,
	["a productivity cap"] = function(recipe) recipe.maximum_productivity = 1 end,
	["another ignored productivity"] = function(recipe) recipe.results[1].ignored_by_productivity = 7 end,
	["another ignored statistics"] = function(recipe) recipe.results[1].ignored_by_stats = 7 end,
}
for label, change in pairs(matter_changes) do
	changed = fixture()
	change(changed["kr-titanium-ore-to-matter"])
	raw = support.install(changed)
	changed_before = support.copy(raw.recipe)
	fix.data_final_fixes()
	check(support.same(raw.recipe, changed_before) and #support.logs == 0,
		"Closed leaves a titanium matter recipe with " .. label)

	-- Strict starts from the Closed yield.
	changed = fixture()
	---@type any
	local result = changed["kr-titanium-ore-to-matter"].results[1]
	result.amount, result.ignored_by_productivity, result.ignored_by_stats = 6.5, 6.5, 6.5
	change(changed["kr-titanium-ore-to-matter"])
	raw = support.install(changed)
	changed_before = support.copy(raw.recipe["kr-titanium-ore-to-matter"])
	fix.strict_data_final_fixes()
	check(support.same(raw.recipe["kr-titanium-ore-to-matter"], changed_before)
		and support.logged("kr-titanium-ore-to-matter") == 0,
		"Strict leaves a titanium matter recipe with " .. label)
end

---@type table<string, fun(recipe: table)>
local sublimation_changes = {
	["productivity turned off"] = function(recipe) recipe.allow_productivity = false end,
	["another stone amount"] = function(recipe) recipe.results[2].amount = 2 end,
	["its own ignored productivity"] = function(recipe) recipe.results[2].ignored_by_productivity = 0 end,
	["its own ignored statistics"] = function(recipe) recipe.results[2].ignored_by_stats = 0 end,
	["another product instead of stone"] = function(recipe) recipe.results[2].name = "sand" end,
}
for label, change in pairs(sublimation_changes) do
	changed = fixture()
	change(changed["titanium-sublimation"])
	raw = support.install(changed)
	changed_before = support.copy(raw.recipe["titanium-sublimation"])
	fix.strict_data_final_fixes()
	check(support.same(raw.recipe["titanium-sublimation"], changed_before)
		and support.logged("titanium-sublimation") == 0,
		"Strict leaves a sublimation recipe with " .. label)
end

print("test_bztitanium_loops: ok")
