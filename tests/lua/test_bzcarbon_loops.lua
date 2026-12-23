---@diagnostic disable: missing-fields
-- BZ Carbon's synthetic diamond recipe loses productivity on closed resource loops.
package.path = "./?.lua;./?/init.lua;" .. package.path
local support = require("tests.lua.loops_support")
local check = support.check
local loops = require("prototypes.balance.resource_loops")

local function fixture()
	return {
		["synthetic-diamond"] = {
			ingredients = { { type = "item", name = "graphite", amount = 20 } },
			results = { { type = "item", name = "diamond", amount = 1 } },
			allow_productivity = true,
		},
		["kr-matter-to-flake-graphite"] = {
			ingredients = { { type = "fluid", name = "kr-matter", amount = 5 } },
			results = { {
				type = "item", name = "flake-graphite", amount = 10,
				ignored_by_productivity = 10, ignored_by_stats = 10,
			} },
		},
	}
end

support.gate(loops, fixture, function(raw)
	local matter = raw.recipe["kr-matter-to-flake-graphite"]
	return raw.recipe["synthetic-diamond"].maximum_productivity == 0
		and matter.ingredients[1].amount == 6
end)

support.level("normal", "closed")
local recipes = fixture()
recipes["synthetic-diamond"].ingredients[1].amount = 10
local raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["synthetic-diamond"].maximum_productivity == nil,
	"A synthetic diamond recipe with a different graphite cost stays unchanged")

recipes = fixture()
recipes["kr-matter-to-flake-graphite"].ingredients[1].amount = 7
raw = support.install(recipes)
loops.data_final_fixes()
check(raw.recipe["kr-matter-to-flake-graphite"].ingredients[1].amount == 7,
	"A flake graphite recipe with a different matter cost stays unchanged")

for _, field in ipairs({ "ignored_by_productivity", "ignored_by_stats" }) do
	recipes = fixture()
	recipes["kr-matter-to-flake-graphite"].results[1][field] = 9
	raw = support.install(recipes)
	loops.data_final_fixes()
	check(raw.recipe["kr-matter-to-flake-graphite"].ingredients[1].amount == 5,
		"A flake graphite recipe with a different " .. field .. " stays unchanged")
end

local bzcarbon = require("prototypes.balance.bzcarbon.loops")

support.level("normal", "closed")
raw = support.install({["planetaris-compression-bz-diamond"] = {allow_productivity = true}})
loops.data_final_fixes()
check(raw.recipe["planetaris-compression-bz-diamond"].maximum_productivity == nil,
	"Closed does not run the strict BZ Carbon compression fix")

---@type table<string, fun(recipe: table)>
local diamond_changes = {
	["productivity turned off"] = function(recipe) recipe.allow_productivity = false end,
	["its own productivity cap"] = function(recipe) recipe.maximum_productivity = 1 end,
	["another diamond yield"] = function(recipe) recipe.results[1].amount = 2 end,
}
for label, change in pairs(diamond_changes) do
	recipes = fixture()
	change(recipes["synthetic-diamond"])
	raw = support.install(recipes)
	local before = support.copy(raw.recipe["synthetic-diamond"])
	bzcarbon.data_final_fixes()
	check(support.same(raw.recipe["synthetic-diamond"], before) and support.logged("synthetic-diamond") == 0,
		"A synthetic diamond recipe with " .. label .. " stays unchanged")
end

for label, compression in pairs({
	["productivity turned off"] = { allow_productivity = false },
	["its own productivity cap"] = { allow_productivity = true, maximum_productivity = 1 },
}) do
	raw = support.install({ ["planetaris-compression-bz-diamond"] = compression })
	local before = support.copy(raw)
	bzcarbon.strict_data_final_fixes()
	check(support.same(raw, before) and #support.logs == 0,
		"A diamond compression with " .. label .. " stays unchanged")
end

print("test_bzcarbon_loops: ok")
