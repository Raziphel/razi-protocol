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

print("test_bzcarbon_loops: ok")
